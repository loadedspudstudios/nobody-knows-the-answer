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
	var opened := file.visible and file.page_count() == P33Test.case_file_pages(MiniGames.of(self)) and not p.input_enabled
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
			var want := inv.evidence.filter(func(e: Dictionary) -> bool: return e["tool"] == t[0]).size() + inv.digs.filter(func(g: Dictionary) -> bool: return g["tool"] == t[0] and MiniGames.thing_of(g) == "").size() \
					+ inv.waiting.filter(func(w: Dictionary) -> bool: return w["tool"] == t[0]).size() \
					+ Casework.of(self).jobs.filter(func(j: Dictionary) -> bool: return j["tool"] == t[0] and MiniGames.thing_of(j) == "").size()  # P24-06: tasks a teammate can open, P25: longer jobs, P33-23: not what has a screen of its own
			if t[0] == "theory":
				want = 2  # P26-08: the kinds of card
			var got := (station.get("_list") as Node).get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion()).size()
			cards_ok = cards_ok and want == got
	(station.get("_panel") as RetroScreen).closed.emit()
	out["p29_a_card_for_every_item"] = cards_ok
	out["p29_log_off_closes_the_computer"] = not station.call("is_open") and p.input_enabled
	out["p29_highlight_leaves_no_trace"] = _highlight_is_clean()
	out.merge(await _paper_screens())
	return out


## P29-10..12: the notebook writes and tears out lines, a call lands on a slip and is put away, the archive counter
## lays out three of everything, and (host only: it knows the endings) every case's front page fits.
func _paper_screens() -> Dictionary:
	var out := {}
	var nb := _scene().get_node("NotebookUI") as NotebookUI
	var kept := nb.lines.duplicate()
	nb.lines.clear()
	nb.open()
	for i: int in NotebookUI.MAX_LINES + 1:
		nb.add_line("line %d" % i)
	await get_tree().process_frame
	var room := (nb.get("_edit") as Control).position.y + NotebookUI.ROW < NotebookUI.DESIGN.y - 20.0
	out["p29_notebook_keeps_twelve_lines"] = nb.lines.size() == NotebookUI.MAX_LINES and nb.lines[0] == "line 1" and room
	nb.close()
	nb.lines.assign(kept)
	var slip := _scene().get_node("PhoneSlip") as PhoneSlip
	slip.show_call("Hello?", false)
	var shown := slip.is_showing() and _me().input_enabled  # you can walk away while reading it
	slip.put_away()
	out["p29_phone_slip_comes_and_goes"] = shown and not slip.is_showing()
	var au := _scene().get_node("ArchiveUI") as ArchiveUI
	var was: Dictionary = au.get("_view")
	au.set("_view", {"open": true, "aisles": Archive.AISLE_NAMES, "shelves": Archive.SHELVES, "boxes": ["A-1", "A-2", "A-3"], "open_aisle": 1, "jammed": -1})
	au.call("_build")
	var things := (au.get("_panel") as Node).get_children().filter(func(n: Node) -> bool: return n is ArchiveUI.Thing)
	out["p29_archive_offers_three_of_each"] = things.size() == 9 and [0, 1, 2].all(func(k: int) -> bool: return things.filter(func(t: ArchiveUI.Thing) -> bool: return t.kind == k).size() == 3)
	au.set("_view", was)
	if multiplayer.is_server():
		var ok := true
		for e: Array in editions():
			var n := Newspaper.new()
			_scene().get_node("LobbyUI").add_child(n)
			n.print_edition(e[1], null)
			await get_tree().process_frame
			if not n.fits():
				ok = false
				print("[p29] the front page overflows: ", e[0])
			n.queue_free()
		out["p29_every_front_page_fits"] = ok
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
			if need > CaseFile.PAGE.size.y - CaseFile.FOOT:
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
	station.call("open", Roles.INTEL)
	station.call("_show_tool", "access_logs")
	station.set("_search", "2")
	station.call("_refresh_viewer")
	await _wait(0.4)
	await snap.call(prefix + "_logs.png")
	station.call("open", Roles.FIELD)
	await _wait(0.4)
	await snap.call(prefix + "_statements.png")
	station.call("_show_tool", "scene_photos", "J8")
	await _wait(0.4)
	await snap.call(prefix + "_scene.png")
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


## P29-09..12: the board close-up, the notebook, the phone slip, the archive counter and the newspaper (local only).
func shots2(prefix: String, snap: Callable) -> void:
	var d := _scene().get_node("Director") as Director
	var ar := _scene().get_node("Archive") as Archive
	var au := _scene().get_node("ArchiveUI") as ArchiveUI
	(_scene().get_node("Distractions") as Distractions).auto = false
	_me().request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t = {"panel": 0.2, "group": 0.2, "briefing": 0.5, "swap": 0.2, "investigation": 900.0, "results": 600.0}
	d.request_propose("case_01")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.5)
	var v := {"open": true, "aisles": Archive.AISLE_NAMES.duplicate(), "shelves": Archive.SHELVES.duplicate(), "boxes": d._current["archive"]["boxes"],
		"open_aisle": 1, "jammed": -1, "on_ladder": false, "found": false, "lock_s": 0.0, "last": ""}
	ar._c_view(v)
	await _wait(0.4)
	await snap.call(prefix + "_archive.png")
	au._shelf = 1
	ar._c_view(v.merged({"on_ladder": true, "lock_s": 3.0, "last": "MISFILED! Box PR-24 holds %s. Not your file." % Archive.GAGS[Archive.FAN_MAIL]}, true))
	await _wait(0.3)
	await snap.call(prefix + "_misfiled.png")
	ar._c_view(v.merged({"found": true, "last": "FOUND IT. Box PR-27, filed 14 Jul 2024. The file went to the Lead Investigator's station."}, true))
	await _wait(0.3)
	await snap.call(prefix + "_found.png")
	au.close()
	ar._c_view({})
	var slip := _scene().get_node("PhoneSlip") as PhoneSlip
	_look(Vector3(-1.0, 0.05, 4.4), Vector3(0, 1.0, 0))
	slip.show_call(str(d._current["phone_tips"][0]), true)
	await _wait(0.9)
	await snap.call(prefix + "_tip.png")
	slip.show_call(Distractions.JOKE_CALLS[4], false)
	await _wait(0.9)
	await snap.call(prefix + "_joke.png")
	slip.put_away()
	var nb := _scene().get_node("NotebookUI") as NotebookUI
	nb.lines = ["Darla: glasses on her head?", "Pass V-07 in 23:10, out 23:55", "Who rents an industrial pie oven??", "Ask Field about the tarp and the wheelbarrow tracks by gate 4"]
	nb.open()
	await _wait(0.4)
	await snap.call(prefix + "_notebook.png")
	nb.close()
	var board := (_scene().get_node("Investigation") as Investigation).board_node()
	var bui := _scene().get_node("BoardUI")
	var inv := _scene().get_node("Investigation") as Investigation
	var a := board._add_item(1, inv._sheet_data(inv._by_id["E03"], false), Vector2(-0.5, 0.2))
	var b := board._add_item(1, inv._sheet_data(inv._by_id["E04"], false), Vector2(0.6, 0.2))
	board.host_string(1, a, b, "supports")
	board.host_post_note(1, "who owns a blue tarp?")
	bui.call("open", board)
	bui.set("_pan", Vector2(0.2, 0.05))
	bui.set("_dist", 1.5)
	bui.call("_update_camera")
	await _wait(1.2)
	await snap.call(prefix + "_board_near.png")
	(bui.get("_radial") as Control).position = get_viewport().get_visible_rect().size * Vector2(0.62, 0.3)
	(bui.get("_radial") as Control).visible = true
	await _wait(0.2)
	await snap.call(prefix + "_board_string.png")
	bui.call("_close_overlays")
	bui.call("_open_note", Vector2(0, -0.4))
	(bui.get("_note_edit") as LineEdit).text = "Marty's pass, but where was Marty?"
	await _wait(0.2)
	await snap.call(prefix + "_board_note.png")
	bui.call("close")
	var ui := _scene().get_node("LobbyUI")
	for shot: Array in editions():
		ui.call("_on_results", shot[1])
		await _wait(1.6)
		await snap.call("%s_paper_%s.png" % [prefix, shot[0]])
	(ui.get("_results") as Control).visible = false


## P29-13: every pinned piece of every case on contact sheets, then a worked board from afar and close up.
func board_shots(prefix: String, snap: Callable) -> void:
	var d := _scene().get_node("Director") as Director
	var inv := _scene().get_node("Investigation") as Investigation
	var board := inv.board_node()
	_me().request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t = {"panel": 0.2, "group": 0.2, "briefing": 0.5, "swap": 0.2, "investigation": 900.0, "results": 600.0}
	d.request_propose("case_01")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.5)
	for cid: String in d._cases if OS.get_environment("PIECES") != "" else {}:
		var sheet := Image.create(10 * 210, 4 * 240, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.76, 0.58, 0.38))
		var n := 0
		var all: Array = (d._cases[cid]["suspects"] as Array).map(func(x: Dictionary) -> Dictionary:
			return {"title": x["name"], "kind": "mugshot", "mug": x["mug"], "pin": {"piece": "mug", "big": x["name"], "fact": x["id_tag"]}})
		all.append_array((d._cases[cid]["evidence"] as Array).map(func(e: Dictionary) -> Dictionary: return inv._sheet_data(e, false)))
		for data: Dictionary in all:
			var img := (await BoardPiece.render(board, data)).get_image()
			img.clear_mipmaps()
			img.resize(210, 240, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGBA8)
			sheet.blend_rect(img, Rect2i(0, 0, 210, 240), Vector2i(n % 10 * 210, n / 10 * 240))
			n += 1
		sheet.save_png("%s_pieces_%s.png" % [prefix, cid])
	for s: Node in get_tree().get_nodes_in_group("sheets"):
		s.queue_free()
	var put := func(eid: String, at: Vector2) -> String: return board._add_item(1, inv._sheet_data(inv._by_id[eid], false), at)
	var ids := {}
	for i: int in 3:
		var x: Dictionary = d._current["suspects"][i]
		ids[x["id"]] = board._add_item(1, {"title": "SUSPECT: %s" % x["name"], "text": "", "kind": "mugshot", "eid": "", "stamp": "", "mug": x["mug"], "pin": {"piece": "mug", "big": x["name"], "fact": x["id_tag"]}}, Vector2(-4.3 + i * 0.85, 0.5))
	for spot: Array in [["E03", -1.35, 0.5], ["E09", -0.45, 0.5], ["E08", 0.45, 0.5], ["E20", 1.3, 0.5], ["E04", 2.6, 0.2], ["E13", -3.45, -0.5], ["E11", 3.6, 0.2]]:
		ids[spot[0]] = put.call(spot[0], Vector2(spot[1], spot[2]))
	ids["how"] = put.call("E12", Vector2(0.0, -0.82))
	ids["who"] = board._add_item(1, {"title": "THEORY", "text": "Marty came back with a dolly", "kind": "theory", "stamp": "", "eid": "", "role": ""}, Vector2(-1.11, -0.82))
	for run: Array in [["E03", "E04", "contradicts"], ["E09", "how", "supports"], ["E09", "E08", "linked"], ["S3", "E03", "plain"], ["who", "E09", "supports"], ["E11", "E09", "linked"]]:
		board.host_string(1, ids[run[0]], ids[run[1]], run[2])
	board.host_note(1, ids["E20"], Vector2.ZERO, "made from WHAT?")
	board.host_note(1, "", Vector2(0.95, -0.15), "who owns a blue tarp?")
	var k := 0
	for iid: String in board.items.keys() + board.notes.keys():  # as if four people had been at it
		var it: Dictionary = board.items.get(iid, board.notes.get(iid, {}))
		it["c"] = k % 4
		it["nm"] = ["Josh", "Bob", "Cat", "Dan"][k % 4]
		k += 1
	board._rebuild()
	await _wait(2.0)
	var bui := _scene().get_node("BoardUI")
	bui.call("open", board)
	for view: Array in [["all", 0.0, 0.0, 4.4], ["work", 0.0, -0.1, 2.25], ["people", -3.4, -0.1, 2.25], ["near", 0.1, 0.3, 1.3], ["time", 3.2, -0.1, 2.25]]:
		bui.set("_pan", Vector2(view[1], view[2]))
		bui.set("_dist", view[3])
		bui.call("_update_camera")
		await _wait(0.4)
		await snap.call("%s_board_%s.png" % [prefix, view[0]])
	(bui.get("_radial") as Control).position = get_viewport().get_visible_rect().size * Vector2(0.5, 0.45)
	(bui.get("_radial") as Control).visible = true
	await _wait(0.2)
	await snap.call(prefix + "_board_twine.png")
	bui.call("_close_overlays")
	bui.call("close")
	_look(Vector3(-2.0, 0.05, -2.6), board.to_world(Vector2(0, 0)))
	await _wait(0.6)
	await snap.call(prefix + "_board_room.png")


## P29-14: every hands-on screen (local only).
func desk_shots(prefix: String, snap: Callable) -> void:
	var o := _scene()
	(o.get_node("LobbyUI") as Node).call("_close_resume")
	var brk := o.get_node("BreakUI") as BreakUI
	for q: Array in [["cup", 0], ["brew", 1], ["extra", 2]]:
		brk._on_asked({"title": "COFFEE ORDER 1", "text": "\"One coffee, strong enough to interview suspects by itself, in the smallest vessel known to science, with a little cloud that has never met a cow.\"\n\n" + CoffeeGame.STEPS[q[1]], "options": CoffeeGame.OPTIONS[q[1]], "seconds": 20.0})
		await _wait(0.5)
		await snap.call("%s_desk_%s.png" % [prefix, q[0]])
	brk._on_asked({"title": "FOLD A PLANE", "text": "One sheet, one chance at glory. Longest flight goes on the board.", "options": PlanesGame.NAMES, "seconds": 0.0})
	await _wait(1.0)
	await snap.call(prefix + "_desk_plane.png")
	brk._on_asked({"title": "PHOTOCOPIER", "text": "The glass is warm. How should history remember you?", "options": CopierGame.POSES, "seconds": 0.0})
	await _wait(0.5)
	await snap.call(prefix + "_desk_copier.png")
	brk._on_filing({"seconds": 45.0, "partner": "Bob", "mode": 1, "sheets": [["One (1) communal banana"], ["Tuna, dated last May"]].map(func(x: Array) -> String: return x[0])})
	await _wait(2.2)
	await snap.call(prefix + "_desk_filing.png")
	brk.close()
	var sup := o.get_node("SupervisorUI") as SupervisorUI
	var ask: Dictionary = Barks.STATUS[1]
	sup._on_asked(ask["ask"], [ask["numbers"], ask["procedure"], ask["drama"]])
	await _wait(0.4)
	await snap.call(prefix + "_desk_supervisor.png")
	sup._on_form({"title": "FORM 27-B", "for": 1, "line": "Your printing is on hold until this is filled in. Correctly."})
	sup.tick(0, 2)
	sup._on_rejected(0)
	await _wait(0.4)
	await snap.call(prefix + "_desk_form.png")
	sup.close()
	var iv := o.get_node("Interrogation") as Interrogation
	var case_1: Dictionary = (o.get_node("Director") as Director)._cases["case_01"]
	var mugs: Array = (case_1["suspects"] as Array).map(func(s: Dictionary) -> Dictionary: return s["mug"])
	var talk := {"phase": "pick", "round": 0, "rounds": 3, "name": "", "asked": "", "drink": "TEA", "note": "", "result": "", "open": true, "can_print": false, "mugs": mugs, "mug": {}, "log": [],
		"choices": (case_1["suspects"] as Array).map(func(s: Dictionary) -> String: return s["name"])}
	iv._c_talk(talk)
	await _wait(0.4)
	await snap.call(prefix + "_desk_who.png")
	talk.merge({"phase": "stance", "asked": "Why was a blue tarp involved?", "name": "Marty Bloom", "mug": mugs[2], "choices": Interrogation.STANCES}, true)
	iv._c_talk(talk)
	await _wait(0.4)
	await snap.call(prefix + "_desk_stance.png")
	talk.merge({"phase": "question", "round": 1, "asked": "", "note": "hit", "choices": ["Explain the dolly tracks to the food court.", "Why was a blue tarp involved?", "Tell me about pass V-07."],
		"log": [{"who": "LEAD", "stance": "Say nothing", "text": "Where were you after the gates locked at 22:00?"}, {"who": "SUSPECT", "text": "Home! Baking. I mean sleeping. Sleep-baking. It's a condition."}]}, true)
	iv._c_talk(talk)
	await _wait(0.4)
	await snap.call(prefix + "_desk_question.png")
	talk.merge({"phase": "done", "result": "cracked", "can_print": true, "choices": []}, true)
	iv._c_talk(talk)
	await _wait(0.4)
	await snap.call(prefix + "_desk_cracked.png")
	(o.get_node("InterviewUI") as InterviewUI).close()
	(o.get_node("InterviewUI") as InterviewUI)._on_observer({"name": "Marty Bloom", "phase": "question", "round": 1, "rounds": 3, "level": 0, "near": true, "signs": ["SWEATING"], "hits": 1, "need": 2, "slips": 0, "fuse": 9, "by": "Cat", "result": ""})
	await _wait(0.4)
	await snap.call(prefix + "_desk_glass.png")
	(o.get_node("InterviewUI") as InterviewUI)._on_observer({})
	var tv := o.get_node("CctvUI") as CctvUI
	tv._on_keypad({"open": true, "last": "BZZT. Wrong code. The keypad sulks for a few seconds.", "lock_s": 0.0})
	tv._pad_press("3")
	tv._pad_press("1")
	await _wait(0.4)
	await snap.call(prefix + "_desk_keypad.png")
	tv.close()
	(o.get_node("LobbyUI") as Node).call("open_wardrobe")
	await _wait(0.6)
	await snap.call(prefix + "_desk_wardrobe.png")
	((o.get_node("LobbyUI") as Node).get("_wardrobe") as WardrobeUI).close()
	(o.get_node("LobbyUI") as Node).call("_on_resume_offer", {"number": "001", "title": "The Purloined Prize Pumpkin", "left": 748.0, "team": ["Bob", "Cat"]})
	await _wait(0.4)
	await snap.call(prefix + "_desk_resume.png")
	(o.get_node("LobbyUI") as Node).call("_close_resume")


## Made-up results for every case: cracked with a gold badge, baffled, and timed out.
func editions() -> Array:
	var d := _scene().get_node("Director") as Director
	var out: Array = []
	var team := ["Josephine the Third", "Bob", "Cat", "Dan"]
	for id: String in d._cases:
		var c: Dictionary = d._cases[id]
		var s: Dictionary = c["solution"]
		var label := func(list: Array, key: String, want: String) -> String:
			for x: Dictionary in list:
				if x["id"] == want:
					return str(x[key])
			return want
		var sol := {"who": label.call(c["suspects"], "name", s["who"]), "how": label.call(c["methods"], "label", s["how"]), "why": label.call(c["motives"], "label", s["why"]), "explanation": s["explanation"]}
		var base := {"number": c["number"], "title": c["title"], "solution": sol, "team": team, "reputation": 1240, "gold": false}
		out.append([id + "_won", base.merged({"solved": true, "reason": "Case solved. Try to look like you expected it.", "chosen": sol, "correct": {"who": true, "how": true, "why": true},
			"parts": {"solved": 60, "links": 15, "calls": 10, "time": 7, "paper": 5, "total": 97, "calls_right": 3, "calls_wrong": 0, "key_found": 3, "key_total": 3}, "score": 97, "rep": 97, "gold": true}, true)])
		out.append([id + "_lost", base.merged({"solved": false, "reason": "Wrong answer. The real culprit sent a thank-you card.", "chosen": sol, "correct": {"who": true, "how": false, "why": false},
			"parts": {"solved": 0, "links": 5, "calls": 5, "time": 0, "paper": 5, "total": 15, "calls_right": 2, "calls_wrong": 1, "key_found": 1, "key_total": 3}, "score": 15, "rep": 5}, true)])
		out.append([id + "_late", base.merged({"solved": false, "reason": "Time ran out before anybody accused anybody.", "chosen": {}, "correct": {}, "parts": {}, "score": 0, "rep": 0}, true)])
	return out
