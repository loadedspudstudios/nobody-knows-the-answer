extends Node
## P1-01: one persistent host-authoritative ENet session.
## The host owns the player roster. Phase 16 adds the front door: a client introduces itself (player id, name,
## password) during SceneMultiplayer's authentication step, so nobody receives a single game packet until the host has
## let them in, and a refused player is told why. A player who drops during a case is kept in `away` so their
## name, colour and role stay theirs until they come back (Director decides who is held and restores the role).

signal roster_changed
signal player_added(peer_id: int)
signal player_removed(peer_id: int)
signal player_returning(peer_id: int, old_id: int)  # host: a held player is back under a new peer id (before player_added)
signal session_ended(reason: String)
signal host_leaving  # host: the office is about to close on purpose

const DEFAULT_PORT: int = 24680
const MAX_PLAYERS: int = 4  # the slice supports 2-4
const SPARE_CONNECTIONS: int = 4  # room to tell people "the office is full" instead of just not answering
const MAX_NAME_LEN: int = 16
const MAX_PASSWORD_LEN: int = 24
const PROTOCOL: int = 26  # bump when old and new builds can't play together
const HOLD_SECONDS: float = 180.0  # P16-02: how long a dropped player's role is held for them
const AUTH_TIMEOUT_S: float = 10.0
const DROP_TIMEOUT_MS: int = 10000  # silence before a pulled cable counts as a drop (up to about 15 s on a slow line)
const FIRST_HELD_ID: int = 900001  # stand-in peer ids for players a resumed case is still waiting for

enum Mode { NONE, HOST, JOIN }

var mode: Mode = Mode.NONE
var address: String = "127.0.0.1"
var port: int = DEFAULT_PORT
var password: String = ""  # joining: what we say at the door; hosting: what others must say
var last_reason: String = ""  # shown on the main menu after a session ends
var lost_connection: bool = false  # the last session ended by itself, so the menu offers "Rejoin"
## peer_id -> {"name": String, "color": int, "cosmetics": Dictionary, "tag": String (PlayerIdentity.tag),
## P21-03/04: "titles": [ids they hold], "title": the one they wear, "rep": the best agency they have worked at,
## P31-07: "intro": their comic intro (ComicIntro), P28-01: "file": their emotes, vote stickers and desk items (AgentFile)}
var players: Dictionary = {}
## Players who dropped mid-case: their old peer id -> {"name", "color", "cosmetics", "file", "until_ms", "gone"}.
## "gone" = kicked or banned, so not coming back. The host's copy also has "pid", which never leaves the host.
var away: Dictionary = {}
var local_profile: Dictionary = {
	"name": "Intern",
	"cosmetics": Closet.DEFAULT.duplicate(),
	"titles": [], "title": "", "rep": 0,  # P21-03/04
	"intro": ComicIntro.DEFAULT.duplicate(),  # P31-07
	"file": AgentFile.DEFAULT.duplicate(true),  # P28-01
}
var office_rep: int = 0  # host: this agency's reputation, set by Director; it opens clothes for everyone working here

# --- host only ---
var locked: bool = false
var max_players: int = MAX_PLAYERS
var should_hold: Callable = Callable()  # set by Director: (peer_id) -> bool, "does this player have a role to hold?"
var _pids: Dictionary = {}  # peer_id -> player id
var _hellos: Dictionary = {}  # peer_id -> hello, between the door and peer_connected
var _known: Dictionary = {}  # player ids let in at least once this session (they skip the lock and the password)
var _blocked_ids: Dictionary = {}  # player id -> reason (kicked or banned)
var _hushed: Dictionary = {}  # player id -> true: the host took their own words down (banner and stickers), and they stay down
var _blocked_ips: Dictionary = {}  # address -> true (banned)
var _next_held: int = FIRST_HELD_ID


func is_host() -> bool:
	return mode == Mode.HOST and multiplayer.has_multiplayer_peer() and multiplayer.is_server()


func start() -> Error:
	## Called by the office scene once it is loaded, so spawners exist before any sync arrives.
	var peer := ENetMultiplayerPeer.new()
	var err: Error
	if mode == Mode.HOST:
		err = peer.create_server(port, MAX_PLAYERS - 1 + SPARE_CONNECTIONS)
	else:
		err = peer.create_client(address, port)
	if err != OK:
		return err
	last_reason = ""
	lost_connection = false
	_reset_host_state()
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = _on_auth_data
	api.auth_timeout = AUTH_TIMEOUT_S
	if not api.peer_connected.is_connected(_on_peer_connected):
		api.peer_connected.connect(_on_peer_connected)
		api.peer_disconnected.connect(_on_peer_disconnected)
		api.connected_to_server.connect(_on_connected_to_server)
		api.connection_failed.connect(_on_connection_failed)
		api.server_disconnected.connect(_on_server_disconnected)
		api.peer_authenticating.connect(_on_peer_authenticating)
		api.peer_authentication_failed.connect(_on_peer_auth_failed)
	multiplayer.multiplayer_peer = peer
	if mode == Mode.HOST:
		_add_player(1, _hello())
	return OK


func _reset_host_state() -> void:
	players.clear()
	away.clear()
	_pids.clear()
	_hellos.clear()
	_known.clear()
	_blocked_ids.clear()
	_blocked_ips.clear()
	_hushed.clear()
	_next_held = FIRST_HELD_ID
	locked = false
	max_players = MAX_PLAYERS


func leave(reason: String = "") -> void:
	if mode == Mode.NONE:
		return  # already on the way out (a refusal and a disconnect can both arrive)
	if is_host():
		host_leaving.emit()
	mode = Mode.NONE
	last_reason = reason
	should_hold = Callable()
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()  # not null: the next office checks is_server() while it builds
	_reset_host_state()
	Session.reset()
	session_ended.emit(reason)
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func my_pid() -> String:
	return PlayerIdentity.mine(local_profile)


func _info(peer_id: int) -> Dictionary:
	return players.get(peer_id, away.get(peer_id, {}))


func display_name(peer_id: int) -> String:
	return str(_info(peer_id).get("name", "Intern %d" % peer_id))


func color_index(peer_id: int) -> int:
	return int(_info(peer_id).get("color", 0))


func away_left(peer_id: int) -> float:
	## Seconds a dropped player's role is still held for them (0 = the host may hand it over).
	var a: Dictionary = away.get(peer_id, {})
	return 0.0 if a.is_empty() or a["gone"] else maxf(0.0, (int(a["until_ms"]) - Time.get_ticks_msec()) / 1000.0)


# --- the front door (P16-01, P16-05) -----------------------------------------------------------

func _hello() -> Dictionary:
	return {"v": PROTOCOL, "pid": my_pid(), "pw": password, "name": local_profile["name"], "cosmetics": local_profile["cosmetics"],
		"titles": local_profile["titles"], "title": local_profile["title"], "rep": local_profile["rep"], "intro": local_profile["intro"], "file": local_profile["file"]}


func _on_peer_authenticating(id: int) -> void:
	if mode == Mode.JOIN and id == 1:
		var api := multiplayer as SceneMultiplayer
		api.send_auth(1, JSON.stringify(_hello()).to_utf8_buffer())
		api.complete_auth(1)


func _on_auth_data(id: int, data: PackedByteArray) -> void:
	if mode == Mode.JOIN:  # the host only ever writes back to say no
		leave.call_deferred(data.get_string_from_utf8())
		return
	if mode != Mode.HOST or _hellos.has(id):
		return
	var parsed: Variant = JSON.parse_string(data.get_string_from_utf8()) if data.size() <= 4096 else null
	var hello: Dictionary = parsed if parsed is Dictionary else {}
	var no := refusal(hello, _ip_of(id))
	var api := multiplayer as SceneMultiplayer
	if no == "":
		_hellos[id] = hello
		api.complete_auth(id)
		return
	api.send_auth(id, no.to_utf8_buffer())
	await get_tree().create_timer(2.0).timeout  # they hang up themselves once they've read it; this is the backstop
	if is_host() and id in api.get_authenticating_peers():
		api.disconnect_peer(id)


func refusal(hello: Dictionary, ip: String) -> String:
	## Why this person can't come in ("" = welcome). Host only.
	var pid := str(hello.get("pid", ""))
	if int(hello.get("v", 0)) != PROTOCOL:
		return "The host is running a different version of the game."
	if pid.length() < 3 or pid.length() > 64:
		return "The host couldn't read your player id."
	if _blocked_ids.has(pid) or _blocked_ips.has(ip):
		return str(_blocked_ids.get(pid, "You're banned from this office."))
	if pid == str(_pids.get(1, "")):
		return "You're already in this office."
	if held_id(pid) != 0 or peer_of(pid) != 0:
		return ""  # coming back to a desk that is still theirs: never locked out, never "full"
	if locked and not _known.has(pid):
		return "The host has locked the office."
	if password != "" and str(hello.get("pw", "")) != password and not _known.has(pid):
		return "Wrong office password."
	var held := away.values().filter(func(a: Dictionary) -> bool: return not a["gone"]).size()
	if players.size() + _hellos.size() + held >= max_players:
		return "The office is full."
	return ""


func _ip_of(id: int) -> String:
	var en := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var p := en.get_peer(id) if en else null
	return p.get_remote_address() if p else ""


func peer_of(pid: String) -> int:
	## Host: the connected peer with this player id (0 = nobody).
	for id: int in _pids:
		if _pids[id] == pid and players.has(id):
			return id
	return 0


func held_id(pid: String) -> int:
	for id: int in away:
		if away[id].get("pid", "") == pid:
			return id
	return 0


func pid_of(peer_id: int) -> String:
	return str(_pids.get(peer_id, away.get(peer_id, {}).get("pid", "")))


# --- host side -------------------------------------------------------------

func _on_peer_connected(id: int) -> void:
	_set_timeout(id)
	if not is_host():
		return
	var hello: Dictionary = _hellos.get(id, {})
	_hellos.erase(id)
	Session.sync_to_peer(id)
	var pid := str(hello.get("pid", ""))
	var stale := peer_of(pid)
	if stale != 0:  # their old connection hasn't timed out yet, but here they are
		_drop(stale)
		(multiplayer as SceneMultiplayer).disconnect_peer(stale)
	_add_player(id, hello)


func _set_timeout(id: int) -> void:
	var en := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if en and (is_host() or id == 1):
		var p := en.get_peer(id)
		if p:
			p.set_timeout(32, DROP_TIMEOUT_MS / 2, DROP_TIMEOUT_MS)
			# ENet answers a hiccup by not sending most of the movement for seconds. We send very little, so never do that.
			p.throttle_configure(1000, 32, 0)


func _on_peer_disconnected(id: int) -> void:
	_hellos.erase(id)
	if is_host():
		_drop(id)


func _drop(id: int) -> void:
	if not players.has(id):
		return
	var info: Dictionary = players[id]
	var pid := str(_pids.get(id, ""))
	players.erase(id)
	_pids.erase(id)
	if should_hold.is_valid() and should_hold.call(id):
		_hold(id, pid, info)
	player_removed.emit(id)
	_broadcast_roster()


func _hold(id: int, pid: String, info: Dictionary) -> void:
	away[id] = {
		"name": info["name"], "color": info["color"], "cosmetics": info["cosmetics"], "file": info["file"], "pid": pid,
		"until_ms": Time.get_ticks_msec() + int(HOLD_SECONDS * 1000), "gone": _blocked_ids.has(pid),
	}


func host_hold_seat(pid: String, info: Dictionary) -> int:
	## P16-04: a resumed case waits for this player. Returns the stand-in peer id that holds their role.
	var id := _next_held
	_next_held += 1
	_hold(id, pid, {"name": _clean_name(str(info["name"])), "color": _free_color(int(info["color"])), "cosmetics": Closet.clean(info["cosmetics"]), "file": _file_for(pid, info.get("file", {}))})
	return id


func host_release_seats(ids: Array) -> void:
	for id: int in ids:
		away.erase(id)
	_broadcast_roster()


func host_kick(id: int, ban: bool) -> void:
	## Neither can come back this session. A ban also covers the address, so a fresh profile doesn't help.
	if not is_host() or id == 1 or not players.has(id):
		return
	var reason := "The host banned you from this office." if ban else "The host removed you from this office."
	_blocked_ids[pid_of(id)] = reason
	var ip := _ip_of(id)
	if ban and ip != "" and not ip.begins_with("127.") and ip != "::1" and ip != "0:0:0:0:0:0:0:1":
		_blocked_ips[ip] = true
	_c_removed.rpc_id(id, reason)
	await get_tree().create_timer(0.6).timeout  # let the message out before hanging up
	if is_host() and players.has(id):
		(multiplayer as SceneMultiplayer).disconnect_peer(id)
		_drop(id)  # hanging up on someone never fires peer_disconnected, so their seat would stay taken


func _free_color(want: int) -> int:
	var used: Array = (players.values() + away.values()).map(func(p: Dictionary) -> int: return p["color"])
	if want >= 0 and not (want in used):
		return want
	var color := 0
	while color in used:
		color += 1
	return color


func _add_player(id: int, hello: Dictionary) -> void:
	var pid := str(hello.get("pid", ""))
	var old := held_id(pid)
	var want := int(away[old]["color"]) if old != 0 else -1
	if old != 0:
		away.erase(old)
	_pids[id] = pid
	_known[pid] = true
	var titles := Titles.clean(hello.get("titles", []))
	var rep := clean_rep(hello.get("rep", 0))
	players[id] = {
		"name": _clean_name(str(hello.get("name", "Intern"))),
		"color": _free_color(want),
		"cosmetics": Closet.allowed(Closet.clean(hello.get("cosmetics", {})), maxi(rep, office_rep), titles),
		"titles": titles, "title": str(hello.get("title", "")) if str(hello.get("title", "")) in titles else "", "rep": rep,
		"tag": PlayerIdentity.tag(pid), "intro": _intro_for(pid, hello.get("intro", {})), "file": _file_for(pid, hello.get("file", {})),
	}
	if old != 0:
		player_returning.emit(id, old)
	_broadcast_roster()
	player_added.emit(id)


func _broadcast_roster() -> void:
	var held := {}
	for id: int in away:
		var a: Dictionary = away[id]
		held[id] = {"name": a["name"], "color": a["color"], "cosmetics": a["cosmetics"], "file": a["file"], "gone": a["gone"], "left_s": away_left(id)}
	_receive_roster.rpc(players, held)
	roster_changed.emit()


static func _clean_name(n: String) -> String:
	n = n.strip_edges().replace("\n", " ")
	if n.is_empty():
		n = "Intern"
	return n.substr(0, MAX_NAME_LEN)


static func clean_rep(v: Variant) -> int:
	return clampi(int(v), 0, 9999) if v is int or v is float else 0


func host_dress(id: int, cosmetics: Dictionary, title: String) -> void:
	## P21-04: only what this player has unlocked, here or in an agency they worked at before.
	var p: Dictionary = players[id]
	p["cosmetics"] = Closet.allowed(cosmetics, maxi(int(p["rep"]), office_rep), p["titles"])
	p["title"] = title if title in p["titles"] else ""
	_broadcast_roster()


func _intro_for(pid: String, v: Variant) -> Dictionary:
	var it := ComicIntro.clean(v)
	if _hushed.has(pid):
		it["text"] = ""
	return it


func host_intro(id: int, intro: Dictionary) -> void:
	## P31-07: a new comic intro. Only a real change is sent round.
	var it := _intro_for(pid_of(id), intro)
	if it != players[id]["intro"]:
		players[id]["intro"] = it
		_broadcast_roster()


func _file_for(pid: String, v: Variant) -> Dictionary:
	return AgentFile.wordless(AgentFile.clean(v)) if _hushed.has(pid) else AgentFile.clean(v)


func host_file(id: int, file: Dictionary) -> void:
	## P28-01: new emotes, sticker words or desk items.
	var it := _file_for(pid_of(id), file)
	if it != players[id]["file"]:
		players[id]["file"] = it
		_broadcast_roster()


func host_hush(id: int) -> void:
	## P31-08, P28-11: the host takes everything a player wrote down for the rest of the session.
	if is_host() and players.has(id):
		_hushed[pid_of(id)] = true
		host_intro(id, players[id]["intro"])
		host_file(id, players[id]["file"])


func wrote_something(id: int) -> bool:
	## Is there anything of their own for the host to take down?
	var p: Dictionary = players.get(id, {})
	return not p.is_empty() and ((str(p["intro"]["text"]) != "" and int(p["intro"]["line"]) == ComicIntro.OWN) or AgentFile.has_own_words(p["file"]))


func host_reward(id: int, title: String) -> void:
	## P21-03: a new title is worn straight away; it can be changed at the wardrobe.
	var p: Dictionary = players[id]
	p["rep"] = maxi(int(p["rep"]), office_rep)
	if title != "" and not title in p["titles"]:
		(p["titles"] as Array).append(title)
		p["title"] = title


func keep_reward(title: String, rep: int) -> void:
	## The same on the player's own machine, saved in their profile so it follows them to the next agency.
	if title != "" and not title in local_profile["titles"]:
		(local_profile["titles"] as Array).append(title)
		local_profile["title"] = title
	local_profile["rep"] = maxi(int(local_profile["rep"]), rep)
	if not OS.get_cmdline_user_args().has("--autotest"):
		PlayerIdentity.save_profile(local_profile)


# --- client side -----------------------------------------------------------

func _on_connected_to_server() -> void:
	pass  # the hello already went in at the door


func _on_connection_failed() -> void:
	leave.call_deferred("Could not reach the host.")


func _on_peer_auth_failed(id: int) -> void:
	_hellos.erase(id)
	if mode == Mode.JOIN:
		leave.call_deferred("The host didn't let us in.")


func _on_server_disconnected() -> void:
	if mode == Mode.JOIN:
		lost_connection = true
	leave.call_deferred("Lost the connection to the host. If they're still there, rejoin to get your desk back.")


@rpc("authority", "reliable")
func _c_removed(reason: String) -> void:
	leave.call_deferred(reason)


@rpc("authority", "reliable")
func _receive_roster(roster: Dictionary, held: Dictionary) -> void:
	players = roster
	for id: int in held:
		held[id]["until_ms"] = Time.get_ticks_msec() + int(float(held[id]["left_s"]) * 1000)
	away = held
	roster_changed.emit()
