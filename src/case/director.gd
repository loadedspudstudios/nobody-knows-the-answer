class_name Director
extends Node
## Phase 2 lobby loop, host-authoritative:
## folders on the island -> propose -> unanimous vote -> role assignment -> mugshot reveal
## -> briefing (+15 s role switch window) -> investigation (case timer, see Investigation) -> results -> office.
## Clients only ever receive public data: folder summaries, the public briefing, roles, and the
## solution once the case is over. Full case files stay on the host.

signal catalog_changed
signal agency_changed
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

const VOTE_SECONDS: float = 30.0

# --- replicated to every peer ---
var catalog: Array = []  # folder summaries
var agency_public: Dictionary = {"reputation": 0, "wall": []}
var claims: Dictionary = {}  # peer_id -> role id (desk claims in the lobby)
var roles: Dictionary = {}  # peer_id -> [role ids] for the running case
var unlock_all: bool = false

# --- host only ---
var _cases: Dictionary = {}
var _agency: Agency
var _proposal: Dictionary = {}
var _votes: Dictionary = {}
var _deadline_ms: int = 0
var _current: Dictionary = {}
var _seen_reveal: Dictionary = {}
var _skips: Dictionary = {}
var _swap_requests: Dictionary = {}
var _swap_until_ms: int = 0
var _continues: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _t: Dictionary = {}


func _ready() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var fast := args.has("fast")
	unlock_all = args.has("unlock_all")
	_t = {
		"panel": 0.3 if fast else 2.5,
		"group": 0.3 if fast else 3.0,
		"briefing": 2.5 if fast else 20.0,
		"swap": 1.5 if fast else 15.0,
		"investigation": 12.0 if fast else -1.0,  # -1 = the case file's timer_seconds
		"results": 1.5 if fast else 10.0,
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
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Agency.path))
	_agency = Agency.load_or_new()
	agency_public = _agency.public()
	Net.player_added.connect(_on_player_added)
	Net.player_removed.connect(_on_player_removed)
	catalog_changed.emit()
	agency_changed.emit()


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
	if is_ghost(id):
		_c_toast.rpc_id(id, "You arrived mid-case, so you're an office ghost until the team gets back to the lobby. You can hear everyone (they can't hear you). [E] possess a prop, [R] rattle furniture, [F] flicker a lamp.")
		var dist := distractions()
		if dist:
			dist.host_sync_to(id)


func _on_player_removed(id: int) -> void:
	claims.erase(id)
	_c_claims.rpc(claims)
	if Session.state == Session.State.VOTE and _votes.has(id):
		_votes.erase(id)
		_check_votes()


# --- client requests ---------------------------------------------------------------

func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


@rpc("any_peer", "call_local", "reliable")
func request_cosmetics(c: Dictionary) -> void:
	if not Net.is_host():
		return
	var id := _sender()
	if Session.state != Session.State.LOBBY:
		_c_toast.rpc_id(id, "No changing during work hours!")
		return
	if Net.players.has(id):
		Net.players[id]["cosmetics"] = Net._clean_cosmetics(c)
		Net._broadcast_roster()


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
		_end_vote("%s declined. *sad trombone*" % Net.display_name(id), false)
	else:
		_check_votes()


@rpc("any_peer", "call_local", "reliable")
func request_skip() -> void:
	if not Net.is_host() or Session.state != Session.State.REVEAL or not _current.get("skippable", false):
		return
	_skips[_sender()] = true
	_c_skip.rpc(_skips.size(), Net.players.size())
	if _skips.size() >= Net.players.size():
		_to_briefing()


@rpc("any_peer", "call_local", "reliable")
func request_swap(target: int) -> void:
	## Mutual: A asks for B and B asks for A within the switch window -> roles trade.
	if not Net.is_host() or Session.state != Session.State.BRIEFING or Time.get_ticks_msec() > _swap_until_ms:
		return
	var id := _sender()
	if target == id or not roles.has(target):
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
	_continues[_sender()] = true
	if _continues.size() >= Net.players.size():
		_to_lobby()


# --- host flow -------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if not Net.is_host() or _deadline_ms == 0 or Time.get_ticks_msec() < _deadline_ms:
		return
	match Session.state:
		Session.State.VOTE:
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
	for v: Variant in _votes.values():
		if v != true:
			return
	_end_vote("Unanimous! The agency takes the case.", true)


func _end_vote(text: String, accepted: bool) -> void:
	_deadline_ms = 0
	_c_vote_end.rpc(text)
	if accepted:
		_start_case()
	else:
		_proposal = {}
		Session.request_state(Session.State.LOBBY)


func _start_case() -> void:
	_current = _cases[_proposal["case_id"]].duplicate(true)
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
	_current["skippable"] = everyone_seen
	_skips = {}
	var panels: Array = []
	var ordered: Array = peers.duplicate()
	ordered.sort_custom(func(a: int, b: int) -> bool: return Net.color_index(a) < Net.color_index(b))
	for i: int in ordered.size():
		var p: int = ordered[i]
		var r: Array = roles[p]
		var tag_pool: Array = Roles.TAGLINES[r[0]] if not r.is_empty() else ["Unpaid Intern"]
		panels.append({
			"peer": p, "number": i + 1, "name": Net.display_name(p),
			"rank": Roles.RANKS[_rng.randi_range(0, 2)], "tagline": tag_pool[_rng.randi_range(0, tag_pool.size() - 1)],
			"pose": _rng.randi_range(0, 2), "cosmetics": Net.players[p]["cosmetics"], "role": Roles.display(r),
		})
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
	_c_briefing.rpc(CaseLibrary.briefing(_current), _t["briefing"], _t["swap"])


var _case_seconds: float = 0.0


func lab_scale() -> float:
	return 0.05 if float(_t["investigation"]) > 0.0 and float(_t["investigation"]) < 60.0 else 1.0


func _investigation() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _to_investigation() -> void:
	Session.request_state(Session.State.INVESTIGATION)
	_case_seconds = float(_t["investigation"]) if float(_t["investigation"]) > 0.0 else float(_current["timer_seconds"]) * Roles.timer_scale(roles.size())
	_deadline_ms = Time.get_ticks_msec() + int(_case_seconds * 1000)
	_investigation().host_begin(_current, roles, _on_accusation)
	var iv := get_parent().get_node_or_null("Interrogation") as Interrogation
	if iv:
		iv.host_begin(_current, roles)  # P10: the interview script stays on the host
	var lab := get_parent().get_node_or_null("ForensicsLab") as ForensicsLab
	if lab:
		lab.host_begin(_current)  # P11: so do the lab answers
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
	_c_investigation.rpc(_case_seconds)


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
	var left := maxf(0.0, (_deadline_ms - Time.get_ticks_msec()) / 1000.0)
	var parts := _investigation().score(solved, left, _case_seconds)
	var act := get_parent().get_node_or_null("Activity") as Activity
	if act:
		act.host_end(solved)  # P14-01: busy % per role for the playtest log
	var assist := get_parent().get_node_or_null("Assist") as Assist
	if assist:
		assist.host_clear()
	var score: int = parts["total"]
	var rep: int = score / 10
	var gold := solved and score >= 90
	_agency.record(_current, solved, score, rep, team, gold)
	agency_public = _agency.public()
	var result := {
		"number": _current["number"], "title": _current["title"], "solved": solved, "reason": reason,
		"solution": CaseLibrary.solution_text(_current), "score": score, "rep": rep,
		"reputation": _agency.reputation, "team": team,
		"correct": correct, "chosen": chosen, "parts": parts, "gold": gold,
	}
	Session.request_state(Session.State.RESULTS)
	_continues = {}
	_deadline_ms = Time.get_ticks_msec() + int(_t["results"] * 1000)
	_c_results.rpc(result)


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
	_current = {}
	_proposal = {}
	roles = {}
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
	briefing_started.emit(b, seconds, swap_s)


@rpc("authority", "call_local", "reliable")
func _c_investigation(seconds: float) -> void:
	investigation_started.emit(seconds)


@rpc("authority", "call_local", "reliable")
func _c_results(result: Dictionary) -> void:
	results_shown.emit(result)


@rpc("authority", "call_local", "reliable")
func _c_lobby(pub: Dictionary) -> void:
	agency_public = pub
	agency_changed.emit()
	returned_to_lobby.emit()
