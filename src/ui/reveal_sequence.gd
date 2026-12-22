class_name RevealSequence
extends Control
## P2-09: comic-book mugshot reveal. One halftone panel per agent (rank, name, tagline, pose),
## then the group panel. Skippable by unanimous [Space] once everyone has seen it before.
## P6-07 final pass: turning starburst behind each agent, the name in big yellow outlined type,
## the tagline on a red banner, a stinger per agent and a fanfare on the group shot.
## P31-07: entrance, backdrop, sound and banner are the player's own choice (ComicIntro).

signal finished

const HALFTONE: Shader = preload("res://assets/ui/halftone.gdshader")
const NAME_YELLOW: Color = Color(1.0, 0.86, 0.18)
const BANNER_RED: Color = Color(0.86, 0.2, 0.2)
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


func _burst(panel: Control, bg: Color, centre: Vector2, back: int = 0) -> void:
	var rays := ColorRect.new()
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size := get_viewport_rect().size
	ComicIntro.paint(rays, back, bg, centre, size.x / maxf(size.y, 1.0))
	panel.add_child(rays)


func _yellow(text: String, size: int, parent: Control) -> Label:
	var l := UiKit.label(text, size, NAME_YELLOW, parent)
	l.add_theme_color_override("font_outline_color", UiKit.INK)
	l.add_theme_constant_override("outline_size", maxi(10, size / 4))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 6)
	l.add_theme_constant_override("shadow_offset_y", 6)
	return l


func _banner(text: String, parent: Control) -> Control:
	## Tagline on a slanted red ribbon with an ink border.
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 92)
	parent.add_child(holder)
	var ribbon := UiKit.panel(BANNER_RED, UiKit.INK, 5)
	ribbon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ribbon.offset_left = -20
	ribbon.offset_right = 10
	ribbon.offset_top = 6
	ribbon.offset_bottom = -6
	holder.add_child(ribbon)
	ribbon.rotation = -0.035
	var l := UiKit.outlined("“%s”" % text, 30, ribbon)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return holder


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
		if n == 1:
			ComicIntro.enter(v, int(c.get("in", 0)), int(c["pose"]))
		else:
			UiKit.pose(v, int(c["pose"]))
	var cam := Camera3D.new()
	cam.fov = 37 if n == 1 else 40  # room for a safety cone on top
	cam.position = Vector3(0, 1.3, 3.4) if n == 1 else Vector3(0, 1.45, 1.9 + n * 0.62)
	cam.rotation.x = -0.05 if n == 1 else -0.08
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
	_burst(panel, bg, Vector2(0.26, 0.55), int(p.get("back", 0)))
	var tex := _portrait([p], Vector2i(616, 672), Color(0, 0, 0, 0))
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.anchor_right = 0.5  # flush with the left edge: that is where people come in
	panel.add_child(tex)
	if int(p.get("in", 0)) == ComicIntro.WIND:
		var wind := ComicIntro.Wind.new()
		wind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel.add_child(wind)
	elif int(p.get("in", 0)) == ComicIntro.TRIP:
		_thud(panel)
	var text := VBoxContainer.new()
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.anchor_left = 0.5
	text.offset_top = 80
	text.offset_right = -40
	text.add_theme_constant_override("separation", 14)
	panel.add_child(text)
	UiKit.outlined("AGENT #%d" % int(p["number"]), 56, text)
	UiKit.outlined(str(p["rank"]).to_upper(), 28, text)
	var name_label := _yellow(str(p["name"]).to_upper(), 84, text)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner(ComicIntro.words(p, _hush(int(p["peer"]))), text)
	UiKit.outlined("ASSIGNED: %s" % p["role"], 28, text)
	_punch(panel)
	_punch(name_label, 0.12)
	ComicIntro.sound(get_tree(), int(p.get("sound", 0)), int(p["number"]))


## P31-08: the words a friend wrote are not shown if you switched that off, or muted them.
func _hush(peer: int) -> bool:
	if peer == multiplayer.get_unique_id():
		return false
	return not Settings.value("custom_text") or Settings.person_muted(str(Net.players.get(peer, {}).get("tag", "")))


## The floor, meeting whoever tripped.
func _thud(panel: Control) -> void:
	var tw := panel.create_tween()
	tw.tween_interval(0.58)
	tw.tween_callback(func() -> void: Sfx.play_ui(get_tree(), "thunk", 0.0, 0.7))
	for k: float in [10.0, -7.0, 4.0, 0.0]:
		tw.tween_property(panel, "position:y", 24.0 + k, 0.05)


func _build_group(panels: Array) -> void:
	var panel := _frame(BURSTS[0])
	_burst(panel, BURSTS[0], Vector2(0.5, 0.62))
	var chars: Array = panels.filter(func(p: Dictionary) -> bool: return not p.get("group", false))
	var tex := _portrait(chars, Vector2i(1100, 560), Color(0, 0, 0, 0))
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.offset_left = 40
	tex.offset_top = 140
	tex.offset_right = -40
	tex.offset_bottom = -40
	panel.add_child(tex)
	var title := _yellow("THE NOBODY AGENCY HAS BEEN ASSIGNED A CASE!", 46, panel)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 40
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_punch(panel)
	_punch(title, 0.15)
	Sfx.play_ui(get_tree(), "fanfare", -2.0)


func _punch(c: Control, delay: float = 0.0) -> void:
	c.pivot_offset = get_viewport_rect().size / 2 if c.size == Vector2.ZERO else c.size / 2
	c.scale = Vector2.ONE * 1.25
	c.rotation = -0.04
	var tw := create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "rotation", 0.0, 0.25).set_delay(delay)
