extends Node
## P1-01: one persistent host-authoritative ENet session.
## The host owns the player roster; clients send their profile once on connect.

signal roster_changed
signal player_added(peer_id: int)
signal player_removed(peer_id: int)
signal session_ended(reason: String)

const DEFAULT_PORT: int = 24680
const MAX_CLIENTS: int = 3  # host + 3 = 4 players in the slice
const MAX_NAME_LEN: int = 16

enum Mode { NONE, HOST, JOIN }

var mode: Mode = Mode.NONE
var address: String = "127.0.0.1"
var port: int = DEFAULT_PORT
## peer_id -> {"name": String, "color": int, "cosmetics": Dictionary}
var players: Dictionary = {}
var local_profile: Dictionary = {
	"name": "Intern",
	"cosmetics": {"hat": 0, "outfit": 0, "accessory": 0, "skin": 1, "hair": 1},
}


func is_host() -> bool:
	return multiplayer.has_multiplayer_peer() and multiplayer.is_server() and mode == Mode.HOST


func start() -> Error:
	## Called by the office scene once it is loaded, so spawners exist before any sync arrives.
	var peer := ENetMultiplayerPeer.new()
	var err: Error
	if mode == Mode.HOST:
		err = peer.create_server(port, MAX_CLIENTS)
	else:
		err = peer.create_client(address, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
		multiplayer.connected_to_server.connect(_on_connected_to_server)
		multiplayer.connection_failed.connect(_on_connection_failed)
		multiplayer.server_disconnected.connect(_on_server_disconnected)
	if mode == Mode.HOST:
		_add_player(1, local_profile)
	return OK


func leave(reason: String = "") -> void:
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	players.clear()
	mode = Mode.NONE
	Session.reset()
	session_ended.emit(reason)
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func display_name(peer_id: int) -> String:
	if players.has(peer_id):
		return players[peer_id]["name"]
	return "Intern %d" % peer_id


func color_index(peer_id: int) -> int:
	if players.has(peer_id):
		return players[peer_id]["color"]
	return 0


# --- host side -------------------------------------------------------------

func _on_peer_connected(id: int) -> void:
	if is_host():
		Session.sync_to_peer(id)


func _on_peer_disconnected(id: int) -> void:
	if not is_host():
		return
	players.erase(id)
	player_removed.emit(id)
	_broadcast_roster()


@rpc("any_peer", "reliable")
func _register(profile: Dictionary) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		return
	_add_player(id, profile)


func _add_player(id: int, profile: Dictionary) -> void:
	var used: Array = players.values().map(func(p: Dictionary) -> int: return p["color"])
	var color := 0
	while color in used:
		color += 1
	players[id] = {
		"name": _clean_name(str(profile.get("name", "Intern"))),
		"color": color,
		"cosmetics": _clean_cosmetics(profile.get("cosmetics", {})),
	}
	_broadcast_roster()
	player_added.emit(id)


func _broadcast_roster() -> void:
	_receive_roster.rpc(players)
	roster_changed.emit()


static func _clean_name(n: String) -> String:
	n = n.strip_edges().replace("\n", " ")
	if n.is_empty():
		n = "Intern"
	return n.substr(0, MAX_NAME_LEN)


static func _clean_cosmetics(c: Variant) -> Dictionary:
	var out := {"hat": 0, "outfit": 0, "accessory": 0, "skin": 1, "hair": 1}
	if c is Dictionary:
		for k: String in out:
			out[k] = clampi(int((c as Dictionary).get(k, out[k])), 0, 2)  # Rule of Three
	return out


# --- client side -----------------------------------------------------------

func _on_connected_to_server() -> void:
	_register.rpc_id(1, local_profile)


func _on_connection_failed() -> void:
	leave("Could not reach the host.")


func _on_server_disconnected() -> void:
	leave("The host closed the office.")


@rpc("authority", "reliable")
func _receive_roster(roster: Dictionary) -> void:
	players = roster
	roster_changed.emit()
