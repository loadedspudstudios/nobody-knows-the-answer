class_name P25Test
extends Node
## Phase 25 checks inside the normal autotest: the exam table from sealed bag to match, the camera that can miss, the tape,
## the money, and that nobody's computer ever holds an answer. Also the --p25_shots screenshots.

const SECRETS: Array[String] = ["answer", "unlocks", "reply", "who_id", "moment", "miss", "matches", "steps_data", "say", "replies", "hits"]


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


## Nothing in a view may say which choice is right, what it leads to, or who somebody on a tape is.
static func clean(x: Variant) -> bool:
	if x is Dictionary:
		var d := x as Dictionary
		if SECRETS.any(func(k: String) -> bool: return d.has(k)):
			return false
		if d.has("who") and not (str(d["who"]).begins_with("p") or d["who"] in ["YOU", "THEM"]):
			return false
		return d.values().all(func(v: Variant) -> bool: return clean(v)) and not d.keys().any(func(k: Variant) -> bool: return k is String and (k as String).length() == 2 and (k as String).begins_with("S"))
	if x is Array:
		return (x as Array).all(func(v: Variant) -> bool: return clean(v))
	return true


## Every seat, during a case.
func run() -> Dictionary:
	var mine := _d().my_roles()
	var jobs := _work().jobs
	var want := 0
	for r: String in mine:
		want += {Roles.FORENSIC: 2, Roles.INTEL: 3, Roles.FIELD: 4}.get(r, 0)
	if Roles.FIELD in mine and not jobs.any(func(j: Dictionary) -> bool: return j["id"] == "J6"):
		want -= 1  # P33: nobody has found that witness yet
	return {
		"p25_only_my_departments_jobs": jobs.size() == want and jobs.all(func(j: Dictionary) -> bool: return j["role"] in mine),
		"p25_no_answers_on_my_computer": clean(jobs),
		"p25_three_choices_at_most": jobs.all(func(j: Dictionary) -> bool: return ((j["now"] as Dictionary).get("options", []) as Array).size() <= 3),
	}


## A client with an Intel or Forensics job works it out the honest way: by trying.
func play(mine: Array) -> Dictionary:
	var id := ""
	for j: Dictionary in _work().jobs:
		if j["kind"] == "finance":  # P33: the lab's own jobs need the Lead, see P33Test
			id = str(j["id"])
	if id == "":
		return {}
	var role := str(_work().mine(id)["role"])  # P33: with two roles, the other one's lab results may come back meanwhile
	var before := _count(role)
	var t0 := Time.get_ticks_msec()
	while not _work().mine(id).get("done", true) and Time.get_ticks_msec() - t0 < 40000:
		var j := _work().mine(id)
		var step := "%s/%d" % [id, int(j["step"])]
		if MiniGames.STEP_KIND.has(j["now"].get("type", "")):
			var g := (_scene().get_node("MiniGames") as MiniGames).mine(step)
			if not g.is_empty() and not g["done"]:
				await (get_parent().get_node("P33") as P33Test).solve(g)
		elif Time.get_ticks_msec() > int(j["lock_until_ms"]):
			for i: int in 3:
				if not (i in (j["now"]["used"] as Array)):
					_work().request_step.rpc_id(1, id, int(j["step"]), i)
					break
		await _wait(0.15)
	return {"p25_a_job_earns_one_item": bool(_work().mine(id).get("done", false)) and _count(role) == before + 1}


func _count(role: String) -> int:
	return _inv().evidence.filter(func(e: Dictionary) -> bool: return e["role"] == role).size()


func ghost_run() -> Dictionary:
	return {"p25_ghost_has_no_jobs": _work().jobs.is_empty()}


func _job(kind: String) -> Dictionary:
	for j: Dictionary in _work()._jobs.values():
		if j["kind"] == kind:
			return j
	return {}


func _unlock_now(id: String) -> void:
	_work()._st[id]["lock_ms"] = 0


## The host, during a case.
func host_run() -> Dictionary:
	var out := run()
	var inv := _inv()
	var work := _work()
	var held: Array = inv._roles.get(1, [])
	var me := Player.find(get_tree(), 1)
	var home := me.global_position
	inv._roles[1] = Roles.ALL.duplicate()
	# P25-01: only at the table
	var exam := _job("exam")
	var id := str(exam["id"])
	var st := work.host_state(id)
	# P33: what glows, and whose print it is, are mini games now
	var mg := _scene().get_node("MiniGames") as MiniGames
	var game := func(step: int, right: bool) -> void:
		var g: Dictionary = mg._games["%s/%d" % [id, step]]
		var n := MiniGame.of(g["kind"]).things_in(g["half"]["seen"]).size()
		mg.host_answer(1, g["job"] + "/%d" % step, int(g["try"]), int(g["half"]["answer"]) if right else (int(g["half"]["answer"]) + 1) % n)
	me.global_position = Vector3(0, 0.1, 0)
	game.call(0, true)
	var far: bool = int(st["step"]) == 0
	me.global_position = work._room().to_global(Vector3(5.5, 0.1, 0))
	inv._roles[1] = [Roles.FIELD]
	game.call(0, true)
	inv._roles[1] = Roles.ALL.duplicate()
	out["p25_exam_only_in_the_lab_by_forensics"] = far and int(st["step"]) == 0
	work.host_step(1, id, 0, 0)  # there is no way round the manual
	var strikes := mg.strikes
	game.call(0, false)
	var locked: bool = int(mg._games[id + "/0"]["lock_ms"]) > Time.get_ticks_msec() and int(st["step"]) == 0 and mg.strikes == strikes + 1
	game.call(0, true)
	locked = locked and int(st["step"]) == 0
	mg._games[id + "/0"]["lock_ms"] = 0
	game.call(0, true)
	game.call(0, true)  # a double click is still one click
	mg._c_strikes.rpc(strikes, "")
	_d().host_set_rate(MiniGames.CLOCK_RATE[strikes])
	out["p25_wrong_spot_costs_time"] = locked and int(st["step"]) == 1
	# P25-02: two bad photos, one page
	var queue := inv._queue.duplicate()
	work.host_step(1, id, 1, 0.9)
	var page: Dictionary = inv._queue.back() if inv._queue.size() > queue.size() else {}
	_unlock_now(id)
	var n := inv._queue.size()
	work.host_step(1, id, 1, 0.6)
	_unlock_now(id)
	out["p25_blurry_photo_is_inconclusive"] = int(st["step"]) == 1 and inv._queue.size() == n and str((page.get("label", {}) as Dictionary).get("state", "")) == EvidenceType.INCONCLUSIVE and str(page.get("eid", "x")) == ""
	inv._queue = queue
	work.host_step(1, id, 1, 0.1)
	# P25-03: the match says who and how sure
	var other := work.host_snapshot({})
	work.host_restore(JSON.parse_string(JSON.stringify(other)), {})
	st = work.host_state(id)
	out["p25_jobs_survive_a_save"] = int(st["step"]) == 2 and (st["trail"] as Array).size() == 1
	game.call(2, true)
	var e: Dictionary = inv._by_id[exam["unlocks"]]
	var name := ""
	for s: Dictionary in inv._case["suspects"]:
		if s["id"] == e["matches"]:
			name = str(s["name"]).to_upper()
	var state := str(inv._sheet_data(e, false)["label"]["state"])
	out["p25_match_says_who_and_how_sure"] = bool(st["done"]) and state == "MATCH: %s · %d%%" % [name, int(e["confidence"])]
	# P25-06: the tape has to have somebody on it
	var tape := _job("cctv")
	var tid := str(tape["id"])
	var ts := work.host_state(tid)
	work.host_step(1, tid, 0, int(tape["steps"][0]["answer"]))
	work.host_game_won(tid, 1, [])
	var s2: Dictionary = tape["steps"][2]
	work.host_step(1, tid, 2, float(Cctv.minutes(s2["window"][0])))
	var missed: bool = int(ts["step"]) == 2 and int(ts["lock_ms"]) > 0
	_unlock_now(tid)
	work.host_step(1, tid, 2, (Cctv.minutes(s2["moment"][0]) + Cctv.minutes(s2["moment"][1])) / 2.0)
	var view := work._view(tape)
	work.host_step(1, tid, 3, int(tape["steps"][3]["answer"]))
	out["p25_still_needs_somebody_in_it"] = missed and bool(ts["done"]) and (tape["unlocks"] in inv.unlocked_ids()) and EvidenceType.of(inv._by_id[tape["unlocks"]]) == EvidenceType.STILL
	out["p25_every_view_sent_is_clean"] = clean(view["now"]) and work.views_sent.all(func(x: Dictionary) -> bool: return clean(x["view"]) and x["peer"] != 0)
	out["p25_every_step_of_every_case_is_clean"] = _all_views()
	me.global_position = home
	inv._roles[1] = held
	if not (Roles.FORENSIC in held):
		work.host_sync_to(1)
	return out


## Every step of every case, as a player would get it.
func _all_views() -> bool:
	var work := _work()
	var keep := [work._jobs, work._st, _d()._current]
	var ok := true
	for cid: String in _d()._cases:
		_d()._current = _d()._cases[cid]
		for j: Dictionary in _d()._cases[cid]["jobs"]:
			for i: int in (j["steps"] as Array).size():
				var at := {"step": i, "used": [], "trail": [], "last": "", "good": true, "done": false, "shot": 0.0, "lock_ms": 0, "blurry": false,
					"approach": 1, "hung_up": 0, "hits": 0, "log": [], "conf": ""}
				ok = ok and clean(work._sanitize(j, at))
	work._jobs = keep[0]
	work._st = keep[1]
	_d()._current = keep[2]
	return ok


# --- screenshots: --p25_shots ------------------------------------------------------------------

func _look(at: Vector3, target: Vector3) -> void:
	var p := Player.find(get_tree(), 1)
	var d := target - (at + Vector3(0, Player.EYE_HEIGHT, 0))
	p.global_position = at
	p.set("_yaw", atan2(-d.x, -d.z))
	p.set("_pitch", atan2(d.y, Vector2(d.x, d.z).length()))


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
	work.host_sync_to(1)
	var room := work._room()
	_look(room.to_global(Vector3(4.9, 0.05, 1.5)), room.to_global(Vector3(7.0, 0.95, 0.0)))
	await _wait(1.5)
	await snap.call(prefix + "_table.png")
	var ui := _scene().get_node("ExamUI") as ExamUI
	var exam := _job("exam")
	var id := str(exam["id"])
	work.host_open_exam(1)
	await _wait(1.2)
	await snap.call(prefix + "_bag.png")
	ui._open[id] = true
	ui._refresh()
	await _wait(0.4)
	var mg := _scene().get_node("MiniGames") as MiniGames
	var uv: Dictionary = mg._games[id + "/0"]["half"]
	var at := ExamUI._at(uv["seen"]["at"][int(uv["answer"])])
	_turn_to(ui._mat, at)
	await _wait(0.2)
	ui._over._mouse = ui._mat.spot_at(at) + Vector2(18, 12)
	await _wait(0.3)
	await snap.call(prefix + "_uv.png")
	work.host_game_won(id, 0, uv["seen"]["at"][int(uv["answer"])])
	_unlock_now(id)
	await _wait(0.4)
	_turn_to(ui._mat, at)
	ui._over._mouse = ui._mat.spot_at(at) + Vector2(20, 14)
	await _wait(0.4)
	await snap.call(prefix + "_camera.png")
	work.host_step(1, id, 1, 0.0)
	await _wait(0.8)
	await snap.call(prefix + "_prints.png")
	work.host_game_won(id, 2, [])
	await _wait(1.0)
	await snap.call(prefix + "_match.png")
	ui.close()
	var station := _scene().get_node("StationUI")
	for kind: String in ["exam", "compare", "finance", "cctv", "search"]:
		var j := _job(kind)
		var thing := MiniGames.thing_of(j)  # P33-26: most of them are not on the computer any more
		var screen := station if thing == "" else _scene().get_node("GadgetUI")
		if thing == "":
			station.call("open", j["role"])
			station.call("_show_tool", j["tool"], j["id"])
		else:
			screen.call("open", thing, j["id"])
		for i: int in (j["steps"] as Array).size():
			if kind == "exam":
				break
			await _wait(0.7)
			var s: Dictionary = j["steps"][i]
			var cv: CaseworkView = null if thing != "" else (screen as Node).find_children("*", "CaseworkView", true, false)[0] as CaseworkView
			if s["type"] == "still":
				cv._line.set_value((Cctv.minutes(s["moment"][0]) + Cctv.minutes(s["moment"][1])) / 2.0)
			await _wait(0.3)
			await snap.call("%s_%s_%d.png" % [prefix, kind, i])
			if MiniGames.STEP_KIND.has(s["type"]):
				work.host_game_won(j["id"], i, [])
				continue
			work.host_step(1, j["id"], i, cv._line.value if s["type"] == "still" else int(s["answer"]))
		await _wait(0.6)
		await snap.call("%s_%s_done.png" % [prefix, kind])
		if thing == "":
			(station.get("_panel") as RetroScreen).closed.emit()
		else:
			screen.call("close")
	# the comparisons of all ten cases, sample on the left with the right one lying on it
	var sheet := Panel.new()
	sheet.size = Vector2(1280, 720)
	_scene().get_node("LobbyUI").add_child(sheet)
	var n := 0
	for cid: String in d._cases:
		for j: Dictionary in d._cases[cid]["jobs"]:
			if j["kind"] == "compare":
				var s: Dictionary = (j["steps"] as Array).back()
				for k: int in 4:
					var pv := PatternView.make(s["test"], s["options"][int(s["answer"]) if k == 0 else k - 1]["look"], Vector2(140, 130), k == 0)
					if k == 0:
						pv.lay_over(s["options"][int(s["answer"])]["look"])
					sheet.add_child(pv)
					pv.position = Vector2(20 + (n % 2) * 630 + k * 152, 10 + (n / 2) * 140)
				n += 1
	await _wait(0.4)
	await snap.call(prefix + "_patterns.png")
	sheet.queue_free()
	# how the new pieces look on the board, and as pages
	var board := inv.board_node()
	var spots: Array = []
	for j: Dictionary in inv._case["jobs"]:
		spots.append(j["unlocks"])
	var page := Image.create(5 * 330, 440, false, Image.FORMAT_RGBA8)
	page.fill(Color(0.35, 0.3, 0.26))
	for i: int in spots.size():
		var data := inv._sheet_data(inv._by_id[spots[i]], false)
		data["no"] = i + 1
		board._add_item(1, data, Vector2(-1.8 + i * 0.95, 0.1))
		var tex: Texture2D = await SheetRenderer.render(_scene(), data)
		var img := tex.get_image()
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
	bui.set("_pan", Vector2(0.1, 0.1))
	bui.set("_dist", 2.3)
	bui.call("_update_camera")
	await _wait(0.5)
	await snap.call(prefix + "_board.png")
	bui.call("close")


## Turn the thing so this point faces the lens.
static func _turn_to(v: EvidenceView, at: Vector3) -> void:
	var p := at - v._centre
	v._turn = Vector2(-atan2(p.x, p.z), 0.15)
	v.set_zoom(1.3)
