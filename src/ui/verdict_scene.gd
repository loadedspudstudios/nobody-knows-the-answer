class_name VerdictScene
extends CanvasLayer
## P34-02: after the last paper goes up. Black, a lamp flickers on over the Supervisor's empty desk, the three papers lie
## on it, and his hand comes in and stamps them: green SOLVED or red FAILED. It never says which paper was wrong.
## Everybody watches it on their own machine, from the results the host sent. [Space] skips it for yourself.

signal finished

const SECONDS: float = 8.0  # the host gives the results page this much longer
const PAPER_PX: Vector2 = Vector2(400, 500)
const PAPER_M: Vector2 = Vector2(0.32, 0.40)
const HAND: float = 1.75  # he is a big man
const AWAY: Vector3 = Vector3(0.75, 0.9, -1.7)

static var off: bool = false  # the autotest and most of the screenshots go straight to the photo

var _r: Dictionary
var _vp: SubViewport
var _black: ColorRect
var _lamp: SpotLight3D
var _env: Environment
var _hand: Node3D
var _mark: MeshInstance3D
var _cam: Camera3D
var _rest: Vector3


static func can_play(r: Dictionary) -> bool:
	return not off and DisplayServer.get_name() != "headless" and not (r.get("chosen", {}) as Dictionary).is_empty()


static func play(at: Node, r: Dictionary) -> VerdictScene:
	var v := VerdictScene.new()
	v._r = r
	v.layer = 20
	at.add_child(v)
	return v


func _ready() -> void:
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	var pic := TextureRect.new()
	pic.texture = _vp.get_texture()
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.visible = false
	add_child(pic)
	add_child(_black)
	var hint := UiKit.outlined("[Space] Skip", 20, _black)
	UiKit.place(hint, Vector2(1, 1), Vector2(-196, -50), Vector2(180, 32))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate.a = 0.0
	var solved: bool = _r["solved"]
	var tw := create_tween()
	tw.tween_property(_black, "color:a", 1.0, 0.8)
	tw.tween_callback(func() -> void:
		pic.visible = true
		_black.color.a = 0.0)
	tw.tween_interval(0.45)
	for beat: Array in [[1.0, 0.07], [0.0, 0.16], [0.6, 0.05], [0.0, 0.30], [1.0, 0.10], [0.35, 0.06], [1.0, 0.0]]:  # the tube never starts first time
		tw.tween_callback(_light.bind(float(beat[0])))
		tw.tween_interval(maxf(0.01, beat[1]))
	tw.tween_callback(func() -> void: Sfx.play_ui(get_tree(), "power_up", -12.0, 1.4))
	tw.parallel().tween_property(hint, "modulate:a", 0.8, 0.4)
	tw.tween_interval(1.5)
	tw.tween_callback(func() -> void: Sfx.play_ui(get_tree(), "whoosh", -10.0, 0.7))
	tw.tween_property(_hand, "position", Vector3(0.0, 0.30, 0.03), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_hand, "rotation:y", PI + 0.09, 0.6)
	tw.tween_property(_hand, "position:y", 0.37, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_hand, "position:y", 0.01, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_mark.visible = true
		Sfx.play_ui(get_tree(), "stamp", 2.0, 0.8)
		_shake())
	tw.tween_interval(0.3)
	tw.tween_callback(func() -> void: Sfx.play_ui(get_tree(), "solved" if solved else "failed", -2.0))
	tw.tween_property(_hand, "position:y", 0.34, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_hand, "position", AWAY, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.9)
	tw.tween_property(_black, "color:a", 1.0, 0.35)
	tw.tween_callback(skip)


func skip() -> void:
	finished.emit()
	queue_free()


func _light(v: float) -> void:
	_lamp.light_energy = 3.1 * v
	_env.ambient_light_energy = 0.24 * v
	if v > 0.0:
		Sfx.play_ui(get_tree(), "click", -14.0, 1.6)


func _shake() -> void:
	var tw := create_tween()
	for i: int in 5:
		tw.tween_property(_cam, "position", _rest + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.016 * (5 - i) / 5.0, 0.035)
	tw.tween_property(_cam, "position", _rest, 0.05)


# --- the desk -------------------------------------------------------------------------------------

func _build() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(get_viewport().get_visible_rect().size)
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color.BLACK
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.80, 0.80, 1.0)
	_env.ambient_light_energy = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	_vp.add_child(we)
	var top := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(3.4, 0.06, 1.9)
	top.mesh = slab
	top.position = Vector3(0, -0.03, -0.12)
	top.material_override = Palette.mat("wood")
	_vp.add_child(top)
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color(1.0, 0.90, 0.72)
	_lamp.light_energy = 0.0
	_lamp.spot_range = 5.0
	_lamp.spot_angle = 34.0
	_lamp.spot_attenuation = 0.8
	_lamp.shadow_enabled = true
	_lamp.position = Vector3(-0.35, 2.1, 0.25)
	_vp.add_child(_lamp)
	_lamp.look_at_from_position(_lamp.position, Vector3(0, 0, -0.02), Vector3.FORWARD)
	for i: int in 3:
		var field: String = AnswerSpot.FIELDS[i]
		_flat(_paper(field), PAPER_M, Vector3((i - 1) * 0.40, 0.004 + i * 0.001, 0.02 * absf(i - 1)), [0.07, -0.03, -0.08][i])
	_mark = _flat(_stamp(), Vector2(0.72, 0.24), Vector3(0, 0.012, 0.03), 0.09, true)
	_mark.visible = false
	_hand = Node3D.new()  # turns and lands on the middle of the stamp, not of the arm
	var arm := Toon.model("PROP_BossHand")
	arm.position.z = 0.246
	_hand.add_child(arm)
	_hand.scale = Vector3.ONE * HAND
	_hand.position = AWAY
	_hand.rotation.y = PI - 0.35
	_vp.add_child(_hand)
	_cam = Camera3D.new()
	_cam.fov = 31
	_rest = Vector3(0, 1.32, 0.98)
	_vp.add_child(_cam)
	_cam.look_at_from_position(_rest, Vector3(0, 0, -0.07))


## A picture lying on the desk.
func _flat(pic: SubViewport, size: Vector2, at: Vector3, turn: float, clear: bool = false) -> MeshInstance3D:
	_vp.add_child(pic)
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = size
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = pic.get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness = 1.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if clear else BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.material_override = mat
	m.position = at
	m.rotation.y = turn
	_vp.add_child(m)
	return m


func _page(px: Vector2) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(px)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return vp


func _paper(field: String) -> SubViewport:
	var vp := _page(PAPER_PX)
	PaperKit.make(PaperKit.Bit.SHEET, vp_root(vp), Vector2(6, 6), PAPER_PX - Vector2(14, 16))
	var on := vp.get_child(0) as Control
	var said := str((_r["chosen"] as Dictionary).get(field, "Nobody knows"))
	PaperKit.line(field.to_upper(), 74, on, Vector2(34, 20), false, PaperKit.STAMP_RED)
	for i: int in 5 if field != "who" else 0:
		PaperKit.make(PaperKit.Bit.RULE, on, Vector2(34, 200 + i * 62), Vector2(330, 4))
	if field == "who":
		var face := PickCard.make(on, Rect2(62, 118, 276, 350), said, Callable())
		face.show_face(BoardPiece.mug_of(get_tree(), said))
	else:
		PaperKit.paragraph(said, 58, on, Rect2(36, 132, 328, 330), false, 26)
	for x: float in [2.0, PAPER_PX.x - 92.0]:
		PaperKit.tape(on, Vector2(x, 8), 90, -38 if x < 100 else 38)
	return vp


static func vp_root(vp: SubViewport) -> Control:
	var c := Control.new()
	c.size = Vector2(vp.size)
	vp.add_child(c)
	return c


func _stamp() -> SubViewport:
	var vp := _page(Vector2(900, 300))
	var s := StampMark.new()
	s.solved = _r["solved"]
	s.size = Vector2(900, 300)
	vp.add_child(s)
	return vp


## Fresh ink: a thick frame, big letters and a few spots where the rubber missed.
class StampMark:
	extends Control
	var solved: bool = false

	func _draw() -> void:
		var ink := Color(0.07, 0.56, 0.22) if solved else Color(0.84, 0.11, 0.10)
		var words := "SOLVED" if solved else "FAILED"
		draw_style_box(RetroScreen.box(Color(0.99, 0.97, 0.90, 0.80), ink, 20, 34), Rect2(14, 14, 872, 272))
		draw_style_box(RetroScreen.box(Color.TRANSPARENT, ink, 5, 20), Rect2(44, 44, 812, 212))
		var pt := 230
		var w := Fonts.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
		pt = int(pt * minf(1.0, 760.0 / w))
		w = Fonts.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
		var up := Fonts.bold().get_ascent(pt)
		var down := Fonts.bold().get_descent(pt)
		draw_string(Fonts.bold(), Vector2(450 - w / 2, 150 + (up - down) / 2), words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, ink)
		var r := RandomNumberGenerator.new()
		r.seed = 34
		for i: int in 70:
			draw_circle(Vector2(r.randf_range(20, 880), r.randf_range(20, 280)), r.randf_range(1.0, 4.0), Color(0.99, 0.97, 0.90, 0.9))
