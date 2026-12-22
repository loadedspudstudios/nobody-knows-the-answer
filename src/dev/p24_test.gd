class_name P24Test
extends Node
## Phase 24 checks inside the normal autotest: numbers and labels carry no answers, a teammate's pin opens a task for the
## right department only, a test that proves nothing never ends the road, and the handling jokes never lose a sheet.
## Also the --p24_shots screenshots.

const HOST_KEYS: Array[String] = ["leads_from", "inconclusive", "after_inconclusive", "matches", "unlocks", "chain", "solution"]

var _tasks_ok: bool = true
var _tasks_opened: int = 0


func _scene() -> Node:
	return get_tree().current_scene


func _d() -> Director:
	return _scene().get_node("Director") as Director


func _inv() -> Investigation:
	return _scene().get_node("Investigation") as Investigation


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


static func _clean(x: Variant) -> bool:
	if x is Dictionary:
		return HOST_KEYS.all(func(k: String) -> bool: return not (x as Dictionary).has(k)) and (x as Dictionary).values().all(func(v: Variant) -> bool: return _clean(v))
	if x is Array:
		return (x as Array).all(func(v: Variant) -> bool: return _clean(v))
	return true


## Every seat, during a case: nothing on this computer says which find leads where.
func run() -> Dictionary:
	var inv := _inv()
	var mine := _d().my_roles()
	var waiting_ok := true
	for w: Dictionary in inv.waiting:
		var keys := w.keys()
		keys.sort()
		waiting_ok = waiting_ok and keys == ["ask", "id", "needs", "role", "tool"] and w["role"] in mine
	if not inv.digs_changed.is_connected(_on_digs):
		inv.digs_changed.connect(_on_digs)
	_tasks_opened = inv.digs.size()
	return {"p24_no_answers_on_my_computer": _clean(inv.evidence) and _clean(inv.digs), "p24_waiting_cards_say_only_who_to_ask": waiting_ok}


func _on_digs() -> void:
	var mine := _d().my_roles()
	if not mine.is_empty():
		_tasks_ok = _tasks_ok and _inv().digs.all(func(g: Dictionary) -> bool: return g["role"] in mine)


## A client, once the case is over: every task that turned up along the way was one of mine.
func client_run() -> Dictionary:
	return {"p24_tasks_opened_for_my_roles_only": _tasks_ok}


func ghost_run() -> Dictionary:
	return {"p24_ghost_waits_for_nothing": _inv().waiting.is_empty() and _tug().tugs.is_empty()}


func _tug() -> Tug:
	return _scene().get_node("Tug") as Tug


## The host, during case 006.
func host_run() -> Dictionary:
	var out := run()
	out.merge(_labels())
	out.merge(await _pages_fit())
	out.merge(await _chain())
	out.merge(await _inconclusive())
	out.merge(_leads())
	out.merge(await _handling())
	return out


## P24-01..03: every item has a type, a number, a department and an honest state.
func _labels() -> Dictionary:
	var inv := _inv()
	var ok := true
	var clean := true
	for e: Dictionary in inv._case["evidence"]:
		var s := inv._sheet_data(e, false)
		var l: Dictionary = s["label"]
		ok = ok and EvidenceType.NAMES.has(s["type"]) and l["state"] != "" and (l["from"] as Array).has(e["role"])
		clean = clean and _clean(s)
		if e["tool"] == "print_compare" and not inv._compares_host.has(e["id"]):
			clean = clean and l["state"] == EvidenceType.NOT_COMPARED and not str(s["pin"]["fact"]).begins_with("it's ")
	var before := inv._queue.duplicate()
	var numbers := {}
	for id: String in ["E02", "E03", "E02"]:
		inv._enqueue(inv._sheet_data(inv._by_id[id], false))
		numbers[id] = (numbers.get(id, []) as Array) + [inv._queue.back()["no"]]
	inv._queue = before
	return {"p24_everything_has_a_label": ok, "p24_labels_give_nothing_away": clean,
		"p24_a_copy_keeps_its_number": numbers["E02"][0] == numbers["E02"][1] and numbers["E02"][0] != numbers["E03"][0]}


## P24-02: no page of any case runs in under its own label.
func _pages_fit() -> Dictionary:
	var ok := true
	var inv := _inv()
	for id: String in _d()._cases:
		for e: Dictionary in _d()._cases[id]["evidence"]:
			var page := SheetRenderer.build_page(inv._sheet_data(e, false))
			page.position.x = -3000.0
			_scene().get_node("LobbyUI").add_child(page)
			await get_tree().process_frame
			await get_tree().process_frame
			var body := page.find_child("Body", true, false) as Label
			var end := body.get_global_rect().end.y - page.global_position.y
			if end > page.size.y - 101.0 or body.get_theme_font_size("font_size") < 14:
				ok = false
				print("[p24] %s %s runs to %d of %d at %d pt" % [id, e["id"], end, page.size.y, body.get_theme_font_size("font_size")])
			page.queue_free()
	return {"p24_every_page_fits_its_words": ok}


## P24-06: the signature minigame waits for the item it needs, whoever pins it.
func _chain() -> Dictionary:
	var inv := _inv()
	var ch: Dictionary = {}
	for c: Dictionary in inv._chains.values():
		if not inv._dig_host[c["to"]["dig"]]["open"]:
			ch = c
	if ch.is_empty():
		return {"p24_a_pin_opens_the_task": false}
	var id := str(ch["to"]["dig"])
	var held: Array = inv._roles[1]
	inv._roles[1] = Roles.ALL.duplicate()
	inv.request_dig.rpc_id(1, id, 0)
	var shut: bool = (inv._dig_host[id]["used"] as Dictionary).is_empty()
	inv._roles[1] = held
	var listed := inv._waiting_for([ch["to"]["role"]]).any(func(w: Dictionary) -> bool: return w["id"] == ch["id"])
	inv.host_pinned("E99")
	inv.host_pinned(str(inv._chain_of_item.keys()[0]))
	var still: bool = not inv._dig_host[id]["open"]
	inv.host_pinned(str(ch["from"]["item"]))
	await _wait(0.1)
	var opened: bool = inv._dig_host[id]["open"]
	var gone := not inv._waiting_for([ch["to"]["role"]]).any(func(w: Dictionary) -> bool: return w["id"] == ch["id"])
	var here: bool = inv.digs.any(func(g: Dictionary) -> bool: return g["id"] == id) == (ch["to"]["role"] in held)
	return {"p24_a_waiting_task_is_shut": shut and listed and still, "p24_a_pin_opens_the_task": opened and gone and here}


## P24-04: the smudged lift closes that minigame and opens the other way to the same print.
func _inconclusive() -> Dictionary:
	var inv := _inv()
	var first: Dictionary = {}
	var after: Dictionary = {}
	for g: Dictionary in inv._digs_by_id.values():
		if g.has("after_inconclusive"):
			after = g
			first = inv._digs_by_id[g["after_inconclusive"]]
	var a := str(first["id"])
	var b := str(after["id"])
	var smudge := -1
	var goal := ""
	for i: int in (first["options"] as Array).size():
		if first["options"][i].has("inconclusive"):
			smudge = i
		goal = str(first["options"][i].get("unlocks", goal))
	# start clean, whatever the players have tried so far
	inv._dig_host[a].merge({"used": {}, "lock_ms": 0, "done": false, "solved": false}, true)
	inv._dig_host[b].merge({"used": {}, "lock_ms": 0, "done": false, "solved": false, "open": false}, true)
	inv._unlocked.erase(goal)
	inv._unlocked.erase(first["options"][smudge]["inconclusive"])
	var held: Array = inv._roles[1]
	inv._roles[1] = Roles.ALL.duplicate()
	inv.request_dig.rpc_id(1, a, smudge)
	await _wait(0.1)
	var nothing: bool = inv._dig_host[a]["done"] and not inv._unlocked.has(goal) and inv._unlocked.has(first["options"][smudge]["inconclusive"])
	var s := inv._sheet_data(inv._by_id[first["options"][smudge]["inconclusive"]], false)
	nothing = nothing and s["label"]["state"] == EvidenceType.INCONCLUSIVE
	var open: bool = inv._dig_host[b]["open"]
	for i: int in (after["options"] as Array).size():
		if after["options"][i].has("unlocks"):
			inv.request_dig.rpc_id(1, b, i)
	var t := 0.0
	while not inv._unlocked.has(goal) and t < 8.0:
		await _wait(0.1)
		t += 0.1
	inv._roles[1] = held
	return {"p24_inconclusive_proves_nothing": nothing, "p24_inconclusive_never_ends_the_road": open and inv._unlocked.has(goal)}


## P24-05: packing an item brings its follow-ups, and only to whoever packed it.
func _leads() -> Dictionary:
	var inv := _inv()
	var leads := _scene().get_node("Leads") as Leads
	var peer := 0
	var eid := ""
	for e: Dictionary in inv._case["evidence"]:
		for f: Dictionary in e.get("leads_from", []):
			if f.has("dig") and inv._dig_host[f["dig"]]["open"] and not inv._dig_host[f["dig"]]["done"] and (inv._dig_host[f["dig"]]["used"] as Dictionary).is_empty() and not inv._holders(e["role"]).is_empty():
				eid = e["id"]
				peer = inv._holders(e["role"])[0]
	if eid == "":
		return {}
	inv._printed[eid] = true
	inv._numbers.get_or_add(eid, inv._numbers.size() + 1)
	var got := leads.follow_ups(peer).filter(func(l: Dictionary) -> bool: return str(l["key"]).begins_with("from:%s:" % eid))
	var others := true
	for p: int in inv._roles:
		if not (inv._by_id[eid]["role"] in inv._roles[p]):
			others = others and not leads.follow_ups(p).any(func(l: Dictionary) -> bool: return str(l["key"]).begins_with("from:%s:" % eid))
	return {"p24_packing_brings_follow_ups": not got.is_empty() and _clean(got) and str(got[0]["text"]).begins_with("From #"), "p24_follow_ups_stay_with_the_packer": others}


func _sheet(peer: int, title: String) -> Sheet:
	_inv().spawn_sheet({"title": title, "text": "", "kind": "statement", "stamp": "", "eid": "", "role": ""}, Vector3(0, 1.0, 2.0), Vector3.ZERO)
	var s := Sheet.find_last(get_tree())
	s.holder_id = peer
	return s


## P24-07: one tack through two sheets, the wrong tack, and tug of war. Everything can be put right again.
func _handling() -> Dictionary:
	var out := {}
	var board := _inv().board_node()
	var peer := 0
	for p: int in _d().roles:
		if not Player.find(get_tree(), p).is_holding():
			peer = p
	if peer == 0:
		return {"p24_somebody_has_free_hands": false}
	var a := board.host_pin(peer, str(_sheet(peer, "TEST UNDER").name), Vector2(1.5, -0.2))
	var b := board.host_pin(peer, str(_sheet(peer, "TEST OVER").name), board.tack_point(a))
	var hangs: bool = board.root_of(b) == a and board.stack_of(a).size() == 2
	var gap: Vector2 = (board.items[b]["p"] as Vector2) - (board.items[a]["p"] as Vector2)
	board.host_move(peer, b, Vector2(-1.4, 0.1), true)
	var together: bool = gap.is_equal_approx((board.items[b]["p"] as Vector2) - (board.items[a]["p"] as Vector2))
	out["p24_one_tack_through_two_sheets"] = hangs and together and board.host_string(peer, a, b, InvestigationBoard.PLAIN) == ""
	var freed := board.host_split(peer, a)
	out["p24_they_come_apart_again"] = freed == b and board.root_of(b) == b and board.items.has(a)
	var sid := board.host_string(peer, a, b, InvestigationBoard.PLAIN)
	var pulled := board.host_yank(peer, a) and not board.strings.has(sid)
	out["p24_the_wrong_tack_costs_one_string"] = pulled and board.items.has(a) and board.items.has(b)
	board._remove_item(a)
	board._remove_item(b)
	out.merge(await _pull(peer))
	return out


func _pull(peer: int) -> Dictionary:
	var other := 0
	for p: int in _d().roles:
		if p != peer and not Player.find(get_tree(), p).is_holding():
			other = p
	if other == 0:
		return {}
	var tug := _tug()
	var s := _sheet(peer, "TEST TUG")
	var far := tug.host_pull(other, peer) if Player.find(get_tree(), other).newest_position().distance_to(Player.find(get_tree(), peer).newest_position()) > Tug.REACH else false
	# the rules, not the walk: put them in a tug and count
	var key := str(s.name)
	tug.tugs[key] = {"a": peer, "b": other, "n": 0}
	tug._until[key] = Time.get_ticks_msec() + 5000
	for i: int in Tug.WIN + 1:
		tug.host_pull(other, peer)
		if i == 0:
			tug.host_pull(peer, other)
	await get_tree().process_frame
	var won := is_instance_valid(s) and not s.is_queued_for_deletion() and s.holder_id == other
	s.queue_free()
	return {"p24_tug_of_war_never_tears_it": won and not far and tug.tugs.is_empty()}


# --- screenshots: --p24_shots ----------------------------------------------------------------

func _look(at: Vector3, target: Vector3) -> void:
	var p := Player.find(get_tree(), 1)
	var d := target - (at + Vector3(0, Player.EYE_HEIGHT, 0))
	p.global_position = at
	p.set("_yaw", atan2(-d.x, -d.z))
	p.set("_pitch", atan2(d.y, Vector2(d.x, d.z).length()))


func shots(prefix: String, snap: Callable) -> void:
	var d := _d()
	var inv := _inv()
	var board := inv.board_node()
	(_scene().get_node("LobbyUI") as Node).call("_close_resume")
	Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3(0, 0, -1), false)
	d._t = {"panel": 0.2, "group": 0.2, "briefing": 0.5, "swap": 0.2, "investigation": 900.0, "results": 600.0}
	d.request_propose("case_01")
	while Session.state != Session.State.INVESTIGATION:
		await _wait(0.1)
	await _wait(0.8)
	# every kind of page, side by side
	var looks := ["E03", "E04", "E06", "E07", "E08", "E09", "E10", "E12", "E13", "E19", "E26", "E36"]
	inv._compares_host["E08"] = {0: false}
	var page := Image.create(6 * 330, 2 * 440, false, Image.FORMAT_RGBA8)
	page.fill(Color(0.35, 0.3, 0.26))
	for i: int in looks.size():
		var data := inv._sheet_data(inv._by_id[looks[i]], false)
		data["no"] = i + 1
		data["label"]["by"] = "Josh"
		inv.spawn_sheet(data, Vector3(-3.0 + i * 0.5, 1.2, 6.0), Vector3.ZERO)
		var s := Sheet.find_last(get_tree())
		await _wait(0.4)
		var tex := _texture_of(s)
		if tex:
			var img := tex.get_image()
			if img.is_compressed():
				img.decompress()
			img.clear_mipmaps()
			var h := 420.0
			img.resize(int(h * img.get_width() / img.get_height()), int(h), Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGBA8)
			page.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i % 6 * 330 + 10, i / 6 * 440 + 10))
		s.queue_free()
	page.save_png(prefix + "_pages.png")
	if OS.get_environment("PAGES") != "":
		return
	# the computer: a card that waits for a teammate, then the desk where things get packed
	inv._roles[1] = Roles.ALL.duplicate()
	d.roles[1] = Roles.ALL.duplicate()
	var station := _scene().get_node("StationUI")
	for t: Array in [[Roles.FORENSIC, "lab_request"], [Roles.INTEL, "access_logs"]]:
		station.call("open", t[0])
		station.call("_show_tool", t[1])
		await _wait(0.5)
		await snap.call("%s_station_%s.png" % [prefix, t[1]])
		(station.get("_panel") as RetroScreen).closed.emit()
	for id: String in ["E09", "E08", "E04", "E03", "E12", "E06"]:
		station.call("open", inv._by_id[id]["role"])
		var ui := _scene().get_node("PackUI") as PackUI
		ui.open(inv._sanitize(inv._by_id[id]))
		await _wait(0.5)
		await snap.call("%s_pack_%s.png" % [prefix, id])
		ui.close()
		(station.get("_panel") as RetroScreen).closed.emit()
	# a stack on the board, the label maker on a desk
	for n: Node in get_tree().get_nodes_in_group("sheets"):
		n.queue_free()
	var no := 0
	var put := func(eid: String, at: Vector2) -> String:
		var data := inv._sheet_data(inv._by_id[eid], false)
		data["no"] = inv._numbers.get_or_add(eid, inv._numbers.size() + 1)
		return board._add_item(1, data, at)
	for spot: Array in [["E03", -1.6, 0.5], ["E09", -0.6, 0.5], ["E08", 0.4, 0.5], ["E10", 1.4, 0.5], ["E33", -1.6, -0.55], ["E12", -0.6, -0.55], ["E36", 0.4, -0.55], ["E34", 1.4, -0.55]]:
		put.call(spot[0], Vector2(spot[1], spot[2]))
	var under: String = put.call("E06", Vector2(2.4, 0.0))
	var over: String = put.call("E11", Vector2(2.4, 0.0))
	board.items[over]["p"] = board.tack_point(under)
	board._pin_through(over, board.tack_point(under))
	board._rebuild()
	await _wait(1.5)
	var bui := _scene().get_node("BoardUI")
	bui.call("open", board)
	for view: Array in [["all", 0.3, 0.0, 2.7], ["near", 1.6, 0.1, 1.5]]:
		bui.set("_pan", Vector2(view[1], view[2]))
		bui.set("_dist", view[3])
		bui.call("_update_camera")
		await _wait(0.4)
		await snap.call("%s_board_%s.png" % [prefix, view[0]])
	bui.call("close")
	for desk: String in ["ForensicBench", "IntelDesk", "FieldDesk"]:
		var n := _scene().get_node_or_null(desk) as Node3D
		if n:
			inv._bag_out(inv._sheet_data(inv._by_id["E09"], false).merged({"no": 7}))
			await _wait(0.8)
			_look(n.to_global(Vector3(0.0, 0, 1.25)) * Vector3(1, 0, 1) + Vector3(0, 0.05, 0), n.global_position + Vector3(0, 0.85, 0))
			await _wait(0.6)
			await snap.call("%s_%s.png" % [prefix, desk])


func _texture_of(s: Sheet) -> Texture2D:
	for n: Node in s.find_children("*", "SubViewport", true, false):
		return (n as SubViewport).get_texture()
	for n: Node in s.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as BaseMaterial3D
		if m and m.albedo_texture:
			return m.albedo_texture
	return null
