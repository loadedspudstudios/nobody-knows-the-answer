class_name P21Test
extends Node
## P21 checks inside the autotest: titles, unlock rules, case records and who may read them, office growth.
## Also the pictures:  -- --host --screenshot=/tmp/x --p21_shots


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _d() -> Director:
	return get_tree().current_scene.get_node("Director") as Director


## Rules that need no game running.
func rules() -> Dictionary:
	var out := {}
	var won := Titles.award({1: {"print": 9, "note": 3}, 2: {"print": 4}, 3: {}, 4: {}}, {4: ["present"]})
	out["p21_one_title_each_and_no_title_twice"] = won[1]["id"] == "filing_cabinet" and won[2]["id"] == "present" and won[3]["id"] == "present" and not won.has(4)
	won = Titles.award({1: {"print": 9, "note": 3}, 2: {"print": 4}}, {1: ["filing_cabinet"]})
	out["p21_new_titles_come_first"] = won[1]["id"] == "novelist" and won[2]["id"] == "filing_cabinet"
	out["p21_every_title_rule_is_known"] = Titles.ALL.values().all(func(t: Dictionary) -> bool: return t.has_all(["name", "by", "from", "why"]))
	var plain := true
	var locked := true
	for cat: String in Closet.ITEMS:
		var items: Array = Closet.ITEMS[cat]
		for i: int in items.size():
			var r := Closet.rule(cat, i)
			plain = plain and (i >= 3 or r.is_empty()) and (not r.has("title") or Titles.ALL.has(r["title"]))
			if not r.is_empty():
				locked = locked and int(Closet.allowed({cat: i}, 0, [])[cat]) == int(Closet.DEFAULT[cat]) and int(Closet.allowed({cat: i}, 9999, Titles.ALL.keys())[cat]) == i
	out["p21_first_three_of_everything_are_free"] = plain
	out["p21_locked_clothes_need_their_rule"] = locked
	out["p21_old_looks_still_fit"] = Closet.clean({"hat": 1, "accessory": 1, "skin": 7}) == {"hat": 1, "outfit": 0, "face": 2, "neck": 1, "pants": 0, "shoes": 0, "body": 0, "skin": 7, "style": 0, "hair": 1} and Closet.clean("junk") == Closet.DEFAULT
	var old := CaseRecords.clean_history([{"number": "003", "title": "Old", "solved": true, "score": 71.0, "team": ["Ann"]}, 5, {"id": 9.0, "number": "004", "title": "Newer", "solved": false, "score": 3.0}, {"number": "x"}])
	out["p21_old_case_files_get_a_number"] = old.size() == 2 and old[0]["id"] == 1 and old[1]["id"] == 9 and CaseRecords.detail(old[0], "me")["sealed"]
	var c: Dictionary = _d()._cases["case_01"]
	var wrong := {"who": false, "how": true, "why": true}
	out["p21_worst_mistake_names_the_accused"] = CaseRecords.worst_mistake(c, false, wrong, {"who": "Gordon Pike"}, 99.0, {}, {}, 3) == "Incorrectly accused Gordon Pike, rival pumpkin grower."
	out["p21_growth_opens_once"] = OfficeGrowth.opened(9, 21).size() == 2 and OfficeGrowth.opened(21, 34).is_empty()
	return out


## Host, back in the lobby after a finished case. `res` is what the results page got.
func after_case(res: Dictionary) -> Dictionary:
	var d := _d()
	var out := {}
	var r: Dictionary = d._agency.history.back()
	var team: Array = (res["photo_of"] as Dictionary).keys()  # an office ghost is in the office but not on the case
	out["p21_record_is_complete"] = r.has_all(["id", "number", "title", "category", "solved", "gold", "score", "team", "seconds", "mistake", "chosen", "correct", "people", "when"]) \
		and str(r["mistake"]) != "" and int(r["id"]) == int(res["record"]) and (r["people"] as Array).size() == team.size() and team.size() >= 2
	out["p21_wall_has_no_accusation"] = (d.agency_public["wall"] as Array).all(func(h: Dictionary) -> bool: return not h.has("chosen") and not h.has("reason") and not JSON.stringify(h).contains("\"tag\""))
	var mine := str(Net.players[1]["tag"])
	out["p21_record_opens_for_its_team_only"] = not CaseRecords.detail(r, mine)["sealed"] and CaseRecords.detail(r, "someone_else")["sealed"] and not CaseRecords.detail(r, "someone_else").has("chosen")
	out["p21_everyone_has_a_title"] = team.all(func(id: int) -> bool:
		var p: Dictionary = Net.players[id]
		return not (p["titles"] as Array).is_empty() and p["title"] in p["titles"])
	return out


## Host, before any case: the photo pose goes nowhere, and what reputation buys turns up.
func growth() -> Dictionary:
	var o := get_tree().current_scene as Node3D
	var g := OfficeGrowth.new()
	o.add_child(g)
	var before := InvestigationBoard.clamp_to_board(Vector2(-9, -9))
	var had := InvestigationBoard.extra
	g.refresh(o, {"reputation": 0})
	var empty := g.get_child_count() == 0 and InvestigationBoard.extra == had
	g.queue_free()
	InvestigationBoard.extra = OfficeGrowth.BOARD_EXTRA
	var wide := InvestigationBoard.clamp_to_board(Vector2(-9, -9))
	InvestigationBoard.extra = had
	return {"p21_new_agency_has_no_extras": empty, "p21_bigger_board_takes_pins": wide.x < before.x - 1.0 and wide.y > before.y}


## A client, back in the lobby after the second case.
func client_run() -> Dictionary:
	var d := _d()
	var me := multiplayer.get_unique_id()
	var got := {}
	d.index_received.connect(func(rows: Array) -> void: got["rows"] = rows, CONNECT_ONE_SHOT)
	d.record_received.connect(func(r: Dictionary) -> void: got["record"] = r, CONNECT_ONE_SHOT)
	d.request_index.rpc_id(1)
	d.request_record.rpc_id(1, int((d.agency_public["wall"] as Array).back()["id"]))
	await _wait(0.6)
	var r: Dictionary = got.get("record", {})
	var out := {"p21_binder_lists_every_case": (got.get("rows", []) as Array).size() == int(d.agency_public["cases"]),
		"p21_i_can_read_my_own_case": not r.get("sealed", true) and (r.get("chosen", {}) as Dictionary).size() == 3,
		"p21_title_saved_with_me": not (Net.local_profile["titles"] as Array).is_empty() and Net.local_profile["titles"] == Net.players[me]["titles"]}
	# Clothes: one I haven't earned is refused, one that my title opens is worn.
	d.request_cosmetics.rpc_id(1, {"neck": 4, "hat": 5}, str(Net.players[me]["title"]))
	await _wait(0.5)
	var worn: Dictionary = Net.players[me]["cosmetics"]
	out["p21_locked_clothes_refused"] = int(worn["neck"]) == 0
	out["p21_title_opens_clothes"] = int(worn["hat"]) == (5 if "present" in (Net.players[me]["titles"] as Array) else 0)
	return out


# --- pictures ------------------------------------------------------------------------------------

const CAST: Array[Array] = [
	["Josh", "", {"hat": 3, "outfit": 2, "face": 3, "neck": 3, "pants": 1, "shoes": 3, "skin": 0, "hair": 1}],
	["Priya", "", {"hat": 4, "outfit": 3, "face": 2, "neck": 1, "pants": 2, "shoes": 1, "skin": 1, "hair": 0}],
	["Big Dave", "", {"hat": 5, "outfit": 1, "face": 0, "neck": 5, "pants": 3, "shoes": 4, "skin": 2, "hair": 0}],
	["Mo", "", {"hat": 2, "outfit": 5, "face": 5, "neck": 2, "pants": 5, "shoes": 2, "skin": 1, "hair": 2}],
]
const STORY: Array[Array] = [  # solved, score, gold, mistake, titles
	[false, 21, false, "Incorrectly accused Gordon Pike, rival pumpkin grower.", ["misidentification", "wrongfully_accused", "filing_cabinet", "present"]],
	[true, 74, false, "Needed 6 coffees. Nobody slept until Thursday.", ["string_theorist", "enthusiast", "coffee_addict", "timeline"]],
	[false, 12, false, "Ran out of time while still pointing at things.", ["novelist", "room_service", "present", "coworker"]],
	[true, 93, true, "No mistakes. Everyone is a little suspicious about that.", ["good_at_this", "timeline", "fingerprint", "filing_cabinet"]],
	[true, 68, false, "Finished with 9 seconds to spare.", ["eleventh_hour", "string_theorist", "enthusiast", "coffee_addict"]],
]


func _story(d: Director, cases: int) -> void:
	d._agency.history = []
	for i: int in cases:
		var s: Array = STORY[(i + STORY.size() * 3 - cases) % STORY.size()]
		var c: Dictionary = d._cases[d.catalog[i % 6]["id"]]
		var people: Array = []
		for k: int in CAST.size():
			people.append({"name": CAST[k][0], "tag": Net.players[1]["tag"] if k == 0 else "x%d" % k, "roles": [[Roles.LEAD], [Roles.FORENSIC], [Roles.INTEL], [Roles.FIELD]][k],
				"look": CAST[k][2], "title": s[4][k], "earned": s[4][k], "pose": (i + k) % 3})
		d._agency.record({"case_id": c["id"], "number": c["number"], "title": c["title"], "category": c["category"], "solved": s[0], "gold": s[2], "score": s[1], "team": [],
			"seconds": 640.0 + i * 31, "reason": "", "mistake": s[3], "people": people,
			"chosen": {"who": c["suspects"][0]["name"], "how": "Rolled it out on a dolly", "why": "Second place, four years running"} if s[0] or i % 2 == 0 else {}, "correct": {"who": s[0], "how": true, "why": s[0]}}, 0)


func _show(d: Director, rep: int, cases: int) -> void:
	_story(d, cases)
	d._agency.reputation = rep
	Net.office_rep = rep
	d.agency_public = d._agency.public()
	d.agency_changed.emit()


func _view(p: Player, at: Vector3, yaw: float, pitch: float) -> void:
	p.global_position = at
	p.set("_yaw", yaw)
	p.set("_pitch", pitch)
	await _wait(0.9)


func shots(prefix: String, snap: Callable) -> void:
	var d := _d()
	var o := get_tree().current_scene
	var ui := o.get_node("LobbyUI")
	var p := Player.find(get_tree(), 1)
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	_show(d, 38, 12)
	await _wait(2.5)
	for v: Array in [["wall", Vector3(0.0, 0.05, 3.3), PI, 0.05], ["frame", Vector3(-1.4, 0.05, 5.55), PI, 0.03], ["binder", Vector3(-3.6, 0.05, 5.2), PI + 0.2, -0.15],
			["shelf", Vector3(6.6, 0.05, 4.3), PI + 0.15, 0.0], ["kitchenette", Vector3(-7.2, 0.05, 3.9), PI - 0.35, -0.1], ["bigboard", Vector3(-4.6, 0.05, -1.7), 0.25, 0.02]]:
		await _view(p, v[1], v[2], v[3])
		await snap.call("%s_p21_%s.png" % [prefix, v[0]])
	var bd := o.get_node("InvestigationBoard") as InvestigationBoard
	var i := 0
	for x: float in [-6.4, -5.6, -4.2, -2.4, -0.4]:
		var e: Dictionary = d._cases["case_01"]["evidence"][i]
		bd._add_item(1, {"title": e["title"], "text": e["body"], "kind": e["kind"], "stamp": "", "eid": e["id"], "role": "", "pin": e.get("pin", {})}, Vector2(x, 0.1))
		i += 1
	await _wait(0.6)
	await snap.call(prefix + "_p21_bigboard_pins.png")
	d._record_id = int(d._agency.history.back()["id"])
	CaseRecords.keep_board(d._record_id, await bd.take_snapshot())
	ui.call("open_records", d._record_id)
	await _wait(1.2)
	await snap.call(prefix + "_p21_record.png")
	d._agency.history[-2]["people"][0]["tag"] = "nobody"
	(ui.get("_records") as RecordUI).read(int(d._agency.history[-2]["id"]))
	await _wait(0.9)
	await snap.call(prefix + "_p21_record_sealed.png")
	(ui.get("_records") as RecordUI)._show_binder()
	await _wait(0.4)
	await snap.call(prefix + "_p21_archive.png")
	(ui.get("_records") as RecordUI).close()
	# The wardrobe, part way through a career.
	Net.players[1]["titles"] = ["present", "string_theorist", "coffee_addict"]
	Net.players[1]["title"] = "string_theorist"
	Net.players[1]["cosmetics"] = CAST[2][2].duplicate()
	_show(d, 12, 5)
	ui.call("open_wardrobe")
	for tab: String in ["hat", "pants", "neck", "skin"]:
		(ui.get("_wardrobe") as WardrobeUI).show_tab(tab)
		await _wait(0.4)
		await snap.call("%s_p21_wardrobe_%s.png" % [prefix, tab])
	(ui.get("_wardrobe") as WardrobeUI).close()
	# Results, the photo and the front page.
	var c: Dictionary = d._cases["case_01"]
	var photo: Array = []
	var of := {}
	for k: int in CAST.size():
		photo.append({"name": CAST[k][0], "look": CAST[k][2], "pose": k % 3, "title": ""})
		of[k + 1] = k
	var res := {"number": "001", "title": c["title"], "solved": false, "reason": "The accusation didn't hold up in court.", "solution": CaseLibrary.solution_text(c), "score": 24, "rep": 3,
		"reputation": 12, "team": ["Josh", "Priya", "Big Dave", "Mo"], "correct": {"who": false, "how": true, "why": false}, "chosen": {"who": "Gordon Pike", "how": "Rolled it out on a pie tent dolly", "why": "Second place, four years running"},
		"parts": {"solved": 0, "links": 10, "calls": 5, "time": 6, "paper": 3, "calls_right": 1, "key_found": 2, "key_total": 3, "total": 24}, "gold": false, "record": 1, "mistake": STORY[0][3],
		"titles": {1: {"id": "misidentification", "n": 1}, 2: {"id": "string_theorist", "n": 7}, 3: {"id": "coffee_addict", "n": 4}}, "news": {1: ["Cowboy hat", "Perfect disguise"]}, "photo": photo, "photo_of": of}
	ui.call("_on_results", res)
	await _wait(1.6)
	(ui.get("_team_page") as TeamPage).set_pose(0, 2, 1)
	await _wait(0.8)
	await snap.call(prefix + "_p21_results1.png")
	ui.call("turn_page")
	await _wait(1.2)
	await snap.call(prefix + "_p21_results2.png")
	ui.call("_on_lobby")
	# The line in the mugshot reveal.
	var rv := ui.get("_reveal") as RevealSequence
	rv.play([{"peer": 1, "number": 1, "name": "Big Dave", "rank": Roles.RANKS[0], "tagline": Titles.title_name("string_theorist"), "pose": 0, "cosmetics": CAST[2][2], "role": "Intelligence Analyst"}], 3.0, false)
	await _wait(1.0)
	await snap.call(prefix + "_p21_reveal.png")
