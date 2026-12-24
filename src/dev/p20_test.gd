class_name P20Test
extends Node
## Phase 20 checks inside the normal autotest: every deal of a case keeps its culprit and changes its red herrings,
## the four signature minigames leak nothing, the trail must be put in order first, and the special conditions bite.
## Also the --p20_shots screenshots.

const SECRET_KEYS: Array[String] = ["order", "needs", "unlocks", "answer", "order_retry_s"]


func _scene() -> Node:
	return get_tree().current_scene


func _d() -> Director:
	return _scene().get_node("Director") as Director


func _inv() -> Investigation:
	return _scene().get_node("Investigation") as Investigation


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


static func signature_of(c: Dictionary) -> Dictionary:
	for g: Dictionary in c["digs"]:
		if SignatureView.is_signature(str(g["action"])):
			return g
	return {}


## Every seat, during a case: my signature minigames came without their answers.
func run() -> Dictionary:
	var ok := true
	for g: Dictionary in _inv().digs:
		ok = ok and SECRET_KEYS.all(func(k: String) -> bool: return not g.has(k))
		for o: Dictionary in g["options"]:
			ok = ok and not o.has("unlocks") and not o.has("reply") and not o.has("next")
	return {"p20_minigames_come_without_answers": ok, "p20_nobody_is_told_the_deal": not _d().case_public.has("variant") and not _d().case_public.has("vary")}


## The host, during case 006 (a last seen trail).
func host_run() -> Dictionary:
	var out := _deals()
	out.merge(run())
	out.merge(await _trail())
	out.merge(_conditions())
	return out


## The solution without its closing paragraph: that text may name something a replay renames (case 011's cheese).
func _answer(c: Dictionary) -> Dictionary:
	var out := (c["solution"] as Dictionary).duplicate()
	out.erase("explanation")
	return out


func _deals() -> Dictionary:
	var d := _d()
	var fixed := true
	var fresh := true
	var stamped := true
	var signed := {}
	for id: String in d._cases:
		var base: Dictionary = d._cases[id]
		var was: Variant = d._agency.runs.get(id)
		var before := CaseVariation.apply(base, 0)
		for i: int in 3:  # three replays in a row
			var s := d.deal_seed(id)
			var c := CaseVariation.apply(base, s)
			var may: Array = (base.get("endings", []) as Array).map(func(e: Dictionary) -> Dictionary: return {"who": e["who"], "how": e["how"], "why": e["why"]})
			fixed = fixed and (_answer(c) == _answer(base) if may.is_empty() else _answer(c) in may) and not c.has("vary")  # P34-05: one of its culprits
			fresh = fresh and c["variant"]["herring"] != before["variant"]["herring"] and c["cctv"]["locker"]["code"] != before["cctv"]["locker"]["code"]
			d._agency.runs[id] = s
			before = c
		if was == null:
			d._agency.runs.erase(id)
		else:
			d._agency.runs[id] = was
		stamped = stamped and CaseLibrary.CATEGORIES.has(str(base.get("category", "")))
		var g := signature_of(base)
		if not g.is_empty():
			(signed.get_or_add(str(base["category"]), {}) as Dictionary)[str(g["action"])] = true
	stamped = stamped and d.catalog.all(func(s: Dictionary) -> bool: return CaseLibrary.CATEGORIES.has(str(s["category"])))
	return {"p20_the_culprit_never_changes": fixed, "p20_a_replay_is_dealt_differently": fresh, "p20_every_folder_has_a_category": stamped,
		"p20_four_categories_with_their_own_minigame": signed.size() == 4 and signed.values().all(func(a: Dictionary) -> bool: return a.size() == 1)}


func _trail() -> Dictionary:
	var inv := _inv()
	var g := signature_of(inv._case)
	var id := str(g["id"])
	var role := str(g["role"])
	var held: Array = inv._roles[1]
	if not role in held:
		inv._roles[1] = held + [role]  # the host plays Field for a moment
	var good: Array = (g["order"] as Array).map(func(i: float) -> int: return int(i))
	var win := -1
	for i: int in (g["options"] as Array).size():
		if g["options"][i].has("unlocks"):
			win = i
	inv.host_pinned(str(g["needs"][0]["eid"]))  # P24-06: it waits for a teammate's find
	inv.request_dig.rpc_id(1, id, win)
	var early: bool = (inv._dig_host[id]["used"] as Dictionary).is_empty()
	inv.request_dig_order.rpc_id(1, id, [good[2], good[1], good[0]])
	await _wait(0.1)
	var refused: bool = not inv._dig_host[id]["ordered"] and int(inv._dig_host[id]["lock_ms"]) > Time.get_ticks_msec()
	inv._dig_host[id]["lock_ms"] = 0
	inv.request_dig_order.rpc_id(1, id, good)
	await _wait(0.1)
	var ordered: bool = inv._dig_host[id]["ordered"]
	inv.request_dig.rpc_id(1, id, win)
	await _wait(0.1)
	var earned: bool = inv._unlocked.has(g["options"][win]["unlocks"])
	inv._roles[1] = held
	return {"p20_trail_needs_its_order_first": early and refused, "p20_trail_leads_to_evidence": ordered and earned}


func _conditions() -> Dictionary:
	var out := {}
	var d := _d()
	var inv := _inv()
	var comms := _scene().get_node("Comms") as Comms
	var was := d.case_public
	d.case_public = was.merged({"condition": "muted", "muted_role": str((d.roles[1] as Array)[0])}, true)
	out["p20_lost_voice_blocks_talking"] = d.has_lost_voice(1) and not comms.host_say(1, "it was the gardener")
	out["p20_lost_voice_can_still_point"] = comms.host_say(1, Comms.QUICK[2])
	var others := d.roles.keys().filter(func(p: int) -> bool: return p != 1)
	out["p20_only_one_player_is_hoarse"] = others.all(func(p: int) -> bool: return not d.has_lost_voice(p))
	d.case_public = was.merged({"condition": "short_paper"}, true)
	out["p20_paper_shortage_is_two_sheets"] = d.paper_max() == 2
	d.case_public = was.merged({"condition": "landscape"}, true)
	var e: Dictionary = inv._case["evidence"][0]
	var text := str(inv._sheet_data(e, false)["text"])
	out["p20_sideways_printer_cuts_the_text"] = text.length() < str(e["body"]).length() and text.ends_with("...")
	d.case_public = was
	out["p20_normal_cases_print_everything"] = str(inv._sheet_data(e, false)["text"]) == str(e["body"]) and d.paper_max() == Roles.PAPER_PER_ROLE
	return out


# --- screenshots: --p20_shots ----------------------------------------------------------

func shots(prefix: String, snap: Callable) -> void:
	var d := _d()
	var ui := _scene().get_node("LobbyUI")
	ui.call("_close_resume")
	Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3(0, 0, -1), false)
	var by_id := {}
	for s: Dictionary in d.catalog:
		by_id[s["id"]] = s
	for id: String in ["case_01", "case_07"] + range(8, 19).map(func(n: int) -> String: return "case_%02d" % n):
		ui.call("open_folder", by_id[id])
		await _wait(0.5)
		await snap.call("%s_folder_%s.png" % [prefix, id])
		ui.call("close_folder")
	d.unlock_all = true
	d._t = {"panel": 0.2, "group": 0.2, "briefing": 20.0, "swap": 0.2, "investigation": 900.0, "results": 600.0}
	d.request_propose("case_10")
	while Session.state != Session.State.BRIEFING:
		await _wait(0.1)
	await _wait(0.6)
	var file := ui.get("_briefing") as CaseFile
	for i: int in 2:
		file.flip(1)
		await _wait(1.2)
	await snap.call(prefix + "_briefing.png")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.8)
	var inv := _inv()
	var station := _scene().get_node("StationUI")
	for id: String in ["case_03", "case_06"] + range(7, 19).map(func(n: int) -> String: return "case_%02d" % n) + ["case_01", "case_02", "case_04", "case_05"]:
		var g := inv._sanitize_dig(signature_of(d._cases[id]))
		g["id"] = "SHOT_" + id
		inv.digs.append(g)
		station.call("open", g["role"])
		station.call("_show_tool", g["tool"], g["id"])
		await _wait(0.4)
		await snap.call("%s_%s_%s.png" % [prefix, g["action"], id])
		if g["action"] == "trail":
			inv.dig_state[g["id"]] = {"replies": {}, "lock_until_ms": 0, "done": false, "order": signature_of(d._cases[id])["order"].map(func(i: float) -> int: return int(i))}
			station.call("_show_tool", g["tool"], g["id"])
			await _wait(0.4)
			await snap.call("%s_%s_%s_end.png" % [prefix, g["action"], id])
		(station.get("_panel") as RetroScreen).closed.emit()
	for eid: String in ["E12", "E13", "E06"]:
		ui.call("toggle_reader_data", inv._sheet_data(inv._by_id[eid], false).merged({"wide": true}))
		await _wait(0.4)
		await snap.call("%s_wide_%s.png" % [prefix, eid])
		(ui.get("_reader") as Control).visible = false
