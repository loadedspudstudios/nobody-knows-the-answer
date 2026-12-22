class_name SupervisorCalls
extends Node
## P19-03: the Supervisor wants something. Two things can happen, both decided by the host:
##   a call  he demands a status update from the Lead (or asks somebody something pointless). They answer at the
##           intercom on the island with one of three replies. How well it goes down depends on his mood: a good one
##           buys the whole team quiet time, a bad one (or none) ends in paperwork.
##   a form  three boxes at the front desk's wire basket. Until it's filed, that person can't print.
## Everyone can see who he wants; only the person at the intercom gets the question. No case data in any of it.

signal changed
signal asked(question: String, options: Array)  # the local player is at the intercom
signal form_opened(info: Dictionary)  # the local player picked up the form: {title, line, for}
signal closed(which: String)  # "ask", "form", or "" for both
signal rejected(box: int)  # the form came back: this box is wrong

const ASK_S: float = 35.0
const FORM_S: float = 75.0
const HUSH_S: float = 90.0
const KINDS: Array[String] = ["numbers", "procedure", "drama", "brief"]

# --- every peer (public) ---
var call_kind: String = ""  # "status", "pointless" or ""
var call_target: int = 0
var call_until_ms: int = 0
var form_target: int = 0
var form_until_ms: int = 0

# --- host only ---
var _question: Dictionary = {}
var _offer: Array = []  # what the three buttons stand for: reply kinds, or nothing for a pointless question
var _form: Dictionary = {}  # {title, answer: [i, i, i]}
var last_verdict: String = ""  # for tests: good, meh, bad, ignored, pointless
var sent_log: Array = []  # for tests: [peer, what]


func _office() -> Node:
	return get_parent()


func _dist() -> Distractions:
	return _office().get_node("Distractions") as Distractions


func _director() -> Director:
	return _office().get_node("Director") as Director


func _room() -> SupervisorRoom:
	return _office().get_node_or_null("SupervisorRoom") as SupervisorRoom


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _is_lead(peer: int) -> bool:
	return Roles.LEAD in _director().roles.get(peer, [])


func _ready() -> void:
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			_clear())


func _clear() -> void:
	call_kind = ""
	call_target = 0
	form_target = 0
	_question = {}
	_offer = []
	_form = {}
	closed.emit("")
	changed.emit()


func _process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or Session.state != Session.State.INVESTIGATION:
		return
	var now := Time.get_ticks_msec()
	if _director().clock_paused:
		call_until_ms += int(round(delta * 1000))
		form_until_ms += int(round(delta * 1000))
	elif call_kind != "" and now >= call_until_ms:
		_ignored()
	elif form_target != 0 and now >= form_until_ms:
		_end_form("form_expired")


# --- calls ------------------------------------------------------------------------------------------------

func host_call(kind: String, target: int) -> void:
	if call_kind != "":
		return
	var list: Array[Dictionary] = Barks.STATUS if kind == "status" else Barks.POINTLESS
	_question = list[randi_range(0, list.size() - 1)]
	_offer = []
	if kind == "status":
		# Always the reply he likes and the one he can't stand, plus one of the others.
		var mood: Dictionary = Pacing.MOODS[_dist().mood]
		var rest: Array = KINDS.filter(func(k: String) -> bool: return k != mood["likes"] and k != mood["hates"])
		_offer = [mood["likes"], mood["hates"], rest[randi_range(0, rest.size() - 1)]]
		_offer.shuffle()
	_dist().host_opened(kind, target)
	_c_call.rpc(kind, target, ASK_S * _director().lab_scale())
	_dist().host_bark(kind, target)
	if _room():
		_room().host_snap()


@rpc("authority", "call_local", "reliable")
func _c_call(kind: String, target: int, seconds: float) -> void:
	call_kind = kind
	call_target = target
	call_until_ms = Time.get_ticks_msec() + int(seconds * 1000)
	if kind == "":
		closed.emit("ask")
	else:
		Sfx.play_at(_office().get_node("Intercom") as Node3D, "ring", -6.0, 16.0, 1.4)
	changed.emit()


## May this player answer the call? A status update is the Lead's job; anything else is for whoever he named.
func may_answer(peer: int) -> bool:
	return call_kind != "" and not _director().is_ghost(peer) and (_is_lead(peer) if call_kind == "status" else peer == call_target)


func prompt(fixture: String, peer: int) -> String:
	if _director().is_ghost(peer):
		return "He can't hear ghosts. Lucky you."
	if fixture == "Intercom":
		if call_kind == "":
			return ""
		if may_answer(peer):
			return "[E] Answer the Supervisor"
		return "He wants %s" % ("the Lead Investigator" if call_kind == "status" else Net.display_name(call_target))
	if form_target == 0:
		return ""
	return "[E] Fill in %s form" % ("your" if form_target == peer else "%s's" % Net.display_name(form_target))


## Host: a press on the intercom or the form tray. False lets the fixture tell its joke.
func host_use(fixture: String, peer: int) -> bool:
	if _director().is_ghost(peer):
		return true
	if fixture == "Intercom":
		if call_kind == "":
			return false
		if may_answer(peer):
			var options: Array = _question["options"] if _offer.is_empty() else _offer.map(func(k: String) -> String: return _question[k])
			sent_log.append([peer, "question"])
			_c_ask.rpc_id(peer, _question["ask"], options)
		return true
	if form_target == 0:
		return false
	sent_log.append([peer, "form"])
	_c_form_open.rpc_id(peer, {"title": _form["title"], "line": _form_line(), "for": form_target})
	return true


@rpc("authority", "call_local", "reliable")
func _c_ask(question: String, options: Array) -> void:
	asked.emit(question, options)


@rpc("any_peer", "call_local", "reliable")
func request_answer(pick: int) -> void:
	if multiplayer.is_server():
		host_answer(_sender(), pick)


## Host: the reply. Returns the verdict: good, meh, bad or pointless ("" = refused).
func host_answer(peer: int, pick: int) -> String:
	if not may_answer(peer) or pick < 0 or pick > 2:
		return ""
	var kind := call_kind
	var said: String = _question["options"][pick] if _offer.is_empty() else _question[_offer[pick]]
	var mood: Dictionary = Pacing.MOODS[_dist().mood]
	last_verdict = "pointless"
	if kind == "status":
		last_verdict = "good" if _offer[pick] == mood["likes"] else "bad" if _offer[pick] == mood["hates"] else "meh"
	_dist().host_closed(kind)
	_c_call.rpc("", 0, 0.0)
	_c_said.rpc(peer, said)
	Activity.note(self, peer, "room")
	_after(peer, last_verdict)
	return last_verdict


func _after(peer: int, verdict: String) -> void:
	await get_tree().create_timer(1.6 * _director().lab_scale()).timeout
	if Session.state != Session.State.INVESTIGATION:
		return
	match verdict:
		"good":
			_dist().host_hush(HUSH_S)
			_dist().host_bark("status_good")
		"meh":
			_dist().host_bark("status_meh")
		"bad":
			if _room():
				_room().host_snap(1.8)
			_dist().host_bark("status_bad")
			host_form(peer, false)
		"pointless":
			_dist().host_bark("pointless_done")


func _ignored() -> void:
	var kind := call_kind
	var target := call_target
	_dist().host_closed(kind)
	_c_call.rpc("", 0, 0.0)
	last_verdict = "ignored"
	_dist().host_bark(kind + "_ignored")
	if kind == "status":
		host_form(target, false)


## What they told him, over their head, so the room can enjoy it.
@rpc("authority", "call_local", "reliable")
func _c_said(peer: int, text: String) -> void:
	var pl := Player.find(get_tree(), peer)
	if pl:
		pl.say(text)
	_director().toast.emit("%s, to the Supervisor: \"%s\"" % [Net.display_name(peer), text])


# --- forms ---------------------------------------------------------------------------------------------------

func host_form(target: int, bark: bool = true) -> void:
	if form_target != 0 or _director().roles.get(target, []).is_empty():
		return
	_form = {"title": Barks.FORM_NAMES[randi_range(0, Barks.FORM_NAMES.size() - 1)], "answer": []}
	for row: Dictionary in Barks.FORM_ROWS:
		(_form["answer"] as Array).append(randi_range(0, 2))
	_dist().host_opened("form", target)
	_c_form.rpc(target, FORM_S * _director().lab_scale())
	if bark:
		_dist().host_bark("form", target)


func printing_held(peer: int) -> bool:
	return form_target != 0 and form_target == peer


## The top line of the form says what goes in the boxes.
func _form_line() -> String:
	var picks: Array = []
	for i: int in 3:
		picks.append(Barks.FORM_ROWS[i]["options"][_form["answer"][i]])
	return "Complete in %s. File %s with the %s." % picks


@rpc("authority", "call_local", "reliable")
func _c_form(target: int, seconds: float) -> void:
	form_target = target
	form_until_ms = Time.get_ticks_msec() + int(seconds * 1000)
	if target == 0:
		closed.emit("form")
	else:
		Sfx.play_at(_office().get_node("FormTray") as Node3D, "stamp", 0.0)
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_form_open(info: Dictionary) -> void:
	form_opened.emit(info)


@rpc("any_peer", "call_local", "reliable")
func request_file(picks: Array) -> void:
	if multiplayer.is_server():
		host_file(_sender(), picks)


## Host: a filled-in form. Anyone on the case may do a colleague's paperwork. Returns true when it's accepted.
func host_file(peer: int, picks: Array) -> bool:
	if form_target == 0 or picks.size() != 3 or _director().is_ghost(peer):
		return false
	for i: int in 3:
		if not (picks[i] is int) or int(picks[i]) != int(_form["answer"][i]):
			_c_rejected.rpc_id(peer, i)
			return false
	Activity.note(self, peer, "room")
	_end_form("form_done")
	return true


func _end_form(bark: String) -> void:
	_dist().host_closed("form")
	_form = {}
	_c_form.rpc(0, 0.0)
	_dist().host_bark(bark)


@rpc("authority", "call_local", "reliable")
func _c_rejected(box: int) -> void:
	rejected.emit(box)


# --- P16 -------------------------------------------------------------------------------------------------------

func host_rekey(old: int, new: int) -> void:
	if call_target == old:
		_c_call.rpc(call_kind, new, maxf(0.0, (call_until_ms - Time.get_ticks_msec()) / 1000.0))
	if form_target == old:
		_c_form.rpc(new, maxf(0.0, (form_until_ms - Time.get_ticks_msec()) / 1000.0))


func host_sync_to(peer: int) -> void:
	var now := Time.get_ticks_msec()
	if call_kind != "":
		_c_call.rpc_id(peer, call_kind, call_target, maxf(0.0, (call_until_ms - now) / 1000.0))
	if form_target != 0:
		_c_form.rpc_id(peer, form_target, maxf(0.0, (form_until_ms - now) / 1000.0))
