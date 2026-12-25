class_name P34Test
extends Node
## Phase 34 checks: the answer on the Supervisor's window reaches only the Lead, the third paper needs the three-second
## hold, and the pages after the verdict come in the right order. --p34_shots takes the pictures. On every peer.
## `--part=endings` on the autotest host plays each Easy and Medium case with another culprit than the one it was written with, and
## looks through everything the clients were sent.

var _saw: Array = []  # client: [fields, was I the Lead, what I could read]
var _watching: Investigation
var _playing: bool = false  # client: this is the endings run
var _heard: int = 0  # client: clues looked at
var _leaks: Array[String] = []  # client: words only the host may have
const SECRETS: Array[String] = ["ways", "ending", "endings", "proof", "rules_out", "first_on_board", "earns", "untrue", "explanation", "key_links", "avoid", "hung"]


func _scene() -> Node:
	return get_tree().current_scene


func _inv() -> Investigation:
	return _scene().get_node("Investigation") as Investigation


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _process(_delta: float) -> void:
	if _watching or _scene() == null or _scene().get_node_or_null("Investigation") == null:
		return
	_watching = _inv()
	_watching.taped_changed.connect(func() -> void:
		_saw.append([_watching.taped.duplicate(), Roles.LEAD in (_scene().get_node("Director") as Director).my_roles(), _watching.taped_picks.duplicate()]))


## Host, who is the Lead: two answers up, one changed, and the third refused without the hold.
func window(inv: Investigation, picks: Dictionary) -> Dictionary:
	var out := {}
	var other := str((inv._tokens["who"] as Dictionary).keys().filter(func(t: String) -> bool: return t != picks["who"])[0])
	inv.request_tape("who", other)
	inv.request_tape("how", picks["how"])
	inv.request_tape("who", picks["who"])
	await _wait(0.3)
	out["p34_an_answer_can_be_changed"] = inv.taped.size() == 2 and inv.taped_picks == {"who": picks["who"], "how": picks["how"]}
	inv.request_tape("why", picks["why"])
	inv.request_tape("how", "nonsense")
	await _wait(0.2)
	out["p34_the_third_needs_the_hold"] = inv.taped.size() == 2 and not inv.submitted and inv.taped_picks["how"] == picks["how"]
	var snap := inv.host_snapshot({})
	out["p34_snapshot_keeps_the_answer_not_the_token"] = snap["taped"]["who"] == inv._case["solution"]["who"] and not JSON.stringify(snap["taped"]).contains(str(picks["who"]))
	var spots := get_tree().get_nodes_in_group("answer_spots")
	out["p34_three_places_on_the_window"] = spots.size() == 3 and spots.filter(func(s: AnswerSpot) -> bool: return s._sheet.visible).size() == 2
	var me := Player.find(get_tree(), 1)
	out["p34_the_last_one_says_so"] = spots.any(func(s: AnswerSpot) -> bool: return s.field == "why" and s.get_prompt(me).contains("hands it all in"))
	return out


## Client: everybody sees that papers went up; nobody but the Lead can read them.
func outside() -> Dictionary:
	var secret := {}
	if _playing:
		secret = {"p34_clients_got_clues": _heard > 2, "p34_nothing_secret_was_sent": _leaks.is_empty()}
		if not _leaks.is_empty():
			print("p34 leaks: ", _leaks.slice(0, 8))
	return secret.merged({
		"p34_everyone_sees_the_papers": _saw.any(func(s: Array) -> bool: return (s[0] as Array).size() == 2) and _saw.any(func(s: Array) -> bool: return (s[0] as Array).size() == 3),
		"p34_only_the_lead_can_read_them": _saw.all(func(s: Array) -> bool: return s[1] or (s[2] as Dictionary).is_empty()),
	})


# --- one culprit out of three ------------------------------------------------------------------------

## No game needed: what a seed deals, and what the office remembers.
func rules() -> Dictionary:
	var out := {}
	var d := _scene().get_node("Director") as Director
	var steps := true
	var other := true
	var same := true
	for id: String in d._cases:
		var base: Dictionary = d._cases[id]
		if not CaseEndings.has(base):
			continue
		var found := {}
		for s: int in range(1, 25):
			await get_tree().process_frame  # thousands of deals: without a pause the clients think the host is gone
			var c := CaseVariation.apply(base, s)
			found[c["ending"]] = true
			for team: int in [2, 3, 4]:
				var first := CaseDealer.deal(c, team)
				var earned: Array = (first["earns"] as Dictionary).values() + (first["hung"] as Array)
				steps = steps and CaseEndings.needed(first).all(func(e: String) -> bool: return e in earned or not (first["evidence"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] == e)[0].get("hidden", false))
				var before: Array = (first["earns"] as Dictionary).keys()
				var again := CaseDealer.deal(c, team, before)
				# the needed clues all have a second way in, so the second visit starts with other mini games
				for way: String in again["earns"]:
					if again["earns"][way] in CaseEndings.needed(again):
						other = other and not way in before
				same = same and JSON.stringify(CaseDealer.deal(CaseVariation.apply(base, s), team, before)) == JSON.stringify(again)
		steps = steps and found.size() == (base["endings"] as Array).size()
	out["p34_every_deal_has_the_whole_proof"] = steps
	out["p34_a_replay_starts_with_other_mini_games"] = other
	out["p34_the_same_seed_deals_the_same_case"] = same
	var was: Array = d._agency.history
	d._agency.history = []
	for r: Array in [[true, "Gordon Pike"], [false, "Marty Bloom"], [true, "Gordon Pike"], [true, "Wendy Hale"]]:
		d._agency.history.append({"case_id": "case_01", "solved": r[0], "chosen": {"who": r[1]}})
	out["p34_only_caught_culprits_are_remembered"] = d._agency.caught("case_01") == (["Gordon Pike", "Wendy Hale"] as Array[String]) and d._agency.caught("case_06").is_empty()
	d._agency.history = was
	return out


## Host: every Easy and Medium case with another culprit, played to the end with the whole proof on the board.
func endings() -> Dictionary:
	var out := {}
	var d := _scene().get_node("Director") as Director
	var inv := _inv()
	d.deal_all = false
	d.unlock_all = true  # 007 and 009 are locked for a new agency
	d._t.merge({"panel": 0.1, "group": 0.1, "briefing": 0.4, "swap": 0.1, "investigation": 300.0, "results": 20.0}, true)
	d.host_claim(1, Roles.LEAD)
	_c_play.rpc()
	await _wait(0.5)
	for want: Array in [["case_01", "gordon"], ["case_06", "barb"], ["case_08", "nina"], ["case_02", "linda"], ["case_07", "pearl"], ["case_09", "bruno"]]:
		var base: Dictionary = d._cases[want[0]]
		d._case_seed = 1
		while base["endings"][CaseEndings.pick(base, d._case_seed)]["id"] != want[1]:
			d._case_seed += 1
		d.request_propose(want[0])
		if not await _until(Session.State.INVESTIGATION, 15.0):
			out["p34_%s_starts" % want[1]] = false
			return out
		await _wait(0.6)
		var ending: Dictionary = base["endings"].filter(func(e: Dictionary) -> bool: return e["id"] == want[1])[0]
		var c: Dictionary = d._current
		var team := d.roles.size()
		out["p34_%s_did_it" % want[1]] = c["solution"]["who"] == ending["who"] and c["solution"]["how"] == ending["how"] and c["solution"]["why"] == ending["why"]
		var board := inv.board_node()
		var on_board: Array = board.items.values().map(func(it: Dictionary) -> String: return str(it["d"].get("eid", "")))
		out["p34_%s_part_of_the_proof_hangs_already" % want[1]] = (c["hung"] as Array).size() == clampi(4 - team, 0, 2) and (c["hung"] as Array).all(func(id: String) -> bool: return id in on_board)
		# do every mini game that was dealt, then hang the proof the way it is meant
		var got := true
		for way: String in c["earns"]:
			got = got and not inv._visible(inv._by_id[c["earns"][way]])
			inv._unlock(c["earns"][way], false)
			got = got and inv._visible(inv._by_id[c["earns"][way]])
		out["p34_%s_every_mini_game_earns_its_clue" % want[1]] = got
		await _wait(0.4)
		var at := {}
		for it: String in board.items:
			at[str(board.items[it]["d"].get("eid", ""))] = it
		for k: Dictionary in c["key_links"]:
			for x: String in ["a", "b"]:
				if k[x] != "" and not at.has(k[x]):
					var slot: String = inv._by_id[k[x]]["slot"]
					var p := InvestigationBoard.slot_rect(slot).get_center() if board.filled(slot) < InvestigationBoard.seats else Vector2(-2.0 + at.size() * 0.4, 0.3)
					at[k[x]] = board._add_item(1, inv._sheet_data(inv._by_id[k[x]], false), p)
			if k["b"] != "":
				board.host_string(1, at[k["a"]], at[k["b"]], k["type"])
		var picks := {}
		for field: String in AnswerSpot.FIELDS:
			for token: String in inv._tokens[field]:
				if inv._tokens[field][token] == c["solution"][field]:
					picks[field] = token
		var papers := await window(inv, picks)
		if papers.values().has(false):
			out.merge(papers, true)
		var res := {}
		d.results_shown.connect(func(r: Dictionary) -> void: res.merge(r), CONNECT_ONE_SHOT)
		inv.request_final({"why": picks["why"]})
		out["p34_%s_solved" % want[1]] = await _until(Session.State.RESULTS, 8.0) and bool(res.get("solved", false))
		out["p34_%s_the_whole_proof_scores" % want[1]] = int(res["parts"]["links"]) == 15 and (res["recap"]["links"] as Array).size() == 3
		d.request_continue()
		out["p34_%s_back_in_the_lobby" % want[1]] = await _until(Session.State.LOBBY, 8.0)
		var on_folder: Dictionary = d.agency_public["caught"][base["number"]]
		out["p34_%s_is_on_the_folder" % want[1]] = int(on_folder["of"]) == 3 and (on_folder["who"] as Array).size() == 1 and on_folder["who"][0]["name"] == res["solution"]["who"]
		await _wait(0.5)
	return out


func _until(s: Session.State, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Session.state != s and Time.get_ticks_msec() < end:
		await _wait(0.05)
	return Session.state == s


## Clients: vote for it, skip what can be skipped, and keep looking through what the host sends.
@rpc("authority", "reliable")
func _c_play() -> void:
	_playing = true
	var d := _scene().get_node("Director") as Director
	d.request_claim.rpc_id(1, [Roles.FIELD, Roles.FORENSIC, Roles.INTEL, Roles.FIELD][Net.color_index(multiplayer.get_unique_id()) % 4])
	d.vote_started.connect(func(_i: Dictionary) -> void: d.request_vote.rpc_id(1, true))
	d.reveal_started.connect(func(_p: Array, _s: float, skippable: bool) -> void:
		if skippable:
			d.request_skip.rpc_id(1))
	d.results_shown.connect(func(_r: Dictionary) -> void: d.request_continue.rpc_id(1))
	while true:
		await _wait(0.2)
		if Session.state == Session.State.INVESTIGATION:
			_look_through(d)


func _look_through(d: Director) -> void:
	var inv := _inv()
	var mine := d.my_roles()
	_heard = maxi(_heard, inv.evidence.size())
	for e: Dictionary in inv.evidence:
		if not e["role"] in mine:
			_leaks.append("%s is for %s" % [e["id"], e["role"]])
	var board := inv.board_node()
	var all: Array = [inv.evidence, inv.digs, inv.my_tasks(), Casework.of(self).jobs, inv.accusation_options, board.items, board.strings, d.catalog, d.agency_public]
	for bit: Variant in all:
		_keys(bit)
	if not (d._cases.is_empty() and d._current.is_empty() and inv._case.is_empty()):
		_leaks.append("a case file")


func _keys(x: Variant) -> void:
	if x is Dictionary:
		for k: Variant in x:
			if str(k) in SECRETS:
				_leaks.append(str(k))
			_keys(x[k])
	elif x is Array:
		for v: Variant in x:
			_keys(v)


# --- screenshots -------------------------------------------------------------------------------------

func _stand(at: Vector3, target: Vector3) -> void:
	var p := Player.find(get_tree(), 1)
	p.global_position = at
	var look := target - (at + Vector3(0, 1.45, 0))
	p.set("_yaw", atan2(-look.x, -look.z))
	p.set("_pitch", atan2(look.y, Vector2(look.x, look.z).length()))


## The empty window, two papers up, and the screens for them. Needs a running case.
func window_shots(prefix: String, snap: Callable) -> void:
	var inv := _inv()
	var ui := _scene().get_node("AnswerUI") as AnswerUI
	var spots := get_tree().get_nodes_in_group("answer_spots")
	var mid := (spots[1] as Node3D).global_position
	_stand(Vector3(mid.x - 2.3, 0.05, mid.z + 0.5), mid - Vector3(0, 0.1, 0))
	await _wait(0.8)
	await snap.call(prefix + "_window_empty.png")
	ui.open("who")
	ui.set("_pick", str(inv.accusation_options["who"][0][0]))
	ui.call("_lay_out")
	await _wait(0.6)
	await snap.call(prefix + "_window_who.png")
	ui.close()
	for f: String in ["who", "how"]:
		inv.request_tape(f, str(inv.accusation_options[f][0][0]))
	await _wait(0.7)
	await snap.call(prefix + "_window_two.png")
	ui.open("why")
	ui.set("_pick", str(inv.accusation_options["why"][0][0]))
	ui.call("_lay_out")
	await _wait(0.5)
	await snap.call(prefix + "_window_last.png")
	ui.close()


## The verdict itself, green and red. No case needed.
func verdict_shots(prefix: String, snap: Callable) -> void:
	var c: Dictionary = (_scene().get_node("Director") as Director)._cases["case_01"]
	get_viewport().disable_3d = true  # only the desk, so a slow machine gets enough frames
	for solved: bool in [true, false]:
		var said := CaseLibrary.solution_text(c)
		var v := VerdictScene.play(_scene(), {"solved": solved, "chosen": {"who": said["who"], "how": said["how"], "why": said["why"]}})
		var from := Time.get_ticks_msec()
		while is_instance_valid(v):
			await _wait(0.25)
			await snap.call("%s_%s_%04d.png" % [prefix, "solved" if solved else "failed", Time.get_ticks_msec() - from])


## P34-12: the folder and an old record of a case with two of its three culprits caught.
func caught_shots(prefix: String, snap: Callable) -> void:
	var d := _scene().get_node("Director") as Director
	var ui := _scene().get_node("LobbyUI")
	ui.call("_close_resume")
	d._agency.history = []
	for who: String in ["Gordon Pike", "Wendy Hale"]:
		d._agency.record({"case_id": "case_01", "number": "001", "title": d._cases["case_01"]["title"], "category": "theft", "solved": true, "gold": false, "score": 71, "team": [], "seconds": 500.0,
			"reason": "", "mistake": "Went digging 14 times. Some of it was the garden.", "chosen": {"who": who, "how": "Swapped it", "why": "Second place"}, "correct": {"who": true, "how": true, "why": true},
			"people": [{"name": "Intern", "tag": Net.players[1]["tag"], "roles": [Roles.LEAD], "look": {}, "title": "present", "earned": "", "pose": 1}]}, 5)
	d.agency_public = d._public()
	for id: String in ["case_01", "case_08"]:
		for s: Dictionary in d.catalog:
			if s["id"] == id:
				ui.call("open_folder", s)
		await _wait(0.6)
		await snap.call("%s_caught_%s.png" % [prefix, id])
		ui.call("close_folder")
	ui.call("open_records", 2)
	await _wait(1.4)
	await snap.call(prefix + "_caught_record.png")


## The window, then a whole ending: photo, front page.
func shots(prefix: String, snap: Callable) -> void:
	var d := _scene().get_node("Director") as Director
	var ui := _scene().get_node("LobbyUI")
	ui.call("_close_resume")
	Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t.merge({"panel": 0.2, "group": 0.2, "briefing": 0.6, "swap": 0.2, "investigation": 900.0, "results": 600.0, "stickers": 0.1}, true)
	d.request_propose("case_01")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.6)
	await window_shots(prefix, snap)
	var inv := _inv()
	var picks := {}
	for field: String in AnswerSpot.FIELDS:
		for token: String in inv._tokens[field]:
			if inv._tokens[field][token] == inv._case["solution"][field]:
				picks[field] = token
	inv._submit(1, picks)
	await _wait(1.0)
	(ui.get("_verdict") as VerdictScene).skip()
	await _wait(1.0)
	await snap.call(prefix + "_photo.png")
	ui.call("turn_page")
	await _wait(1.6)
	await snap.call(prefix + "_front.png")
