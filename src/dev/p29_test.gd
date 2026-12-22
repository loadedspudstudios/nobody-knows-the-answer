class_name P29Test
extends Node
## Phase 29 checks inside the normal autotest (run on every seat): evidence models only come with your own evidence,
## the case file opens and turns, the computers build every tool, and the highlight leaves no trace behind.
## Also the --p29_shots screenshots.


func _scene() -> Node:
	return get_tree().current_scene


func _me() -> Player:
	return Player.find(get_tree(), multiplayer.get_unique_id())


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _key(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	_scene().get_node("LobbyUI").call("_unhandled_input", ev)


## One seat during a case.
func run() -> Dictionary:
	var out := {}
	var inv := _scene().get_node("Investigation") as Investigation
	var d := _scene().get_node("Director") as Director
	var mine := d.my_roles()
	var models_ok := true
	for x: Dictionary in inv.evidence + inv.digs:
		var m := str(x.get("model", ""))
		models_ok = models_ok and x["role"] in mine and (m == "" or EvidenceView.has_model(m))
		if m != "" and str(x.get("action", "")) == "hotspot":
			for o: Dictionary in x["options"]:
				models_ok = models_ok and (o.get("at", []) as Array).size() == 3
	out["p29_models_only_for_my_evidence"] = models_ok
	out["p29_only_evidence_models_load"] = not EvidenceView.has_model("PROP_Mug") and not EvidenceView.has_model("PROP_Ev../PROP_Mug") and not EvidenceView.has_model("")
	# The case file: opens on G, turns three pages, closes again, and holds public facts only.
	var ui := _scene().get_node("LobbyUI")
	var file := ui.get("_folder") as CaseFile
	var p := _me()
	p.input_enabled = true
	_key("case_file")
	var opened := file.visible and file.page_count() == 3 and not p.input_enabled
	file.flip(1)
	await _wait(CaseFile.FLIP_S + 0.15)
	out["p29_case_file_turns_pages"] = opened and file.page == 1
	_key("case_file")
	out["p29_case_file_closes"] = not file.visible and p.input_enabled
	if multiplayer.is_server():
		out["p29_every_case_file_fits_its_pages"] = await _files_fit(ui, d)
	# Every tool of every role you hold builds on the computer, one card per item or task.
	var station := _scene().get_node("StationUI")
	var cards_ok := true
	for r: String in mine:
		station.call("open", r)
		for t: Array in Roles.TOOLS[r]:
			station.call("_show_tool", t[0])
			var want := inv.evidence.filter(func(e: Dictionary) -> bool: return e["tool"] == t[0]).size() + inv.digs.filter(func(g: Dictionary) -> bool: return g["tool"] == t[0]).size()
			var got := (station.get("_list") as Node).get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion()).size()
			cards_ok = cards_ok and want == got
	(station.get("_panel") as RetroScreen).closed.emit()
	out["p29_a_card_for_every_item"] = cards_ok
	out["p29_log_off_closes_the_computer"] = not station.call("is_open") and p.input_enabled
	out["p29_highlight_leaves_no_trace"] = _highlight_is_clean()
	return out


## No page of any case's file may run off the paper.
func _files_fit(ui: Node, d: Director) -> bool:
	var ok := true
	var was: Dictionary = ui.get("_briefing_data")
	for id: String in d._cases:
		ui.set("_briefing_data", CaseLibrary.briefing(d._cases[id]).merged({"mood": was.get("mood", {"name": "", "blurb": ""})}))
		var f := CaseFile.new()
		_scene().get_node("LobbyUI").add_child(f)
		ui.call("_fill_case_file", f)
		await get_tree().process_frame
		await get_tree().process_frame
		for i: int in f.page_count():
			var need := f.page_height(i)
			if need > CaseFile.PAGE.size.y - 40.0:
				ok = false
				print("[p29] %s page %d needs %d px" % [id, i + 1, int(need)])
		f.queue_free()
	ui.set("_briefing_data", was)
	return ok


func _highlight_is_clean() -> bool:
	var h := Highlight.new()
	add_child(h)
	var mug := _scene().get_node("Props/Mug2")
	var ms := Highlight.meshes(mug)
	var before := ms.map(func(m: MeshInstance3D) -> Material: return m.material_overlay)
	h.set_focus(mug)
	var lit := not ms.is_empty() and ms.all(func(m: MeshInstance3D) -> bool: return m.material_overlay != null and not (m.material_overlay in before))
	h.set_focus(null)
	var after := ms.map(func(m: MeshInstance3D) -> Material: return m.material_overlay)
	h.queue_free()
	return lit and before == after


func ghost_run() -> Dictionary:
	_key("case_file")
	var hl := _me().get("_highlight") as Highlight
	return {"p29_ghost_has_no_case_file": not (_scene().get_node("LobbyUI").get("_folder") as CaseFile).visible,
		"p29_ghost_sees_no_evidence_glint": hl.glinting().is_empty()}


# --- screenshots ------------------------------------------------------------------------------

func _look(at: Vector3, target: Vector3) -> void:
	var p := _me()
	var d := target - (at + Vector3(0, Player.EYE_HEIGHT, 0))
	p.global_position = at
	p.set("_yaw", atan2(-d.x, -d.z))
	p.set("_pitch", atan2(d.y, Vector2(d.x, d.z).length()))


func shots(prefix: String, snap: Callable) -> void:
	## Solo host: the case file, the computers, exams, prints and the highlight, on case `P29_CASE` (default 1).
	var d := _scene().get_node("Director") as Director
	var ui := _scene().get_node("LobbyUI")
	var inv := _scene().get_node("Investigation") as Investigation
	var station := _scene().get_node("StationUI")
	var cid := "case_%02d" % maxi(1, OS.get_environment("P29_CASE").to_int())
	_me().request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t = {"panel": 0.2, "group": 0.2, "briefing": 9.0, "swap": 2.0, "investigation": 900.0, "results": 6.0}
	for c: Dictionary in d._cases.values() + d.catalog:  # any case may pose for its photo
		c["unlock_reputation" if c.has("evidence") else "unlock"] = 0
	ui.call("open_folder", d.catalog.filter(func(c: Dictionary) -> bool: return c["id"] == cid)[0])
	var folder := ui.get("_folder") as CaseFile
	await _wait(0.5)
	await snap.call(prefix + "_folder.png")
	folder.flip(1)
	await _wait(CaseFile.FLIP_S * 0.6)
	await snap.call(prefix + "_folder_flip.png")
	await _wait(0.5)
	await snap.call(prefix + "_folder2.png")
	ui.call("close_folder")
	d.request_propose(cid)
	while Session.state != Session.State.BRIEFING:
		await _wait(0.1)
	_look(Vector3(-1.0, 0.05, 4.4), Vector3(0, 1.0, 0))
	await _wait(0.6)
	await snap.call(prefix + "_briefing.png")
	_key("case_file")
	await _wait(0.6)
	await snap.call(prefix + "_briefing2.png")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.5)
	inv._roles[1] = Roles.ALL.duplicate()
	inv.digs = (d._current["digs"] as Array).filter(func(g: Dictionary) -> bool: return not g.has("requires")).map(func(g: Dictionary) -> Dictionary: return inv._sanitize_dig(g))
	_key("case_file")
	folder.show_page(1)
	await _wait(0.5)
	await snap.call(prefix + "_case_file.png")
	_key("case_file")
	station.call("open", Roles.FORENSIC)
	station.call("_show_tool", "evidence_exam")
	await _wait(1.5)
	await snap.call(prefix + "_exam.png")
	station.call("_show_tool", "evidence_exam", "D6")
	await _wait(0.6)
	await snap.call(prefix + "_hotspot.png")
	station.call("_show_tool", "print_compare", "D5")
	await _wait(0.6)
	await snap.call(prefix + "_lift.png")
	station.call("debug_dust", "D5")
	station.call("_refresh_viewer")
	await _wait(0.4)
	await snap.call(prefix + "_lift2.png")
	station.call("open", Roles.INTEL)
	station.call("_show_tool", "access_logs")
	station.set("_search", "2")
	station.call("_refresh_viewer")
	await _wait(0.4)
	await snap.call(prefix + "_logs.png")
	station.call("open", Roles.FIELD)
	await _wait(0.4)
	await snap.call(prefix + "_statements.png")
	station.call("_show_tool", "scene_photos", "D13")
	await _wait(0.4)
	await snap.call(prefix + "_enhance.png")
	station.call("_show_tool", "inbox")
	await _wait(0.4)
	ui.call("show_toast", "📢 SUPERVISOR: Is anyone actually detecting?")
	await _wait(0.3)
	await snap.call(prefix + "_mail.png")
	station.call("open", Roles.LEAD)
	station.call("_show_tool", "accusation")
	await _wait(0.4)
	await snap.call(prefix + "_accusation.png")
	station.call("close")
	# Three printed findings on the island: one in front of the camera, highlighted; the others glint.
	var at := 0
	for e: Dictionary in inv.evidence:
		if e.has("model") and e["kind"] != "lab" and at < 2:
			inv.spawn_sheet(inv._sheet_data(e, false), Vector3(-0.5 + at * 0.5, 0.06, 5.2 - at * 0.12), Vector3.ZERO)
			at += 1
	inv.spawn_sheet(inv._sheet_data(inv.evidence[0], false), Vector3(0.45, 0.06, 5.1), Vector3.ZERO)
	_look(Vector3(-0.05, 0.05, 6.0), Vector3(0.0, 0.0, 5.08))
	await _wait(1.6)
	await snap.call(prefix + "_sheets.png")
	ui.call("toggle_reader_data", inv._sheet_data(inv.evidence.filter(func(e: Dictionary) -> bool: return e.has("model") and e["kind"] != "lab")[0], false))
	await _wait(0.6)
	await snap.call(prefix + "_reader.png")
	ui.call("toggle_reader_data", {})
	_me().request_interact.rpc_id(1, Sheet.find_last(get_tree()).get_path())
	await _wait(0.8)
	await snap.call(prefix + "_held.png")
	_me().request_release.rpc_id(1, Vector3.FORWARD, false)
	var desk: Node3D = null
	for n: Node in _scene().find_children("*", "StaticBody3D", true, false):
		if n is RoleDesk and (n as RoleDesk).role == Roles.FORENSIC:
			desk = n as RoleDesk
	var front := desk.global_basis.z
	_look(desk.global_position * Vector3(1, 0, 1) + front * 1.35 + Vector3(0.25, 0.05, 0), desk.global_position + Vector3(0, 0.02, 0))
	await _wait(0.8)
	await snap.call(prefix + "_desk.png")
	(desk as RoleDesk).set_crashed(true)
	await _wait(0.4)
	await snap.call(prefix + "_crash.png")
	(desk as RoleDesk).set_crashed(false)
	_look(desk.global_position * Vector3(1, 0, 1) + front * 3.2 + Vector3(0.6, 0.05, 0), desk.global_position)
	await _wait(0.8)
	await snap.call(prefix + "_desk_far.png")
