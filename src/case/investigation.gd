class_name Investigation
extends Node
## Phase 3 host logic: private evidence (P3-01), paper budget + printer queue (P3-08),
## print compare and lab requests (P3-04), freebies (P3-09), accusation (P3-03) and scoring (P3-11).
## Clients only ever receive: their own roles' evidence (sanitized), paper counts, their own lab and
## compare results, the shuffled accusation labels (Lead only), and whatever gets printed (public).

signal evidence_changed
signal paper_changed
signal compare_result(evidence_id: String, suspect_index: int, match: bool)
signal lab_changed(evidence_id: String)
signal accusation_options_changed
signal final_answer(state: String, who_name: String, seconds: float)
signal printer_changed(queue: int)

const PRINT_SECONDS: float = 3.0
const FINAL_HOLD_SECONDS: float = 3.0
const MAX_THEORY_CHARS: int = 140
const PAPER_LINES: Array[String] = [
	"SUPERVISOR: Paper doesn't grow on trees. Well. It does. But not OUR trees.",
]

# --- replicated (per client) ---
var evidence: Array = []  # this peer's sanitized items
var paper: Dictionary = {}  # role -> sheets left (public)
var labs: Dictionary = {}  # evidence_id -> {"state": "idle"|"running"|"done", "until_ms": int}
var compares: Dictionary = {}  # evidence_id -> {suspect_index: bool}
var accusation_options: Dictionary = {}  # "who"|"how"|"why" -> [[token, label] x3] (Lead only)
var submitted: bool = false
var suspects: Array = []  # public suspect names, in briefing order

# --- host only ---
var sent_ids: Dictionary = {}  # peer -> [evidence ids] (autotest checks this)
var printed_count: int = 0
var _case: Dictionary = {}
var _roles: Dictionary = {}
var _by_id: Dictionary = {}
var _queue: Array = []  # [{data}]
var _print_busy_until: int = 0
var _lab_due: Dictionary = {}  # evidence_id -> ticks_msec
var _tokens: Dictionary = {}  # field -> {token: real id}
var _final: Dictionary = {}  # {peer, picks, until_ms}
var _rng := RandomNumberGenerator.new()
var _on_submit: Callable


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _office() -> Node:
	return get_parent()


# --- host: lifecycle ----------------------------------------------------------------

func host_begin(case_data: Dictionary, roles: Dictionary, on_submit: Callable) -> void:
	_rng.randomize()
	_case = case_data
	_roles = roles
	_on_submit = on_submit
	_by_id = {}
	for e: Dictionary in case_data["evidence"]:
		_by_id[e["id"]] = e
	_queue = []
	_lab_due = {}
	_lab_started_host = {}
	_final = {}
	printed_count = 0
	submitted = false
	paper = {}
	for r: String in Roles.ALL:
		paper[r] = Roles.PAPER_PER_ROLE
	_build_accusation()
	var names: Array = (case_data["suspects"] as Array).map(func(s: Dictionary) -> String: return s["name"])
	sent_ids = {}
	for peer: int in Net.players:
		var mine: Array = []
		var held: Array = roles.get(peer, [])
		for e: Dictionary in case_data["evidence"]:
			if e["role"] in held:
				mine.append(_sanitize(e))
		sent_ids[peer] = mine.map(func(e: Dictionary) -> String: return e["id"])
		var opts: Dictionary = _public_options() if Roles.LEAD in held else {}
		_c_begin.rpc_id(peer, mine, paper, names, opts)
	_spawn_freebies()


func host_end() -> void:
	_queue = []
	_lab_due = {}
	_final = {}
	_c_end.rpc()
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		n.queue_free()


func _sanitize(e: Dictionary) -> Dictionary:
	## Only what the player's own screen shows. Print matches stay on the host; lab results only after the lab.
	var out := {"id": e["id"], "role": e["role"], "tool": e["tool"], "kind": e["kind"], "title": e["title"], "body": e["body"]}
	if e.has("timestamp"):
		out["timestamp"] = e["timestamp"]
	if e["kind"] == "lab":
		out["body"] = "Sample bagged and labelled. Send it to the lab to get a result."
	return out


func _build_accusation() -> void:
	## P3-03: three fields x three options, shuffled per case, behind random tokens so neither the
	## display order nor the ids say anything (case files list the true method first).
	_tokens = {}
	var sources := {"who": [_case["suspects"], "name"], "how": [_case["methods"], "label"], "why": [_case["motives"], "label"]}
	var labels := {}
	for field: String in sources:
		var list: Array = (sources[field][0] as Array).duplicate()
		Roles._shuffle(list, _rng)
		_tokens[field] = {}
		labels[field] = []
		for item: Dictionary in list:
			var token := "%s%d" % [field.left(1), _rng.randi_range(1000, 9999)]
			while _tokens[field].has(token):
				token = "%s%d" % [field.left(1), _rng.randi_range(1000, 9999)]
			_tokens[field][token] = item["id"]
			labels[field].append([token, item[sources[field][1]]])
	_tokens["labels"] = labels


func _public_options() -> Dictionary:
	return _tokens.get("labels", {})


func _process(_delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or _case.is_empty():
		return
	var now := Time.get_ticks_msec()
	# Printer: one page at a time.
	if not _queue.is_empty() and now >= _print_busy_until:
		if _print_busy_until != 0:
			_eject(_queue.pop_front())
			_print_busy_until = 0 if _queue.is_empty() else now + int(PRINT_SECONDS * _director().lab_scale() * 1000)
		else:
			_print_busy_until = now + int(PRINT_SECONDS * _director().lab_scale() * 1000)
		_c_printer.rpc(_queue.size())
	# Labs.
	for eid: String in _lab_due.keys():
		if now >= int(_lab_due[eid]):
			_lab_due.erase(eid)
			var e: Dictionary = _by_id[eid]
			for peer: int in _roles:
				if e["role"] in _roles[peer]:
					_c_lab_done.rpc_id(peer, eid, e["body"])
			_enqueue(_sheet_data(e, true))  # lab results auto-print, free
	# Final answer hold.
	if not _final.is_empty() and now >= int(_final["until_ms"]):
		var f := _final
		_final = {}
		_submit(f["peer"], f["picks"])


# --- client requests ---------------------------------------------------------------

func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _active() -> bool:
	return multiplayer.is_server() and Session.state == Session.State.INVESTIGATION and not _case.is_empty()


@rpc("any_peer", "call_local", "reliable")
func request_print(evidence_id: String) -> void:
	if not _active():
		return
	var peer := _sender()
	var e: Dictionary = _by_id.get(evidence_id, {})
	if e.is_empty() or not (e["role"] in _roles.get(peer, [])):
		return  # can't print what you can't see
	if e["kind"] == "lab" and labs_done_host(evidence_id) == false:
		_c_toast.rpc_id(peer, "Nothing to print yet. Send the sample to the lab first.")
		return
	var role: String = e["role"]
	if int(paper[role]) <= 0:
		_c_toast.rpc_id(peer, PAPER_LINES[0])
		return
	paper[role] = int(paper[role]) - 1
	_c_paper.rpc(paper)
	_enqueue(_sheet_data(e, false))


@rpc("any_peer", "call_local", "reliable")
func request_theory(text: String) -> void:
	if not _active():
		return
	var peer := _sender()
	if not (Roles.LEAD in _roles.get(peer, [])):
		return
	text = text.strip_edges().replace("[", "(").replace("]", ")").substr(0, MAX_THEORY_CHARS)
	if text.is_empty():
		return
	_enqueue({"title": "THEORY", "text": text, "kind": "theory", "stamp": "", "eid": ""})  # theory cards print free


@rpc("any_peer", "call_local", "reliable")
func request_compare(evidence_id: String, suspect_index: int) -> void:
	if not _active():
		return
	var peer := _sender()
	var e: Dictionary = _by_id.get(evidence_id, {})
	if e.is_empty() or e["tool"] != "print_compare" or not (e["role"] in _roles.get(peer, [])):
		return
	var list: Array = _case["suspects"]
	if suspect_index < 0 or suspect_index >= list.size():
		return
	var match: bool = e.get("matches", "") == list[suspect_index]["id"]
	_c_compare.rpc_id(peer, evidence_id, suspect_index, match)


@rpc("any_peer", "call_local", "reliable")
func request_lab(evidence_id: String) -> void:
	if not _active():
		return
	var peer := _sender()
	var e: Dictionary = _by_id.get(evidence_id, {})
	if e.is_empty() or e["kind"] != "lab" or not (e["role"] in _roles.get(peer, [])) or _lab_due.has(evidence_id) or labs_done_host(evidence_id):
		return
	var secs: float = float(e.get("delay_s", 45)) * _director().lab_scale()
	_lab_due[evidence_id] = Time.get_ticks_msec() + int(secs * 1000)
	_lab_started_host[evidence_id] = true
	for p: int in _roles:
		if e["role"] in _roles[p]:
			_c_lab_started.rpc_id(p, evidence_id, secs)


var _lab_started_host: Dictionary = {}


func labs_done_host(evidence_id: String) -> bool:
	return _lab_started_host.has(evidence_id) and not _lab_due.has(evidence_id)


@rpc("any_peer", "call_local", "reliable")
func request_final(picks: Dictionary) -> void:
	## Lead starts holding "submit": everyone sees FINAL ANSWER? for 3 s; letting go cancels.
	if not _active() or submitted:
		return
	var peer := _sender()
	if not (Roles.LEAD in _roles.get(peer, [])):
		return
	for field: String in ["who", "how", "why"]:
		if not (_tokens[field] as Dictionary).has(str(picks.get(field, ""))):
			return
	_final = {"peer": peer, "picks": picks, "until_ms": Time.get_ticks_msec() + int(FINAL_HOLD_SECONDS * 1000)}
	_c_final.rpc("start", Net.display_name(peer), FINAL_HOLD_SECONDS)


@rpc("any_peer", "call_local", "reliable")
func request_final_cancel() -> void:
	if not _active() or _final.is_empty() or _final["peer"] != _sender():
		return
	_final = {}
	_c_final.rpc("cancel", Net.display_name(_sender()), 0.0)


func _submit(peer: int, picks: Dictionary) -> void:
	if submitted:
		return
	submitted = true
	var sol: Dictionary = _case["solution"]
	var correct := {
		"who": _tokens["who"][picks["who"]] == sol["who"],
		"how": _tokens["how"][picks["how"]] == sol["how"],
		"why": _tokens["why"][picks["why"]] == sol["why"],
	}
	var chosen := {}
	for field: String in ["who", "how", "why"]:
		for pair: Array in _tokens["labels"][field]:
			if pair[0] == picks[field]:
				chosen[field] = pair[1]
	_c_final.rpc("done", Net.display_name(peer), 0.0)
	_on_submit.call(correct, chosen)


## P3-11: score per design section 11. Board key links arrive with Phase 4 (0 for now).
func score(solved: bool, seconds_left: float, seconds_total: float) -> Dictionary:
	var left := 0
	for r: String in paper:
		left += int(paper[r])
	var parts := {
		"solved": 60 if solved else 0,
		"links": 0,
		"time": int(round(15.0 * clampf(seconds_left / maxf(1.0, seconds_total), 0.0, 1.0))),
		"paper": mini(10, left * 2),
	}
	var total := 0
	for k: String in parts:
		total += int(parts[k])
	parts["total"] = total
	return parts


# --- printer + sheets (P3-07/08/09) ---------------------------------------------------------

func _sheet_data(e: Dictionary, lab_result: bool) -> Dictionary:
	return {
		"title": e["title"], "text": e["body"], "kind": e["kind"], "stamp": e.get("timestamp", ""),
		"eid": e["id"], "role": Roles.NAMES[e["role"]] if not lab_result else "Lab result",
	}


func _enqueue(data: Dictionary) -> void:
	_queue.append(data)
	_c_printer.rpc(_queue.size())


func _eject(data: Dictionary) -> void:
	var printer := _office().get_node("Printer") as Node3D
	var pos := printer.global_position + Vector3(-0.1, 0.62, 0.5)
	spawn_sheet(data, pos, Vector3(0, 0.5, 1.6))


func spawn_sheet(data: Dictionary, pos: Vector3, impulse: Vector3) -> void:
	printed_count += 1
	var d := data.duplicate()
	d["name"] = "Sheet%d" % printed_count
	d["pos"] = pos
	d["vel"] = impulse
	(_office().get_node("SheetSpawner") as MultiplayerSpawner).spawn(d)


func _spawn_freebies() -> void:
	## P3-09: victim card, 3 suspect mugshots and a location card wait on the island.
	var b: Dictionary = _case["briefing"]
	var cards: Array = [{"title": "VICTIM", "text": b["victim"], "kind": "freebie", "stamp": b["time_window"], "eid": "", "role": "Briefing"}]
	for s: Dictionary in _case["suspects"]:
		cards.append({"title": "SUSPECT: %s" % s["name"], "text": "%s\n%s" % [s["occupation"], s["look"]], "kind": "mugshot", "stamp": s.get("id_tag", ""), "eid": "", "role": "Briefing"})
	cards.append({"title": "LOCATION", "text": b["location"], "kind": "freebie", "stamp": "", "eid": "", "role": "Briefing"})
	for i: int in cards.size():
		spawn_sheet(cards[i], Vector3(-1.2 + i * 0.48, 1.05, 0.35), Vector3.ZERO)


# --- host -> client -------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_begin(items: Array, p: Dictionary, names: Array, options: Dictionary) -> void:
	evidence = items
	paper = p
	suspects = names
	accusation_options = options
	labs = {}
	compares = {}
	submitted = false
	evidence_changed.emit()
	paper_changed.emit()
	accusation_options_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_end() -> void:
	evidence = []
	accusation_options = {}
	labs = {}
	compares = {}
	evidence_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_paper(p: Dictionary) -> void:
	paper = p
	paper_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_printer(queue: int) -> void:
	printer_changed.emit(queue)


@rpc("authority", "call_local", "reliable")
func _c_toast(text: String) -> void:
	_director().toast.emit(text)


@rpc("authority", "call_local", "reliable")
func _c_compare(evidence_id: String, idx: int, match: bool) -> void:
	if not compares.has(evidence_id):
		compares[evidence_id] = {}
	compares[evidence_id][idx] = match
	compare_result.emit(evidence_id, idx, match)


@rpc("authority", "call_local", "reliable")
func _c_lab_started(evidence_id: String, seconds: float) -> void:
	labs[evidence_id] = {"state": "running", "until_ms": Time.get_ticks_msec() + int(seconds * 1000)}
	lab_changed.emit(evidence_id)


@rpc("authority", "call_local", "reliable")
func _c_lab_done(evidence_id: String, body: String) -> void:
	labs[evidence_id] = {"state": "done", "until_ms": 0}
	for e: Dictionary in evidence:
		if e["id"] == evidence_id:
			e["body"] = body
	lab_changed.emit(evidence_id)


@rpc("authority", "call_local", "reliable")
func _c_final(state: String, who_name: String, seconds: float) -> void:
	if state == "done":
		submitted = true
	final_answer.emit(state, who_name, seconds)
