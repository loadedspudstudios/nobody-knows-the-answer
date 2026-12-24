class_name P27Test
extends Node
## Phase 27 checks inside the normal autotest: the six sections and the NOT TRUE patch, what a mouse-over says about a pinned
## thing, how the calls are graded, the recap, and that none of the answers reach a client early. Also --p27_shots.

var _answers: Dictionary = {}  # host: peer -> how that peer sees the board


func _scene() -> Node:
	return get_tree().current_scene


func _inv() -> Investigation:
	return _scene().get_node("Investigation") as Investigation


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


# --- on a client ---------------------------------------------------------------------------------

## Everything this peer has been sent so far, held against the answers in the case files.
func keeps_quiet(ghost: bool = false) -> Dictionary:
	var leads := _scene().get_node("Leads") as Leads
	var got := JSON.stringify([_inv().evidence, _inv().digs, _inv().waiting, _inv().board_node()._state(), leads.my_leads, leads.my_slips,
		Casework.of(self).jobs, _scene().get_node("LobbyUI").get("last_briefing")])
	var ok := (ghost or got.length() > 2000) and not got.contains("reliability") and not got.contains("\"truth\"") and not got.contains("cleared_by")
	for f: String in DirAccess.get_files_at("res://data/cases"):
		if f.ends_with(".json"):
			var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cases/" + f))
			for u: Dictionary in ((c.get("case", c) as Dictionary).get("reliability", {}) as Dictionary).get("untrue", []):
				ok = ok and not got.contains(JSON.stringify(u["truth"]).trim_prefix("\"").trim_suffix("\""))
			var frame: Dictionary = (c.get("case", c) as Dictionary).get("frame", {})  # P32-04: the obvious answer that is wrong
			ok = ok and (frame.is_empty() or not got.contains(JSON.stringify(frame["note"]).trim_prefix("\"").trim_suffix("\"").left(60)))
	return {"p27_answers_stay_with_the_host": ok}


func _seen() -> Array:
	var board := _inv().board_node()
	var ids := board.items.keys()
	ids.sort()
	return [ids.map(func(i: String) -> String: return "%s %s %s" % [i, InvestigationBoard.section_at(board.items[i]["p"]), board.quality(i)]), board.calls()]


@rpc("authority", "call_remote", "reliable")
func _ask() -> void:
	_answer.rpc_id(1, JSON.stringify(_seen()))


@rpc("any_peer", "call_remote", "reliable")
func _answer(seen: String) -> void:
	_answers[multiplayer.get_remote_sender_id()] = seen


# --- on the host, during a case --------------------------------------------------------------------

func host_run() -> Dictionary:
	var out := {}
	var inv := _inv()
	var board := inv.board_node()
	var case: Dictionary = inv._case
	var rel: Dictionary = case["reliability"]
	var false_ids: Array = (rel["untrue"] as Array).map(func(u: Dictionary) -> String: return u["item"])
	var honest: Array = (case["evidence"] as Array).filter(func(e: Dictionary) -> bool:
		return not (e["id"] in false_ids or e["id"] in rel["half"] or e.get("inconclusive", false) or e.get("timestamp", "") != "")).map(func(e: Dictionary) -> String: return e["id"])
	out["p27_six_sections_cover_the_board"] = InvestigationBoard.SECTIONS.size() == 6 and is_equal_approx((InvestigationBoard.SECTIONS.values() as Array).reduce(func(a: float, r: Rect2) -> float: return a + r.get_area(), 0.0), InvestigationBoard.W * InvestigationBoard.H) \
		and InvestigationBoard.SLOTS.all(func(s: String) -> bool: return InvestigationBoard.section_at(InvestigationBoard.slot_rect(s).get_center()) == "THEORIES") \
		and InvestigationBoard.section_at(InvestigationBoard.doubt_rect().get_center()) == "THEORIES"
	# start from a bare board, so nothing left over from the other checks is in the way
	var was := [board.items.duplicate(true), board.strings.duplicate(true), board.notes.duplicate(true)]
	board.items = {}
	board.strings = {}
	board.notes = {}
	board._bcast(&"_c_full", [board._state()])
	var mine: Array[String] = []
	var put := func(eid: String, p: Vector2) -> String:
		var iid := board._add_item(1, inv._sheet_data(inv._by_id[eid], false), p)
		mine.append(iid)
		return iid
	for name: String in InvestigationBoard.SECTIONS:
		put.call(honest[mine.size()], (InvestigationBoard.SECTIONS[name] as Rect2).get_center() if name != "THEORIES" else InvestigationBoard.slot_rect(inv._by_id[honest[mine.size()]]["slot"]).get_center())
	out["p27_each_section_takes_things"] = InvestigationBoard.SECTIONS.keys().all(func(n: String) -> bool: return mine.any(func(i: String) -> bool: return InvestigationBoard.section_at(board.items[i]["p"]) == n))
	var spot := InvestigationBoard.doubt_rect().get_center()
	var a: String = put.call(false_ids[0], spot)
	var b: String = put.call(false_ids[1], spot)
	out["p27_two_right_calls_score_ten"] = int(inv.score(false, 0, 1)["calls"]) == 10
	var c: String = put.call(honest[6], spot)
	out["p27_a_wrong_call_costs_five"] = int(inv.score(false, 0, 1)["calls"]) == 5 and inv.graded_calls()["wrong"] == [honest[6]]
	var fourth: String = put.call(honest[7], spot)
	out["p27_only_three_fit"] = board.calls() == [false_ids[0], false_ids[1], honest[6]] and not InvestigationBoard.in_doubt(board.items[fourth]["p"]) \
		and [a, b, c].all(func(i: String) -> bool: return InvestigationBoard.in_doubt(board.items[i]["p"])) and board.items[a]["p"] != board.items[b]["p"]
	board.host_string(1, mine[0], mine[1], "supports")
	var backed := board.quality(mine[0]).begins_with("BACKED UP")
	board.host_string(1, mine[0], fourth, "contradicts")
	out["p27_mouse_over_says_what_the_team_did"] = backed and (board.quality(mine[0]).begins_with("CLASHES") or board.quality(mine[0]) == "DISPUTED") \
		and board.quality(a).begins_with("NOT TRUE") and board.quality(mine[2]) == "" and EvidenceType.line(board.items[a]["d"], board.quality(a)).ends_with("WE THINK")
	# every client sees the same six sections, the same patch and the same words
	_answers = {}
	_ask.rpc()
	var peers := Array(multiplayer.get_peers()).filter(func(p: int) -> bool: return not (_scene().get_node("Director") as Director).is_ghost(p))
	var t0 := Time.get_ticks_msec()
	while not peers.all(func(p: int) -> bool: return _answers.has(p)) and Time.get_ticks_msec() - t0 < 8000:
		await _wait(0.1)
	out["p27_sections_and_calls_sync"] = peers.all(func(p: int) -> bool: return _answers.get(p, "") == JSON.stringify(_seen()))
	# taking it out again takes the call back
	board.host_move(1, c, Vector2(0, 0.4), true)
	board.host_move(1, a, Vector2(-1.5, 0.4), true)
	out["p27_a_call_can_be_taken_back"] = board.calls() == [false_ids[1]] and int(inv.score(false, 0, 1)["calls"]) == 5
	if not (rel["half"] as Array).is_empty():
		put.call(rel["half"][0], spot)
		out["p27_half_true_counts_neither_way"] = int(inv.score(false, 0, 1)["calls"]) == 5 and (inv.graded_calls()["open"] as Array).size() == 1
	var best := inv.score(true, 1, 1)
	out["p27_total_is_the_sum"] = int(best["total"]) == 60 + int(best["links"]) + int(best["calls"]) + 10 + int(best["paper"]) and int(best["paper"]) <= 5
	# the recap: who packed it, who pinned it, who tied it
	var k: Dictionary = case["key_links"][0]
	var hung := inv._hung.duplicate()
	var packed := inv._packed.duplicate()
	inv._packed[k["a"]] = "Ann"
	inv._packed.erase(k["b"])
	inv._hung.erase(k["b"])
	inv.host_pinned(k["b"], "Bob")
	inv.host_pinned(k["b"], "Cat")
	var ends: Array = [put.call(k["a"], Vector2(-2, 0.5)), put.call(k["b"], Vector2(-1, 0.5))]
	board.host_string(1, ends[1], ends[0], k["type"])
	var row: Dictionary = inv.recap()["links"][0]
	out["p27_recap_says_who_found_what"] = row["ends"][0]["packed"] == "Ann" and row["ends"][1]["hung"] == "Bob" and row["ends"][1]["packed"] == "" and row["tied"] == Net.display_name(1) \
		and row["ends"][0]["dept"] == inv._by_id[k["a"]]["role"] and not (row["ends"][0]["d"] as Dictionary).has("text") and (inv.recap()["untrue"] as Array).size() == false_ids.size()
	inv._hung = hung
	inv._packed = packed
	var page := RecapPage.new()
	add_child(page)
	var worst := inv.recap()
	worst["wrong"] = ["Interview: a very long name for one piece of evidence", "Two", "Three"]
	page.print_page({"number": case["number"], "recap": worst})
	await get_tree().process_frame
	await get_tree().process_frame
	out["p27_recap_fits_its_page"] = page.fits()
	page.queue_free()
	board.items = was[0]
	board.strings = was[1]
	board.notes = was[2]
	board._bcast(&"_c_full", [board._state()])
	return out


# --- screenshots: --p27_shots ------------------------------------------------------------------

func shots(prefix: String, snap: Callable) -> void:
	var d := _scene().get_node("Director") as Director
	var inv := _inv()
	var ui := _scene().get_node("LobbyUI")
	ui.call("_close_resume")
	Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t = {"panel": 0.2, "group": 0.2, "briefing": 0.5, "swap": 0.2, "investigation": 900.0, "results": 600.0}
	d.request_propose(OS.get_environment("CASE") if OS.get_environment("CASE") != "" else "case_01")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.8)
	for r: String in Roles.ALL:
		inv.paper[r] = 1
	var board := inv.board_node()
	var case: Dictionary = inv._case
	var who := ["Priya", "Josh", "Big Dave", "Mo"]
	var pin := func(eid: String, p: Vector2, n: int) -> String:
		if board.find_eid(eid) != "":
			return board.find_eid(eid)
		var data := inv._sheet_data(inv._by_id[eid], false)
		inv._numbers.get_or_add(eid, inv._numbers.size() + 3)
		data["no"] = inv._numbers[eid]
		var iid := board._add_item(1, data, p)
		board.items[iid]["nm"] = who[n % 4]
		board.items[iid]["c"] = n % 4
		board._bcast(&"_c_item", [iid, board.items[iid]])
		inv._packed[eid] = who[n % 4]
		inv._hung[eid] = who[(n / 2) % 4]
		return iid
	var bui := _scene().get_node("BoardUI")
	var close_up := func(at: Vector2, dist: float) -> void:
		bui.call("open", board)
		bui.set("_pan", at)
		bui.set("_dist", dist)
		bui.call("_update_camera")
	close_up.call(Vector2.ZERO, 6.2)
	await _wait(1.0)
	await snap.call(prefix + "_empty.png")
	var untrue: Array = case["reliability"]["untrue"]
	pin.call(untrue[0]["item"], InvestigationBoard.doubt_rect().get_center(), 0)
	pin.call(untrue[1]["item"], InvestigationBoard.doubt_rect().get_center(), 1)
	var at := [Vector2(-2.3, 0.4), Vector2(-1.3, 0.35), Vector2(-0.4, 0.42), Vector2(0.4, 0.36), Vector2(1.0, 0.4), Vector2(-1.8, 0.2)]
	for i: int in 2:
		var k: Dictionary = case["key_links"][i]
		board.host_string(1, pin.call(k["a"], at[i * 2], i), pin.call(k["b"], at[i * 2 + 1], i + 2), k["type"])
	board.host_string(1, pin.call(untrue[1]["item"], Vector2.ZERO, 0), pin.call(untrue[1]["by"], Vector2(1.2, 0.3), 3), "contradicts")
	var timed: Array = (case["evidence"] as Array).filter(func(e: Dictionary) -> bool: return e.get("timestamp", "") != "" and board.find_eid(e["id"]) == "")
	for i: int in mini(4, timed.size()):
		pin.call(timed[i]["id"], Vector2(3, 0), i)
	for i: int in (case["suspects"] as Array).size():
		var s: Dictionary = case["suspects"][i]
		board._add_item(1, {"title": s["name"], "text": "", "kind": "mugshot", "eid": "", "stamp": "", "role": "", "mug": s.get("mug", {}), "pin": {"piece": "mug", "big": s["name"]}}, Vector2(-4.5 + i * 0.68, 0.42))
	await _wait(2.0)
	await snap.call(prefix + "_board.png")
	close_up.call(Vector2(-1.1, -0.55), 1.9)
	await _wait(0.6)
	bui.set_process(false)  # no mouse here: put the tag up by hand
	bui.set("_hover_point", InvestigationBoard.doubt_rect().position + Vector2(0.3, 0.3))
	bui.call("_status_hover")
	var tag := bui.get("_status_tag") as Control
	tag.visible = true
	tag.reset_size()
	tag.position = Vector2(230, 450)
	await _wait(0.4)
	await snap.call(prefix + "_patch.png")
	bui.set_process(true)
	bui.call("close")
	var p := Player.find(get_tree(), 1)
	p.global_position = Vector3(-2.0, 0.05, -1.2)
	p.set("_yaw", 0.0)
	p.set("_pitch", 0.0)
	await _wait(0.6)
	await snap.call(prefix + "_room.png")
	d._finish_case(true, "The Lead nailed Who, How and Why.", {"who": true, "how": true, "why": true}, CaseLibrary.solution_text(case))
	await _wait(2.0)
	await snap.call(prefix + "_team.png")
	ui.call("turn_page")
	await _wait(1.2)
	await snap.call(prefix + "_front.png")
	ui.call("turn_page")
	await _wait(1.2)
	await snap.call(prefix + "_recap.png")
