class_name P31Test
extends Node
## P31 checks inside the autotest, and the pictures:  -- --host --screenshot=/tmp/x --p31_shots[=sheets|room|ui]


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _d() -> Director:
	return get_tree().current_scene.get_node("Director") as Director


## Rules that need no game running.
func rules() -> Dictionary:
	var out := {}
	var have: Array = []
	for path: String in ["res://assets/models/characters/CHAR_Base.glb", "res://assets/models/characters/CHAR_Female.glb"]:
		var body := (load(path) as PackedScene).instantiate()
		have.append(body.find_children("*", "MeshInstance3D", true, false).map(func(n: Node) -> String: return str(n.name)))
		body.free()
	var made := true
	for cat: String in Closet.ITEMS:
		for item: Array in Closet.ITEMS[cat]:
			made = made and (item[1] == "" or (item[1] in have[0] and (cat == "hat" or item[1] in have[1])))
	out["p31_every_piece_is_cut_for_both_bodies"] = made
	out["p31_every_tone_is_on_show"] = (Closet.ORDER["skin"] as Array).size() == Palette.SKIN.size() and range(Palette.SKIN.size()).all(func(i: int) -> bool: return i in Closet.ORDER["skin"]) \
		and (Closet.ITEMS["skin"] as Array).size() == Palette.SKIN.size() and (Closet.ITEMS["hair"] as Array).size() == Palette.HAIR.size()
	out["p31_new_body_brings_its_haircut"] = int(Closet.with_body({}, 1)["style"]) == 1 and int(Closet.with_body({"style": 4}, 1)["style"]) == 4 and int(Closet.with_body({"body": 1, "style": 1}, 0)["style"]) == 0
	out["p31_a_dress_hides_the_trousers"] = not "COS_Pants_Jeans" in Closet.worn(Closet.clean({"outfit": 8, "pants": 1})) and "COS_Pants_Jeans" in Closet.worn(Closet.clean({"outfit": 1, "pants": 1}))
	out["p31_junk_intros_are_cleaned"] = ComicIntro.clean("junk") == ComicIntro.DEFAULT and ComicIntro.clean({"in": 9, "back": -4, "sound": "x", "line": 2.0, "text": "  a\nb\u202e" + "c".repeat(90)}) \
		== {"in": 2, "back": 0, "sound": 0, "line": 2, "text": "a b " + "c".repeat(36)}
	var mine := ComicIntro.banner({"line": 2, "text": "Hi mum"}, "", "Joke")
	out["p31_own_words_have_a_safe_line"] = mine == {"tagline": "Joke", "own": "Hi mum"} and ComicIntro.words(mine, false) == "Hi mum" and ComicIntro.words(mine, true) == "Joke" \
		and ComicIntro.banner({"line": 2, "text": ""}, "present", "Joke") == {"tagline": Titles.title_name("present"), "own": ""} and ComicIntro.banner({"line": 1}, "present", "Joke")["tagline"] == "Joke"
	var before: Dictionary = (Net.players[1]["intro"] as Dictionary).duplicate()
	Net.host_intro(1, {"line": 2, "text": "rude"})
	Net.host_hush(1)
	Net.host_intro(1, {"line": 2, "text": "ruder"})
	out["p31_host_can_take_words_down"] = Net.players[1]["intro"]["text"] == ""
	Net._hushed.clear()
	Net.host_intro(1, before)
	return out


## A client in the lobby: a female look and an intro go to the host and come back to everyone.
func client_run() -> Dictionary:
	var d := _d()
	var me := multiplayer.get_unique_id()
	var look: Dictionary = Net.players[me]["cosmetics"].duplicate()
	d.request_cosmetics.rpc_id(1, Closet.clean({"body": 1, "outfit": 8, "skin": 9, "style": 3, "hat": 12}), "")
	d.request_intro.rpc_id(1, {"in": 1, "back": 2, "sound": 1, "line": 2, "text": "Two\nlines", "extra": "no"})
	await _wait(0.6)
	var worn: Dictionary = Net.players[me]["cosmetics"]
	var out := {"p31_new_look_reaches_everyone": int(worn["body"]) == 1 and int(worn["skin"]) == 9 and int(worn["hat"]) == 12,
		"p31_intro_reaches_everyone": Net.players[me]["intro"] == {"in": 1, "back": 2, "sound": 1, "line": 2, "text": "Two lines"}}
	d.request_cosmetics.rpc_id(1, look, str(Net.players[me]["title"]))
	await _wait(0.3)
	return out


## P31-11, Josh's report: dress, walk off, come back and dress again. Every section and tab, three visits running.
func gear() -> Dictionary:
	var ui := get_tree().current_scene.get_node("LobbyUI")
	var w := ui.get("_wardrobe") as WardrobeUI
	var me := multiplayer.get_unique_id()
	var before: Dictionary = (Net.players[me]["cosmetics"] as Dictionary).duplicate()
	var intro: Dictionary = (Net.players[me]["intro"] as Dictionary).duplicate()
	var whole := true
	var kept := true
	var mirror := get_tree().current_scene.find_child("WardrobeMirror", true, false) as Wardrobe
	whole = mirror != null and mirror.get_parent().get_parent() is BreakRoom
	for visit: int in 3:
		ui.call("open_wardrobe")
		await _wait(0.05)
		for section: Array in WardrobeUI.SECTIONS:
			for tab: String in section[1]:
				w.show_tab(tab)
				var shown: Array = w._tabs.values().filter(func(b: Variant) -> bool: return is_instance_valid(b) and (b as Node).is_inside_tree())
				whole = whole and w.visible and shown.size() == (section[1] as Array).size() and w._grid.find_children("*", "PickCard", true, false).size() == \
					(3 if ComicIntro.PARTS.has(tab) or AgentFile.WORDS.has(tab) else 9 if Closet.ITEMS.get(tab) == null else (Closet.ITEMS[tab] as Array).size())
		w.show_tab("outfit")
		w._pick("outfit", visit % 3)
		w._pick("body", visit % 2)
		w._pick_intro("in", visit)
		await _wait(0.4)
		w.close()
		await _wait(0.2)
		kept = kept and int(Net.players[me]["cosmetics"]["outfit"]) == visit % 3 and int(Net.players[me]["cosmetics"]["body"]) == visit % 2 and int(Net.players[me]["intro"]["in"]) == visit
		var p := Player.find(get_tree(), me)
		if p:
			whole = whole and p.input_enabled
	_d().request_cosmetics.rpc_id(1, before, str(Net.players[me]["title"]))
	_d().request_intro.rpc_id(1, intro)
	await _wait(0.3)
	return {"p31_wardrobe_opens_whole_every_time": whole, "p31_every_visit_changes_my_clothes": kept}


# --- pictures ------------------------------------------------------------------------------------

## People side by side in rows, each in their own look, seen from `yaw`.
func _sheet(path: String, looks: Array, columns: int, yaw: float = 0.35, clip: String = "Idle", at: float = 0.0, close: bool = false) -> void:
	var cell := Vector2i(300, 340 if close else 430)
	var rows := ceili(looks.size() / float(columns))
	var out := Image.create(cell.x * columns, cell.y * rows, false, Image.FORMAT_RGBA8)
	var vp := UiKit.stage(cell, Color(0.80, 0.72, 0.60))
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 26
	cam.position = Vector3(0, 1.58, 2.6) if close else Vector3(0, 1.03, 5.2)
	vp.add_child(cam)
	for i: int in looks.size():
		var v := CharacterLook.instantiate()
		vp.add_child(v)
		CharacterLook.apply(v, looks[i])
		v.rotation.y = yaw
		var ap := CharacterLook.animator(v)
		ap.play(clip)
		ap.seek(at, true)
		for f: int in 3:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(i % columns, i / columns) * cell)
		v.free()
	vp.queue_free()
	out.save_png(path)


func _range(cat: String, from: int, base: Dictionary) -> Array:
	return range(from, (Closet.ITEMS[cat] as Array).size()).map(func(i: int) -> Dictionary: return base.merged({cat: i}, true))


func shots(prefix: String, snap: Callable, only: String = "") -> void:
	var her := {"body": 1, "style": 1, "hat": 2, "face": 2, "neck": 2, "shoes": 0}
	var him := {"hat": 2, "face": 2, "neck": 2}
	get_viewport().disable_3d = true  # the office doesn't need drawing for these
	if only in ["", "sheets", "clothes"]:
		await _sheet(prefix + "_p31_tops.png", _range("outfit", 0, her) + _range("outfit", 0, him), 10)
		await _sheet(prefix + "_p31_bottoms.png", _range("pants", 0, her) + _range("pants", 0, him), 9)
		await _sheet(prefix + "_p31_shoes.png", _range("shoes", 0, her.merged({"pants": 6})) + _range("neck", 0, her), 9)
	if only in ["", "sheets", "styles"]:
		await _sheet(prefix + "_p31_styles.png", _range("style", 0, her) + _range("style", 0, her.merged({"skin": 2, "hair": 0}, true)), 7, 0.6, "Idle", 0.0, true)
		await _sheet(prefix + "_p31_styles_back.png", _range("style", 0, her) + _range("face", 0, her), 8, PI + 0.6, "Idle", 0.0, true)
		await _sheet(prefix + "_p31_faces.png", _range("face", 0, her) + _range("face", 0, him), 8, 0.3, "Idle", 0.0, true)
	if only in ["", "sheets", "clothes"]:
		await _sheet(prefix + "_p31_side.png", _range("outfit", 0, her) + _range("neck", 0, her.merged({"outfit": 2}, true)), 10, 1.4)
	if only in ["", "sheets", "hats"]:
		await _sheet(prefix + "_p31_hats.png", _range("hat", 6, him.merged({"face": 0}, true)), 7, 0.35, "Idle", 0.0, true)
		await _sheet(prefix + "_p31_hats_her.png", _range("hat", 0, her.merged({"style": 3}, true)), 10, -0.7, "Idle", 0.0, true)
	if only in ["", "sheets", "moves"]:
		for c: Array in [["Walk", 0.25], ["Sit", 0.0], ["Run", 0.15], ["Pose_Cheer", 0.0]]:
			await _sheet("%s_p31_%s.png" % [prefix, c[0]], [her, her.merged({"outfit": 8}, true), her.merged({"outfit": 9}, true), her.merged({"pants": 6}, true), her.merged({"pants": 7, "shoes": 8}, true), her.merged({"outfit": 2, "shoes": 6}, true), him.merged({"outfit": 8}, true)], 7, 0.9, c[0], c[1])
	if only in ["", "sheets", "skins"]:
		var order: Array = Closet.ORDER["skin"]
		await _sheet(prefix + "_p31_skins.png", order.map(func(i: int) -> Dictionary: return {"skin": i, "body": i % 2, "style": [0, 1, 3, 2, 5, 4][i % 6], "hair": i % 8, "hat": 2, "face": 2, "outfit": [0, 6, 7, 1][i % 4]}), 9, 0.3, "Idle", 0.0, true)
	get_viewport().disable_3d = false
	if only in ["", "room"]:
		await _room_shots(prefix, snap)
	if only == "break":
		var room := (get_tree().current_scene.get_node("BreakGames") as BreakGames).room
		Player.find(get_tree(), 1).request_release.rpc_id(1, Vector3.FORWARD, false)
		room.door.host_set_open(true)
		for v: Array in [["wardrobe_wall", Vector3(3.4, 0.05, -2.6), PI - 0.42], ["wardrobe_wall_left", Vector3(8.0, 0.05, -2.2), PI], ["wardrobe", Vector3(BreakRoom.WARDROBE_X, 0.05, 0.3), PI]]:
			var p := Player.find(get_tree(), 1)
			p.global_position = room.to_global(v[1])
			p.set("_yaw", room.global_rotation.y + v[2])
			p.set("_pitch", -0.05)
			await _wait(1.0)
			await snap.call("%s_p31_%s.png" % [prefix, v[0]])
		await snap.call("%s_p31_prompt.png" % prefix)
	if only == "gear":
		print("GEAR ", await gear())
	if only in ["", "ui"]:
		await _ui_shots(prefix, snap)
	if only in ["", "reveal"]:
		await _reveal_shots(prefix, snap)
	if only in ["", "intros"]:
		get_viewport().disable_3d = true
		for clip: String in ["Intro_Tip", "Intro_Trip", "Intro_Wind"]:
			await _strip("%s_p31_%s.png" % [prefix, clip], her.merged({"hat": 0}, true), clip)
		get_viewport().disable_3d = false


## One clip as a row of moments.
func _strip(path: String, look: Dictionary, clip: String) -> void:
	var cell := Vector2i(300, 370)
	var out := Image.create(cell.x * 10, cell.y, false, Image.FORMAT_RGBA8)
	var vp := UiKit.stage(cell, Color(0.80, 0.72, 0.60))
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 32
	cam.position = Vector3(0, 1.25, 3.4)
	cam.rotation.x = -0.08
	vp.add_child(cam)
	var v := CharacterLook.instantiate()
	vp.add_child(v)
	CharacterLook.apply(v, look)
	v.rotation.y = 0.2
	var ap := CharacterLook.animator(v)
	ap.play(clip)
	for i: int in 10:
		ap.seek(ap.current_animation_length * i / 9.5, true)
		for f: int in 3:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(i * cell.x, 0))
	vp.queue_free()
	out.save_png(path)


const TEAM: Array[Dictionary] = [
	{"body": 1, "style": 2, "hair": 2, "skin": 9, "hat": 12, "outfit": 8, "face": 2, "neck": 6, "shoes": 7},
	{"body": 0, "style": 0, "hair": 0, "skin": 2, "hat": 9, "outfit": 1, "face": 0, "neck": 2, "pants": 1, "shoes": 1},
	{"body": 1, "style": 3, "hair": 5, "skin": 10, "hat": 10, "outfit": 7, "face": 6, "neck": 2, "pants": 6, "shoes": 6},
	{"body": 0, "style": 5, "hair": 3, "skin": 0, "hat": 8, "outfit": 2, "face": 3, "neck": 4, "pants": 5, "shoes": 2},
]


func _ui_shots(prefix: String, snap: Callable) -> void:
	var ui := get_tree().current_scene.get_node("LobbyUI")
	var me: Dictionary = Net.players[1]
	me["cosmetics"] = Closet.clean(TEAM[0])
	me["titles"] = ["present", "string_theorist"]
	me["title"] = "string_theorist"
	me["intro"] = {"in": 0, "back": 1, "sound": 2, "line": 2, "text": "Here for the snacks"}
	ui.call("open_wardrobe")
	var w := ui.get("_wardrobe") as WardrobeUI
	for tab: String in ["hat", "outfit", "body", "skin", "style", "in", "back", "sound", "line"]:
		w.show_tab(tab)
		await _wait(1.3)
		await snap.call("%s_p31_ui_%s.png" % [prefix, tab])
	w.play_intro()
	await _wait(2.0)
	await snap.call(prefix + "_p31_ui_play.png")
	await _wait(1.6)
	w.close()


func _reveal_shots(prefix: String, snap: Callable) -> void:
	var rv := get_tree().current_scene.get_node("LobbyUI").get("_reveal") as RevealSequence
	var says := ["Here for the snacks", "", "I brought my own wind", ""]
	var panels: Array = []
	for i: int in 4:
		var p := ComicIntro.banner({"line": 2 if says[i] != "" else 1, "text": says[i]}, "", Roles.TAGLINES[Roles.ALL[i]][i % 3])
		p.merge({"peer": i + 1, "number": i + 1, "name": ["Priya", "Big Dave", "Josephine", "Mo"][i], "rank": Roles.RANKS[i % 3], "pose": i % 3, "cosmetics": Closet.clean(TEAM[i]),
			"role": Roles.NAMES[Roles.ALL[i]], "in": i % 3, "back": i % 3, "sound": i % 3})
		panels.append(p)
	for i: int in 4:
		rv.play([panels[i]], 3.4, false)
		for k: int in 3:
			await _wait(0.7 if k < 2 else 1.0)
			await snap.call("%s_p31_reveal%d%s.png" % [prefix, i, "abc"[k]])
		rv.stop()
		await _wait(1.8)
	rv.call("_build_group", panels)
	rv.visible = true
	await _wait(1.0)
	await snap.call(prefix + "_p31_group.png")
	rv.stop()


## The team standing about in the office, lights on their heads and all.
func _room_shots(prefix: String, snap: Callable) -> void:
	var o := get_tree().current_scene as Node3D
	var p := Player.find(get_tree(), 1)
	var cast: Array[Dictionary] = TEAM.duplicate()
	cast.append({"body": 1, "style": 1, "skin": 6, "hat": 19, "outfit": 9, "face": 2, "neck": 2})
	cast.append({"body": 0, "style": 0, "skin": 14, "hat": 17, "outfit": 7, "face": 2, "neck": 3, "pants": 7})
	for i: int in cast.size():
		var v := CharacterLook.instantiate()
		o.add_child(v)
		CharacterLook.apply(v, Closet.clean(cast[i]))
		v.position = Vector3(-2.6 + i * 1.05, 0.0, 3.5 + 0.35 * (i % 2))
		v.rotation.y = PI + 0.12 * (2.5 - i)
		CharacterLook.animator(v).play(["Idle", "Pose_Point", "Pose_Cheer", "Idle", "Idle", "Pose_Thumbs"][i])
	p.request_release.rpc_id(1, Vector3.FORWARD, false)
	p.global_position = Vector3(-0.4, 0.05, 0.5)
	p.set("_yaw", PI)
	p.set("_pitch", 0.0)
	for k: int in 3:
		await _wait(1.0)
		await snap.call("%s_p31_room%d.png" % [prefix, k])
