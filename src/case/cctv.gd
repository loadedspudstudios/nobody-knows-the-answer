class_name Cctv
extends Node
## Phase 12: the CCTV Room (docs/03_Development_Phases.md, P12-02 to P12-04).
##
## Scrub (one per case): the Intel scrubs one shared timeline across 3 camera feeds and marks the frame where one
## person is in two places at once: pick 1 of 3 candidate marks, then 1 of 3 suspects. Right unlocks the case's
## hidden "CCTV" item; wrong locks the console for 10 s.
## Evidence locker: a 3-digit keypad. The code is printed on another role's item (the cross-role handoff), so the
## Intel has to ask for it. The right code swings the locker open for everyone and unlocks a hidden Intel item.
##
## Host-authoritative and private: the answer, the code and the feed footage never leave the host except to the
## room's viewers (SideRoom.host_viewers(): Intel role holders, never ghosts), and the answer and code never at all.
## Everyone gets only the public flags (scrub done, locker open) so the room can react.

signal view_changed(view: Dictionary)
signal keypad_changed(view: Dictionary)
signal public_changed
signal buzzed

const WRONG_LOCK_S: float = 10.0
const CODE_LOCK_S: float = 5.0
const MARK_SNAP_MIN: float = 2.5  # the client's "Mark this frame" snaps to a candidate this close

# --- public (every peer) ---
var scrub_done: bool = false
var locker_open: bool = false
# --- this peer's private views (Intel only) ---
var view: Dictionary = {}
var keypad: Dictionary = {}
## Local scrub position (minutes since midnight) for this client's monitor wall; the UI moves it.
var local_time: float = -1.0

# --- host only ---
var views_sent: Dictionary = {}  # peer -> count (autotest privacy check)
var _cc: Dictionary = {}
var _suspects: Array = []
var _lock_ms: int = 0
var _code_lock_ms: int = 0
var _last: String = ""
var _code_last: String = ""


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _room() -> SideRoom:
	for r: Node in get_tree().get_nodes_in_group("side_rooms"):
		if (r as SideRoom).id == "cctv":
			return r as SideRoom
	return null


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _active() -> bool:
	return multiplayer.is_server() and Session.state == Session.State.INVESTIGATION and not _cc.is_empty()


static func minutes(hhmm: String) -> int:
	return int(hhmm.substr(0, 2)) * 60 + int(hhmm.substr(3, 2))


static func clock(m: float) -> String:
	var t := int(floor(m)) % (24 * 60)
	return "%02d:%02d" % [t / 60, t % 60]


# --- host: lifecycle ----------------------------------------------------------------

func host_begin(case_data: Dictionary) -> void:
	_cc = case_data.get("cctv", {}) if "cctv" in case_data.get("rooms", []) else {}
	_suspects = case_data.get("suspects", [])
	_lock_ms = 0
	_code_lock_ms = 0
	_last = ""
	_code_last = ""
	views_sent = {}
	_c_public.rpc(false, false)


func host_end() -> void:
	_cc = {}
	_c_public.rpc(false, false)
	_c_view.rpc({})
	_c_keypad.rpc({})


func host_available() -> bool:
	return _active()


func host_viewer_ok(peer: int) -> bool:
	var room := _room()
	return room != null and peer in room.host_viewers()


func _in_room(peer: int) -> bool:
	var p := Player.find(get_tree(), peer)
	return p != null and _room().contains_point(p.global_position)


## The Intel used the console (Player.request_interact already checked the distance).
func host_open(peer: int) -> void:
	if not _active() or not host_viewer_ok(peer) or not _in_room(peer):
		return
	_push(peer)


## The Intel used the locker keypad.
func host_open_keypad(peer: int) -> void:
	if not _active() or not host_viewer_ok(peer) or not _in_room(peer) or locker_open:
		return
	_push_keypad(peer, true)


@rpc("any_peer", "call_local", "reliable")
func request_mark(mark: int, who: String) -> void:
	host_mark(_sender(), mark, who)


@rpc("any_peer", "call_local", "reliable")
func request_code(code: String) -> void:
	host_code(_sender(), code)


func host_mark(peer: int, mark: int, who: String) -> void:
	if not _active() or not host_viewer_ok(peer) or scrub_done or Time.get_ticks_msec() < _lock_ms:
		return
	if mark < 0 or mark > 2:
		return
	Activity.note(self, peer, "room")
	var ans: Dictionary = _cc["answer"]
	if mark == int(ans["mark"]) and who == str(ans["who"]):
		_last = "Match. %s can't be in two places at once. Report filed in your Camera & Keycard Logs." % _name(who)
		_c_public.rpc(true, locker_open)
		_inv()._unlock(str(_cc["unlocks"]), false)
	elif mark == int(ans["mark"]):
		_last = "Right frame, wrong person. Re-reading the tape..."
		_fail()
	else:
		_last = "Nothing impossible at %s. Rewinding the tape..." % str(_cc["marks"][mark])
		_fail()
	_push_all()


func host_code(peer: int, code: String) -> void:
	if not _active() or not host_viewer_ok(peer) or locker_open or Time.get_ticks_msec() < _code_lock_ms:
		return
	if code.length() != 3 or not code.is_valid_int():
		return
	Activity.note(self, peer, "room")
	var lk: Dictionary = _cc["locker"]
	if code == str(lk["code"]):
		_code_last = "CLICK. The locker swings open."
		_c_public.rpc(scrub_done, true)
		_inv()._unlock(str(lk["unlocks"]), false)
	else:
		_code_last = "BZZT. Wrong code. The keypad sulks for a few seconds."
		_code_lock_ms = Time.get_ticks_msec() + int(CODE_LOCK_S * _director().lab_scale() * Assist.factor(self, "cctv") * 1000)
		_c_buzz.rpc()
	var room := _room()
	if room:
		for p: int in room.host_viewers():
			_push_keypad(p, false)


func _fail() -> void:
	_lock_ms = Time.get_ticks_msec() + int(WRONG_LOCK_S * _director().lab_scale() * Assist.factor(self, "cctv") * 1000)  # P14-04


func _name(sid: String) -> String:
	for s: Dictionary in _suspects:
		if s["id"] == sid:
			return str(s["name"])
	return sid


func _push_all() -> void:
	var room := _room()
	if room:
		for peer: int in room.host_viewers():
			_push(peer, false)


func _push(peer: int, open_ui: bool = true) -> void:
	## The footage, cast looks, candidate marks and suspect names. Never the answer or the locker code.
	var sus: Array = []
	for s: Dictionary in _suspects:
		sus.append({"id": s["id"], "name": s["name"], "look": _cc["cast"].get(s["id"], {}).get("look", "")})
	var v := {
		"open": open_ui, "window": (_cc["window"] as Array).duplicate(), "cast": (_cc["cast"] as Dictionary).duplicate(true),
		"feeds": (_cc["feeds"] as Array).duplicate(true), "marks": (_cc["marks"] as Array).duplicate(), "suspects": sus,
		"last": _last, "done": scrub_done, "lock_s": maxf(0.0, (_lock_ms - Time.get_ticks_msec()) / 1000.0),
	}
	if scrub_done:
		v["eid"] = _cc["unlocks"]
	views_sent[peer] = int(views_sent.get(peer, 0)) + 1
	_c_view.rpc_id(peer, v)


func _push_keypad(peer: int, open_ui: bool) -> void:
	var v := {"open": open_ui, "last": _code_last, "unlocked": locker_open,
		"lock_s": maxf(0.0, (_code_lock_ms - Time.get_ticks_msec()) / 1000.0)}
	views_sent[peer] = int(views_sent.get(peer, 0)) + 1
	_c_keypad.rpc_id(peer, v)


# --- P16: rejoin, handover, resume ---------------------------------------------------------

func host_sync_to(peer: int) -> void:
	_c_public.rpc_id(peer, scrub_done, locker_open)
	if _active() and host_viewer_ok(peer):
		_push(peer, false)


func host_snapshot(_to_pid: Dictionary) -> Dictionary:
	return {"done": scrub_done, "open": locker_open, "last": _last, "code_last": _code_last}


func host_restore(s: Dictionary, _to_peer: Dictionary) -> void:
	_last = str(s["last"])
	_code_last = str(s["code_last"])
	_c_public.rpc(bool(s["done"]), bool(s["open"]))


# --- host -> clients ------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_public(done: bool, open: bool) -> void:
	scrub_done = done
	locker_open = open
	if not done and not open:
		local_time = -1.0
	public_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_view(v: Dictionary) -> void:
	view = v
	view_changed.emit(v)


@rpc("authority", "call_local", "reliable")
func _c_keypad(v: Dictionary) -> void:
	keypad = v
	keypad_changed.emit(v)


@rpc("authority", "call_local", "reliable")
func _c_buzz() -> void:
	buzzed.emit()
