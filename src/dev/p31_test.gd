class_name P31Test
extends Node
## P31 checks inside the autotest, and the pictures:  -- --host --screenshot=/tmp/x --p31_shots[=sheets|room|ui]


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _d() -> Director:
	return get_tree().current_scene.get_node("Director") as Director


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
