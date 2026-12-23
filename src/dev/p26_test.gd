class_name P26Test
extends Node
## Phase 26 checks inside the normal autotest: the three ways to talk to a witness, the scene visit, the ID report, asking
## a teammate whether a line is true, and the Lead's cards. Also the --p26_shots screenshots.


func _scene() -> Node:
	return get_tree().current_scene


func _d() -> Director:
	return _scene().get_node("Director") as Director


func _inv() -> Investigation:
	return _scene().get_node("Investigation") as Investigation


func _work() -> Casework:
	return _scene().get_node("Casework") as Casework


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## A client in Field works out who or what fits, by trying.
func play(mine: Array) -> Dictionary:
	if not Roles.FIELD in mine:
		return {}
	var id := ""
	for j: Dictionary in _work().jobs:
		if j["kind"] == "identify":
			id = str(j["id"])
	var before := _inv().evidence.size()
	var t0 := Time.get_ticks_msec()
	while not _work().mine(id).get("done", true) and Time.get_ticks_msec() - t0 < 40000:
		var j := _work().mine(id)
		if Time.get_ticks_msec() > int(j["lock_until_ms"]):
			for i: int in 3:
				if not (i in (j["now"]["used"] as Array)):
					_work().request_step.rpc_id(1, id, int(j["step"]), i)
					break
		await _wait(0.15)
	return {"p26_identification_earns_one_report": bool(_work().mine(id).get("done", false)) and _inv().evidence.size() == before + 1}


func _jobs(kind: String) -> Array:
	return _work()._jobs.values().filter(func(j: Dictionary) -> bool: return j["kind"] == kind)


## Ring a witness: how = the approach, picks = which question each time (-1 for the useful one, -2 for a useless one).
func _ring(j: Dictionary, how: int, picks: Array) -> Dictionary:
	var work := _work()
	var st := work.host_state(j["id"])
	st["lock_ms"] = 0
	work.host_step(1, j["id"], 0, how)
	for p: int in picks:
		var at := int(st["step"])
		var a := int(j["steps"][at]["answer"])
		work.host_step(1, j["id"], at, a if p == -1 else (a + 1) % 3)
	return st


## Put a finished job back to its start, for the next try.
func _again(j: Dictionary) -> void:
	(_work().host_state(j["id"]) as Dictionary).merge({"step": 0, "lock_ms": 0, "used": [], "trail": [], "last": "", "done": false,
		"approach": -1, "hits": 0, "log": [], "conf": ""}, true)


## The host, during a case.
func host_run() -> Dictionary:
	var out := {}
	var inv := _inv()
	var work := _work()
	var leads := _scene().get_node("Leads") as Leads
	var board := inv.board_node()
	var held: Array = inv._roles.get(1, [])
	inv._roles[1] = [Roles.FIELD]
	# P26-02: what each way of asking gets you
	var w: Dictionary = _jobs("witness")[0]
	work.host_open_after("D21")  # P33: somebody has found them
	inv._roles[1] = [Roles.LEAD]
	work.host_step(1, w["id"], 0, 1)
	var kept_out := int(work.host_state(w["id"])["step"]) == 0
	inv._roles[1] = [Roles.FIELD]
	out["p26_only_field_rings_witnesses"] = kept_out
	var was: Dictionary = work.host_state(w["id"]).duplicate(true)
	var got: Array = []
	for t: Array in [[0, [-1, -1, -1]], [0, [-2, -2, -1]], [1, [-1, -1, -1]], [1, [-2, -1, -1]], [2, [-1, -1]]]:
		_again(w)
		var st := _ring(w, t[0], t[1])
		got.append(str(st["conf"]) if st["done"] else "")
	out["p26_how_you_ask_decides_how_sure"] = got == [Casework.HALF_SURE, Casework.HALF_SURE, Casework.SURE, Casework.HALF_SURE, Casework.SURE]
	var refused: Array = []
	for t: Array in [[0, [-1, -1, -2]], [1, [-2, -2, -1]], [2, [-2, -1]]]:
		_again(w)
		var st := _ring(w, t[0], t[1])
		refused.append(not st["done"] and int(st["step"]) == 0 and int(st["lock_ms"]) > Time.get_ticks_msec())
	out["p26_bad_questions_mean_no_signature"] = refused == [true, true, true]
	_again(w)
	var st2 := _ring(w, 1, [-1, -1, -1])
	out["p26_statement_is_signed_and_typed"] = bool(st2["done"]) and w["unlocks"] in inv.unlocked_ids() and EvidenceType.of(inv._by_id[w["unlocks"]]) == EvidenceType.STATEMENT \
		and inv._state(inv._by_id[w["unlocks"]], "").begins_with(Casework.SURE)
	if was["done"]:
		work._st[w["id"]] = was
	# P26-05, P26-06
	for kind: String in ["scene", "identify"]:
		var j: Dictionary = _jobs(kind)[0]
		var s := work.host_state(j["id"])
		if not s["done"]:
			s["lock_ms"] = 0
			work.host_step(1, j["id"], int(s["step"]), (int(j["steps"][int(s["step"])]["answer"]) + 1) % 3)
			var locked := int(s["lock_ms"]) > Time.get_ticks_msec()
			s["lock_ms"] = 0
			for i: int in range(int(s["step"]), (j["steps"] as Array).size()):
				work.host_step(1, j["id"], i, int(j["steps"][i]["answer"]))
			out["p26_%s_wrong_pick_costs_time" % kind] = locked
		var e: Dictionary = inv._by_id[j["unlocks"]]
		var marks: Dictionary = inv._sheet_data(e, false)["pin"]
		out["p26_%s_report" % kind] = bool(s["done"]) and j["unlocks"] in inv.unlocked_ids() and (marks.get("ring", false) if kind == "scene" else marks.get("ticks", []) == j["steps"][0]["wanted"])
	# P26-04: a line goes to somebody who can check it, and what they send back goes on the statement
	var eid := str(w["witness"])
	var to := ""
	for r: String in [Roles.INTEL, Roles.FORENSIC]:
		if r in leads.slip_targets(1):
			to = r
	if to != "":
		var lines := Investigation.lines_of(inv._by_id[eid]["body"])
		var asked := inv.host_check(1, eid, 0, to) and not inv.host_check(1, eid, 0, to) and inv._state(inv._by_id[eid], "").ends_with(EvidenceType.CHECKING)
		var sid: String = leads._slips.keys().back()
		var slip: Dictionary = leads._slips[sid]
		out["p26_needs_checking_goes_to_a_teammate"] = asked and str(slip["subject"]).contains(lines[0]) and slip["to_role"] == to and not inv.host_check(1, eid, 9, to)
		inv.host_checked(eid, "")
		out["p26_an_answer_lands_on_the_statement"] = inv._state(inv._by_id[eid], "").ends_with(EvidenceType.NO_CHECK)
		leads._slips.erase(sid)
	out["p26_a_statement_has_three_lines_at_most"] = _d()._cases.values().all(func(c: Dictionary) -> bool:
		return (c["evidence"] as Array).all(func(e: Dictionary) -> bool: return Investigation.lines_of(e["body"]).size() in [1, 2, 3]))
	# P26-07, P26-08
	inv._roles[1] = [Roles.LEAD]
	var queue := inv._queue.duplicate()
	var paper := inv.paper.duplicate()
	var stamped: Array = inv._case["evidence"].filter(func(e: Dictionary) -> bool: return inv._sheet_data(e, false).get("stamp", "") != "" and not e.get("hidden", false))
	var pins: Array = []
	for i: int in 2:
		pins.append(board._add_item(1, inv._sheet_data(stamped[i], false), Vector2(InvestigationBoard.TIMELINE_X + 0.5 + i * 0.5, 0.2 + i * 0.4)))
	inv.paper[Roles.LEAD] = 1
	var n := inv._queue.size()
	var sheet: Dictionary = {}
	if inv.host_timeline(1):
		sheet = inv._queue.back()
	out["p26_timeline_prints_for_one_sheet"] = inv._queue.size() == n + 1 and int(inv.paper[Roles.LEAD]) == 0 and str(sheet.get("text", "")).split("\n").size() >= 2 and not inv.host_timeline(1)
	board.host_string(1, pins[0], pins[1], "supports")
	var blue := board.clashes().size()
	for k: String in board.strings.keys():
		if [board.strings[k]["a"], board.strings[k]["b"]].all(func(x: String) -> bool: return x in pins):
			board.strings[k]["t"] = "contradicts"
			out["p26_red_string_makes_a_card"] = board.clashes().size() == blue + 1 and inv.host_clash(1, k) and (inv._queue.back()["pin"]["ends"] as Array).size() == 2 \
				and not ["kind", "note", "contradiction"].any(func(x: String) -> bool: return (inv._queue.back()["pin"] as Dictionary).has(x))
			board.strings[k]["t"] = "supports"
			out["p26_blue_string_makes_none"] = not inv.host_clash(1, k)
	out["p26_opportunity_card"] = inv.host_chance(1, 1, 2) and str(inv._queue.back()["text"]).contains(Investigation.CHANCES[2]) and not inv.host_chance(1, 3, 0) and not inv.host_chance(1, 0, 3)
	inv._roles[1] = [Roles.INTEL]
	out["p26_cards_are_the_leads"] = not inv.host_chance(1, 0, 0) and not inv.host_timeline(1)
	for iid: String in pins:
		board._remove_item(iid)
	inv._queue = queue
	inv.paper = paper
	inv._c_paper.rpc(paper)
	inv._roles[1] = held
	work.host_sync_to(1)
	return out


# --- screenshots: --p26_shots ------------------------------------------------------------------

func _page(station: Node, role: String, tool: String, id: String = "") -> void:
	station.call("open", role)
	station.call("_show_tool", tool, id)
	await _wait(0.5)


func shots(prefix: String, snap: Callable) -> void:
	var d := _d()
	var inv := _inv()
	var work := _work()
	(_scene().get_node("LobbyUI") as Node).call("_close_resume")
	Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t = {"panel": 0.2, "group": 0.2, "briefing": 0.5, "swap": 0.2, "investigation": 900.0, "results": 600.0}
	d.request_propose(OS.get_environment("CASE") if OS.get_environment("CASE") != "" else "case_01")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.8)
	inv._roles[1] = Roles.ALL.duplicate()
	d.roles[1] = Roles.ALL.duplicate()
	for r: String in Roles.ALL:
		inv.paper[r] = 6
	inv._c_paper.rpc(inv.paper)
	work.host_open_after("D21")
	work.host_sync_to(1)
	for e: Dictionary in inv._case["evidence"]:
		if not e.get("hidden", false) and not inv.evidence.any(func(x: Dictionary) -> bool: return x["id"] == e["id"]):
			inv.evidence.append(inv._sanitize(e))
	var station := _scene().get_node("StationUI")
	var part := OS.get_environment("PART")  # "jobs" or "cards" takes only those pictures
	for j: Dictionary in _jobs("witness") + _jobs("scene") + _jobs("identify") if part != "cards" else []:
		await _page(station, j["role"], j["tool"], j["id"])
		for i: int in (j["steps"] as Array).size():
			await _wait(0.4)
			await snap.call("%s_%s_%s_%d.png" % [prefix, j["kind"], j["id"], i])
			work.host_step(1, j["id"], i, int(j["steps"][i].get("answer", 1)))
		await _wait(0.5)
		await snap.call("%s_%s_%s_done.png" % [prefix, j["kind"], j["id"]])
	var w: Dictionary = _jobs("witness")[0]
	inv._set_check(w["witness"], "")
	for x: Dictionary in inv.evidence:
		if x["id"] == w["witness"]:
			station.set("_item", x)
			station.set("_job", "")
			station.set("_tool", x["tool"])
	station.call("_refresh_viewer")
	await _wait(0.4)
	await snap.call(prefix + "_statement.png")
	station.set("_check_line", 0)
	station.call("_refresh_viewer")
	await _wait(0.4)
	await snap.call(prefix + "_check.png")
	station.call("close")
	if part == "jobs":
		return
	# the board, with everything new on it
	var board := inv.board_node()
	var timed: Array = inv._case["evidence"].filter(func(e: Dictionary) -> bool: return inv._sheet_data(e, false).get("stamp", "") != "")
	for i: int in mini(4, timed.size()):
		board._add_item(1, inv._sheet_data(timed[i], false), Vector2(InvestigationBoard.TIMELINE_X + 0.6 + (i % 2) * 0.7, 0.5 - (i / 2) * 0.8))
	var pair: Array = [inv._case["contradictions"][0]["a"], inv._case["contradictions"][0]["b"]]
	var a := board._add_item(1, inv._sheet_data(inv._by_id[pair[0]], false), Vector2(-2.6, 0.3))
	var b := board._add_item(1, inv._sheet_data(inv._by_id[pair[1]], false), Vector2(-1.0, 0.3))
	board.host_string(1, a, b, "contradicts")
	await _page(station, Roles.LEAD, "theory")
	for c: String in ["theory", "clash", "chance", "timeline"]:
		station.set("_card", c)
		station.set("_chance", [2, 1])
		station.call("_refresh_viewer")
		await _wait(0.4)
		await snap.call("%s_card_%s.png" % [prefix, c])
	station.call("close")
	inv._queue.clear()
	for sid: String in board.strings:
		if board.strings[sid]["t"] == "contradicts":
			inv.host_clash(1, sid)
	inv.host_chance(1, 2, 1)
	inv.host_timeline(1)
	var cards: Array = inv._queue.duplicate(true)
	inv._queue.clear()
	for kind: String in ["witness", "scene", "identify"]:
		cards.append(inv._sheet_data(inv._by_id[_jobs(kind)[0]["unlocks"]], false))
	var page := Image.create(cards.size() * 330, 440, false, Image.FORMAT_RGBA8)
	page.fill(Color(0.35, 0.3, 0.26))
	for i: int in cards.size():
		var data: Dictionary = cards[i]
		var at := Vector2(-1.8, -0.1) if i == 0 else Vector2(-3.6 + i * 0.75, -0.75)
		board._add_item(1, data, board._between(data, at) if data["type"] == EvidenceType.CLASH else at)
		var img := (await SheetRenderer.render(_scene(), data) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.resize(int(420.0 * img.get_width() / img.get_height()), 420, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGBA8)
		page.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i * 330 + 10, 10))
	page.save_png(prefix + "_pages.png")
	await _wait(1.5)
	var bui := _scene().get_node("BoardUI")
	bui.call("open", board)
	bui.set("_pan", Vector2(-1.5, 0.0))
	bui.set("_dist", 2.3)
	bui.call("_update_camera")
	await _wait(0.5)
	await snap.call(prefix + "_board.png")
	bui.call("close")
	# all nine places
	var wall := Panel.new()
	wall.size = Vector2(1280, 720)
	_scene().get_node("LobbyUI").add_child(wall)
	var n := 0
	for s: String in ["gate", "hall", "room", "lot", "stage", "garden", "dock", "street", "stalls"]:
		var v := SceneView.make(s, s.capitalize(), Vector2(416, 230))
		wall.add_child(v)
		v.position = Vector2(8 + (n % 3) * 424, 6 + (n / 3) * 238)
		n += 1
	await _wait(0.4)
	await snap.call(prefix + "_scenes.png")
	wall.queue_free()
	# the desks
	var glass := Vector3(Interrogation.GLASS_X, 0, Interrogation.GLASS_Z)
	for spot: Array in [["glass", glass + Vector3(2.6, 0.05, 1.5), glass + Vector3(0.2, 0.9, 0.2)], ["desk", Vector3(-5.75, 0.05, -1.35), Vector3(-5.55, 0.78, -2.3)]]:
		_look(spot[1], spot[2])
		await _wait(0.6)
		await snap.call("%s_office_%s.png" % [prefix, spot[0]])


func _look(at: Vector3, target: Vector3) -> void:
	var p := Player.find(get_tree(), 1)
	var dir := target - (at + Vector3(0, Player.EYE_HEIGHT, 0))
	p.global_position = at
	p.set("_yaw", atan2(-dir.x, -dir.z))
	p.set("_pitch", atan2(dir.y, Vector2(dir.x, dir.z).length()))
