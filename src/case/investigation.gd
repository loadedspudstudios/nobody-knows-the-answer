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
signal taped_changed
signal final_answer(state: String, who_name: String, seconds: float)
signal printer_changed(queue: int)
signal digs_changed
signal tasks_changed
signal dig_result(dig_id: String, index: int, reply: String)

const PRINT_SECONDS: float = 3.0
const FINAL_HOLD_SECONDS: float = 3.0
const BAG_SECONDS: float = 1.5  # P24-03: a department's own label printer is quicker than the big one
const MAX_THEORY_CHARS: int = 140
const CHANCES: Array[String] = ["Had a way in", "Was there", "No alibi"]  # P26-08
const PAPER_LINES: Array[String] = [
	"SUPERVISOR: Paper doesn't grow on trees. Well. It does. But not OUR trees.",
]

# --- replicated (per client) ---
var evidence: Array = []  # this peer's sanitized items
var paper: Dictionary = {}  # role -> sheets left (public)
var labs: Dictionary = {}  # evidence_id -> {"state": "idle"|"running"|"done", "until_ms": int}
var compares: Dictionary = {}  # evidence_id -> {suspect_index: bool}
var accusation_options: Dictionary = {}  # "who"|"how"|"why" -> [[token, label] x3, or x2 where the drawer strikes one out] (Lead only)
var taped: Array[String] = []  # P34-01: which of who, how and why hang on the Supervisor's window (everybody sees that)
var taped_picks: Dictionary = {}  # field -> token, what those papers say (Lead only)
var submitted: bool = false
var suspects: Array = []  # public suspect names, in briefing order
var digs: Array = []  # P3B: this peer's open minigames, sanitized (labels only, never replies or unlocks)
var tasks: Array = []  # P33-18: what this player was dealt: [{title, role, parts}]
var waiting: Array = []  # P24-06: tasks of mine that need a teammate's find first: [{id, role, tool, needs, ask}]
var dig_state: Dictionary = {}  # dig_id -> {"replies": {index: reply}, "lock_until_ms": int, "done": bool}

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
var _taped: Dictionary = {}  # P34-01: field -> token
var _final: Dictionary = {}  # {peer, picks, until_ms}
var _rng := RandomNumberGenerator.new()
var _on_submit: Callable
var submitted_by: int = 0  # P21-01: who filed the accusation (0 = nobody did)
var _digs_by_id: Dictionary = {}
var _dig_host: Dictionary = {}  # dig_id -> {"used": {index: true}, "lock_ms": int, "done": bool, "solved": bool, "open": bool}
var _unlocked: Dictionary = {}  # evidence_id -> true once a hidden item has been earned
var _unlock_due: Dictionary = {}  # evidence_id -> [ticks_msec, print?]
var _printed: Dictionary = {}  # P14-02: evidence_id -> true once it went through the printer
var _packed: Dictionary = {}  # P27-05: evidence_id -> who packed it first
var _hung: Dictionary = {}  # P27-05: evidence_id -> who pinned it first
var _numbers: Dictionary = {}  # P24-01: evidence_id -> its number in this case, given when it is first packed
var _chains: Dictionary = {}  # P24-06: chain id -> chain, straight from the case file
var _chain_of_dig: Dictionary = {}  # dig_id -> chain
var _chain_of_item: Dictionary = {}  # evidence_id -> the chain it came out of
var _bag_busy_until: int = 0
var _signed: Dictionary = {}  # P26-02: evidence_id -> how sure the witness was when they signed
var _checks: Dictionary = {}  # P26-04: evidence_id -> what came of asking a teammate whether it's true
var _compares_host: Dictionary = {}  # P16-02: evidence_id -> {suspect_index: bool}, so a rejoiner keeps their results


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
	_taped = {}
	printed_count = 0
	submitted = false
	submitted_by = 0
	paper = {}
	for r: String in Roles.ALL:
		paper[r] = _director().paper_max()
	_build_accusation()
	_digs_by_id = {}
	_dig_host = {}
	_unlocked = {}
	_unlock_due = {}
	_printed = {}
	_compares_host = {}
	_signed = {}
	_checks = {}
	_numbers = {}
	_packed = {}
	_hung = {}
	_bag_busy_until = 0
	_print_busy_until = 0
	_chains = {}
	_chain_of_dig = {}
	_chain_of_item = {}
	for ch: Dictionary in case_data.get("chains", []):
		_chains[ch["id"]] = ch
		_chain_of_dig[ch["to"]["dig"]] = ch
		_chain_of_item[ch["result"]] = ch
	for g: Dictionary in case_data.get("digs", []):
		_digs_by_id[g["id"]] = g
		_dig_host[g["id"]] = {"ordered": false, "used": {}, "lock_ms": 0, "done": false, "solved": false, "open": _starts_open(g)}
	var names: Array = (case_data["suspects"] as Array).map(func(s: Dictionary) -> String: return s["name"])
	sent_ids = {}
	for peer: int in Net.players:
		var mine: Array = []
		var held: Array = roles.get(peer, [])
		for e: Dictionary in case_data["evidence"]:
			if e["role"] in held and not e.get("hidden", false):
				mine.append(_sanitize(e))
		sent_ids[peer] = mine.map(func(e: Dictionary) -> String: return e["id"])
		var opts: Dictionary = _public_options() if Roles.LEAD in held else {}
		var my_digs: Array = []
		for g: Dictionary in case_data.get("digs", []):
			if g["role"] in held and _dig_host[g["id"]]["open"]:
				my_digs.append(_sanitize_dig(g))
		_c_begin.rpc_id(peer, mine, paper, names, opts, my_digs, _waiting_for(held))
		_c_tasks.rpc_id(peer, _tasks_for(held))
	_spawn_freebies()
	var board := board_node()
	if board:
		board.host_begin(case_data)
		_hang_handed(board)


## P33-19: a small team finds a few of the clues it was handed on the board already, so there are fewer slots to fill.
## Which ones is up to the seed, never to what they are worth.
func _hang_handed(board: InvestigationBoard) -> void:
	if _case.has("hung"):  # P34-08: part of the proof hangs already, so a small team has less to find
		for eid: String in _case["hung"]:
			_hang(board, _by_id[eid])
		return
	var left := InvestigationBoard.seats - maxi(1, _roles.size() - 1)  # 2 players: all but one of each, 3 players: all but two
	if int(_case.get("team", 0)) == 0 or left <= 0:
		return
	var r := CaseVariation.Roll.new(int(_case["variant"]["seed"]) + 31)
	for slot: String in InvestigationBoard.SLOTS:
		var mine := (_case["evidence"] as Array).filter(func(e: Dictionary) -> bool: return e.get("handed", false) and e.get("slot", "") == slot)
		for i: int in r.order(mine.size()).slice(0, left):
			_hang(board, mine[i])


func _hang(board: InvestigationBoard, e: Dictionary) -> void:
	_printed[e["id"]] = true
	var d := _sheet_data(e, false)
	d["no"] = int(_numbers.get_or_add(e["id"], _numbers.size() + 1))
	board.host_hang(d, InvestigationBoard.slot_rect(str(e["slot"])).get_center())


func _starts_open(g: Dictionary) -> bool:
	return str(g.get("requires", "")) == "" and str(g.get("after_inconclusive", "")) == "" and not _chain_of_dig.has(g["id"])


## P24-06: what these roles could do if a teammate found the right thing. Says who to talk to, never what about.
func _waiting_for(held: Array) -> Array:
	var out: Array = []
	for ch: Dictionary in _chains.values():
		if ch["to"]["role"] in held and not _dig_host[ch["to"]["dig"]]["open"]:
			out.append({"id": ch["id"], "role": ch["to"]["role"], "tool": _digs_by_id[ch["to"]["dig"]]["tool"], "needs": ch["from"]["role"], "ask": ch["ask"]})
	return out


## P33-18: the set these roles were dealt. A task that needs a teammate first is called by what it asks.
func _tasks_for(held: Array) -> Array:
	var all := CaseDealer.tasks_of(_case)
	var out: Array = []
	for id: String in all:
		if not all[id]["role"] in held:
			continue
		var title := ""
		var named: String = all[id]["parts"][-1] if id.begins_with("J") else id  # a job that starts with looking for someone
		for x: Dictionary in _case["digs"] + _case["jobs"]:
			if x["id"] == named:
				title = x["title"]
		out.append({"title": _chain_of_dig[id]["ask"] if _chain_of_dig.has(id) else title, "role": all[id]["role"], "parts": all[id]["parts"]})
	return out


## This player's own set, as [{title, done}].
func my_tasks() -> Array:
	var work := Casework.of(self)
	return tasks.map(func(t: Dictionary) -> Dictionary:
		var done := false
		for i: int in (t["parts"] as Array).size():
			var id: String = t["parts"][i]
			var job := work.mine(id)
			var here := not job.is_empty() or digs.any(func(g: Dictionary) -> bool: return g["id"] == id)
			var ok: bool = job.get("done", false) if not job.is_empty() else dig_state.get(id, {}).get("done", false)
			if i == 0:
				done = here and ok
			elif here:
				done = done and ok
		var where := ""  # P33-23: the next bit of it, if that isn't on the computer
		for x: Dictionary in digs + work.jobs:
			if x["id"] in t["parts"] and not (x["done"] if x.has("done") else dig_state.get(x["id"], {}).get("done", false)):
				where = MiniGames.where_of(x) if where == "" else where
		return {"title": t["title"], "role": t["role"], "done": done, "where": where})


## P33-21, host: how many of these roles' tasks are done, and how many they were dealt, for the playtest log.
func host_tasks(held: Array) -> Array:
	var work := Casework.of(self)
	var mine := _tasks_for(held)
	var finished := mine.filter(func(t: Dictionary) -> bool:
		var id: String = t["parts"][0]
		if not _dig_host.has(id):
			return work.host_state(id).get("done", false)
		return _dig_host[id]["solved"] or (_dig_host[id]["done"] and (t["parts"] as Array).size() == 1))  # a smudge isn't it yet
	return [finished.size(), mine.size()]


## P34-13, for the playtest log: how many clues of the proof the team has, of how many. A case with one culprit has none.
func host_proof() -> Array:
	if not _case.has("ending"):
		return [0, 0]
	var need := CaseEndings.needed(_case)
	return [need.filter(func(id: String) -> bool: return _visible(_by_id[id])).size(), need.size()]


func board_node() -> InvestigationBoard:
	return _office().get_node_or_null("InvestigationBoard") as InvestigationBoard


func host_end() -> void:
	_queue = []
	_lab_due = {}
	_unlock_due = {}
	_final = {}
	_c_end.rpc()
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		n.queue_free()


func _sanitize(e: Dictionary) -> Dictionary:
	## Only what the player's own screen shows. Print matches stay on the host; lab results only after the lab.
	var out := {"id": e["id"], "role": e["role"], "tool": e["tool"], "kind": e["kind"], "title": e["title"], "body": e["body"], "type": EvidenceType.of(e)}
	if e.has("timestamp"):
		out["timestamp"] = e["timestamp"]
	if e.has("slot"):
		out["slot"] = e["slot"]  # P33-19: WHO, HOW or WHY, in big letters on it
	if e.get("handed", false):
		out["handed"] = true  # P33-18
	if e.has("model"):
		out["model"] = e["model"]  # P29-05: which evidence model illustrates it
	if e.has("confidence") and _matched(e) != "":
		out["confidence"] = e["confidence"]  # P25-03
	if e["kind"] == "lab" and not labs_done_host(e["id"]):
		out["body"] = "Sample bagged and labelled. Send it to the lab to get a result."
	else:
		out["pin"] = e.get("pin", {})  # P24-03: the packing screen shows the thing itself
	if out["type"] == EvidenceType.STATEMENT and e["role"] == Roles.FIELD:
		out["state"] = _state(e, "")  # P26-04
	return out


func _sanitize_dig(g: Dictionary) -> Dictionary:
	## P3B: a minigame as the player sees it. Replies, unlock targets and timings stay on the host.
	var opts: Array = []
	for o: Dictionary in g["options"] if not MiniGames.KIND_OF.has(g["action"]) else []:  # P33: those are dealt by MiniGames
		var po := {"label": o["label"]}
		if o.has("pos"):
			po["pos"] = o["pos"]
		if o.has("at"):
			po["at"] = o["at"]  # P29-05: the same spot on the 3D model
		for k: String in ["card", "cam", "copy", "from", "to"]:  # P20-02: what the signature minigames draw
			if o.has(k):
				po[k] = o[k]
		opts.append(po)
	var out := {
		"id": g["id"], "role": g["role"], "tool": g["tool"], "action": g["action"], "title": g["title"],
		"prompt": g.get("prompt", ""), "repeat": g.get("repeat", false), "options": opts, "model": g.get("model", ""),
	}
	for k: String in ["stops", "clues"]:  # P20-02: the sightings, not their order
		if g.has(k):
			out[k] = g[k]
	return out


func _visible(e: Dictionary) -> bool:
	return not e.get("hidden", false) or _unlocked.has(e["id"])


func _holders(role: String) -> Array:
	var out: Array = []
	for peer: int in _roles:
		if role in _roles[peer] and Net.players.has(peer):
			out.append(peer)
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
		if field in _director().tier()["strike"]:  # P32-02: the easy drawers come with a wrong answer already gone
			list.erase(list.filter(func(x: Dictionary) -> bool: return x["id"] != _case["solution"][field])[0])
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
	var dist := _distractions()
	if dist and dist.printer_jammed():
		pass  # P5-02: nothing prints until someone clears the jam
	elif now >= _print_busy_until:
		var next := _next_out(false)
		if next >= 0:
			if _print_busy_until != 0:
				_eject(_queue.pop_at(next))
				next = _next_out(false)
			_print_busy_until = 0 if next < 0 else now + int(PRINT_SECONDS * _director().lab_scale() * 1000)
			if next >= 0:
				_c_printing.rpc()
			_c_printer.rpc(_queue.size())
	# P24-03: real things come out at the label printer on their department's own desk, jam or no jam.
	if now >= _bag_busy_until:
		var bag := _next_out(true)
		if bag >= 0:
			if _bag_busy_until != 0:
				_bag_out(_queue.pop_at(bag))
				bag = _next_out(true)
			_bag_busy_until = 0 if bag < 0 else now + int(BAG_SECONDS * _director().lab_scale() * 1000)
			_c_printer.rpc(_queue.size())
	# Labs.
	for eid: String in _lab_due.keys():
		if now >= int(_lab_due[eid]):
			_lab_due.erase(eid)
			var e: Dictionary = _by_id[eid]
			for peer: int in _holders(e["role"]):
				_c_lab_done.rpc_id(peer, eid, e["body"], e.get("pin", {}))
			_enqueue(_sheet_data(e, true))  # lab results auto-print, free
	# P3B: delayed unlocks (lab tests, warrants).
	for eid: String in _unlock_due.keys():
		if now >= int(_unlock_due[eid][0]):
			var auto_print: bool = _unlock_due[eid][1]
			_unlock_due.erase(eid)
			_unlock(eid, auto_print)
	# Final answer hold.
	if not _final.is_empty() and now >= int(_final["until_ms"]):
		var f := _final
		_final = {}
		_submit(f["peer"], f["picks"])


## The first thing waiting for the big printer, or for a label printer (-1: nothing).
func _next_out(sample: bool) -> int:
	for i: int in _queue.size():
		if (EvidenceType.of_sheet(_queue[i]) == EvidenceType.SAMPLE) == sample:
			return i
	return -1


# --- client requests ---------------------------------------------------------------

func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _active() -> bool:
	return multiplayer.is_server() and Session.state == Session.State.INVESTIGATION and not _case.is_empty()


func _distractions() -> Distractions:
	return _office().get_node_or_null("Distractions") as Distractions


func _open() -> bool:
	## Station requests: refused while a Fire Drill has the stations locked (P5-04). Tell whoever asked.
	if not _active():
		return false
	var d := _distractions()
	if d and d.stations_locked():
		var dark := Time.get_ticks_msec() >= d.lock_until_ms
		_c_toast.rpc_id(_sender(), "The power's out. Give it a moment." if dark else "Stations are locked for the fire drill. Everybody out!")
		return false
	return true


## P33-23: may this player use what stands on their desk right now?
func stations_open(peer: int) -> bool:
	var d := _distractions()
	if d and d.stations_locked():
		_c_toast.rpc_id(peer, "Not now. Get out first." if d.drill_until_ms > Time.get_ticks_msec() else "Not yet. Give it a moment.")
		return false
	return _active()


func _station_ok(role: String) -> bool:
	## P19-05: nothing works at a station whose computer has crashed.
	var i := _office().get_node_or_null("Interruptions") as Interruptions
	if i and i.crashed.has(role):
		_c_toast.rpc_id(_sender(), "%s has crashed. Hold [E] at the computer to reboot it, or fetch IT." % Roles.STATIONS[role])
		return false
	return true


@rpc("any_peer", "call_local", "reliable")
func request_print(evidence_id: String) -> void:
	if _open():
		host_print(_sender(), evidence_id, "")


func was_printed(evidence_id: String) -> bool:
	return _printed.has(evidence_id)


## Prints one of this player's items for 1 sheet of the role's paper. `note` goes in the sheet footer
## (P14-03: "for Bob" when the print answers a request slip). Returns false if nothing printed.
func host_print(peer: int, evidence_id: String, note: String) -> bool:
	if not _open():
		return false
	var e: Dictionary = _by_id.get(evidence_id, {})
	if e.is_empty() or not (e["role"] in _roles.get(peer, [])) or not _visible(e):
		return false  # can't print what you can't see
	var calls := _office().get_node_or_null("SupervisorCalls") as SupervisorCalls
	if calls and calls.printing_held(peer):
		_c_toast.rpc_id(peer, "Your printing is on hold until your form is filed at the front desk.")
		return false
	if not _station_ok(e["role"]):
		return false
	if e["kind"] == "lab" and labs_done_host(evidence_id) == false:
		_c_toast.rpc_id(peer, "Nothing to print yet. Send the sample to the lab first.")
		return false
	var role: String = e["role"]
	if int(paper[role]) <= 0:
		_c_toast.rpc_id(peer, PAPER_LINES[0])
		return false
	paper[role] = int(paper[role]) - 1
	_c_paper.rpc(paper)
	var sheet := _sheet_data(e, false)
	sheet["pby"] = Net.display_name(peer)  # P15-01
	sheet["label"]["by"] = Net.display_name(peer)
	if note != "":
		sheet["role"] = "%s, %s" % [sheet["role"], note]
	_packed.get_or_add(evidence_id, Net.display_name(peer))  # P27-05
	_enqueue(sheet)
	Activity.note(self, peer, "print")
	var leads := _office().get_node_or_null("Leads") as Leads
	if leads:
		leads.host_packed(peer, evidence_id)  # P24-05
	var dist := _distractions()
	if dist and int(paper[role]) == 1:
		dist.host_intercom("One sheet left for the %s. Paper doesn't grow on trees. Well, it does. But not in here." % Roles.NAMES[role])
	elif dist and int(paper[role]) == 0:
		dist.host_intercom("The %s is out of paper. Out. Zero. I am not ordering more." % Roles.NAMES[role])
	return true


@rpc("any_peer", "call_local", "reliable")
func request_theory(text: String) -> void:
	if not _open():
		return
	var peer := _sender()
	if not (Roles.LEAD in _roles.get(peer, [])) or not _station_ok(Roles.LEAD):
		return
	text = text.strip_edges().replace("[", "(").replace("]", ")").substr(0, MAX_THEORY_CHARS)
	if text.is_empty():
		return
	_enqueue({"title": "THEORY", "text": text, "kind": "theory", "stamp": "", "eid": "", "pby": Net.display_name(peer)})  # theory cards print free
	Activity.note(self, peer, "theory")


## P26-08: somebody who could have done it, and why the Lead thinks so.
@rpc("any_peer", "call_local", "reliable")
func request_chance(suspect: int, reason: int) -> void:
	if _open():
		host_chance(_sender(), suspect, reason)


func host_chance(peer: int, suspect: int, reason: int) -> bool:
	var list: Array = _case["suspects"]
	if not _may_card(peer) or suspect < 0 or suspect >= list.size() or reason < 0 or reason >= CHANCES.size():
		return false
	var s: Dictionary = list[suspect]
	_card(peer, EvidenceType.CHANCE, "%s.\n%s." % [s["name"], CHANCES[reason]], {"piece": "chance", "big": str(s["name"]).to_upper(), "fact": CHANCES[reason]}, {"mug": s.get("mug", {})})
	return true


func _may_card(peer: int) -> bool:
	return _active() and Roles.LEAD in _roles.get(peer, []) and _station_ok(Roles.LEAD)


func _card(peer: int, type: String, text: String, pin: Dictionary, more: Dictionary = {}) -> void:
	_enqueue({"title": EvidenceType.NAMES[type], "text": text, "kind": type, "type": type, "stamp": "", "eid": "", "role": Roles.NAMES[Roles.LEAD],
		"pby": Net.display_name(peer), "pin": pin}.merged(more))
	Activity.note(self, peer, "theory")


## P26-04: Field wants to know whether one line of a statement is true. It goes to Intelligence or Forensics as a slip.
@rpc("any_peer", "call_local", "reliable")
func request_check(evidence_id: String, line: int, to_role: String) -> void:
	if _open():
		host_check(_sender(), evidence_id, line, to_role)


func host_check(peer: int, evidence_id: String, line: int, to_role: String) -> bool:
	var e: Dictionary = _by_id.get(evidence_id, {})
	if e.is_empty() or e["role"] != Roles.FIELD or EvidenceType.of(e) != EvidenceType.STATEMENT or not (e["role"] in _roles.get(peer, [])) or not _visible(e):
		return false
	var lines := lines_of(e["body"])
	if line < 0 or line >= lines.size() or not (to_role in [Roles.INTEL, Roles.FORENSIC]) or str(_checks.get(evidence_id, "")) in [EvidenceType.CHECKING] or not _station_ok(e["role"]):
		return false
	var leads := _office().get_node("Leads") as Leads
	if leads.host_check_slip(peer, evidence_id, lines[line], to_role) == "":
		return false
	_set_check(evidence_id, EvidenceType.CHECKING)
	return true


## A teammate answered: with a page of theirs, or with nothing.
func host_checked(evidence_id: String, with: String) -> void:
	_set_check(evidence_id, EvidenceType.NO_CHECK if with == "" else "%s: #%d" % [EvidenceType.CHECKED, int(_numbers.get(with, 0))])


func _set_check(evidence_id: String, state: String) -> void:
	_checks[evidence_id] = state
	_push_state(evidence_id)


func host_signed(evidence_id: String, sure: String) -> void:
	_signed[evidence_id] = sure


func _push_state(evidence_id: String) -> void:
	var e: Dictionary = _by_id[evidence_id]
	for p: int in _holders(e["role"]):
		_c_state.rpc_id(p, evidence_id, _state(e, ""))


func _state(e: Dictionary, who: String) -> String:
	return EvidenceType.state_of(e.merged({"chain": true}) if _chain_of_item.has(e["id"]) else e, _compares_host.get(e["id"], {}), who, str(_signed.get(e["id"], "")), str(_checks.get(e["id"], "")))


## What somebody said, in at most three pieces, each one a thing you could check.
static func lines_of(body: String) -> PackedStringArray:
	var all: PackedStringArray = []
	var join := false  # "Mr." doesn't end a sentence
	for m: RegExMatch in RegEx.create_from_string("[^.!?\n]+[.!?'\"”]*").search_all(body):
		var t := m.get_string().strip_edges()
		if join and not all.is_empty():
			all[-1] += " " + t
		elif t.length() > 2:
			all.append(t)
		join = ["Mr.", "Mrs.", "Ms.", "Dr.", "No.", "St."].any(func(s: String) -> bool: return t.ends_with(s))
	var by_size := Array(all)
	by_size.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var keep := by_size.slice(0, 3)
	return PackedStringArray(Array(all).filter(func(t: String) -> bool: return t in keep).slice(0, 3))


@rpc("any_peer", "call_local", "reliable")
func request_compare(evidence_id: String, suspect_index: int) -> void:
	if not _open():
		return
	var peer := _sender()
	var e: Dictionary = _by_id.get(evidence_id, {})
	if e.is_empty() or e["tool"] != "print_compare" or not (e["role"] in _roles.get(peer, [])) or not _visible(e) or not _station_ok(e["role"]):
		return
	var list: Array = _case["suspects"]
	if suspect_index < 0 or suspect_index >= list.size():
		return
	var match: bool = e.get("matches", "") == list[suspect_index]["id"]
	(_compares_host.get_or_add(evidence_id, {}) as Dictionary)[suspect_index] = match
	_c_compare.rpc_id(peer, evidence_id, suspect_index, match)
	Activity.note(self, peer, "compare")


@rpc("any_peer", "call_local", "reliable")
func request_lab(evidence_id: String) -> void:
	if not _open():
		return
	var peer := _sender()
	var e: Dictionary = _by_id.get(evidence_id, {})
	if e.is_empty() or e["kind"] != "lab" or not (e["role"] in _roles.get(peer, [])) or not _visible(e) or _lab_due.has(evidence_id) or labs_done_host(evidence_id) or not _station_ok(e["role"]):
		return
	var secs: float = float(e.get("delay_s", 45)) * _director().wait_scale()
	_lab_due[evidence_id] = Time.get_ticks_msec() + int(secs * 1000)
	_lab_started_host[evidence_id] = true
	Activity.note(self, peer, "lab")
	for p: int in _holders(e["role"]):
		_c_lab_started.rpc_id(p, evidence_id, secs)


var _lab_started_host: Dictionary = {}


func labs_done_host(evidence_id: String) -> bool:
	return _lab_started_host.has(evidence_id) and not _lab_due.has(evidence_id)


## P3B-01: one pick in a minigame. Picks are one at a time per dig; a wrong pick can lock the dig for a
## few seconds (retry_s), the right one unlocks a hidden item (maybe after delay_s) and opens any follow-up dig.
@rpc("any_peer", "call_local", "reliable")
func request_dig(dig_id: String, index: int) -> void:
	if not _open():
		return
	var peer := _sender()
	var g: Dictionary = _digs_by_id.get(dig_id, {})
	if g.is_empty() or MiniGames.KIND_OF.has(g["action"]) or not (g["role"] in _roles.get(peer, [])) or not _station_ok(g["role"]):
		return
	_dig(peer, g, index)


## P33: a mini game was won, or ended with a result that proves nothing (false if this dig has none of those).
func host_game_over(dig_id: String, won: bool) -> bool:
	var g: Dictionary = _digs_by_id[dig_id]
	if won and g["action"] in ["phone", "travel", "timeline"]:  # the line is open, the map has its times, the gap has a question for everybody
		for i: int in (g["options"] as Array).size():
			_dig(0, g, i)
		return true
	for i: int in (g["options"] as Array).size():
		var o: Dictionary = g["options"][i]
		if (won and (o.has("unlocks") or o.get("next", false))) or (not won and o.has("inconclusive")):
			_dig(0, g, i)
			return true
	return false


func dig_open(dig_id: String) -> bool:
	return (_dig_host.get(dig_id, {}) as Dictionary).get("open", false)


func _dig(peer: int, g: Dictionary, index: int) -> void:
	var dig_id: String = g["id"]
	var st: Dictionary = _dig_host[dig_id]
	var options: Array = g["options"]
	if not st["open"] or st["done"] or index < 0 or index >= options.size():
		return
	if g.has("stops") and not st["ordered"]:
		return  # P20-02: the trail has to make sense before anyone can say where it ends
	var repeat: bool = g.get("repeat", false) and not MiniGames.KIND_OF.has(g["action"])
	if st["used"].has(index) and not repeat:
		return
	var now := Time.get_ticks_msec()
	if now < int(st["lock_ms"]):
		if peer != 0:
			_c_toast.rpc_id(peer, "Hang on, that's still going. %ds." % ceili((int(st["lock_ms"]) - now) / 1000.0))
		return
	st["used"][index] = true
	if peer != 0:
		Activity.note(self, peer, "dig")
	var o: Dictionary = options[index]
	var scale := _director().wait_scale() * Assist.factor(self, "station:" + str(g["role"]))  # P14-04: a helper halves the waits
	var lock_s := 0.0
	var unlocks: String = str(o.get("unlocks", ""))
	if unlocks != "" and _by_id.has(unlocks) and not _unlocked.has(unlocks) and not _unlock_due.has(unlocks):
		var delay := float(o.get("delay_s", 0.0)) * scale
		if delay <= 0.0:
			_unlock(unlocks, o.get("print", false))
		else:
			_unlock_due[unlocks] = [now + int(delay * 1000), o.get("print", false)]
		st["solved"] = true
		st["done"] = true
	elif str(o.get("inconclusive", "")) != "":
		# P24-04: a real result that proves nothing. This way is closed; the follow-up test is open instead.
		_unlock(str(o["inconclusive"]), true)
		st["done"] = true
	elif o.get("next", false):
		st["solved"] = true  # follow-the-money hop: opens the next dig
		st["done"] = true
	elif g.get("single", false):
		st["done"] = true
	else:
		lock_s = float(o.get("retry_s", 0.0)) * scale
		st["lock_ms"] = now + int(lock_s * 1000)
	if not repeat and (st["used"] as Dictionary).size() >= options.size():
		st["done"] = true
	for p: int in _holders(g["role"]):
		_c_dig.rpc_id(p, dig_id, index, str(o.get("reply", "")), lock_s, st["done"])
	if st["solved"]:
		_open_followups(dig_id)
		var first := str(g.get("after_inconclusive", ""))
		if first != "" and not _dig_host[first]["solved"]:  # the long way round to the same place
			_dig_host[first]["solved"] = true
			_open_followups(first)
	elif str(o.get("inconclusive", "")) != "":
		for f: Dictionary in _digs_by_id.values():
			if str(f.get("after_inconclusive", "")) == dig_id:
				_open_dig(f)


## P20-02: the last seen trail. Three sightings in the order they happened, then request_dig() picks where it led.
@rpc("any_peer", "call_local", "reliable")
func request_dig_order(dig_id: String, order: Array) -> void:
	if not _open():
		return
	var peer := _sender()
	var g: Dictionary = _digs_by_id.get(dig_id, {})
	if g.is_empty() or not g.has("stops") or not (g["role"] in _roles.get(peer, [])) or not _station_ok(g["role"]) or order.size() != 3:
		return
	var st: Dictionary = _dig_host[dig_id]
	var now := Time.get_ticks_msec()
	if not st["open"] or st["done"] or st["ordered"] or now < int(st["lock_ms"]):
		return
	Activity.note(self, peer, "dig")
	st["ordered"] = true
	for i: int in 3:
		if typeof(order[i]) != TYPE_INT or int(order[i]) != int(g["order"][i]):
			st["ordered"] = false
	var lock_s := 0.0
	if not st["ordered"]:
		lock_s = float(g.get("order_retry_s", 10.0)) * _director().wait_scale() * Assist.factor(self, "station:" + str(g["role"]))
		st["lock_ms"] = now + int(lock_s * 1000)
	for p: int in _holders(g["role"]):
		_c_dig_order.rpc_id(p, dig_id, order if st["ordered"] else [], lock_s)


func _open_followups(dig_id: String) -> void:
	for g: Dictionary in _digs_by_id.values():
		if str(g.get("requires", "")) == dig_id:
			_open_dig(g)
	(_office().get_node("Casework") as Casework).host_open_after(dig_id)  # P33


func _open_dig(g: Dictionary) -> bool:
	if _dig_host[g["id"]]["open"]:
		return false
	_dig_host[g["id"]]["open"] = true
	for p: int in _holders(g["role"]):
		_c_dig_open.rpc_id(p, _sanitize_dig(g), str((_chain_of_dig.get(g["id"], {}) as Dictionary).get("id", "")))
	(_office().get_node("MiniGames") as MiniGames).host_opened(g["id"])
	return true


## P24-06: something is up on the board. If another department was waiting for it, their task opens, and stays open
## whatever happens to the item afterwards. Only that department hears what the task is.
func host_pinned(eid: String, by: String = "") -> void:
	if eid == "" or not _active():
		return
	if by != "":
		_hung.get_or_add(eid, by)  # P27-05
	for ch: Dictionary in _chains.values():
		if ch["from"]["item"] == eid and _open_dig(_digs_by_id[ch["to"]["dig"]]):
			for p: int in _holders(ch["from"]["role"]):
				if not (p in _holders(ch["to"]["role"])):
					_c_toast.rpc_id(p, "The %s can work with what you found." % Roles.NAMES[ch["to"]["role"]])


## P25: a lab or records job is finished. A print that came out of the database arrives with its match already made.
func host_job_done(j: Dictionary) -> void:
	var e: Dictionary = _by_id[j["unlocks"]]
	var who := -1
	if e["tool"] == "print_compare":
		for i: int in (_case["suspects"] as Array).size():
			if _case["suspects"][i]["id"] == e["matches"]:
				who = i
		(_compares_host.get_or_add(e["id"], {}) as Dictionary)[who] = true
	_unlock(e["id"], false)
	if who >= 0:
		for p: int in _holders(e["role"]):
			_c_compare.rpc_id(p, e["id"], who, true)


## P25-02: the picture nobody can use. A page of its own, so it never stands in for the real thing.
func host_blurry_photo(j: Dictionary, by: String) -> void:
	_enqueue({"title": "Print photo: blurry", "text": "A very good picture of a table. There is a thumb in it somewhere.\nItem: %s." % j["title"], "kind": "print",
		"stamp": "", "eid": "", "role": Roles.NAMES[j["role"]], "type": EvidenceType.PRINT, "pin": {"piece": "print", "big": "INCONCLUSIVE", "fact": "out of focus"},
		"label": {"from": [j["role"]], "by": by, "state": EvidenceType.INCONCLUSIVE}})


func _unlock(eid: String, auto_print: bool) -> void:
	if _unlocked.has(eid) or not _active():
		return
	_unlocked[eid] = true
	var e: Dictionary = _by_id[eid]
	for p: int in _holders(e["role"]):
		if not (sent_ids.get(p, []) as Array).has(eid):
			(sent_ids.get_or_add(p, []) as Array).append(eid)
		_c_unlock.rpc_id(p, _sanitize(e))
	if _chain_of_item.has(eid):  # P24-06: found together, so it counts for both
		var ch: Dictionary = _chain_of_item[eid]
		for r: String in [ch["from"]["role"], ch["to"]["role"]]:
			for p: int in _holders(r):
				Activity.tally(self, p, "chain")
		for p: int in _holders(ch["from"]["role"]):
			if not (p in _holders(ch["to"]["role"])):
				_c_toast.rpc_id(p, "Your find paid off: %s" % e["title"])
	if auto_print:
		_enqueue(_sheet_data(e, false))  # free copy (MATCH cards, warrant returns)


## P19-04: the minigames a player could try right now and nobody has touched, as [{id, title}] (host).
func untried_digs(peer: int) -> Array:
	var out: Array = []
	for g: Dictionary in _digs_by_id.values():
		var st: Dictionary = _dig_host[g["id"]]
		if g["role"] in _roles.get(peer, []) and st["open"] and not st["done"] and (st["used"] as Dictionary).is_empty():
			out.append({"id": g["id"], "title": g["title"]})
	return out


## P19-04: evidence handed over in person (the visitor's sealed statement). Goes to the role's holders only.
func host_hand_over_item(eid: String) -> bool:
	if not _by_id.has(eid) or _unlocked.has(eid):
		return false
	_unlock(eid, false)
	return _unlocked.has(eid)


func unlocked_ids() -> Array:
	return _unlocked.keys()


func is_lead(peer: int) -> bool:
	return Roles.LEAD in _roles.get(peer, [])


## P34-01: the Lead tapes one answer to the Supervisor's window. The third one hands it all in, so that is request_final.
@rpc("any_peer", "call_local", "reliable")
func request_tape(field: String, token: String) -> void:
	if not _open() or submitted or not _final.is_empty() or not is_lead(_sender()) or not field in AnswerSpot.FIELDS:
		return
	if not (_tokens[field] as Dictionary).has(token) or (_taped.size() == 2 and not _taped.has(field)):
		return
	_taped[field] = token
	var room := _office().get_node_or_null("SupervisorRoom") as SupervisorRoom
	if room:
		room.host_knock()  # he has a look
	_send_taped()


func _send_taped() -> void:
	for peer: int in Net.players:
		_c_taped.rpc_id(peer, _taped.keys(), _taped if is_lead(peer) else {})


@rpc("any_peer", "call_local", "reliable")
func request_final(picks: Dictionary) -> void:
	## Lead holds the last paper against the glass: everyone sees FINAL ANSWER? for 3 s; letting go cancels.
	## What isn't in `picks` is on the window already.
	if not _open() or submitted:
		return
	var peer := _sender()
	if not is_lead(peer):
		return
	picks = _taped.merged(picks, true)
	for field: String in ["who", "how", "why"]:
		if not (_tokens[field] as Dictionary).has(str(picks.get(field, ""))):
			return
	_final = {"peer": peer, "picks": picks, "until_ms": Time.get_ticks_msec() + int(FINAL_HOLD_SECONDS * 1000)}
	Activity.note(self, peer, "accuse")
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
	_taped = {"who": picks["who"], "how": picks["how"], "why": picks["why"]}
	_send_taped()
	submitted_by = peer
	_on_submit.call(correct, chosen)


## P3-11 + P4-09: score per design section 11. The steps of the proof that are on the board share 15 points: with three
## key links that is 5 each (P34-08).
## P27-03: each thing rightly hung under NOT TRUE = 5, up to 10, and a wrong one takes 5 of those back.
func score(solved: bool, seconds_left: float, seconds_total: float) -> Dictionary:
	var left := 0
	for r: String in paper:
		left += int(paper[r])
	var board := board_node()
	var found := board.key_links_found() if board else 0
	var steps := (_case.get("key_links", []) as Array).size()
	var said := graded_calls()
	var parts := {
		"solved": 60 if solved else 0,
		"links": roundi(15.0 * found / maxi(1, steps)),
		"calls": clampi(5 * ((said["right"] as Array).size() - (said["wrong"] as Array).size()), 0, 10),
		"time": int(round(10.0 * clampf(seconds_left / maxf(1.0, seconds_total), 0.0, 1.0))),
		"paper": mini(5, left),
	}
	var total := 0
	for k: String in parts:
		total += int(parts[k])
	parts["total"] = total
	parts["key_found"] = found
	parts["key_total"] = steps
	parts["calls_right"] = (said["right"] as Array).size()
	parts["calls_wrong"] = (said["wrong"] as Array).size()
	return parts


## P27-03: what the team hung under NOT TRUE, held against the case file. Things that are half true, and tests that
## came back with nothing, count neither way.
func graded_calls() -> Dictionary:
	var out := {"right": [], "wrong": [], "open": []}
	var rel: Dictionary = _case.get("reliability", {})
	var untrue: Array = (rel.get("untrue", []) as Array).map(func(u: Dictionary) -> String: return u["item"])
	var board := board_node()
	for eid: String in board.calls() if board else [] as Array[String]:
		if not _by_id.has(eid):
			continue
		var fair: bool = eid in (rel.get("half", []) as Array) or _by_id[eid].get("inconclusive", false)
		(out["right" if eid in untrue else ("open" if fair else "wrong")] as Array).append(eid)
	return out


## P27-05: who found what, for the results paper: the steps of the proof and everything that wasn't true. Built once the
## case is over; the director keeps it from the office ghosts.
func recap() -> Dictionary:
	var board := board_node()
	var links: Array = []
	for k: Dictionary in _case.get("key_links", []):
		var tied := ""
		for s: Dictionary in board.strings.values() if board else []:
			var ends: Array = [s["a"], s["b"]].map(func(i: String) -> String: return str(board.items[i]["d"].get("eid", "")) if board.items.has(i) else "")
			if s["t"] == k["type"] and k["a"] in ends and k["b"] in ends:
				tied = str(s.get("nm", ""))
		var ends: Array = [k["a"], k["b"]].filter(func(i: String) -> bool: return i != "").map(_found)  # P34-08: some clues say it alone
		links.append({"q": k["answers"], "ends": ends, "tied": tied, "type": k["type"]})
	var said := graded_calls()
	var untrue: Array = []
	for u: Dictionary in (_case.get("reliability", {}) as Dictionary).get("untrue", []):
		untrue.append({"title": _by_id[u["item"]]["title"], "truth": u["truth"], "called": u["item"] in said["right"]})
	return {"links": links, "untrue": untrue, "wrong": (said["wrong"] as Array).map(func(eid: String) -> String: return _by_id[eid]["title"])}


func _found(eid: String) -> Dictionary:
	var e: Dictionary = _by_id[eid]
	var d := _sheet_data(e, false)
	d.erase("text")  # the picture, not the page
	d["no"] = int(_numbers.get(eid, 0))
	return {"d": d, "dept": e["role"], "packed": str(_packed.get(eid, "")), "hung": str(_hung.get(eid, ""))}


# --- P16: drop, rejoin, handover, resume ------------------------------------------------------

func host_dropped(peer: int) -> void:
	## A Lead who vanishes while holding "submit" has let go of it.
	if not _final.is_empty() and int(_final["peer"]) == peer:
		_final = {}
		_c_final.rpc("cancel", Net.display_name(peer), 0.0)


func host_rekey(old: int, new: int) -> void:
	if sent_ids.has(old):
		sent_ids[new] = (sent_ids.get(new, []) as Array) + (sent_ids[old] as Array)
		sent_ids.erase(old)


func host_sync_to(peer: int) -> void:
	## Everything this player's roles have earned so far, in one message (rejoin, handover, resume).
	## Built from the same sanitizers as the live messages, so it can't carry more than they would have.
	var held: Array = _roles.get(peer, [])
	if held.is_empty() or _case.is_empty():
		return
	var now := Time.get_ticks_msec()
	var mine: Array = []
	var my_labs := {}
	var my_compares := {}
	for e: Dictionary in _case["evidence"]:
		if not (e["role"] in held) or not _visible(e):
			continue
		mine.append(_sanitize(e))
		var eid: String = e["id"]
		if _lab_due.has(eid):
			my_labs[eid] = maxf(0.0, (int(_lab_due[eid]) - now) / 1000.0)
		elif labs_done_host(eid):
			my_labs[eid] = -1.0
		if _compares_host.has(eid):
			my_compares[eid] = _compares_host[eid]
	var my_digs: Array = []
	var states := {}
	for g: Dictionary in _digs_by_id.values():
		var st: Dictionary = _dig_host[g["id"]]
		if not (g["role"] in held) or not st["open"]:
			continue
		my_digs.append(_sanitize_dig(g))
		if st["ordered"] or not (st["used"] as Dictionary).is_empty():
			var replies := {}
			for i: int in st["used"]:
				replies[i] = str(g["options"][i].get("reply", ""))
			states[g["id"]] = {"replies": replies, "lock_s": maxf(0.0, (int(st["lock_ms"]) - now) / 1000.0), "done": st["done"], "order": (g["order"] as Array).map(func(i: float) -> int: return int(i)) if st["ordered"] else []}
	sent_ids[peer] = mine.map(func(e: Dictionary) -> String: return e["id"])
	var names: Array = (_case["suspects"] as Array).map(func(s: Dictionary) -> String: return s["name"])
	_c_resume.rpc_id(peer, {
		"evidence": mine, "paper": paper, "suspects": names, "digs": my_digs, "waiting": _waiting_for(held), "dig_state": states, "labs": my_labs,
		"compares": my_compares, "options": _public_options() if Roles.LEAD in held else {},
		"taped": _taped.keys(), "taped_picks": _taped if Roles.LEAD in held else {},
	})
	_c_tasks.rpc_id(peer, _tasks_for(held))
	_c_printer.rpc_id(peer, _queue.size())


func host_snapshot(_to_pid: Dictionary) -> Dictionary:
	## Ids and progress only: the case file itself is read from data/cases again on resume.
	var now := Time.get_ticks_msec()
	var labs_left := {}
	for eid: String in _lab_started_host:
		labs_left[eid] = maxi(0, int(_lab_due[eid]) - now) if _lab_due.has(eid) else -1
	var due := {}
	for eid: String in _unlock_due:
		due[eid] = [maxi(0, int(_unlock_due[eid][0]) - now), _unlock_due[eid][1]]
	var dig_copy: Dictionary = _dig_host.duplicate(true)
	for id: String in dig_copy:
		dig_copy[id]["lock_ms"] = maxi(0, int(dig_copy[id]["lock_ms"]) - now)
	var sheets: Array = []
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		var s := n as Sheet
		if s.is_queued_for_deletion():
			continue
		var d: Dictionary = s.data.duplicate()
		for k: String in ["name", "pos", "vel"]:
			d.erase(k)
		sheets.append({"d": d, "p": s.global_position})
	return {
		"paper": paper.duplicate(), "queue": _queue.duplicate(true), "labs": labs_left, "due": due, "digs": dig_copy,
		"unlocked": _unlocked.keys(), "printed": _printed.keys(), "numbers": _numbers.duplicate(), "compares": _compares_host.duplicate(true), "sheets": sheets,
		"signed": _signed.duplicate(), "checks": _checks.duplicate(),
		"packed": _packed.duplicate(), "hung": _hung.duplicate(),
		"taped": _taped_ids(),
	}


## The tokens are made up again when a case is resumed, so the snapshot keeps what the papers really say.
func _taped_ids() -> Dictionary:
	var out := {}
	for field: String in _taped:
		out[field] = _tokens[field][_taped[field]]
	return out


func host_restore(s: Dictionary, _to_peer: Dictionary) -> void:
	## Runs right after host_begin(), so anything the snapshot doesn't mention is already at its starting value.
	var now := Time.get_ticks_msec()
	paper = s["paper"]
	_queue = s["queue"]
	for eid: String in s["labs"]:
		_lab_started_host[eid] = true
		if int(s["labs"][eid]) >= 0:
			_lab_due[eid] = now + int(s["labs"][eid])
	for eid: String in s["due"]:
		_unlock_due[eid] = [now + int(s["due"][eid][0]), s["due"][eid][1]]
	for id: String in s["digs"]:
		_dig_host[id] = s["digs"][id]
		_dig_host[id]["lock_ms"] = now + int(_dig_host[id]["lock_ms"])
	for eid: String in s["unlocked"]:
		_unlocked[eid] = true
	for eid: String in s["printed"]:
		_printed[eid] = true
	_numbers = s.get("numbers", {})
	_compares_host = s["compares"]
	_signed = s.get("signed", {})
	_checks = s.get("checks", {})
	_packed = s.get("packed", {})
	_hung = s.get("hung", {})
	_taped = {}
	for field: String in s.get("taped", {}):
		var token: Variant = (_tokens[field] as Dictionary).find_key(s["taped"][field])
		if token != null:  # the paper that got crossed off this time
			_taped[field] = token
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		n.queue_free()  # the fresh briefing cards: the snapshot has the ones that were really lying around
	for sh: Dictionary in s["sheets"]:
		spawn_sheet(sh["d"], sh["p"], Vector3.ZERO)


@rpc("authority", "call_local", "reliable")
func _c_resume(s: Dictionary) -> void:
	evidence = s["evidence"]
	digs = s["digs"]
	waiting = s["waiting"]
	paper = s["paper"]
	suspects = s["suspects"]
	accusation_options = s["options"]
	compares = s["compares"]
	submitted = false
	_c_taped(s["taped"], s["taped_picks"])
	var now := Time.get_ticks_msec()
	labs = {}
	for eid: String in s["labs"]:
		var left := float(s["labs"][eid])
		labs[eid] = {"state": "done", "until_ms": 0} if left < 0.0 else {"state": "running", "until_ms": now + int(left * 1000)}
	dig_state = {}
	for id: String in s["dig_state"]:
		var st: Dictionary = s["dig_state"][id]
		dig_state[id] = {"replies": st["replies"], "lock_until_ms": now + int(float(st["lock_s"]) * 1000), "done": st["done"], "order": st["order"]}
	evidence_changed.emit()
	digs_changed.emit()
	paper_changed.emit()
	accusation_options_changed.emit()


# --- printer + sheets (P3-07/08/09) ---------------------------------------------------------

func _sheet_data(e: Dictionary, lab_result: bool) -> Dictionary:
	var pin: Dictionary = (e.get("pin", {}) as Dictionary).duplicate()
	var who := _matched(e)
	if who != "":
		pin["fact"] = "it's %s" % who
	return {
		"title": e["title"], "text": _cut(e["body"]) if _director().condition() == "landscape" else e["body"], "kind": e["kind"], "stamp": e.get("timestamp", ""),
		"eid": e["id"], "slot": e.get("slot", ""), "role": Roles.NAMES[e["role"]] if not lab_result else "Lab result",
		"model": e.get("model", ""), "pin": pin,  # P29-13: what it looks like on the board
		"type": EvidenceType.of(e), "label": _label(e, who),
	}


## P24-01: the label as it stands now. It is not updated later: pack it again and the new copy says more.
func _label(e: Dictionary, who: String) -> Dictionary:
	var ch: Dictionary = _chain_of_item.get(e["id"], {})
	var from: Array = [e["role"]] if ch.is_empty() else [ch["from"]["role"], e["role"]]
	return {"from": from, "by": "", "state": _state(e, who)}


## The suspect somebody has already matched this print to ("" if nobody has).
func _matched(e: Dictionary) -> String:
	var got: Dictionary = _compares_host.get(e["id"], {})
	for i: int in got:
		if got[i]:
			return str(_case["suspects"][i]["name"])
	return ""


## P20-06: the sideways printer. The end of the text never makes it onto the paper, so its owner has to say it.
static func _cut(text: String) -> String:
	var at := text.find(" ", int(text.length() * 0.55))
	return text if at < 0 else text.left(at) + " ..."


func _enqueue(data: Dictionary) -> void:
	if _director().condition() == "landscape":
		data["wide"] = true
	var key := str(data.get("eid", ""))
	if key != "":
		_printed[key] = true
	elif EvidenceType.of_sheet(data) == EvidenceType.TRANSCRIPT or str((data.get("label", {}) as Dictionary).get("state", "")) == EvidenceType.INCONCLUSIVE:
		key = str(data["title"])
	if key != "":  # P24-01: a second copy keeps the number
		data["no"] = int(_numbers.get_or_add(key, _numbers.size() + 1))
	_queue.append(data)
	_c_printer.rpc(_queue.size())


func _eject(data: Dictionary) -> void:
	var printer := _office().get_node("Printer") as Node3D
	var pos := printer.global_position + Vector3(0.0, 0.82, 0.5)
	spawn_sheet(data, pos, Vector3(0, 0.5, 1.6))


## P24-03: a thing in its evidence bag, on the desk of whoever it belongs to.
func _bag_out(data: Dictionary) -> void:
	var role := str((data["label"]["from"] as Array).back())
	spawn_sheet(data, desk_spot(role), Vector3.ZERO)
	_c_labelled.rpc(role)


## A clear bit of this department's desk (the island for anything that belongs to nobody).
func desk_spot(role: String) -> Vector3:
	var desk := _office().get_node_or_null(str(Roles.DESKS.get(role, "LeadDesk"))) as Node3D
	return desk.global_position + Vector3(0.42, 0.88, 0.2) if desk else Vector3(0, 1.1, 0.3)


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
	var cards: Array = [{"title": "VICTIM", "text": b["victim"], "kind": "freebie", "stamp": b["time_window"], "eid": "", "role": "Briefing",
		"pin": {"piece": "news", "big": str(b["victim"]).get_slice(" (", 0).get_slice(",", 0), "fact": "the victim"}}]
	for s: Dictionary in _case["suspects"]:
		cards.append({"title": "SUSPECT: %s" % s["name"], "text": "%s\n%s" % [s["occupation"], s["look"]], "kind": "mugshot", "stamp": s.get("id_tag", ""), "eid": "", "role": "Briefing",
			"pin": {"piece": "mug", "big": s["name"], "fact": str(s.get("id_tag", ""))}, "mug": s.get("mug", {})})
	cards.append({"title": "LOCATION", "text": b["location"], "kind": "freebie", "stamp": "", "eid": "", "role": "Briefing",
		"pin": {"piece": "map", "big": str(b["location"]).get_slice(",", 0).get_slice(" and ", 0), "fact": "the scene"}})
	for i: int in cards.size():
		spawn_sheet(cards[i], Vector3(-1.2 + i * 0.48, 1.05, 0.35), Vector3.ZERO)


# --- host -> client -------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_begin(items: Array, p: Dictionary, names: Array, options: Dictionary, my_digs: Array, locked: Array) -> void:
	evidence = items
	digs = my_digs
	waiting = locked
	dig_state = {}
	paper = p
	suspects = names
	accusation_options = options
	labs = {}
	compares = {}
	submitted = false
	_c_taped([], {})
	evidence_changed.emit()
	paper_changed.emit()
	accusation_options_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_tasks(list: Array) -> void:
	tasks = list
	tasks_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_end() -> void:
	evidence = []
	tasks = []
	tasks_changed.emit()
	digs = []
	waiting = []
	dig_state = {}
	accusation_options = {}
	accusation_options_changed.emit()
	_c_taped([], {})
	labs = {}
	compares = {}
	evidence_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_dig(dig_id: String, index: int, reply: String, lock_s: float, done: bool) -> void:
	var st: Dictionary = dig_state.get_or_add(dig_id, {"replies": {}, "lock_until_ms": 0, "done": false})
	st["replies"][index] = reply
	st["lock_until_ms"] = Time.get_ticks_msec() + int(lock_s * 1000)
	st["done"] = done
	dig_result.emit(dig_id, index, reply)


@rpc("authority", "call_local", "reliable")
func _c_dig_order(dig_id: String, order: Array, lock_s: float) -> void:
	var st: Dictionary = dig_state.get_or_add(dig_id, {"replies": {}, "lock_until_ms": 0, "done": false})
	st["order"] = order
	st["lock_until_ms"] = Time.get_ticks_msec() + int(lock_s * 1000)
	dig_result.emit(dig_id, -1, "")


@rpc("authority", "call_local", "reliable")
func _c_dig_open(g: Dictionary, chain: String = "") -> void:
	waiting = waiting.filter(func(w: Dictionary) -> bool: return w["id"] != chain)
	for x: Dictionary in digs:
		if x["id"] == g["id"]:
			return
	digs.append(g)
	_director().toast.emit(("Something on the board opened a task for you: %s" if chain != "" else "New lead: %s") % g["title"])
	digs_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_unlock(e: Dictionary) -> void:
	for x: Dictionary in evidence:
		if x["id"] == e["id"]:
			return
	evidence.append(e)
	_director().toast.emit("NEW EVIDENCE: %s" % e["title"])
	evidence_changed.emit()


## P26-04: what has been done about something this player already has.
@rpc("authority", "call_local", "reliable")
func _c_state(evidence_id: String, state: String) -> void:
	for x: Dictionary in evidence:
		if x["id"] == evidence_id:
			x["state"] = state
	lab_changed.emit(evidence_id)


@rpc("authority", "call_local", "reliable")
func _c_paper(p: Dictionary) -> void:
	paper = p
	paper_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_printer(queue: int) -> void:
	printer_changed.emit(queue)


@rpc("authority", "call_local", "unreliable")
func _c_printing() -> void:
	## P6-08: the printer whirrs for every page. Sound only; no case data.
	var printer := _office().get_node_or_null("Printer") as Node3D
	if printer:
		Sfx.play_at(printer, "printer", -4.0, 16.0)


@rpc("authority", "call_local", "reliable")
func _c_labelled(role: String) -> void:
	var desk := _office().get_node_or_null(str(Roles.DESKS[role])) as Node3D
	if desk:
		Sfx.play_at(desk, "printer", -8.0, 9.0, 1.7)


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
func _c_lab_done(evidence_id: String, body: String, pin: Dictionary) -> void:
	labs[evidence_id] = {"state": "done", "until_ms": 0}
	for e: Dictionary in evidence:
		if e["id"] == evidence_id:
			e["body"] = body
			e["pin"] = pin
	lab_changed.emit(evidence_id)


@rpc("authority", "call_local", "reliable")
func _c_taped(fields: Array, picks: Dictionary) -> void:
	taped.assign(fields)
	taped_picks = picks
	taped_changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_final(state: String, who_name: String, seconds: float) -> void:
	if state == "done":
		submitted = true
	final_answer.emit(state, who_name, seconds)
