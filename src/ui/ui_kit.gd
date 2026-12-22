class_name UiKit
## Small helpers so every screen is put together the same way (colours and shapes are in Look).

const INK: Color = Look.INK
const PAPER: Color = Look.PAPER


static func panel(bg: Color = PAPER, border: Color = INK, border_w: int = 4) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(14)
	sb.corner_detail = 10
	sb.set_content_margin_all(18)
	sb.shadow_color = Color(0.09, 0.05, 0.03, 0.4)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", sb)
	p.theme = PaperKit.theme()
	return p


static func label(text: String, size: int = 20, color: Color = INK, parent: Control = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if size >= 24:
		l.add_theme_font_override("font", Fonts.bold())
	l.add_theme_color_override("font_color", color)
	# Wrapping labels collapse to zero width inside an HBox, so only wrap in vertical layouts.
	l.autowrap_mode = TextServer.AUTOWRAP_OFF if parent is HBoxContainer else TextServer.AUTOWRAP_WORD_SMART
	if parent:
		parent.add_child(l)
	return l


static func outlined(text: String, size: int, parent: Control) -> Label:
	var l := label(text, size, Color.WHITE, parent)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)
	return l


static func button(text: String, cb: Callable, parent: Control) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 44)
	b.add_theme_font_size_override("font_size", 23)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## Marks one button of a "pick one" row as the current choice.
static func choose(b: Button, chosen: bool) -> void:
	b.disabled = chosen
	var sb := Look.slab(Look.GOLD, 3, 9, 16, 6, 1)
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_color_override("font_disabled_color", INK)


static func vbox(parent: Control, sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	parent.add_child(v)
	return v


static func hbox(parent: Control, sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	parent.add_child(h)
	return h


## A small self-contained 3D stage (own world) that renders characters for portraits and previews.
static func stage(size: Vector2i, bg: Color) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = bg.a < 0.01
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.97, 0.92)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, 25, 0)
	key.light_energy = 1.2
	vp.add_child(key)
	return vp


## Poses a character for the comic reveal: 0 arms crossed, 1 pointing at you, 2 hands up.
static func pose(visual: Node3D, which: int) -> void:
	## P6-05: plays the looping reveal clip when the glb has it, otherwise sets a static pose.
	var ap := CharacterLook.animator(visual)
	var clip: String = CharacterLook.POSE_CLIPS[clampi(which, 0, 2)]
	if ap and ap.has_animation(clip):
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		ap.play(clip)
		ap.seek(randf() * 0.9, true)  # agents in the group shot don't bounce in sync
		return
	var b := CharacterLook.bones(visual)
	var sk := b["skeleton"] as Skeleton3D
	if sk == null:
		return
	var angles: Dictionary = {}
	match which:
		0:
			angles = {"upper_arm.L": -1.2, "upper_arm.R": -1.2, "forearm.L": -1.3, "forearm.R": -1.3}
		1:
			angles = {"upper_arm.R": -1.55, "forearm.R": -0.1, "upper_arm.L": 0.15, "head": 0.15}
		_:
			angles = {"upper_arm.L": -2.7, "upper_arm.R": -2.7, "forearm.L": -0.4, "forearm.R": -0.4}
	for bone: String in angles:
		if b["index"].has(bone):
			sk.set_bone_pose_rotation(b["index"][bone], (b["rest"][bone] as Quaternion) * Quaternion(Vector3.RIGHT, angles[bone]))


## Places a control relative to an anchor point of its parent (0-1 on each axis), in pixels.
## Safe to call whether or not the control is already in the tree.
static func place(c: Control, anchor: Vector2, pos: Vector2, size: Vector2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + size.x
	c.offset_bottom = pos.y + size.y


## P29: keep a fixed-size screen (a computer, a case file) centred and as large as the window allows. `share` is how
## much of the window it may fill, `at` where it sits (0.5, 0.5 = the middle). Call it once after adding the control.
static func fit(c: Control, design: Vector2, share: float = 0.97, at: Vector2 = Vector2(0.5, 0.5)) -> void:
	c.set_meta(&"fit", [design, share, at])
	var vp := c.get_viewport()
	if vp and not c.has_meta(&"fit_bound"):
		c.set_meta(&"fit_bound", true)
		var again := func() -> void: _refit(c)
		vp.size_changed.connect(again)
		c.tree_exiting.connect(func() -> void: vp.size_changed.disconnect(again), CONNECT_ONE_SHOT)
	_refit(c)


static var _soft: ShaderMaterial


## P30-03: while `c` is open, everything behind it goes out of focus. Call it once, after adding the control.
static func backdrop(c: Control) -> void:
	var parent := c.get_parent()
	if DisplayServer.get_name() == "headless" or parent == null:
		return
	if _soft == null:
		_soft = ShaderMaterial.new()
		_soft.shader = load("res://assets/ui/backdrop.gdshader")
	var veil := ColorRect.new()
	veil.name = "Backdrop"
	veil.material = _soft
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.visible = c.visible
	parent.add_child(veil)
	parent.move_child(veil, c.get_index())
	c.visibility_changed.connect(func() -> void: veil.visible = c.visible)
	c.tree_exited.connect(veil.queue_free)


static func _refit(c: Control) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	var f: Array = c.get_meta(&"fit")
	var room := c.get_viewport().get_visible_rect().size
	var design := f[0] as Vector2
	var s := minf(room.x / design.x, room.y / design.y) * float(f[1])
	c.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	c.pivot_offset = Vector2.ZERO
	c.size = design
	c.scale = Vector2.ONE * s
	c.position = (room - design * s) * (f[2] as Vector2)
