class_name Leads
extends Node
## Phase 14: follow-up leads (P14-02) and request slips (P14-03).
##
## Leads: a role holder with nothing open and nothing done for LEAD_AFTER_S gets a lead card at their station. Every
## lead points at something that can change the board, drawn from what that player already has: a request slip
## waiting for them, an earned item they haven't printed yet, a dig of theirs they haven't tried, or a side-room task
## for their role that nobody has finished. No filler. At most MAX_LEADS open per player; a lead goes away once it's
## done or no longer possible.
##
## P24-05: some evidence also carries up to 3 named follow-ups (`leads_from`). They turn up when it is packed: a task of
## the player's own, or a ready-written request slip for a teammate. They only repeat what the item itself says.
##
## Request slips: from any station, pick another role, 1 of 3 kinds and a subject (1 of 3 suspects, or 1 of the last
## 3 board items). The target station's request lamp lights (the lamp is public, the slip is not) and the slip shows
## on their screen. Answering it (print one of your items, or tick "nothing here") credits both players.
##
## Host-authoritative and private (CLAUDE.md): leads go only to their player, slips only to the target role's
## holders, ghosts get neither, and neither ever carries the solution, a contradiction pair or an unearned item.

signal changed  # this peer's leads or slips changed
signal lamps_changed

const MAX_LEADS: int = 3
const LEAD_AFTER_S: float = 60.0
const MAX_SLIPS: int = 3  # open slips per target role (Rule of Three)
const KINDS: Array[String] = ["Where was someone?", "Who touched something?", "Why would someone?"]
const CHECK: int = 3  # P26-04: Field asks whether a line of a statement is true. Not on the slip form: it comes from the statement
const ASK_TEXT: Array[String] = ["where was %s?", "what did %s touch?", "why would %s do it?"]
const ROOM_TEXT: Dictionary = {
	"glass": "Field has a suspect in the chair. Watch through the glass and knock on the right question.",
	"interrogation": "Interrogation Room B is free. Interview a suspect (one interview per case).",
	"forensics": "The Forensics Lab sample is still waiting on the bench.",
	"cctv": "The CCTV tapes haven't been scrubbed yet.",
	"locker": "The evidence locker in the CCTV Room is still shut. Someone else's item has the code.",
	"archive": "Nobody has found this case's file in the Records Archive yet.",
}

# --- this peer (replicated to it alone) ---
var my_leads: Array = []  # [{id, kind, text, tool, dig}]
var my_slips: Array = []  # slips for one of my roles: [{id, from, from_role, to_role, kind, subject}]
var lamps: Dictionary = {}  # role -> open slip count (public: lamps on desks)

# --- host only ---
var sent_log: Array = []  # [{peer, what, data}] every lead and slip sent (autotest privacy check)
var _leads: Dictionary = {}  # peer -> [lead]
var _slips: Dictionary = {}  # id -> {id, from_peer, from, from_role, to_role, kind, subject}
var _quiet_ms: Dictionary = {}  # peer -> ticks when they last got a lead (one per idle stretch)
var _asked: Dictionary = {}  # P24-05: follow-up key -> true once its slip was sent
var _next: int = 1
var _case: Dictionary = {}


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _activity() -> Activity:
	return get_parent().get_node_or_null("Activity") as Activity


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _ready() -> void:
	var act := _activity()
	if act:
		act.idle_tick.connect(_on_idle)
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			my_leads = []
			my_slips = []
			lamps = {}
			changed.emit()
			lamps_changed.emit())


# --- host lifecycle ----------------------------------------------------------------------

func host_begin(case_data: Dictionary) -> void:
	_case = case_data
	_leads = {}
	_slips = {}
	_asked = {}
	_quiet_ms = {}
	sent_log = []
	_c_lamps.rpc({})


func host_end() -> void:
	_case = {}
	_leads = {}
	_slips = {}
	_c_lamps.rpc({})


func _active() -> bool:
	return multiplayer.is_server() and Session.state == Session.State.INVESTIGATION and not _case.is_empty()


func _roles_of(peer: int) -> Array:
	var d := _director()
	return (d.roles.get(peer, []) as Array) if d and not d.is_ghost(peer) else []


func _holders(role: String) -> Array:
	var d := _director()
	var out: Array = []
	for peer: int in d.roles:
		if role in d.roles[peer] and Net.players.has(peer) and not d.is_ghost(peer):
			out.append(peer)
	return out


func scale() -> float:
	var d := _director()
	return d.lab_scale() if d else 1.0


# --- P14-02: leads -------------------------------------------------------------------------

func _on_idle(peer: int, idle_s: float) -> void:
	if not _active():
		return
	_prune(peer)
	var since := (Time.get_ticks_msec() - int(_quiet_ms.get(peer, 0))) / 1000.0
	if idle_s >= LEAD_AFTER_S * scale() and since >= LEAD_AFTER_S * scale():
		if host_give_lead(peer):
			_quiet_ms[peer] = Time.get_ticks_msec()


func host_give_lead(peer: int) -> bool:
	## Adds the best new lead for this player, if they have room and anything real is left to point at.
	var mine: Array = _leads.get_or_add(peer, [])
	if mine.size() >= MAX_LEADS or _roles_of(peer).is_empty():
		return false
	var keys := mine.map(func(l: Dictionary) -> String: return l["key"])
	var tools := mine.filter(func(l: Dictionary) -> bool: return l["kind"] == "dig").map(func(l: Dictionary) -> String: return l["tool"])
	var fresh: Array = candidates(peer).filter(func(c: Dictionary) -> bool: return not (c["key"] in keys))
	# Variety first: a second untried dig in a tool that already has a lead waits until nothing else is left.
	var repeat := func(c: Dictionary) -> bool: return c["kind"] == "dig" and c["tool"] in tools
	fresh = fresh.filter(func(c: Dictionary) -> bool: return not repeat.call(c)) + fresh.filter(repeat)
	for c: Dictionary in fresh:
		c["id"] = "L%d" % _next
		_next += 1
		mine.append(c)
		_send_leads(peer)
		_inv()._c_toast.rpc_id(peer, "New lead at your station: %s" % c["text"])
		return true
	return false


func candidates(peer: int) -> Array:
	## Everything this player could usefully do next, best first. Built only from data they already hold.
	var out: Array = []
	var held := _roles_of(peer)
	var inv := _inv()
	# 1. A request slip waiting for one of their roles.
	for sid: String in _slips:
		var s: Dictionary = _slips[sid]
		if s["to_role"] in held:
			out.append({"key": "slip:" + sid, "kind": "request", "text": "Answer %s's request slip: %s (%s)" % [s["from"], kind_text(int(s["kind"])), s["subject"]], "tool": "", "dig": ""})
	# 1b. P24-05: what an item they packed points at.
	out.append_array(follow_ups(peer))
	# 2. An item they earned (unlocked) but haven't printed, while they still have paper.
	for eid: String in inv.unlocked_ids():
		var e: Dictionary = inv._by_id.get(eid, {})
		if e.is_empty() or not (e["role"] in held) or inv.was_printed(eid) or int(inv.paper.get(e["role"], 0)) <= 0:
			continue
		if not (inv.sent_ids.get(peer, []) as Array).has(eid):
			continue
		out.append({"key": "print:" + eid, "kind": "print", "text": "You found '%s' but the board can't see it yet. Print it." % e["title"], "tool": e["tool"], "dig": "", "eid": eid})
	# 3. A dig of theirs they haven't tried yet.
	for g: Dictionary in inv._digs_by_id.values():
		var st: Dictionary = inv._dig_host.get(g["id"], {})
		if not (g["role"] in held) or not st.get("open", false) or st.get("done", false) or not (st.get("used", {}) as Dictionary).is_empty():
			continue
		out.append({"key": "dig:" + str(g["id"]), "kind": "dig", "text": "Untried: %s (%s)" % [g["title"], MiniGames.where_of(g) if MiniGames.where_of(g) != "" else _tool_label(g["role"], g["tool"])], "tool": g["tool"], "dig": g["id"]})
	# 3b. P25: a lab or records job nobody has started.
	var work := get_parent().get_node_or_null("Casework") as Casework
	if work:
		for j: Dictionary in work.host_open_jobs(held, true):
			out.append({"key": "job:" + str(j["id"]), "kind": "dig", "text": "Untried: %s (%s)" % [j["title"], "Forensics Lab" if j["kind"] == "exam" else MiniGames.where_of(j) if MiniGames.where_of(j) != "" else _tool_label(j["role"], j["tool"])], "tool": j["tool"], "dig": j["id"]})
	# 4. A side-room task for their role that nobody has finished.
	for room: String in _room_tasks(held):
		out.append({"key": "room:" + room, "kind": "room", "text": ROOM_TEXT[room], "tool": "", "dig": ""})
	return out


## P24-05: the named follow-ups of everything this player's roles have packed, that can still be done.
func follow_ups(peer: int) -> Array:
	var out: Array = []
	var inv := _inv()
	var held := _roles_of(peer)
	for e: Dictionary in _case.get("evidence", []):
		if not e.has("leads_from") or not (e["role"] in held) or not inv.was_printed(e["id"]) or not (inv.sent_ids.get(peer, []) as Array).has(e["id"]):
			continue
		var tag := "#%d" % int(inv._numbers.get(e["id"], 0))
		for i: int in (e["leads_from"] as Array).size():
			var f: Dictionary = e["leads_from"][i]
			var key := "from:%s:%d" % [e["id"], i]
			if f.has("job"):  # P25
				for j: Dictionary in (get_parent().get_node("Casework") as Casework).host_open_jobs(held, true):
					if j["id"] == f["job"]:
						out.append({"key": key, "kind": "dig", "text": "From %s: %s" % [tag, f["text"]], "tool": j["tool"], "dig": j["id"]})
			elif f.has("dig"):
				var st: Dictionary = inv._dig_host.get(f["dig"], {})
				if st.get("open", false) and not st.get("done", false) and (st.get("used", {}) as Dictionary).is_empty():
					out.append({"key": key, "kind": "dig", "text": "From %s: %s" % [tag, f["text"]], "tool": inv._digs_by_id[f["dig"]]["tool"], "dig": f["dig"]})
			elif not _asked.has(key) and f["ask"] in slip_targets(peer):
				var who := _suspect_index(str(f["who"]))
				var name: String = _case["suspects"][who]["name"]
				out.append({"key": key, "kind": "ask", "text": "From %s: ask the %s: %s" % [tag, Roles.NAMES[f["ask"]], ASK_TEXT[int(f["kind"])] % name], "tool": "", "dig": "",
					"to": f["ask"], "about": int(f["kind"]), "subject": "s%d" % who})
	return out


func _suspect_index(id: String) -> int:
	for i: int in (_case["suspects"] as Array).size():
		if _case["suspects"][i]["id"] == id:
			return i
	return 0


## P24-05: an item was just packed: its follow-ups go straight into the player's leads, as far as there is room.
func host_packed(peer: int, eid: String) -> void:
	if not _active():
		return
	_prune(peer)
	var mine: Array = _leads.get_or_add(peer, [])
	var added := false
	for c: Dictionary in follow_ups(peer):
		if not str(c["key"]).begins_with("from:%s:" % eid) or mine.size() >= MAX_LEADS:
			continue
		if mine.any(func(l: Dictionary) -> bool: return l["key"] == c["key"] or (c["dig"] != "" and l["dig"] == c["dig"])):
			continue
		c["id"] = "L%d" % _next
		_next += 1
		mine.append(c)
		added = true
	if added:
		_send_leads(peer)
		_inv()._c_toast.rpc_id(peer, "New leads at your station.")


@rpc("any_peer", "call_local", "reliable")
func request_lead_slip(lead_id: String) -> void:
	if multiplayer.is_server():
		host_lead_slip(_sender(), lead_id)


## The follow-up is a question for a teammate: send it as it is written.
func host_lead_slip(peer: int, lead_id: String) -> String:
	for l: Dictionary in _leads.get(peer, []):
		if l["id"] == lead_id and l["kind"] == "ask":
			var sid := host_slip(peer, l["to"], int(l["about"]), l["subject"])
			if sid != "":
				_asked[l["key"]] = true
				_prune(peer)
			return sid
	return ""


func _room_tasks(held: Array) -> Array:
	var rooms: Array = _case.get("rooms", [])
	var o := get_parent()
	var out: Array = []
	var iv := o.get_node_or_null("Interrogation") as Interrogation
	if "interrogation" in rooms and Roles.FIELD in held and iv and iv.suspect_index < 0 and iv.host_result() == "":
		out.append("interrogation")
	if "interrogation" in rooms and Roles.LEAD in held and not Roles.FIELD in held and iv and iv.suspect_index >= 0 and iv.host_result() == "":
		out.append("glass")  # P26-03
	var lab := o.get_node_or_null("ForensicsLab") as ForensicsLab
	if "forensics" in rooms and _case.has("forensics_lab") and Roles.FORENSIC in held and lab and lab.host_step() < 3:
		out.append("forensics")
	var cctv := o.get_node_or_null("Cctv") as Cctv
	if "cctv" in rooms and _case.has("cctv") and Roles.INTEL in held and cctv:
		if not cctv.scrub_done:
			out.append("cctv")
		if not cctv.locker_open:
			out.append("locker")
	var ar := o.get_node_or_null("Archive") as Archive
	if "archive" in rooms and _case.has("archive") and ar and not ar.file_found and not held.is_empty():
		out.append("archive")
	return out


static func _tool_label(role: String, tool: String) -> String:
	for t: Array in Roles.TOOLS.get(role, []):
		if t[0] == tool:
			return t[1]
	return tool


func _prune(peer: int) -> void:
	## Drop leads that are done or no longer possible.
	if not _leads.has(peer) or not Net.players.has(peer):
		return  # P16-02: a dropped player's leads wait with their role
	var live := candidates(peer).map(func(c: Dictionary) -> String: return c["key"])
	var mine: Array = _leads[peer]
	var keep := mine.filter(func(l: Dictionary) -> bool: return l["key"] in live)
	if keep.size() != mine.size():
		_leads[peer] = keep
		_send_leads(peer)


var _prune_ms: int = 0


func _process(_delta: float) -> void:
	if not _active() or Time.get_ticks_msec() < _prune_ms:
		return
	_prune_ms = Time.get_ticks_msec() + 1000
	host_prune_all()


func host_prune_all() -> void:
	for peer: int in _leads.keys():
		_prune(peer)


func host_leads(peer: int) -> Array:
	return _leads.get(peer, [])


func _send_leads(peer: int) -> void:
	var out: Array = []
	for l: Dictionary in _leads.get(peer, []):
		out.append({"id": l["id"], "kind": l["kind"], "text": l["text"], "tool": l["tool"], "dig": l["dig"], "eid": l.get("eid", "")})
	if not Net.players.has(peer):
		return  # P16-02: dropped; they get their leads when they're back
	sent_log.append({"peer": peer, "what": "leads", "data": out.duplicate(true)})
	_c_leads.rpc_id(peer, out)


@rpc("any_peer", "call_local", "reliable")
func request_dismiss(lead_id: String) -> void:
	if not multiplayer.is_server():
		return
	var peer := _sender()
	if _leads.has(peer):
		_leads[peer] = (_leads[peer] as Array).filter(func(l: Dictionary) -> bool: return l["id"] != lead_id)
		_send_leads(peer)


# --- P14-03: request slips -------------------------------------------------------------------

func slip_targets(peer: int) -> Array:
	## The roles a player may send a slip to: roles held by someone else (at 4 players, the other 3).
	var d := _director()
	var mine: Array = d.roles.get(peer, [])
	var out: Array = []
	for r: String in Roles.ALL:
		if r in mine:
			continue
		for p: int in d.roles:
			if p != peer and r in d.roles[p]:
				out.append(r)
				break
	return out


func subject_options(use_board: bool) -> Array:
	## [token, label] pairs: the 3 suspects, or the last 3 evidence sheets pinned on the board. Both are public.
	var out: Array = []
	if not use_board:
		for i: int in _inv().suspects.size():
			out.append(["s%d" % i, str(_inv().suspects[i])])
		return out
	var board := _inv().board_node()
	if board == null:
		return out
	var ids: Array = board.items.keys().filter(func(iid: String) -> bool: return str(board.items[iid]["d"].get("title", "")) != "")
	ids.sort_custom(func(a: String, b: String) -> bool: return a.trim_prefix("i").to_int() > b.trim_prefix("i").to_int())
	for iid: String in ids.slice(0, 3):
		out.append([iid, str(board.items[iid]["d"]["title"])])
	return out


@rpc("any_peer", "call_local", "reliable")
func request_slip(to_role: String, kind: int, subject: String) -> void:
	if multiplayer.is_server():
		host_slip(_sender(), to_role, kind, subject)


func host_slip(peer: int, to_role: String, kind: int, subject: String) -> String:
	if not _active() or _roles_of(peer).is_empty() or not (to_role in slip_targets(peer)) or kind < 0 or kind >= KINDS.size():
		return ""
	var label := _subject_label(subject)
	return "" if label == "" else _send_slip(peer, to_role, kind, label, "")


## P26-04: "Is this true?", with the line itself. The answer goes back onto the statement.
func host_check_slip(peer: int, eid: String, line: String, to_role: String) -> String:
	if not _active() or not (Roles.FIELD in _roles_of(peer)) or not (to_role in slip_targets(peer)):
		return ""
	return _send_slip(peer, to_role, CHECK, "“%s”" % line, eid)


static func kind_text(kind: int) -> String:
	return "Is this true?" if kind == CHECK else KINDS[kind]


func _send_slip(peer: int, to_role: String, kind: int, label: String, eid: String) -> String:
	var open := _slips.values().filter(func(s: Dictionary) -> bool: return s["to_role"] == to_role).size()
	if open >= MAX_SLIPS:
		_inv()._c_toast.rpc_id(peer, "The %s already has %d slips waiting. Give them a minute." % [Roles.NAMES[to_role], MAX_SLIPS])
		return ""
	var mine: Array = _roles_of(peer)
	var sid := "R%d" % _next
	_next += 1
	_slips[sid] = {"id": sid, "from_peer": peer, "from": Net.display_name(peer), "from_role": Roles.NAMES[mine[0]], "to_role": to_role, "kind": kind, "subject": label, "eid": eid}
	Activity.note(self, peer, "request")
	_inv()._c_toast.rpc_id(peer, "Request slip sent to the %s." % Roles.NAMES[to_role])
	for p: int in _holders(to_role):
		_send_slips(p)
		_inv()._c_toast.rpc_id(p, "📨 Request slip from %s: %s (%s)" % [Net.display_name(peer), kind_text(kind), label])
	_c_lamps.rpc(_lamp_counts())
	return sid


func _subject_label(token: String) -> String:
	for use_board: bool in [false, true]:
		for pair: Array in subject_options(use_board):
			if pair[0] == token:
				return pair[1]
	return ""


@rpc("any_peer", "call_local", "reliable")
func request_answer(slip_id: String, evidence_id: String) -> void:
	## evidence_id "" = tick "nothing here" (free); otherwise print that item (1 sheet) as the answer.
	if multiplayer.is_server():
		host_answer(_sender(), slip_id, evidence_id)


func host_answer(peer: int, slip_id: String, evidence_id: String) -> bool:
	if not _active() or not _slips.has(slip_id):
		return false
	var s: Dictionary = _slips[slip_id]
	if not (s["to_role"] in _roles_of(peer)):
		return false
	var reply := "nothing here"
	if evidence_id != "":
		var e: Dictionary = _inv()._by_id.get(evidence_id, {})
		if e.is_empty() or e["role"] != s["to_role"]:
			return false
		if not _inv().host_print(peer, evidence_id, "for %s" % s["from"]):
			return false
		reply = "printed '%s'" % e["title"]
	_slips.erase(slip_id)
	if str(s.get("eid", "")) != "":
		_inv().host_checked(str(s["eid"]), evidence_id)
	Activity.note(self, peer, "request_answered")
	Activity.tally(self, peer, "answered")
	Activity.note(self, int(s["from_peer"]), "request_answered")
	if Net.players.has(int(s["from_peer"])):
		_inv()._c_toast.rpc_id(int(s["from_peer"]), "%s answered your request slip (%s): %s." % [Net.display_name(peer), s["subject"], reply])
	for p: int in _holders(s["to_role"]):
		_send_slips(p)
	_c_lamps.rpc(_lamp_counts())
	_prune(peer)
	return true


func host_slips() -> Dictionary:
	return _slips


func _send_slips(peer: int) -> void:
	var held := _roles_of(peer)
	var out: Array = []
	for sid: String in _slips:
		var s: Dictionary = _slips[sid]
		if s["to_role"] in held:
			out.append({"id": sid, "from": s["from"], "from_role": s["from_role"], "to_role": s["to_role"], "kind": int(s["kind"]), "subject": s["subject"]})
	sent_log.append({"peer": peer, "what": "slips", "data": out.duplicate(true)})
	_c_slips.rpc_id(peer, out)


func _lamp_counts() -> Dictionary:
	var out := {}
	for s: Dictionary in _slips.values():
		out[s["to_role"]] = int(out.get(s["to_role"], 0)) + 1
	return out


# --- P16: rejoin, handover, resume ----------------------------------------------------------

func host_rekey(old: int, new: int) -> void:
	if _leads.has(old):
		var both: Array = (_leads.get(new, []) as Array) + (_leads[old] as Array)
		_leads[new] = both.slice(0, MAX_LEADS)
		_leads.erase(old)
	_quiet_ms.erase(old)
	for s: Dictionary in _slips.values():
		if int(s["from_peer"]) == old:
			s["from_peer"] = new


func host_sync_to(peer: int) -> void:
	_c_lamps.rpc_id(peer, _lamp_counts())
	if not _roles_of(peer).is_empty():
		_send_leads(peer)
		_send_slips(peer)


func host_snapshot(to_pid: Dictionary) -> Dictionary:
	var by_pid := {}
	for peer: int in _leads:
		if to_pid.has(peer):
			by_pid[to_pid[peer]] = _leads[peer]
	var slips := _slips.duplicate(true)
	for s: Dictionary in slips.values():
		s["from_peer"] = str(to_pid.get(int(s["from_peer"]), ""))
	return {"leads": by_pid.duplicate(true), "slips": slips, "next": _next, "asked": _asked.duplicate()}


func host_restore(s: Dictionary, to_peer: Dictionary) -> void:
	_next = int(s["next"])
	_asked = s.get("asked", {})
	for pid: String in s["leads"]:
		if to_peer.has(pid):
			_leads[to_peer[pid]] = s["leads"][pid]
	_slips = s["slips"]
	for slip: Dictionary in _slips.values():
		slip["from_peer"] = int(to_peer.get(slip["from_peer"], 0))
	_c_lamps.rpc(_lamp_counts())


# --- host -> client ----------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _c_leads(list: Array) -> void:
	my_leads = list
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_slips(list: Array) -> void:
	my_slips = list
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _c_lamps(counts: Dictionary) -> void:
	lamps = counts
	lamps_changed.emit()
