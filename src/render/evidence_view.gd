class_name EvidenceView
extends Control
## P29-05: a piece of physical evidence on the exam mat. Drag to turn it, scroll to zoom. A hotspot exam pins its
## options to points on the model; all of them look the same, so the picture never says which one matters.
## Also takes the evidence photos used on listing cards and printed sheets (photo()).

const PREFIX: String = "PROP_Ev"  # only evidence models may be named by case data or a printed sheet
const MAT: Color = Color(0.20, 0.33, 0.33)
const MAT_LINE: Color = Color(0.62, 0.80, 0.76, 0.28)
const PHOTO_SIZE: Vector2i = Vector2i(360, 280)
const START: Vector2 = Vector2(-0.45, 0.32)  # yaw, pitch: the 3/4 view every photo uses

static var _photos: Dictionary = {}  # model -> ImageTexture
static var _taking: Dictionary = {}
static var _left: Dictionary = {}  # model -> Vector3(yaw, pitch, zoom): items stay the way you turned them

var turnable: bool = true
var mat: bool = true  # the green cutting mat under it
var _model: String = ""
var _vp: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _reach: float = 1.0
var _centre: Vector3 = Vector3.ZERO
var _turn: Vector2 = START
var _zoom: float = 1.0
var _drag: bool = false
var _lines: Control
var _marks: Array = []  # [{"at": Vector3, "button": Button}]


static func has_model(model: String) -> bool:
	return model.begins_with(PREFIX) and model.is_valid_filename() and ResourceLoader.exists("res://assets/models/props/%s.glb" % model)


## `keep`: remember how the player left it turned (off for pictures, which always use the 3/4 view).
static func make(model: String, size_px: Vector2, keep: bool = true) -> EvidenceView:
	var v := EvidenceView.new()
	v.custom_minimum_size = size_px
	v.clip_contents = true
	v._vp = UiKit.stage(Vector2i(size_px * 1.5), Color(0, 0, 0, 0))
	v._vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	v._vp.msaa_3d = Viewport.MSAA_4X
	v._set_up(model)
	if keep:
		v._model = model
		var was: Vector3 = _left.get(model, Vector3(START.x, START.y, 1.0))
		v._turn = Vector2(was.x, was.y)
		v.set_zoom(was.z)
	var tex := TextureRect.new()
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex.add_child(v._vp)
	tex.texture = v._vp.get_texture()
	v.add_child(tex)
	return v


func _set_up(model: String) -> void:
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	var m := Toon.model(model, 0.008)
	_pivot.add_child(m)
	var box := AABB()
	for n: Node in [m] + m.find_children("*", "MeshInstance3D", true, false):
		if n is MeshInstance3D:
			box = (n as MeshInstance3D).mesh.get_aabb()
	_centre = box.get_center()
	_reach = maxf(box.size.length(), 0.05)
	m.position = -_centre
	_cam = Camera3D.new()
	_cam.fov = 26.0
	_cam.near = 0.01
	_vp.add_child(_cam)
	_aim()


func _aim() -> void:
	_pivot.rotation = Vector3(_turn.y, _turn.x, 0)
	_cam.position = Vector3(0, 0, _reach * 2.05 / _zoom)
	if _model != "":
		_left[_model] = Vector3(_turn.x, _turn.y, _zoom)


func set_zoom(z: float) -> void:
	_zoom = clampf(z, 0.8, 3.0)
	_aim()


## Pin a button to a point on the model (model space, metres).
func pin(b: Button, at: Vector3) -> void:
	if _lines == null:
		_lines = Control.new()
		_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
		_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lines.draw.connect(_draw_lines)
		add_child(_lines)
	add_child(b)
	_marks.append({"at": at, "button": b})


func _draw_lines() -> void:
	for m: Dictionary in _marks:
		if not m.has("spot"):
			continue
		var b := m["button"] as Button
		var p := m["spot"] as Vector2
		var c := Color(0.74, 0.95, 1.0, b.modulate.a)
		var side := b.position + Vector2(0.0 if b.position.x > p.x else b.size.x, b.size.y / 2)
		_lines.draw_line(p, side, c, 2.0, true)
		_lines.draw_circle(p, 6.0, c)
		_lines.draw_circle(p, 3.0, Color(0.1, 0.2, 0.25, b.modulate.a))


## True while a pinned point faces the viewer (the back ones fade until you turn the item).
func facing(at: Vector3) -> bool:
	return (_pivot.basis * (at - _centre)).z > -_reach * 0.3


## P25-01: where a point on the model is on this control, and whether it is on the side turned to the viewer.
func spot_at(at: Vector3) -> Vector2:
	return _cam.unproject_position(_pivot.transform * (at - _centre)) * size / Vector2(_vp.size)


func facing_front(at: Vector3) -> bool:
	return (_pivot.basis * (at - _centre)).z > 0.0


func turn_by(d: Vector2) -> void:
	_turn = Vector2(wrapf(_turn.x + d.x, -PI, PI), clampf(_turn.y + d.y, -1.2, 1.3))
	_aim()


func _process(_delta: float) -> void:
	var k := size / Vector2(_vp.size)
	for m: Dictionary in _marks:
		var b := m["button"] as Button
		var p := _cam.unproject_position(_pivot.transform * ((m["at"] as Vector3) - _centre)) * k
		m["spot"] = p
		b.modulate.a = 1.0 if facing(m["at"]) else 0.4
	# Labels stand clear of the item, each on the side nearer its spot (or the other one if that place is taken).
	var order := _marks.duplicate()
	order.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return (a["spot"] as Vector2).y < (c["spot"] as Vector2).y)
	var last := {true: -INF, false: -INF}
	for i: int in order.size():
		var b := order[i]["button"] as Button
		var at := order[i]["spot"] as Vector2
		var right := at.x >= size.x * 0.5
		if at.y - float(last[right]) < b.size.y + 6.0:
			right = not right
		last[right] = at.y
		var x := size.x * 0.5 + (size.x * 0.24 if right else -size.x * 0.24 - b.size.x)
		b.position = Vector2(x, (order[i]["spot"] as Vector2).y - b.size.y / 2).clamp(Vector2(4, 4), size - b.size - Vector2(4, 4))
	if _lines:
		_lines.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not turnable:
		return
	var mb := event as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		_drag = mb.pressed
		accept_event()
	elif mb and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		set_zoom(_zoom * (1.12 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12))
		accept_event()
	elif event is InputEventMouseMotion and _drag:
		turn_by((event as InputEventMouseMotion).relative * 0.011)
		accept_event()


## The exam mat: a dark green cutting-board grid with a ruler edge.
func _draw() -> void:
	if not mat:
		return
	draw_rect(Rect2(Vector2.ZERO, size), MAT)
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), MAT_LINE, 1.0)
		x += 28.0
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), MAT_LINE, 1.0)
		y += 28.0
	draw_rect(Rect2(8, 8, size.x - 16, size.y - 16), Color(MAT_LINE, 0.7), false, 2.0)
	x = 22.0
	while x < size.x - 16:
		draw_line(Vector2(x, size.y - 9), Vector2(x, size.y - 15), Color(MAT_LINE, 0.7), 1.0)
		x += 7.0


## A flash photo of an evidence model for cards and prints, rendered once per session.
static func photo(host: Node, model: String) -> Texture2D:
	if not has_model(model) or DisplayServer.get_name() == "headless":
		return null
	while _taking.has(model):
		await host.get_tree().process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():
			return null
	if _photos.has(model):
		return _photos[model]
	_taking[model] = true
	var tree := host.get_tree()
	var v := EvidenceView.new()
	v._vp = UiKit.stage(PHOTO_SIZE, Color(0.69, 0.76, 0.78))
	v._vp.msaa_3d = Viewport.MSAA_4X
	v._set_up(model)
	v.add_child(v._vp)
	v.visible = false
	tree.root.add_child(v)
	for i: int in 3:
		await RenderingServer.frame_post_draw
	var img := v._vp.get_texture().get_image()
	v.queue_free()
	_taking.erase(model)
	if img == null or img.is_empty():
		return null
	img.generate_mipmaps()
	_photos[model] = ImageTexture.create_from_image(img)
	return _photos[model]


## The photo if it has already been taken (build a page without waiting).
static func cached(model: String) -> Texture2D:
	return _photos.get(model)
