class_name ForensicsLab
extends Node
## Phase 11: the Forensics Lab sequence (docs/03_Development_Phases.md, P11-02 to P11-05).
##
## One sample per case. The Forensic works the bench in the lab through three steps:
##   1. Microscope compare: pick the reference that matches the sample (1 of 3).
##   2. UV sweep: drag the lamp over the item and swab the stain that matters (1 real, 2 decoys).
##   3. Chemical sequencing: add 3 reagents in the right order. A wrong order foams over (20 s cleanup).
## Finishing unlocks the case's hidden "Lab sequence" item through the normal Investigation unlock path, and the
## wall monitor shows the match on the Forensic's screen only ("ANALYZING..." for everyone else).
##
## Host-authoritative and private: answers never leave the host. The lab screen and readout go only to the
## room's viewers (SideRoom.host_viewers(): Forensic role holders, never ghosts). Everyone gets only `progress`.

signal view_changed(view: Dictionary)
signal progress_changed
signal foamed

const STEPS: Array[String] = ["microscope", "uv", "reagents", "done"]
const WRONG_LOCK_S: float = 10.0
const FOAM_LOCK_S: float = 20.0

# --- public (every peer) ---
var progress: int = 0  # steps finished, 0-3
# --- this peer's private view (Forensic only) ---
var view: Dictionary = {}

# --- host only ---
var views_sent: Dictionary = {}  # peer -> count (autotest privacy check)
var _case: Dictionary = {}
var _lab: Dictionary = {}
var _step: int = 0
var _lock_ms: int = 0
var _last: String = ""


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _room() -> SideRoom:
	for r: Node in get_tree().get_nodes_in_group("side_rooms"):
		if (r as SideRoom).id == "forensics":
			return r as SideRoom
	return null


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _active() -> bool:
	return multiplayer.is_server() and Session.state == Session.State.INVESTIGATION and not _lab.is_empty()


static func match_percent(readout: String) -> float:
	## The monitor's "Match 87.4%" style number, fixed per case so it never flickers between peers.
	return 82.0 + float(absi(readout.hash()) % 170) / 10.0


# --- host: lifecycle ----------------------------------------------------------------

func host_begin(case_data: Dictionary) -> void:
	_case = case_data
	_lab = case_data.get("forensics_lab", {}) if "forensics" in case_data.get("rooms", []) else {}
	_step = 0
	_lock_ms = 0
	_last = ""
	views_sent = {}
	_c_progress.rpc(0)


func host_end() -> void:
	_lab = {}
	_c_progress.rpc(0)
	_c_view.rpc({})


func host_available() -> bool:
	return _active()


func host_viewer_ok(peer: int) -> bool:
	var room := _room()
	return room != null and peer in room.host_viewers()


## The Forensic used the lab bench (Player.request_interact already checked the distance).
func host_open(peer: int) -> void:
	if not _active() or not host_viewer_ok(peer):
		return
	var p := Player.find(get_tree(), peer)
	if p == null or not _room().contains_point(p.global_position):
		return
	_push(peer)


@rpc("any_peer", "call_local", "reliable")
func request_microscope(index: int) -> void:
	host_microscope(_sender(), index)


@rpc("any_peer", "call_local", "reliable")
func request_uv(index: int) -> void:
	host_uv(_sender(), index)


@rpc("any_peer", "call_local", "reliable")
func request_reagents(order: Array) -> void:
	host_reagents(_sender(), order)


func host_microscope(peer: int, index: int) -> void:
	if not _ready_for(peer, 0) or index < 0 or index > 2:
		return
	Activity.note(self, peer, "room")
	if index == int(_lab["microscope"]["answer"]):
		_advance("Match on the slide. Next: sweep the item under the UV lamp.")
	else:
		_fail(WRONG_LOCK_S, "No match. Resetting the slide.", false)


func host_uv(peer: int, index: int) -> void:
	if not _ready_for(peer, 1) or index < 0 or index > 2:
		return
	Activity.note(self, peer, "room")
	if index == int(_lab["uv"]["answer"]):
		_advance("Good swab. Next: run the reagents in the right order.")
	else:
		_fail(WRONG_LOCK_S, "That swab is useless. Wiping the lamp.", false)


func host_reagents(peer: int, order: Array) -> void:
	if not _ready_for(peer, 2) or order.size() != 3:
		return
	Activity.note(self, peer, "room")
	var want: Array = _lab["reagents"]["order"]
	var ok := true
	for i: int in 3:
		ok = ok and int(order[i]) == int(want[i])
	if ok:
		_advance("Sequence complete. Results are on the wall monitor.")
		_inv()._unlock(str(_lab["unlocks"]), false)
	else:
		_fail(FOAM_LOCK_S, "FOAM! The beaker foams over. Cleanup takes a while.", true)


func host_step() -> int:
	return _step


func _ready_for(peer: int, step: int) -> bool:
	return _active() and host_viewer_ok(peer) and _step == step and Time.get_ticks_msec() >= _lock_ms


func _advance(line: String) -> void:
	_step += 1
	_last = line
	_c_progress.rpc(_step)
	_push_all()


func _fail(seconds: float, line: String, foam: bool) -> void:
	_lock_ms = Time.get_ticks_msec() + int(seconds * _director().wait_scale() * Assist.factor(self, "lab") * 1000)  # P14-04
	_last = line
	if foam:
		_c_foam.rpc()
	_push_all()


func _push_all() -> void:
	var room := _room()
	if room:
		for peer: int in room.host_viewers():
			_push(peer, false)


func _push(peer: int, open_ui: bool = true) -> void:
	var step: String = STEPS[_step]
	var v := {
		"open": open_ui, "step": step, "index": _step, "sample": _lab["sample"], "last": _last,
		"lock_s": maxf(0.0, (_lock_ms - Time.get_ticks_msec()) / 1000.0),
	}
	match step:
		"microscope":
			v["prompt"] = _lab["microscope"]["prompt"]
			v["options"] = (_lab["microscope"]["options"] as Array).duplicate()
		"uv":
			v["prompt"] = _lab["uv"]["prompt"]
			v["spots"] = (_lab["uv"]["spots"] as Array).duplicate(true)  # labels and positions, never the answer
		"reagents":
			v["prompt"] = _lab["reagents"]["prompt"]
			v["options"] = (_lab["reagents"]["options"] as Array).duplicate()
		"done":
			v["readout"] = _lab["readout"]
			v["match"] = match_percent(str(_lab["readout"]))
			v["eid"] = _lab["unlocks"]
	views_sent[peer] = int(views_sent.get(peer, 0)) + 1
	_c_view.rpc_id(peer, v)


# --- P16: rejoin, handover, resume ---------------------------------------------------------

func host_sync_to(peer: int) -> void:
	_c_progress.rpc_id(peer, _step)
	if _active() and host_viewer_ok(peer):
		_push(peer, false)


func host_snapshot(_to_pid: Dictionary) -> Dictionary:
	return {"step": _step, "last": _last}


func host_restore(s: Dictionary, _to_peer: Dictionary) -> void:
	_step = int(s["step"])
	_last = str(s["last"])
	_c_progress.rpc(_step)


# --- host -> clients ------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_progress(p: int) -> void:
	progress = p
	if p == 0:
		view = {}
	progress_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_view(v: Dictionary) -> void:
	view = v
	view_changed.emit(v)


@rpc("authority", "call_local", "reliable")
func _c_foam() -> void:
	foamed.emit()
