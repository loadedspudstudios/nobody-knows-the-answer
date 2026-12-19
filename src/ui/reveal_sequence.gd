class_name RevealSequence
extends Control
## P2-09: comic-book mugshot reveal. One halftone panel per agent (rank, name, tagline, pose),
## then the group panel. Skippable by unanimous [Space] once everyone has seen it before.

signal finished

const HALFTONE: Shader = preload("res://assets/ui/halftone.gdshader")
const BURSTS: Array[Color] = [Color(0.98, 0.82, 0.25), Color(0.95, 0.45, 0.38), Color(0.45, 0.75, 0.95), Color(0.55, 0.85, 0.6)]

var _skip_label: Label
var _content: Control
var _stages: Node


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_stages = Node.new()
	add_child(_stages)


func play(panels: Array, panel_seconds: float, skippable: bool) -> void:
	visible = true
	for p: Dictionary in panels:
		if not visible:
			return
		_clear()
		if p.get("group", false):
			_build_group(panels)
			await get_tree().create_timer(float(p["seconds"])).timeout
		else:
			_build_agent(p)
			await get_tree().create_timer(panel_seconds).timeout
	stop()


func set_skip(text: String) -> void:
	if _skip_label:
		_skip_label.text = text


func stop() -> void:
	if not visible:
		return
	_clear()
	visible = false
	finished.emit()


func _clear() -> void:
	for c: Node in get_children():
		if c != _stages:
			c.queue_free()
	for c: Node in _stages.get_children():
		c.queue_free()
	_skip_label = null


func _frame(bg: Color) -> Control:
	var back := ColorRect.new()
	back.color = UiKit.INK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var panel := ColorRect.new()
	panel.color = bg
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24
	panel.offset_top = 24
	panel.offset_right = -24
	panel.offset_bottom = -24
	add_child(panel)
	_skip_label = UiKit.outlined("", 18, self)
	UiKit.place(_skip_label, Vector2(1, 1), Vector2(-320, -60), Vector2(290, 30))
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return panel


func _portrait(characters: Array, size: Vector2i, bg: Color) -> TextureRect:
	## characters: [{cosmetics, pose}]. Renders them side by side in their own little world.
	var vp := UiKit.stage(size, bg)
	_stages.add_child(vp)
	var n := characters.size()
	for i: int in n:
		var c: Dictionary = characters[i]
		var v := CharacterLook.instantiate()
		CharacterLook.apply(v, c["cosmetics"])
		v.position = Vector3((i - (n - 1) / 2.0) * 0.9, 0, 0)
		v.rotation.y = 0.25 * (1 if i % 2 == 0 else -1) if n > 1 else 0.2
		vp.add_child(v)
		UiKit.pose(v, int(c["pose"]))
	var cam := Camera3D.new()
	cam.fov = 32 if n == 1 else 40
	cam.position = Vector3(0, 1.25, 3.4 if n == 1 else 2.2 + n * 0.9)
	cam.rotation.x = -0.08
	vp.add_child(cam)
	var tex := TextureRect.new()
	tex.texture = vp.get_texture()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var mat := ShaderMaterial.new()
	mat.shader = HALFTONE
	tex.material = mat
	return tex


func _build_agent(p: Dictionary) -> void:
	var bg: Color = BURSTS[(int(p["number"]) - 1) % BURSTS.size()]
	var panel := _frame(bg)
	var tex := _portrait([p], Vector2i(520, 640), bg.lightened(0.25))
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.offset_left = 40
	tex.offset_top = 40
	tex.anchor_right = 0.5
	tex.offset_bottom = -40
	panel.add_child(tex)
	var text := VBoxContainer.new()
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.anchor_left = 0.5
	text.offset_top = 80
	text.offset_right = -40
	text.add_theme_constant_override("separation", 14)
	panel.add_child(text)
	UiKit.outlined("AGENT #%d" % int(p["number"]), 72, text)
	UiKit.outlined("%s %s" % [p["rank"], p["name"]], 44, text)
	UiKit.label("“%s”" % p["tagline"], 30, UiKit.INK, text)
	UiKit.label("ASSIGNED: %s" % p["role"], 24, UiKit.INK, text)
	_punch(panel)


func _build_group(panels: Array) -> void:
	var panel := _frame(BURSTS[0])
	var chars: Array = panels.filter(func(p: Dictionary) -> bool: return not p.get("group", false))
	var tex := _portrait(chars, Vector2i(1100, 560), BURSTS[0].lightened(0.3))
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.offset_left = 40
	tex.offset_top = 140
	tex.offset_right = -40
	tex.offset_bottom = -40
	panel.add_child(tex)
	var title := UiKit.outlined("THE NOBODY AGENCY HAS BEEN ASSIGNED A CASE.", 52, panel)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 40
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_punch(panel)


func _punch(c: Control) -> void:
	c.pivot_offset = get_viewport_rect().size / 2
	c.scale = Vector2.ONE * 1.25
	c.rotation = -0.04
	var tw := create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "rotation", 0.0, 0.25)
