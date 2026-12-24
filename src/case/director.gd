class_name Director
extends Node
## Phase 2 lobby loop, host-authoritative:
## folders on the island -> propose -> unanimous vote -> role assignment -> mugshot reveal
## -> briefing (+15 s role switch window) -> investigation (case timer, see Investigation) -> results -> office.
## Clients only ever receive public data: folder summaries, the public briefing, roles, and the
## solution once the case is over. Full case files stay on the host.

signal catalog_changed
signal agency_changed
signal record_received(record: Dictionary)  # P21-02: one case out of the cabinet, as much of it as you may read
signal record_board_received(id: int, picture: Texture2D)
signal index_received(rows: Array)
signal pose_changed(peer: int, pose: int)  # P21-01: the team photo
signal claims_changed
signal vote_started(info: Dictionary)
signal vote_updated(votes: Dictionary)
signal vote_ended(text: String)
signal reveal_started(panels: Array, panel_seconds: float, skippable: bool)
signal skip_updated(count: int, needed: int)
signal briefing_started(briefing: Dictionary, seconds: float, swap_seconds: float)
signal roles_changed
signal investigation_started(seconds: float)
signal results_shown(result: Dictionary)
signal returned_to_lobby
signal toast(text: String)
signal case_file_synced(briefing: Dictionary)  # P29-02: a returning detective gets the public case file back
signal clock_synced(left: float)  # P16: the case clock changed (rejoin, pause, resume); see clock_paused
signal resume_offered(info: Dictionary)  # P16-04, host only: {number, title, left, team}
signal wait_note_changed

const VOTE_SECONDS: float = 30.0
const PAUSE_SECONDS: float = 120.0  # P16-03: once per case
const SNAPSHOT_SECONDS: float = 30.0  # P16-04
## Everything that holds per-case state. Each may implement host_dropped(peer), host_rekey(old, new),
## host_sync_to(peer), host_snapshot(to_pid) and host_restore(snapshot, to_peer).
const CASE_SYSTEMS: Array[String] = ["Investigation", "InvestigationBoard", "Interrogation", "ForensicsLab", "Casework", "MiniGames", "Cctv", "Archive", "Activity", "Leads", "Distractions", "Interruptions", "SupervisorCalls", "OfficeStaff", "CatChase"]
const DROP_BARKS: Array[String] = [
	"{name} has left the building. Nobody touch their desk. Nobody touch their lunch.",
	"We've lost {name}. Not emotionally. Technically. Keep working.",
	"{name}'s chair is empty. I'm not paying the chair.",
]

# --- replicated to every peer ---
var catalog: Array = []  # folder summaries
var agency_public: Dictionary = {"reputation": 0, "wall": []}
var claims: Dictionary = {}  # peer_id -> role id (desk claims in the lobby)
var roles: Dictionary = {}  # peer_id -> [role ids] for the running case
var unlock_all: bool = false
var clock_paused: bool = false  # P16-03
var clock_rate: float = 1.0  # P33-04: strikes make the case clock run faster
var clock_left: float = 0.0  # seconds on the case clock while it's paused
var pause_until_ms: int = 0  # when a pause ends by itself (0 = when the host says so)
var wait_note: String = ""  # P16-06: why this late joiner is waiting in the office

# --- host only ---
var _cases: Dictionary = {}
var _agency: Agency
var _proposal: Dictionary = {}
var _votes: Dictionary = {}
var _taken: bool = false  # P28-07: everyone said yes, and the last sticker is landing
var _deadline_ms: int = 0
var _current: Dictionary = {}
var _seen_reveal: Dictionary = {}
var _skips: Dictionary = {}
var _swap_requests: Dictionary = {}
var _swap_until_ms: int = 0
var _continues: Dictionary = {}
var _pause_used: bool = false
var _snap_ms: int = 0
var _rng := RandomNumberGenerator.new()
var _t: Dictionary = {}
var deal_all: bool = false  # P33-18: tests and pictures get every task of a case, unless --deal
var _case_seed: int = -1  # --case_seed=N deals every case from that seed (0 = as written)


func _ready() -> void:
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			clock_paused = false
			pause_until_ms = 0
		if wait_note != "":  # P16-06: whatever they were waiting for has moved on
			wait_note = ""
			wait_note_changed.emit())
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var fast := args.has("fast")
	unlock_all = args.has("unlock_all")
	_case_seed = int(args.get("case_seed", -1))
	deal_all = (args.has("autotest") or args.has("screenshot")) and not args.has("deal")
	_t = {
		"stickers": 0.3 if fast else 1.4,
		"panel": 0.3 if fast else 2.5,
		"group": 0.3 if fast else 3.0,
		"briefing": 2.5 if fast else 20.0,
		"swap": 1.5 if fast else 15.0,
		"investigation": 12.0 if fast else -1.0,  # -1 = the case file's timer_seconds
		"results": 1.5 if fast else 60.0  # P21, P27-05: three pages and a photo; [Space] from everyone ends it sooner,
	}


## Called by the office after the network peer exists.
func setup() -> void:
	if not Net.is_host():
		return
	_rng.randomize()
	for c: Dictionary in CaseLibrary.load_all():
		_cases[c["id"]] = c
		catalog.append(CaseLibrary.summary(c))
	if OS.get_cmdline_user_args().has("--autotest"):
		Agency.path = "user://agency_autotest.json"
		ResumeStore.path = "user://resume_autotest.json"
		if not OS.get_cmdline_user_args().has("--resume"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Agency.path))
			ResumeStore.clear()
	_agency = Agency.load_or_new()
	agency_public = _public()
	Net.office_rep = _agency.reputation
	Net.player_added.connect(_on_player_added)
	Net.player_removed.connect(_on_player_removed)
	catalog_changed.emit()
	agency_changed.emit()
	Net.should_hold = func(peer: int) -> bool: return Session.state != Session.State.RESULTS and not (roles.get(peer, []) as Array).is_empty()
	Net.player_returning.connect(_on_player_returning)
	Net.host_leaving.connect(save_snapshot)
	_offer_resume.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and Net.is_host():
		save_snapshot()


func is_unlocked(summary: Dictionary) -> bool:
	return unlock_all or int(agency_public.get("reputation", 0)) >= int(summary["unlock"])


func my_roles() -> Array:
	return roles.get(multiplayer.get_unique_id(), [])


## P5-09: a late joiner (arrived after the roles were handed out) is an office ghost until the lobby.
## Works the same on every peer, because the roles dictionary and the session state are public.
## P9-01: side rooms the running case opens (case JSON `rooms`). Host only; empty outside a case.
func host_case_rooms() -> Array:
	return _current.get("rooms", []) as Array if not _current.is_empty() else []


func is_ghost(peer: int) -> bool:
	return Session.state != Session.State.LOBBY and Session.state != Session.State.VOTE and not roles.is_empty() and not roles.has(peer)


func ghost_peers() -> Array:
	return Net.players.keys().filter(func(p: int) -> bool: return is_ghost(p))


func distractions() -> Distractions:
	return get_parent().get_node_or_null("Distractions") as Distractions


func summary_for(case_id: String) -> Dictionary:
	for s: Dictionary in catalog:
		if s["id"] == case_id:
			return s
	return {}


# --- host: roster events -------------------------------------------------------

func _on_player_added(id: int) -> void:
	if id == 1:
		return
	_c_catalog.rpc_id(id, catalog, unlock_all)
	_c_agency.rpc_id(id, agency_public)
	_c_claims.rpc_id(id, claims)
	if not roles.is_empty():
		_c_roles.rpc_id(id, roles)
	_welcome(id)
	_after_roster_change()


func _welcome(id: int) -> void:
	## What a newcomer or a returning player needs to know, by the moment they walked in (P16-02, P16-06).
	var ghost := is_ghost(id)
	match Session.state:
		Session.State.VOTE:
			_c_wait.rpc_id(id, "The team is voting on a case. Have a look around; you'll be on it if they take it.")
		Session.State.REVEAL:
			_c_wait.rpc_id(id, "The team is having their mugshots taken. Hang on in the office for a moment.")
		Session.State.RESULTS:
			_c_wait.rpc_id(id, "The team is reading about their last case. You're in as soon as they're back.")
			return
		Session.State.BRIEFING:
			if not ghost:
				var now := Time.get_ticks_msec()
				_c_briefing.rpc_id(id, CaseLibrary.briefing(_current), maxf(0.0, (_deadline_ms - now) / 1000.0), maxf(0.0, (_swap_until_ms - now) / 1000.0))
		Session.State.INVESTIGATION:
			_sync_case(id)
	if ghost:
		_c_toast.rpc_id(id, "You arrived mid-case, so you're an office ghost until the team gets back to the lobby. You can hear everyone (they can't hear you). [E] possess a prop, [R] rattle furniture, [F] flicker a lamp.")
		var dist := distractions()
		if dist and Session.state != Session.State.INVESTIGATION:
			dist.host_sync_to(id)


func _on_player_removed(id: int) -> void:
	claims.erase(id)
	_c_claims.rpc(claims)
	if Net.away.has(id):
		_each(&"host_dropped", [id])
		var gone: bool = Net.away[id]["gone"]
		_c_toast.rpc("%s is out of the office. The host can hand their role to someone (Esc)." % Net.display_name(id) if gone
			else "%s lost connection. Their desk is held for %s." % [Net.display_name(id), ResumeStore.clock(Net.HOLD_SECONDS)])
		if Session.state == Session.State.INVESTIGATION:
			save_snapshot()
			_bark_later(DROP_BARKS[_rng.randi_range(0, DROP_BARKS.size() - 1)].replace("{name}", Net.display_name(id)))
	else:
		_c_toast.rpc("%s left the office." % Net.display_name(id))
	match Session.state:
		Session.State.VOTE:
			if _votes.has(id):
				_votes.erase(id)
				_check_votes()
		Session.State.REVEAL:
			_skips.erase(id)
			_check_skips()
		Session.State.RESULTS:
			_continues.erase(id)
			_check_continues()


func _bark_later(text: String) -> void:
	## After the toast has been read (the intercom uses the same line on screen).
	await get_tree().create_timer(3.5 * lab_scale()).timeout
	var dist := distractions()
	if dist and Session.state == Session.State.INVESTIGATION:
		dist.host_intercom(text)


# --- P16-02: back to your desk, and handing a role over -------------------------------------------

func _each(method: StringName, args: Array) -> void:
	for n: String in CASE_SYSTEMS:
		var node := get_parent().get_node_or_null(n)
		if node and node.has_method(method):
			node.callv(method, args)


func _on_player_returning(id: int, old: int) -> void:
	## Runs before player_added, so every late-join sync that listens to it already sees a role holder, not a ghost.
	if roles.has(old):
		roles[id] = roles[old]
		roles.erase(old)
	for d: Dictionary in [_seen_reveal, _skips]:
		if d.has(old):
			d[id] = d[old]
			d.erase(old)
	_each(&"host_rekey", [old, id])
	_c_roles.rpc(roles)
	_c_toast.rpc("%s is back at their desk." % Net._clean_name(str(Net.players[id]["name"])))


func _sync_case(id: int) -> void:
	_each(&"host_sync_to", [id])
	_c_clock.rpc_id(id, time_left(), clock_paused, _pause_left(), clock_rate)
	if not is_ghost(id):
		_c_case_file.rpc_id(id, CaseLibrary.briefing(_current))


func can_hand_over(old: int) -> bool:
	return Net.is_host() and Session.state in [Session.State.BRIEFING, Session.State.INVESTIGATION] \
		and Net.away.has(old) and roles.has(old) and Net.away_left(old) <= 0.0


func host_hand_over(old: int, to: int) -> bool:
	## The hold ran out (or they were kicked): a teammate takes the role on top of their own, with its evidence.
	if not can_hand_over(old) or not to in hand_over_to(old):
		return false
	var who := Net.display_name(old)
	var given: Array = roles[old]
	roles.erase(old)
	var helper := _spare_hands(to) if Roles.LEAD in given else 0
	if helper != 0:  # P33-01: the new Lead gets the manual, so their evidence goes to somebody else
		roles[helper] = (roles[helper] as Array) + (roles[to] as Array)
		roles[to] = given
	else:
		roles[to] = (roles[to] as Array) + given
	_each(&"host_rekey", [old, to])
	Net.host_release_seats([old])
	_c_roles.rpc(roles)
	if Session.state == Session.State.INVESTIGATION:
		_sync_case(to)
		if helper != 0:
			_sync_case(helper)
	_c_toast.rpc("%s takes over as %s for %s." % [Net.display_name(to), Roles.display(given), who]
		+ (" %s is now %s." % [Net.display_name(helper), Roles.display(roles[helper])] if helper != 0 else ""))
	_after_roster_change()
	return true


## P33-01: who may take it. The Lead has the manual, so evidence goes to somebody else as long as there is one.
func hand_over_to(old: int) -> Array:
	var team: Array = Net.players.keys().filter(func(p: int) -> bool: return p != old and not (roles.get(p, []) as Array).is_empty())
	var hands := team.filter(func(p: int) -> bool: return not Roles.LEAD in (roles[p] as Array))
	return team if Roles.LEAD in roles.get(old, []) or hands.is_empty() else hands


## Whoever has the least to do, apart from the new Lead.
func _spare_hands(but: int) -> int:
	var best := 0
	for p: int in roles:
		if p != but and Net.players.has(p) and (best == 0 or (roles[p] as Array).size() < (roles[best] as Array).size()):
			best = p
	return best


func waiting_for() -> Array:
	## Dropped players who may still come back within their hold (any peer).
	return Net.away.keys().filter(func(p: int) -> bool: return Net.away_left(p) > 0.0)


# --- P16-03: the case clock ------------------------------------------------------------------------

func time_left() -> float:
	## Seconds on the clock, on every peer during a case. With strikes they go by quicker than real ones.
	return clock_left if clock_paused else maxf(0.0, (_deadline_ms - Time.get_ticks_msec()) / 1000.0 * clock_rate)


## P33-04: the same time is left on the clock, it just goes faster from now on.
func host_set_rate(rate: float) -> void:
	var left := time_left()
	clock_rate = rate
	if not clock_paused:
		_deadline_ms = Time.get_ticks_msec() + int(left / rate * 1000)
	_c_clock.rpc(left, clock_paused, _pause_left(), rate)


func _pause_left() -> float:
	return maxf(0.0, (pause_until_ms - Time.get_ticks_msec()) / 1000.0) if pause_until_ms > 0 else 0.0


func can_pause() -> bool:
	return Net.is_host() and Session.state == Session.State.INVESTIGATION and not clock_paused and not _pause_used and not waiting_for().is_empty()


func host_toggle_pause() -> void:
	if not Net.is_host() or Session.state != Session.State.INVESTIGATION:
		return
	if clock_paused:
		host_unpause("The host started the case clock again.")
	elif can_pause():
		_pause_used = true
		_pause(PAUSE_SECONDS)
		_c_toast.rpc("The case clock is paused for up to %s while we wait for %s." % [
			ResumeStore.clock(PAUSE_SECONDS), ", ".join(waiting_for().map(func(p: int) -> String: return Net.display_name(p)))])


func _pause(seconds: float) -> void:
	_c_clock.rpc(time_left(), true, seconds, clock_rate)


func host_unpause(text: String) -> void:
	if not clock_paused:
		return
	_deadline_ms = Time.get_ticks_msec() + int(clock_left / clock_rate * 1000)
	_c_clock.rpc(clock_left, false, 0.0, clock_rate)
	_c_toast.rpc(text)


func _after_roster_change() -> void:
	if clock_paused and Net.away.is_empty():
		host_unpause("Everyone's here. The case clock is running.")


@rpc("authority", "call_local", "reliable")
func _c_clock(left: float, paused: bool, pause_s: float, rate: float) -> void:
	clock_paused = paused
	clock_rate = rate
	if not multiplayer.is_server():
		_deadline_ms = Time.get_ticks_msec() + int(left / rate * 1000)
	clock_left = left
	pause_until_ms = Time.get_ticks_msec() + int(pause_s * 1000) if paused and pause_s > 0.0 else 0
	clock_synced.emit(left)


@rpc("authority", "call_local", "reliable")
func _c_wait(text: String) -> void:
	wait_note = text
	wait_note_changed.emit()


# --- P16-04: snapshot and resume --------------------------------------------------------------------

func save_snapshot() -> bool:
	if not Net.is_host() or Session.state != Session.State.INVESTIGATION or _current.is_empty() or _investigation().submitted:
		return false
	_snap_ms = Time.get_ticks_msec() + int(SNAPSHOT_SECONDS * 1000)
	var to_pid := {}
	var people := {}
	var held := {}
	for peer: int in roles:
		var pid := Net.pid_of(peer)
		if pid == "":
			continue
		to_pid[peer] = pid
		held[pid] = roles[peer]
		people[pid] = {"name": Net.display_name(peer), "color": Net.color_index(peer), "cosmetics": Net._info(peer).get("cosmetics", {}), "file": Net._info(peer).get("file", {})}
	var systems := {}
	for n: String in CASE_SYSTEMS:
		var node := get_parent().get_node_or_null(n)
		if node and node.has_method(&"host_snapshot"):
			systems[n] = node.call(&"host_snapshot", to_pid)
	return ResumeStore.save({
		"case_id": _current["id"], "case_hash": ResumeStore.case_hash(_cases[_current["id"]]), "seed": _current["variant"]["seed"], "team": _current.get("team", 0), "avoid": _current.get("avoid", []), "left": time_left(),
		"seconds": _case_seconds, "pause_used": _pause_used, "host_pid": Net.pid_of(1), "roles": held, "people": people, "systems": systems,
	})


func _offer_resume() -> void:
	var s := ResumeStore.load_snapshot(_cases)
	if s.is_empty() or Session.state != Session.State.LOBBY:
		return
	var c: Dictionary = _cases[s["case_id"]]
	var team: Array = []
	for pid: String in s["people"]:
		if pid != s["host_pid"]:
			team.append(s["people"][pid]["name"])
	resume_offered.emit({"number": c["number"], "title": c["title"], "left": float(s["left"]), "team": team})


func host_shred_resume() -> void:
	if Net.is_host() and Session.state == Session.State.LOBBY:
		ResumeStore.clear()


func host_resume() -> bool:
	## Straight back into the case. Teammates who aren't in the office yet are held seats under stand-in ids, exactly
	## as if they had dropped, so coming back is the same path as any reconnect. The clock waits for them.
	if not Net.is_host() or Session.state != Session.State.LOBBY:
		return false
	var s := ResumeStore.load_snapshot(_cases)
	if s.is_empty():
		return false
	_current = CaseVariation.apply(_cases[s["case_id"]], int(s["seed"]))
	_deal(int(s.get("team", 0)), s.get("avoid", []))
	case_public = CaseLibrary.briefing(_current)
	var to_peer := {}
	roles = {}
	for pid: String in s["people"]:
		var peer: int = 1 if pid == s["host_pid"] else Net.peer_of(pid)
		if peer == 0:
			peer = Net.host_hold_seat(pid, s["people"][pid])
		to_peer[pid] = peer
		roles[peer] = s["roles"][pid]
		_seen_reveal[peer] = true
	Net._broadcast_roster()
	_c_roles.rpc(roles)
	Session.host_resume_investigation()
	_case_seconds = float(s["seconds"])
	clock_rate = 1.0  # the strikes are counted again below
	_deadline_ms = Time.get_ticks_msec() + int(float(s["left"]) * 1000)
	_begin_systems()
	_pause_used = bool(s["pause_used"])
	for n: String in s["systems"]:
		var node := get_parent().get_node_or_null(n)
		if node and node.has_method(&"host_restore"):
			node.call(&"host_restore", s["systems"][n], to_peer)
	_c_investigation.rpc(float(s["left"]))
	if not Net.away.is_empty():
		_pause(0.0)
	for peer: int in Net.players:
		_sync_case(peer)
	_c_toast.rpc("Case #%s is back on, right where you left it." % _current["number"])
	return true


# --- client requests ---------------------------------------------------------------

func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


@rpc("any_peer", "call_local", "reliable")
func request_cosmetics(c: Dictionary, title: String = "") -> void:
	if not Net.is_host():
		return
	var id := _sender()
	if Session.state != Session.State.LOBBY:
		_c_toast.rpc_id(id, "No changing during work hours!")
		return
	if Net.players.has(id):
		Net.host_dress(id, c, title)


## P31-07: a new comic intro, from the wardrobe.
@rpc("any_peer", "call_local", "reliable")
func request_intro(intro: Dictionary) -> void:
	_edit(_sender(), "intro", intro)


## P28-01: new emotes, sticker words or desk items, from the wardrobe.
@rpc("any_peer", "call_local", "reliable")
func request_file(file: Dictionary) -> void:
	_edit(_sender(), "file", file)


const EDIT_MS: int = 250  # P28-11: how often one player's changes go round. The newest one waits its turn, so none is lost
var _edit_ms: Dictionary = {}  # host: "peer kind" -> when the next change may go round
var _edits: Dictionary = {}  # host: "peer kind" -> [peer, kind, change] waiting


func _edit(id: int, kind: String, change: Dictionary) -> void:
	if Net.is_host() and Session.state == Session.State.LOBBY and Net.players.has(id):
		_edits["%d %s" % [id, kind]] = [id, kind, change]
		_send_edits()


func _send_edits() -> void:
	var now := Time.get_ticks_msec()
	for key: String in _edits.keys():
		if now < int(_edit_ms.get(key, 0)):
			continue
		var e: Array = _edits[key]
		_edits.erase(key)
		_edit_ms[key] = now + EDIT_MS
		if not Net.players.has(e[0]):
			continue
		if e[1] == "intro":
			Net.host_intro(e[0], e[2])
		else:
			Net.host_file(e[0], e[2])


@rpc("any_peer", "call_local", "reliable")
func request_claim(role: String) -> void:
	if Net.is_host():
		host_claim(_sender(), role)


## Host: a player used a desk computer (or sent a claim request).
func host_claim(id: int, role: String) -> void:
	if not Net.is_host() or Session.state != Session.State.LOBBY or role not in Roles.ALL:
		return
	if claims.get(id, "") == role:
		claims.erase(id)  # pressing again un-claims
	else:
		claims.erase(id)  # P28-09: to the end of the line, so whoever claimed a desk first keeps it
		claims[id] = role
	_c_claims.rpc(claims)


@rpc("any_peer", "call_local", "reliable")
func request_propose(case_id: String) -> void:
	if not Net.is_host() or Session.state != Session.State.LOBBY:
		return
	var id := _sender()
	var s := summary_for(case_id)
	if s.is_empty():
		return
	if not is_unlocked(s):
		_c_toast.rpc_id(id, "That case is locked. Earn %d reputation first." % int(s["unlock"]))
		return
	_proposal = {"case_id": case_id, "proposer": id, "proposer_name": Net.display_name(id), "summary": s}
	_votes = {id: true}
	for p: int in Net.players:
		if p != id:
			_votes[p] = null  # waiting
	_deadline_ms = Time.get_ticks_msec() + int(VOTE_SECONDS * 1000)
	Session.request_state(Session.State.VOTE)
	_c_vote_start.rpc(_proposal, VOTE_SECONDS)
	_c_vote_update.rpc(_votes)
	_check_votes()


@rpc("any_peer", "call_local", "reliable")
func request_vote(yes: bool) -> void:
	if not Net.is_host() or Session.state != Session.State.VOTE:
		return
	var id := _sender()
	if not _votes.has(id) or _votes[id] != null:
		return
	_votes[id] = yes
	_c_vote_update.rpc(_votes)
	if not yes:
		_votes = {}  # nobody can vote any more
		_end_vote("%s declined. *sad trombone*" % Net.display_name(id), false)
	else:
		_check_votes()


@rpc("any_peer", "call_local", "reliable")
func request_skip() -> void:
	if not Net.is_host() or Session.state != Session.State.REVEAL or not _current.get("skippable", false):
		return
	if not roles.has(_sender()):
		return  # P16-06: a late joiner isn't in the reveal, so they don't get a say in skipping it
	_skips[_sender()] = true
	_c_skip.rpc(_skips.size(), _team_here().size())
	_check_skips()


func _team_here() -> Array:
	return roles.keys().filter(func(p: int) -> bool: return Net.players.has(p))


func _check_skips() -> void:
	if not _skips.is_empty() and _skips.size() >= _team_here().size():
		_to_briefing()


@rpc("any_peer", "call_local", "reliable")
func request_swap(target: int) -> void:
	## Mutual: A asks for B and B asks for A within the switch window -> roles trade.
	if not Net.is_host() or Session.state != Session.State.BRIEFING or Time.get_ticks_msec() > _swap_until_ms:
		return
	var id := _sender()
	if target == id or not roles.has(target) or not Net.players.has(target):
		return
	_swap_requests[id] = target
	if _swap_requests.get(target, 0) == id:
		var tmp: Array = roles[id]
		roles[id] = roles[target]
		roles[target] = tmp
		_swap_requests.erase(id)
		_swap_requests.erase(target)
		_c_roles.rpc(roles)
		_c_toast.rpc("%s and %s swapped roles." % [Net.display_name(id), Net.display_name(target)])
	else:
		_c_toast.rpc_id(target, "%s wants to swap roles with you. Look at them and press [F]." % Net.display_name(id))
		_c_toast.rpc_id(id, "Swap offered to %s." % Net.display_name(target))


@rpc("any_peer", "call_local", "reliable")
func request_continue() -> void:
	if not Net.is_host() or Session.state != Session.State.RESULTS:
		return
	if not roles.has(_sender()):
		return
	_continues[_sender()] = true
	_check_continues()


func _check_continues() -> void:
	if not _continues.is_empty() and _continues.size() >= _team_here().size():
		_to_lobby()


# --- host flow -------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if not _edits.is_empty() and Net.is_host():
		_send_edits()
	if Net.is_host() and Session.state == Session.State.INVESTIGATION:
		if Time.get_ticks_msec() >= _snap_ms:
			save_snapshot()
		if clock_paused:
			if pause_until_ms > 0 and Time.get_ticks_msec() >= pause_until_ms:
				host_unpause("The pause is over. The case clock is running.")
			return
	if not Net.is_host() or _deadline_ms == 0 or Time.get_ticks_msec() < _deadline_ms:
		return
	match Session.state:
		Session.State.VOTE:
			if _taken:
				_end_vote("Unanimous! The agency takes the case.", true)
			else:
				_end_vote("Nobody answered in time. The folder goes back on the pile.", false)
		Session.State.REVEAL:
			_to_briefing()
		Session.State.BRIEFING:
			_to_investigation()
		Session.State.INVESTIGATION:
			_finish_case(false, "Time ran out before the Lead filed an accusation.", {}, {})
		Session.State.RESULTS:
			_to_lobby()


func _check_votes() -> void:
	if _taken:
		return
	for v: Variant in _votes.values():
		if v != true:
			return
	_taken = true
	_deadline_ms = Time.get_ticks_msec() + int(float(_t["stickers"]) * 1000)  # P28-07: everyone gets to see the last sticker land


func _end_vote(text: String, accepted: bool) -> void:
	_deadline_ms = 0
	_taken = false
	_c_vote_end.rpc(text)
	if accepted:
		_start_case()
	else:
		_proposal = {}
		Session.request_state(Session.State.LOBBY)


func _start_case() -> void:
	var id: String = _proposal["case_id"]
	var dealt := _seed_for(id)
	_current = CaseVariation.apply(_cases[id], dealt)  # P20-03
	_agency.runs[id] = dealt
	var peers: Array = Net.players.keys()
	peers.sort()
	if peers.size() == 1:
		roles = {peers[0]: Roles.ALL.duplicate()}  # solo dev testing: one intern does everything
	else:
		roles = Roles.assign(peers, claims, _rng)
	_c_roles.rpc(roles)
	var everyone_seen := true
	for p: int in peers:
		everyone_seen = everyone_seen and _seen_reveal.has(p)
	_deal(0 if deal_all else peers.size(), _agency.played.get(id, []))
	if _current.has("dealt"):
		_agency.played[id] = (_current["dealt"] as Array).reduce(func(all: Array, mine: Array) -> Array: return all + mine, [])
	_agency.save()
	_current["skippable"] = everyone_seen
	_skips = {}
	var panels: Array = []
	var ordered: Array = peers.duplicate()
	ordered.sort_custom(func(a: int, b: int) -> bool: return Net.color_index(a) < Net.color_index(b))
	for i: int in ordered.size():
		var p: int = ordered[i]
		var r: Array = roles[p]
		var tag_pool: Array = Roles.TAGLINES[r[0]] if not r.is_empty() else ["Unpaid Intern"]
		var who: Dictionary = Net.players[p]
		var intro: Dictionary = who["intro"]
		var panel := ComicIntro.banner(intro, str(who["title"]), tag_pool[_rng.randi_range(0, tag_pool.size() - 1)])  # P21-03, P31-07
		panel.merge({
			"peer": p, "number": i + 1, "name": Net.display_name(p),
			"rank": Roles.RANKS[_rng.randi_range(0, 2)],
			"in": intro["in"], "back": intro["back"], "sound": intro["sound"],
			"pose": _rng.randi_range(0, 2), "cosmetics": Net.players[p]["cosmetics"], "role": Roles.display(r),
		})
		panels.append(panel)
		_seen_reveal[p] = true
	Session.request_state(Session.State.REVEAL)
	var total: float = _t["panel"] * panels.size() + _t["group"]
	_deadline_ms = Time.get_ticks_msec() + int(total * 1000)
	_c_reveal.rpc(panels, _t["panel"], _t["group"], _current["skippable"])


func _to_briefing() -> void:
	if Session.state != Session.State.REVEAL:
		return
	Session.request_state(Session.State.BRIEFING)
	_swap_requests = {}
	_swap_until_ms = Time.get_ticks_msec() + int(_t["swap"] * 1000)
	_deadline_ms = Time.get_ticks_msec() + int(_t["briefing"] * 1000)
	var dist := distractions()
	if dist:
		_current["mood_now"] = dist.host_pick_mood(_current)  # P19-02
	_c_briefing.rpc(CaseLibrary.briefing(_current), _t["briefing"], _t["swap"])


var _case_seconds: float = 0.0
## P20-06: the public side of the running case (the briefing), on every player's machine. Empty in the lobby.
var case_public: Dictionary = {}


func condition() -> String:
	return str(case_public.get("condition", ""))


func paper_max() -> int:
	var sheets := int(tier()["paper"])
	return mini(sheets, Roles.PAPER_SHORTAGE) if condition() == "short_paper" else sheets


## P32-01: the rules of the drawer this case came out of. Everybody knows them: they are on the folder.
func tier() -> Dictionary:
	return CaseTiers.of(int(case_public.get("difficulty", 1)))


## P32-01: how long a wrong pick or a lab job takes, on top of the test clock.
func wait_scale() -> float:
	return lab_scale() * float(tier()["wait"])


## P20-06: whoever holds the hoarse role can't use voice or typed chat until the case is over. Never when alone.
func has_lost_voice(peer: int) -> bool:
	return Session.state == Session.State.INVESTIGATION and condition() == "muted" and roles.size() > 1 \
		and str(case_public.get("muted_role", "")) in (roles.get(peer, []) as Array)


## P20-03: a fresh deal of the case. A replay always gets a different false witness and a different locker code.
func deal_seed(id: String) -> int:
	var base: Dictionary = _cases[id]
	var last := CaseVariation.apply(base, int(_agency.runs.get(id, 0)))
	var s := 1
	for i: int in 40:
		s = _rng.randi_range(1, 0x3fffffff)
		var c := CaseVariation.apply(base, s)
		if c.has("ending") and last.has("ending"):  # P34-05
			var same: bool = c["ending"] == last["ending"]
			if _keeps_culprit(id):
				if not same:
					continue
			elif same and _rng.randf() < 0.5:  # half as likely as the others, never impossible: that would be a clue too
				continue
		if c["variant"]["herring"] != last["variant"]["herring"] and c["cctv"]["locker"]["code"] != last["cctv"]["locker"]["code"]:
			break
	return s


## P34-05: the drawers that don't tell you the answer keep the culprit until somebody gets them.
func _keeps_culprit(id: String) -> bool:
	var last: Array = _agency.history.filter(func(h: Dictionary) -> bool: return h["case_id"] == id)
	return not last.is_empty() and not last[-1]["solved"] and CaseTiers.sealed(int(_cases[id]["difficulty"]), false) != ""


## P33-18: a random set of tasks for a team this size (0: all of them). The rest of the clues come with the case.
## P34-06: `avoid` is what this office played the last time. A case with several culprits is always dealt.
func _deal(team: int, avoid: Array = []) -> void:
	if _current.has("ending"):
		_current = CaseDealer.deal(_current, team if team > 0 else roles.size(), avoid)
		_current["avoid"] = avoid
		_current["team"] = team if team > 0 else roles.size()
		return
	Casework.dress(_current)
	if team > 0:
		_current = CaseDealer.deal(_current, team)
	_current["team"] = team


func _seed_for(id: String) -> int:
	if _case_seed >= 0:
		return _case_seed
	return 0 if OS.get_cmdline_user_args().has("--autotest") else deal_seed(id)


func lab_scale() -> float:
	return 0.05 if float(_t["investigation"]) > 0.0 and float(_t["investigation"]) < 60.0 else 1.0


func _investigation() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _to_investigation() -> void:
	Session.request_state(Session.State.INVESTIGATION)
	clock_rate = 1.0
	_case_seconds = float(_t["investigation"]) if float(_t["investigation"]) > 0.0 else float(_current["timer_seconds"]) * Roles.timer_scale(roles.size())
	_deadline_ms = Time.get_ticks_msec() + int(_case_seconds * 1000)
	_begin_systems()
	_c_investigation.rpc(_case_seconds)


func _begin_systems() -> void:
	_pause_used = false
	_snap_ms = Time.get_ticks_msec() + int(SNAPSHOT_SECONDS * 1000)
	_investigation().host_begin(_current, roles, _on_accusation)
	var iv := get_parent().get_node_or_null("Interrogation") as Interrogation
	if iv:
		iv.host_begin(_current, roles)  # P10: the interview script stays on the host
	var lab := get_parent().get_node_or_null("ForensicsLab") as ForensicsLab
	if lab:
		lab.host_begin(_current)  # P11: so do the lab answers
	var work := get_parent().get_node_or_null("Casework") as Casework
	if work:
		work.host_begin(_current)  # P25: and what every lab and records job is looking for
	var games := get_parent().get_node_or_null("MiniGames") as MiniGames
	if games:
		games.host_begin(_current)  # P33: and both halves of every mini game
	var cctv := get_parent().get_node_or_null("Cctv") as Cctv
	if cctv:
		cctv.host_begin(_current)  # P12: and the CCTV answer and locker code
	var archive := get_parent().get_node_or_null("Archive") as Archive
	if archive:
		archive.host_begin(_current)  # P13: and which box holds the Archive file
	var act := get_parent().get_node_or_null("Activity") as Activity
	if act:
		act.host_begin(_current, roles)  # P14-01
	var leads := get_parent().get_node_or_null("Leads") as Leads
	if leads:
		leads.host_begin(_current)  # P14-02/03
	var dist := distractions()
	if dist:
		dist.host_begin(_case_seconds)
	var staff := get_parent().get_node_or_null("OfficeStaff") as OfficeStaff
	if staff:
		staff.host_begin(_current, _case_seconds)  # P19-04: the visitor's envelope


func _on_accusation(correct: Dictionary, chosen: Dictionary) -> void:
	if Session.state != Session.State.INVESTIGATION:
		return
	var solved: bool = correct["who"] and correct["how"] and correct["why"]
	var reason := "The Lead nailed Who, How and Why." if solved else "The accusation didn't hold up in court."
	_finish_case(solved, reason, correct, chosen)


func _finish_case(solved: bool, reason: String, correct: Dictionary, chosen: Dictionary) -> void:
	var team: Array = []
	for p: int in roles:
		team.append(Net.display_name(p))
	var left := time_left()
	ResumeStore.clear()  # P16-04: it's over, nothing to come back to
	var parts := _investigation().score(solved, left, _case_seconds)
	var act := get_parent().get_node_or_null("Activity") as Activity
	if act:
		act.host_end(solved)  # P14-01: busy % per role for the playtest log
	var assist := get_parent().get_node_or_null("Assist") as Assist
	if assist:
		assist.host_clear()
	# P32-05: a lost case from the last drawers keeps its answer. Nothing that hints at it leaves the host.
	var sealed := CaseTiers.sealed(int(_current["difficulty"]), solved)
	var right := correct.values().count(true)
	if sealed != "":
		correct = {}
	if sealed == "none":
		parts.merge({"total": int(parts["time"]) + int(parts["paper"]), "links": 0, "calls": 0, "key_found": 0, "calls_right": 0, "calls_wrong": 0}, true)
	var score: int = parts["total"]
	var rep := int(score / 10 * (float(tier()["rep"]) if solved else 1.0))
	var gold := solved and score >= 90
	var filed := _file_record(solved, reason, correct, chosen, left, parts, gold, rep, team, act)
	var result := {
		"number": _current["number"], "title": _current["title"], "solved": solved, "reason": reason,
		"solution": CaseLibrary.solution_text(_current), "score": score, "rep": rep,
		"reputation": _agency.reputation, "team": team,
		"correct": correct, "chosen": chosen, "parts": parts, "gold": gold, "sealed": sealed, "difficulty": int(_current["difficulty"]),
	}.merged(filed)
	if sealed != "":
		result["solution"] = {}
		if sealed == "count" and not chosen.is_empty():
			result["right"] = right
	Session.request_state(Session.State.RESULTS)
	_continues = {}
	_deadline_ms = Time.get_ticks_msec() + int((_t["results"] + (0.0 if chosen.is_empty() or float(_t["results"]) < 10.0 else VerdictScene.SECONDS)) * 1000)
	var with_recap := result.merged({"recap": _investigation().recap()})  # P27-05
	for p: int in [1] + Array(multiplayer.get_peers()):
		_c_results.rpc_id(p, result if is_ghost(p) or sealed != "" else with_recap)


# --- P21: the record, titles and the team photo ----------------------------------------------------

var _record_id: int = 0  # host: the case on the results screen
var _photo: Dictionary = {}  # host: peer -> index in that record's people


func _file_record(solved: bool, reason: String, correct: Dictionary, chosen: Dictionary, left: float, parts: Dictionary, gold: bool, rep: int, team: Array, act: Activity) -> Dictionary:
	## Files the case and hands out titles. Returns what the results page shows on top of the score.
	var counts := act.counts() if act else {}
	var accuser := _investigation().submitted_by
	_count_the_ending(counts, solved, correct, gold, left, accuser)
	var held := {}
	var here := {}
	for p: int in counts:
		if Net.players.has(p):  # someone who has left can't be handed anything
			here[p] = counts[p]
			held[p] = Net.players[p]["titles"]
	var won := Titles.award(here, held)
	var sums := {}
	for p: int in counts:
		for k: String in counts[p]:
			sums[k] = int(sums.get(k, 0)) + int(counts[p][k])
	var paper_left := 0
	for r: String in _investigation().paper:
		paper_left += int(_investigation().paper[r])
	var rep0 := _agency.reputation
	Net.office_rep = rep0 + rep
	var people: Array = []
	var news := {}
	_photo = {}
	for p: int in roles:
		var before: Array = (held.get(p, []) as Array).duplicate()
		var rep_before := maxi(rep0, int(Net._info(p).get("rep", 0)))
		var id := str(won.get(p, {}).get("id", ""))
		if Net.players.has(p):
			Net.host_reward(p, id)
			news[p] = Closet.news(rep_before, before, maxi(Net.office_rep, rep_before), Net.players[p]["titles"])
		_photo[p] = people.size()
		people.append({
			"name": Net.display_name(p), "tag": PlayerIdentity.tag(Net.pid_of(p)), "roles": roles[p], "look": Net._info(p).get("cosmetics", {}),
			"title": id if id != "" else str(Net._info(p).get("title", "")), "earned": id, "pose": _rng.randi_range(0, 2),
		})
	var sealed := CaseTiers.sealed(int(_current["difficulty"]), solved)
	var line := "Nobody knows what they got wrong. That's the worst part." if sealed != "" else CaseRecords.worst_mistake(_current, solved, correct, chosen, left / lab_scale(), parts, sums, paper_left)
	_record_id = _agency.record({
		"case_id": _current["id"], "number": _current["number"], "title": _current["title"], "category": _current.get("category", ""),
		"solved": solved, "gold": gold, "score": parts["total"], "team": team, "seconds": maxf(0.0, _case_seconds - left) / lab_scale(),
		"reason": reason, "mistake": line, "chosen": chosen, "correct": correct, "people": people, "sealed": sealed,
	}, rep)
	agency_public = _public()
	Net._broadcast_roster()
	return {"record": _record_id, "mistake": line, "titles": won, "news": news,
		"photo": people.map(func(m: Dictionary) -> Dictionary: return {"name": m["name"], "look": Closet.clean(m["look"]), "pose": m["pose"], "title": m["title"]}),
		"photo_of": _photo}


func _count_the_ending(counts: Dictionary, solved: bool, correct: Dictionary, gold: bool, left: float, accuser: int) -> void:
	if counts.has(accuser):
		var kept := CaseTiers.sealed(int(_current["difficulty"]), solved) != ""  # P32-05: this title would name an innocent
		counts[accuser]["wrong_who"] = 0 if kept or correct.get("who", false) else 1
		counts[accuser]["gold"] = 1 if gold else 0
		counts[accuser]["last_minute"] = 1 if solved and left < 60.0 * lab_scale() else 0
	if solved:
		return
	var best := 0
	for p: int in counts:
		if p != accuser and int(counts[p]["work"]) > int(counts.get(best, {}).get("work", 0)):
			best = p
	if best != 0:
		counts[best]["blameless"] = 1


@rpc("any_peer", "call_local", "reliable")
func request_pose(pose: int) -> void:
	## P21-01: everyone picks how they stand in the team photo (Rule of Three).
	if not Net.is_host() or Session.state != Session.State.RESULTS or pose < 0 or pose > 2 or not _photo.has(_sender()):
		return
	_agency.find(_record_id)["people"][_photo[_sender()]]["pose"] = pose
	_c_pose.rpc(int(_photo[_sender()]), pose)


@rpc("authority", "call_local", "reliable")
func _c_pose(who: int, pose: int) -> void:
	pose_changed.emit(who, pose)


## What everyone gets of the agency's file. P34-12: with the culprits it has caught, in the cases that have more than one.
func _public() -> Dictionary:
	var out := _agency.public()
	var caught := {}
	for id: String in _cases:
		var c: Dictionary = _cases[id]
		if not CaseEndings.has(c):
			continue
		var names := _agency.caught(id)
		caught[str(c["number"])] = {"of": (c["endings"] as Array).size(), "who": (c["suspects"] as Array).filter(func(s: Dictionary) -> bool: return s["name"] in names).map(
			func(s: Dictionary) -> Dictionary: return {"name": s["name"], "mug": s["mug"]})}
	out["caught"] = caught
	return out


func _file_poses() -> void:
	_agency.save()
	agency_public = _public()
	_photo = {}


func host_keep_board(tex: Texture2D) -> void:
	if Net.is_host() and Session.state == Session.State.RESULTS and _record_id > 0:
		CaseRecords.keep_board(_record_id, tex)


# --- P21-02: reading the cabinet (lobby only) ---

@rpc("any_peer", "call_local", "reliable")
func request_index() -> void:
	if Net.is_host() and Session.state == Session.State.LOBBY:
		_c_index.rpc_id(_sender(), _agency.history.slice(maxi(0, _agency.history.size() - CaseRecords.INDEX_ROWS)).map(CaseRecords.row))


@rpc("any_peer", "call_local", "reliable")
func request_record(id: int) -> void:
	if not Net.is_host() or Session.state != Session.State.LOBBY:
		return
	var r := _agency.find(id)
	var to := _sender()
	if r.is_empty() or not Net.players.has(to):
		return
	var tag := str(Net.players[to]["tag"])
	_c_record.rpc_id(to, CaseRecords.detail(r, tag))
	var picture := CaseRecords.board_bytes(id) if CaseRecords.was_there(r, tag) else PackedByteArray()
	if not picture.is_empty():
		_c_record_board.rpc_id(to, id, picture)


@rpc("authority", "call_local", "reliable")
func _c_index(rows: Array) -> void:
	index_received.emit(rows)


@rpc("authority", "call_local", "reliable")
func _c_record(r: Dictionary) -> void:
	record_received.emit(r)


@rpc("authority", "call_local", "reliable")
func _c_record_board(id: int, jpg: PackedByteArray) -> void:
	var img := Image.new()
	if img.load_jpg_from_buffer(jpg) == OK:
		record_board_received.emit(id, ImageTexture.create_from_image(img))


func _to_lobby() -> void:
	if Session.state != Session.State.RESULTS:
		return
	_deadline_ms = 0
	_investigation().host_end()
	var iv := get_parent().get_node_or_null("Interrogation") as Interrogation
	if iv:
		iv.host_end()
	var lab := get_parent().get_node_or_null("ForensicsLab") as ForensicsLab
	if lab:
		lab.host_end()
	var work := get_parent().get_node_or_null("Casework") as Casework
	if work:
		work.host_end()
	var games := get_parent().get_node_or_null("MiniGames") as MiniGames
	if games:
		games.host_end()
	var cctv := get_parent().get_node_or_null("Cctv") as Cctv
	if cctv:
		cctv.host_end()
	var archive := get_parent().get_node_or_null("Archive") as Archive
	if archive:
		archive.host_end()
	var leads := get_parent().get_node_or_null("Leads") as Leads
	if leads:
		leads.host_end()
	var board := _investigation().board_node()
	if board:
		board.host_lobby()
	_file_poses()
	_current = {}
	_proposal = {}
	roles = {}
	Net.host_release_seats(Net.away.keys())
	Session.request_state(Session.State.LOBBY)
	_c_lobby.rpc(agency_public)


# --- host -> clients -----------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_catalog(list: Array, unlocked: bool) -> void:
	catalog = list
	unlock_all = unlocked
	catalog_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_agency(pub: Dictionary) -> void:
	agency_public = pub
	agency_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_claims(c: Dictionary) -> void:
	claims = c
	claims_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_roles(r: Dictionary) -> void:
	roles = r
	roles_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_toast(text: String) -> void:
	toast.emit(text)


@rpc("authority", "call_local", "reliable")
func _c_vote_start(info: Dictionary, seconds: float) -> void:
	var i := info.duplicate()
	i["seconds"] = seconds
	vote_started.emit(i)


@rpc("authority", "call_local", "reliable")
func _c_vote_update(votes: Dictionary) -> void:
	vote_updated.emit(votes)


@rpc("authority", "call_local", "reliable")
func _c_vote_end(text: String) -> void:
	vote_ended.emit(text)


@rpc("authority", "call_local", "reliable")
func _c_reveal(panels: Array, panel_s: float, group_s: float, skippable: bool) -> void:
	var p := panels.duplicate()
	p.append({"group": true, "seconds": group_s})
	reveal_started.emit(p, panel_s, skippable)


@rpc("authority", "call_local", "reliable")
func _c_skip(count: int, needed: int) -> void:
	skip_updated.emit(count, needed)


@rpc("authority", "call_local", "reliable")
func _c_briefing(b: Dictionary, seconds: float, swap_s: float) -> void:
	case_public = b
	briefing_started.emit(b, seconds, swap_s)


@rpc("authority", "call_local", "reliable")
func _c_case_file(b: Dictionary) -> void:
	case_public = b
	case_file_synced.emit(b)


@rpc("authority", "call_local", "reliable")
func _c_investigation(seconds: float) -> void:
	if not multiplayer.is_server():
		clock_rate = 1.0
		_deadline_ms = Time.get_ticks_msec() + int(seconds * 1000)
	investigation_started.emit(seconds)


@rpc("authority", "call_local", "reliable")
func _c_results(result: Dictionary) -> void:
	Net.keep_reward(str(result["titles"].get(multiplayer.get_unique_id(), {}).get("id", "")), int(result["reputation"]))  # P21-03
	results_shown.emit(result)


@rpc("authority", "call_local", "reliable")
func _c_lobby(pub: Dictionary) -> void:
	agency_public = pub
	case_public = {}
	agency_changed.emit()
	returned_to_lobby.emit()
