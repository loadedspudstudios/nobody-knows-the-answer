class_name P32Test
extends Node
## Phase 32 checks: what each drawer's rules do, and that a lost case from drawers E and F never lets its answer out.
## rules() runs inside the normal autotest. --p32_shots plays cases 014 and 016 to a wrong accusation and takes pictures.


func _scene() -> Node:
	return get_tree().current_scene


func _d() -> Director:
	return _scene().get_node("Director") as Director


func _inv() -> Investigation:
	return _scene().get_node("Investigation") as Investigation


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func rules() -> Dictionary:
	var out := {}
	var d := _d()
	var inv := _inv()
	var tiers := CaseTiers.all()
	var harder := true
	for i: int in range(1, tiers.size()):
		var a: Dictionary = tiers[i - 1]
		var b: Dictionary = tiers[i]
		harder = harder and int(b["paper"]) <= int(a["paper"]) and float(b["wait"]) >= float(a["wait"]) and float(b["gap"]) <= float(a["gap"]) \
			and (b["strike"] as Array).size() <= (a["strike"] as Array).size() and float(b["rep"]) >= float(a["rep"]) and float(b["solve_target"]) < float(a["solve_target"])
	out["p32_each_drawer_is_harder"] = tiers.size() == 6 and harder
	var was := [d.case_public, inv._tokens, inv._case]
	var used := true
	var struck := true
	var fair := true
	for i: int in tiers.size():
		d.case_public = {"difficulty": i + 1}
		used = used and d.paper_max() == int(tiers[i]["paper"]) and is_equal_approx(d.wait_scale(), d.lab_scale() * float(tiers[i]["wait"]))
		for id: String in d._cases:
			if int(d._cases[id]["difficulty"]) == i + 1:
				inv._case = d._cases[id]
				inv._build_accusation()
				for field: String in ["who", "how", "why"]:
					struck = struck and (inv._tokens["labels"][field] as Array).size() == (2 if field in tiers[i]["strike"] else 3)
					fair = fair and inv._case["solution"][field] in (inv._tokens[field] as Dictionary).values()
	d.case_public = was[0]
	inv._tokens = was[1]
	inv._case = was[2]
	out["p32_paper_and_waits_follow_the_drawer"] = used
	out["p32_easy_forms_have_one_struck_out"] = struck
	out["p32_the_right_answer_is_never_struck"] = fair
	out["p32_only_lost_e_and_f_are_sealed"] = range(1, 7).map(func(n: int) -> String: return CaseTiers.sealed(n, false)) == ["", "", "", "", "count", "none"] \
		and range(1, 7).all(func(n: int) -> bool: return CaseTiers.sealed(n, true) == "")
	# the drawer's gap: the same quiet office, once with the easy rules and once with the unsolvable ones
	out["p32_harder_drawers_interrupt_more"] = _interruptions(tiers[5]) > _interruptions(tiers[0])
	return out


## How often a slow team of four is interrupted in ten simulated 15-minute cases.
func _interruptions(t: Dictionary) -> int:
	var n := 0
	for s: int in 10:
		var rng := RandomNumberGenerator.new()
		rng.seed = 32 + s
		var st := Pacing.fresh(900.0, rng)
		for sec: int in 900:
			var ctx := {"total": 900.0, "peers": [1, 2, 3, 4], "leads": [1], "open": {}, "team_open": false, "idle": {1: 5.0, 2: 5.0, 3: 5.0, 4: 5.0},
				"progress": 0.2 * sec / 900.0, "mood": "micromanager", "gap": t["gap"], "mercy": t["mercy"]}
			if not Pacing.tick(float(sec), st, ctx, rng).is_empty():
				n += 1
	return n


# --- screenshots: --p32_shots ----------------------------------------------------------------------

func _until(s: Session.State) -> void:
	while Session.state != s:
		await _wait(0.1)


func shots(prefix: String, snap: Callable) -> void:
	var d := _d()
	var inv := _inv()
	var ui := _scene().get_node("LobbyUI")
	var station := _scene().get_node("StationUI")
	ui.call("_close_resume")
	Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d.unlock_all = true
	d._t.merge({"panel": 0.2, "group": 0.2, "briefing": 0.6, "swap": 0.2, "investigation": 900.0, "results": 600.0, "stickers": 0.1}, true)
	var checks := {}
	for s: Dictionary in d.catalog:  # the one folder with both a drawer and a condition
		if s["id"] == "case_18":
			ui.call("open_folder", s)
	await _wait(0.5)
	await snap.call(prefix + "_folder_case_18.png")
	ui.call("close_folder")
	for id: String in ["case_01", "case_14", "case_16"]:
		if id != "case_01":
			for s: Dictionary in d.catalog:
				if s["id"] == id:
					ui.call("open_folder", s)
			await _wait(0.5)
			await snap.call("%s_folder_%s.png" % [prefix, id])
			ui.call("close_folder")
		d.request_propose(id)
		await _until(Session.State.INVESTIGATION)
		await _wait(0.6)
		station.call("open", Roles.LEAD)
		station.call("_show_tool", "accusation", "")
		await _wait(0.5)
		await snap.call("%s_form_%s.png" % [prefix, id])
		(station.get("_panel") as RetroScreen).closed.emit()
		var got := {}
		d.results_shown.connect(func(r: Dictionary) -> void: got.merge(r), CONNECT_ONE_SHOT)
		var sol: Dictionary = inv._case["solution"]
		var truth := CaseLibrary.solution_text(inv._case)
		var picks := {}  # right who, wrong how and why
		for field: String in ["who", "how", "why"]:
			for token: String in inv._tokens[field]:
				if (inv._tokens[field][token] == sol[field]) == (field == "who"):
					picks[field] = token
		inv._submit(1, picks)
		await _until(Session.State.RESULTS)
		await _wait(1.6)
		await snap.call("%s_front_%s.png" % [prefix, id])
		var sent := JSON.stringify(got)
		var told: bool = sent.contains(str(truth["how"])) or sent.contains(str(truth["why"])) or sent.contains("key_links") or got.has("recap") or not (got["correct"] as Dictionary).is_empty()
		checks["p32_%s_%s" % [id, "tells" if id == "case_01" else "keeps_its_answer"]] = told == (id == "case_01")
		var rec: Dictionary = d._agency.history.back()
		checks["p32_%s_record" % id] = (rec["correct"] as Dictionary).is_empty() == (id != "case_01") and (id == "case_01" or not JSON.stringify(rec).contains(str(truth["how"])))
		if id == "case_14":
			checks["p32_brutal_says_how_many"] = int(got.get("right", -1)) == 1
		if id == "case_16":
			checks["p32_unsolvable_says_nothing"] = not got.has("right") and int(got["parts"]["links"]) == 0
		d.request_continue()
		await _until(Session.State.LOBBY)
		await _wait(0.4)
		ui.call("open_records", int(rec["id"]))
		await _wait(0.6)
		await snap.call("%s_record_%s.png" % [prefix, id])
		(ui.get("_records") as RecordUI).close()
	for k: String in checks:
		print("[p32] %s %s" % ["ok" if checks[k] else "FAILED", k])
