class_name Interrogation
extends Node
## Phase 10: the Interrogation Room interview (docs/03_Development_Phases.md, P10-02 to P10-05).
##
## One interview per case. Field (P26-03) sits down in Interrogation Room B, picks 1 of 3 suspects, then plays 2 or 3
## rounds: 1 of 3 questions, then a stance (good cop / bad cop / say nothing). Each suspect has one sore question per round.
## P33-14: pointing at a question is enough to make them nervous. A teammate behind the glass sees how, and the chart in
## the manual says whether it means anything and how to ask it (NervesGame). Ask enough of them right and they crack,
## which unlocks a hidden Field statement through the normal Investigation unlock path. Some have a short fuse.
##
## Host-authoritative and private (CLAUDE.md): the script (sore questions, tells, cracks) never leaves the host.
## - Field gets only question labels, what the suspect is drinking and their replies.
## - A teammate behind the one-way glass (office side), usually the Lead, gets what the suspect does about the question
##   Field points at (never which question that is), on their client only, and can tap the glass to say "that one".
## - Ghosts get nothing. Everyone sees only which suspect is in the chair (suspect names are public anyway).

signal talk_view_changed(view: Dictionary)
signal observer_view_changed(view: Dictionary)
signal public_changed
signal glass_tapped(from_name: String)

const STANCES: Array[String] = ["Good cop", "Bad cop", "Say nothing"]
const ROUNDS: Array[int] = [2, 3, 3]  # these three by the level of the mini game
const NEED: Array[int] = [1, 2, 2]  # rounds asked right before they crack
const FUSE: Array[int] = [9, 9, 2]  # mistakes before they want a lawyer
const TAP_COOLDOWN_MS: int = 2500
## The one-way window in the office's west wall, next to the Interrogation door (world space).
const GLASS_X: float = -10.0
const GLASS_Z: float = -4.8  # local z +1.6 behind the door at z -3.2
const GLASS_W: float = 1.3
const GLASS_Y0: float = 1.0
const GLASS_Y1: float = 2.1
const LAWYER_LINE: String = "I'd like to speak to my lawyer now. Interview over."
const CLAM_LINE: String = "I've said all I'm going to say. Can I go?"

# --- public (every peer) ---
var suspect_index: int = -1  # who is in the chair, or -1
var on_air: bool = false
var talk_seq: int = 0  # bumps each time the suspect answers (for the talk animation)
# --- this peer's private views ---
var talk_view: Dictionary = {}
var observer_view: Dictionary = {}

# --- host only ---
var tells_sent: Dictionary = {}  # peer -> count (autotest privacy check)
var talk_views_sent: Dictionary = {}  # peer -> count (autotest privacy check)
var _case: Dictionary = {}
var _script: Dictionary = {}
var _roles: Dictionary = {}
var _iv: Dictionary = {}  # {peer, sid, index, name, round, asked, near, hits, slips, note, log, phase, result}
var _observers: Dictionary = {}  # peer -> true while fed
var _tap_ms: int = 0
var _printed: bool = false
var _scan_t: float = 0.0


static func at_glass(world: Vector3) -> bool:
	## Standing in the office, close enough to the one-way window to watch.
	return world.x > GLASS_X + 0.1 and world.x < GLASS_X + 2.0 and absf(world.z - GLASS_Z) < GLASS_W / 2 + 0.8


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _room() -> SideRoom:
	for r: Node in get_tree().get_nodes_in_group("side_rooms"):
		if (r as SideRoom).id == "interrogation":
			return r as SideRoom
	return null


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _active() -> bool:
	return multiplayer.is_server() and Session.state == Session.State.INVESTIGATION and not _script.is_empty()


# --- host: lifecycle ----------------------------------------------------------------

func host_begin(case_data: Dictionary, roles: Dictionary) -> void:
	_case = case_data
	_roles = roles
	_script = case_data.get("interrogation", {}) if "interrogation" in case_data.get("rooms", []) else {}
	_iv = {}
	_observers = {}
	_printed = false
	tells_sent = {}
	talk_views_sent = {}
	_c_public.rpc(-1, false, 0)


func host_end() -> void:
	_script = {}
	_iv = {}
	for p: int in _observers:
		if Net.players.has(p):
			_c_observer.rpc_id(p, {})
	_observers = {}
	_c_public.rpc(-1, false, 0)
	_c_talk.rpc({})  # nobody keeps an interview window open in the lobby


func host_available() -> bool:
	return _active()


func host_may_interview(peer: int) -> bool:
	var d := _director()
	return Roles.FIELD in _roles.get(peer, []) and not d.is_ghost(peer)


## Field used the interview table (Player.request_interact already checked the distance).
func host_open(peer: int) -> void:
	if not _active() or not host_may_interview(peer):
		return
	var room := _room()
	var p := Player.find(get_tree(), peer)
	if room == null or p == null or not room.contains_point(p.global_position):
		return
	if not _iv.is_empty() and int(_iv["peer"]) != peer:
		_inv()._c_toast.rpc_id(peer, "Someone else is already running this interview.")
		return
	if _iv.is_empty():
		_iv = {"peer": peer, "phase": "pick", "round": 0, "asked": -1, "near": -1, "hits": 0, "slips": 0, "note": "", "log": [], "result": "", "sid": "", "index": -1, "name": ""}
	_push_talk(true)


@rpc("any_peer", "call_local", "reliable")
func request_pick(index: int) -> void:
	var peer := _sender()
	if not _mine(peer, "pick"):
		return
	var list: Array = _case["suspects"]
	if index < 0 or index >= list.size():
		return
	var s: Dictionary = list[index]
	if not (_script["suspects"] as Dictionary).has(s["id"]):
		return
	Activity.note(self, peer, "room")
	_iv["sid"] = s["id"]
	_iv["index"] = index
	_iv["name"] = s["name"]
	_iv["phase"] = "question"
	_c_public.rpc(index, true, talk_seq)
	for lead: int in _inv()._holders(Roles.LEAD):  # P26-03: the Lead's half of it is behind the glass
		if lead != peer and not _observers.has(lead):
			_inv()._c_toast.rpc_id(lead, "%s is in the chair. Watch through the glass beside the Interrogation door." % s["name"])
	_push()


## P33-14: Field holds a question up without asking it yet (-1 = none), and the suspect gets nervous, or not.
@rpc("any_peer", "call_local", "reliable")
func request_point(index: int) -> void:
	if not _mine(_sender(), "question") or index < -1 or index > 2 or index == int(_iv["near"]):
		return
	_iv["near"] = index
	for peer: int in _observers:
		_send_observer(peer)


@rpc("any_peer", "call_local", "reliable")
func request_question(index: int) -> void:
	var peer := _sender()
	if not _mine(peer, "question") or index < 0 or index > 2:
		return
	Activity.note(self, peer, "room")
	_iv["asked"] = index
	_iv["near"] = index
	_iv["phase"] = "stance"
	_push()


@rpc("any_peer", "call_local", "reliable")
func request_stance(index: int) -> void:
	var peer := _sender()
	if not _mine(peer, "stance") or index < 0 or index >= STANCES.size():
		return
	Activity.note(self, peer, "room")
	var rnd := int(_iv["round"])
	var r := _round_script()
	var sore: bool = int(r["sore"]) == int(_iv["asked"])
	var hit: bool = sore and index == int(_nerves()["way"])
	_iv["note"] = "hit" if hit else "way" if sore else "miss"
	_iv["hits"] = int(_iv["hits"]) + (1 if hit else 0)
	_iv["slips"] = int(_iv["slips"]) + (0 if hit else 1)
	(_iv["log"] as Array).append({"who": "FIELD", "stance": STANCES[index], "text": _asked()})
	(_iv["log"] as Array).append({"who": "SUSPECT", "text": r["lie"] if sore else r["calm"]})
	var level := int(_nerves()["level"])
	if int(_iv["hits"]) >= NEED[level]:
		var sc: Dictionary = _script["suspects"][_iv["sid"]]
		_finish("cracked", sc["crack_line"])
		_inv()._unlock(str(sc["crack"]), false)
	elif int(_iv["slips"]) >= FUSE[level]:
		_finish("lawyer", LAWYER_LINE)
	elif rnd >= ROUNDS[level] - 1:
		_finish("clammed", CLAM_LINE)
	else:
		_iv["round"] = rnd + 1
		_iv["asked"] = -1
		_iv["phase"] = "question"
	_iv["near"] = -1
	talk_seq += 1
	_c_public.rpc(int(_iv["index"]), true, talk_seq)
	_push()


## P10-05: the camcorder recorded everything. One printed transcript per case, for 1 sheet of Field paper.
@rpc("any_peer", "call_local", "reliable")
func request_print_transcript() -> void:
	var peer := _sender()
	if not _mine(peer, "done") or _printed:
		return
	var inv := _inv()
	if int(inv.paper.get(Roles.FIELD, 0)) <= 0:
		inv._c_toast.rpc_id(peer, Investigation.PAPER_LINES[0])
		return
	inv.paper[Roles.FIELD] = int(inv.paper[Roles.FIELD]) - 1
	inv._c_paper.rpc(inv.paper)
	_printed = true
	var lines: PackedStringArray = []
	for e: Dictionary in _iv["log"]:
		if e["who"] == "FIELD":
			lines.append("FIELD (%s): %s" % [str(e["stance"]).to_lower(), e["text"]])
		else:
			lines.append("%s: %s" % [str(_iv["name"]).get_slice(" ", 0).to_upper(), e["text"]])
	inv._enqueue({"title": "TRANSCRIPT: %s" % _iv["name"], "text": "\n".join(lines), "kind": "statement",
		"stamp": "CAM 1", "eid": "", "role": Roles.NAMES[Roles.FIELD], "type": EvidenceType.TRANSCRIPT,
		"label": {"from": [Roles.FIELD], "by": Net.display_name(peer), "state": EvidenceType.ON_RECORD}})
	_push()


## P10-04: a teammate at the glass knocks to warn the interviewer. Only they hear it; short cooldown.
func host_tap(peer: int) -> void:
	if not _active() or _iv.is_empty() or not _observers.has(peer):
		return
	var now := Time.get_ticks_msec()
	if now < _tap_ms:
		return
	_tap_ms = now + TAP_COOLDOWN_MS
	Activity.note(self, peer, "assist")  # P10-04 + P14-04: warning them through the glass is an assist
	if Net.players.has(int(_iv["peer"])):
		_c_tap.rpc_id(int(_iv["peer"]), Net.display_name(peer))


func host_observers() -> Array:
	return _observers.keys()


func host_result() -> String:
	return str(_iv.get("result", ""))


## Autotest only: the question and the way to ask it this round.
func host_round_answer() -> Array:
	return [int(_round_script()["sore"]), int(_nerves()["way"])]


func host_debug_crack_id(index: int) -> String:
	var s: Dictionary = (_case["suspects"] as Array)[index]
	return str(_script["suspects"][s["id"]]["crack"])


func _mine(peer: int, phase: String) -> bool:
	return _active() and not _iv.is_empty() and int(_iv["peer"]) == peer and _iv["phase"] == phase


func _round_script() -> Dictionary:
	return (_script["suspects"][_iv["sid"]]["rounds"] as Array)[int(_iv["round"])]


func _nerves() -> Dictionary:
	return MiniGames.of(self).host_nerves(int(_iv["round"]), int(_round_script()["sore"]))


func _asked() -> String:
	return "" if int(_iv["asked"]) < 0 else str((_script["questions"] as Array)[int(_iv["round"])][int(_iv["asked"])])


func _finish(result: String, line: String) -> void:
	_iv["result"] = result
	_iv["phase"] = "done"
	(_iv["log"] as Array).append({"who": "SUSPECT", "text": line})


func _process(delta: float) -> void:
	if not _active() or _iv.is_empty():
		return
	_scan_t -= delta
	if _scan_t > 0.0:
		return
	_scan_t = 0.3
	# Who is at the glass right now: any teammate holding a role, not the interviewer, never a ghost.
	var d := _director()
	var now: Dictionary = {}
	for peer: int in Net.players:
		if peer == int(_iv["peer"]) or d.is_ghost(peer) or (_roles.get(peer, []) as Array).is_empty():
			continue
		var p := Player.find(get_tree(), peer)
		if p and at_glass(p.global_position):
			now[peer] = true
	for peer: int in _observers:
		if not now.has(peer) and Net.players.has(peer):
			_c_observer.rpc_id(peer, {})
	var fresh: Array = now.keys().filter(func(peer: int) -> bool: return not _observers.has(peer))
	_observers = now
	for peer: int in fresh:
		_send_observer(peer)


func _push(open_ui: bool = false) -> void:
	_push_talk(open_ui)
	for peer: int in _observers:
		_send_observer(peer)


func _push_talk(open_ui: bool) -> void:
	var peer: int = _iv["peer"]
	var nerves := _nerves() if str(_iv["sid"]) != "" else {"level": 0, "drink": ""}
	var view := {
		"phase": _iv["phase"], "round": int(_iv["round"]), "rounds": ROUNDS[nerves["level"]], "name": _iv["name"],
		"asked": _asked(), "drink": nerves["drink"], "note": _iv["note"], "log": _iv["log"],
		"mug": (_case["suspects"] as Array)[_iv["index"]].get("mug", {}) if int(_iv["index"]) >= 0 else {},
		"result": _iv["result"], "can_print": _iv["phase"] == "done" and not _printed, "open": open_ui,
	}
	match str(_iv["phase"]):
		"pick":
			view["choices"] = (_case["suspects"] as Array).map(func(s: Dictionary) -> String: return s["name"])
			view["mugs"] = (_case["suspects"] as Array).map(func(s: Dictionary) -> Dictionary: return s.get("mug", {}))  # the booking photos everybody has
		"stance":
			view["choices"] = STANCES.duplicate()
		"question":
			view["choices"] = ((_script["questions"] as Array)[int(_iv["round"])] as Array).duplicate()
	if not Net.players.has(peer):
		return  # P16-02: they dropped; they get this view when they're back
	talk_views_sent[peer] = int(talk_views_sent.get(peer, 0)) + 1
	_c_talk.rpc_id(peer, view)


func _send_observer(peer: int) -> void:
	if str(_iv["sid"]) == "":
		_c_observer.rpc_id(peer, {"name": "", "phase": "pick", "by": Net.display_name(int(_iv["peer"]))})
		return
	var nerves := _nerves()
	var level := int(nerves["level"])
	var near := int(_iv["near"])
	var view := {
		"name": _iv["name"], "mug": (_case["suspects"] as Array)[int(_iv["index"])].get("mug", {}), "phase": _iv["phase"], "round": int(_iv["round"]), "rounds": ROUNDS[level], "level": level,
		"near": near >= 0, "signs": nerves["signs"][near] if near >= 0 else [], "hits": int(_iv["hits"]), "need": NEED[level], "slips": int(_iv["slips"]), "fuse": FUSE[level],
		"note": _iv["note"], "result": _iv["result"], "by": Net.display_name(int(_iv["peer"])),
	}
	tells_sent[peer] = int(tells_sent.get(peer, 0)) + 1
	_c_observer.rpc_id(peer, view)


# --- P16: rejoin, handover, resume ---------------------------------------------------------

func host_rekey(old: int, new: int) -> void:
	if not _iv.is_empty() and int(_iv["peer"]) == old:
		_iv["peer"] = new
	_observers.erase(old)


func host_sync_to(peer: int) -> void:
	_c_public.rpc_id(peer, suspect_index, on_air, talk_seq)
	if not _iv.is_empty() and int(_iv["peer"]) == peer and host_may_interview(peer):
		_push_talk(false)


func host_snapshot(to_pid: Dictionary) -> Dictionary:
	var iv := _iv.duplicate(true)
	if not iv.is_empty():
		iv["peer"] = str(to_pid.get(int(iv["peer"]), ""))
	return {"iv": iv, "printed": _printed, "index": suspect_index, "air": on_air, "seq": talk_seq}


func host_restore(s: Dictionary, to_peer: Dictionary) -> void:
	_iv = s["iv"]
	if not _iv.is_empty():
		_iv["peer"] = int(to_peer.get(_iv["peer"], 0))
		if int(_iv["peer"]) == 0:
			_iv = {}
	_printed = s["printed"]
	_c_public.rpc(int(s["index"]), bool(s["air"]), int(s["seq"]))


# --- host -> clients ------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_public(index: int, air: bool, seq: int) -> void:
	suspect_index = index
	on_air = air
	talk_seq = seq
	public_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_talk(view: Dictionary) -> void:
	talk_view = view
	talk_view_changed.emit(view)


@rpc("authority", "call_local", "reliable")
func _c_observer(view: Dictionary) -> void:
	observer_view = view
	observer_view_changed.emit(view)


@rpc("authority", "call_local", "reliable")
func _c_tap(from_name: String) -> void:
	glass_tapped.emit(from_name)
