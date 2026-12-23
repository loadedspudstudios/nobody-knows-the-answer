class_name SceneView
extends Control
## P26-05: a place you can look round without leaving the desk: a warm, simple picture of it, with up to three things
## worth a closer look pinned on top. The nine places are the ones the security cameras know (CctvFeed.SCENES), so a
## case file uses one vocabulary for both.

const INK: Color = Look.INK
const WOOD: Color = Color(0.62, 0.40, 0.26)
const DARK: Color = Color(0.30, 0.22, 0.24)
const PALE: Color = Color(0.97, 0.93, 0.85)
const LEAF: Color = Color(0.42, 0.60, 0.32)
const GLASS: Color = Color(0.64, 0.82, 0.88)
const DUSK: Array[Color] = [Color(0.96, 0.70, 0.50), Color(0.99, 0.88, 0.68)]

var scene: String = "room"
var place: String = ""


static func make(which: String, name_of_it: String, size_px: Vector2) -> SceneView:
	var v := SceneView.new()
	v.scene = which
	v.place = name_of_it
	v.custom_minimum_size = size_px
	v.size = size_px
	v.clip_contents = true
	return v


## Pins a button on the picture, centred on a spot given as a share of its width and height.
func pin(b: Button, at: Vector2) -> void:
	b.theme_type_variation = &"PinButton"
	add_child(b)
	var want := b.get_combined_minimum_size().max(Vector2(120, 40))
	b.size = want
	b.position = (at * size - want / 2).clamp(Vector2(10, 52), size - want - Vector2(10, 10))


func _p(x: float, y: float) -> Vector2:
	return Vector2(x, y) * size


func _slab(x: float, y: float, w: float, h: float, c: Color, r: float = 6.0) -> void:
	var box := Look.slab(c, 3, r, 0, 0, 3)
	box.draw(get_canvas_item(), Rect2(_p(x, y), _p(w, h)))


func _flat(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(_p(x, y), _p(w, h)), c)


func _oval(x: float, y: float, r: float, c: Color, wide: float = 1.0) -> void:
	var pts := BoardPiece._oval(_p(x, y), r * size.y * wide, r * size.y)
	draw_colored_polygon(pts, c)
	pts.append(pts[0])
	draw_polyline(pts, INK, 3.0, true)


func _poly(pts: Array, c: Color) -> void:
	var out := PackedVector2Array(pts.map(func(q: Array) -> Vector2: return _p(q[0], q[1])))
	draw_colored_polygon(out, c)
	out.append(out[0])
	draw_polyline(out, INK, 3.0, true)


func _sky(top: Color, bottom: Color, down_to: float) -> void:
	Look.gradient(get_canvas_item(), Rect2(Vector2.ZERO, _p(1, down_to)), 0.5, top, bottom)


func _ground(y: float, c: Color) -> void:
	Look.gradient(get_canvas_item(), Rect2(_p(0, y), _p(1, 1.0 - y)), 0.5, c.lightened(0.08), c.darkened(0.12))
	draw_line(_p(0, y), _p(1, y), INK, 3.0)


func _draw() -> void:
	match scene:
		"gate":
			_sky(DUSK[0], DUSK[1], 0.66)
			_ground(0.66, Color(0.76, 0.62, 0.46))
			for i: int in 11:
				_slab(0.02 + i * 0.062, 0.34, 0.022, 0.36, WOOD, 3)
			_slab(0.0, 0.42, 0.70, 0.05, WOOD.lightened(0.1), 3)
			_slab(0.74, 0.28, 0.20, 0.44, PALE)
			_slab(0.77, 0.36, 0.14, 0.16, GLASS)
			_poly([[0.71, 0.28], [0.84, 0.12], [0.97, 0.28]], Look.RED)
			_slab(0.44, 0.14, 0.20, 0.13, Look.GOLD)
		"hall":
			_sky(Color(0.86, 0.72, 0.56), Color(0.93, 0.82, 0.66), 0.70)
			_ground(0.70, Color(0.66, 0.44, 0.32))
			for i: int in 4:
				_slab(0.06 + i * 0.25, 0.14, 0.13, 0.30, WOOD)
				_flat(0.077 + i * 0.25, 0.19, 0.096, 0.20, [GLASS, Look.GOLD, LEAF, Color(0.90, 0.58, 0.48)][i])
			_slab(0.40, 0.52, 0.22, 0.34, PALE)
			_slab(0.38, 0.48, 0.26, 0.07, Look.RED)
			for x: float in [0.27, 0.74]:
				_slab(x, 0.56, 0.018, 0.30, Look.GOLD, 3)
			draw_polyline(PackedVector2Array([_p(0.28, 0.60), _p(0.33, 0.70), _p(0.40, 0.66)]), Look.RED, 7.0, true)
			draw_polyline(PackedVector2Array([_p(0.62, 0.66), _p(0.69, 0.70), _p(0.75, 0.60)]), Look.RED, 7.0, true)
		"room":
			_sky(Color(0.62, 0.72, 0.62), Color(0.74, 0.82, 0.70), 0.68)
			_ground(0.68, Color(0.70, 0.50, 0.36))
			_slab(0.09, 0.14, 0.20, 0.34, GLASS)
			_flat(0.186, 0.15, 0.008, 0.32, INK)
			_slab(0.78, 0.18, 0.15, 0.58, Look.STEEL)
			for i: int in 3:
				_slab(0.80, 0.23 + i * 0.17, 0.11, 0.13, Look.STEEL.lightened(0.15), 4)
			_slab(0.32, 0.58, 0.40, 0.09, WOOD)
			for x: float in [0.35, 0.66]:
				_slab(x, 0.66, 0.03, 0.24, WOOD.darkened(0.15), 3)
			_slab(0.45, 0.33, 0.14, 0.23, DARK)
			_flat(0.462, 0.37, 0.116, 0.14, GLASS)
			_oval(0.62, 0.54, 0.05, Look.RED)
		"lot":
			_sky(DUSK[0], DUSK[1], 0.42)
			for i: int in 6:
				_slab(i * 0.18 - 0.02, 0.20 + 0.06 * (i % 3), 0.15, 0.30, Color(0.66, 0.52, 0.50).lightened(0.08 * (i % 2)))
			_ground(0.42, Color(0.46, 0.44, 0.48))
			for i: int in 5:
				_poly([[0.12 + i * 0.19, 0.46], [0.13 + i * 0.19, 0.46], [0.06 + i * 0.23, 0.98], [0.045 + i * 0.23, 0.98]], PALE)
			for v: Array in [[0.17, Color(0.52, 0.34, 0.24)], [0.60, Look.BLUE]]:
				var x: float = v[0]
				_poly([[x + 0.05, 0.56], [x + 0.08, 0.40], [x + 0.18, 0.40], [x + 0.22, 0.56]], GLASS)
				_slab(x, 0.54, 0.26, 0.20, v[1], 14)
				for w: float in [0.055, 0.205]:
					_oval(x + w, 0.75, 0.075, DARK)
					_oval(x + w, 0.75, 0.032, Look.STEEL.lightened(0.3))
		"stage":
			_sky(Color(0.36, 0.20, 0.36), Color(0.52, 0.28, 0.40), 0.62)
			_poly([[0.42, 0.0], [0.58, 0.0], [0.72, 0.66], [0.28, 0.66]], Color(1.0, 0.92, 0.65, 0.45))
			_ground(0.62, WOOD)
			for i: int in 4:
				for x: float in [i * 0.05, 0.95 - i * 0.05]:
					_slab(x, -0.05, 0.055, 0.80 - i * 0.03, Look.RED.darkened(0.08 * (i % 2)), 8)
			_slab(-0.02, -0.06, 1.04, 0.16, Look.RED.darkened(0.1), 10)
			_slab(0.496, 0.38, 0.010, 0.36, DARK, 2)
			_oval(0.50, 0.36, 0.045, Look.STEEL.lightened(0.2))
			_oval(0.50, 0.75, 0.035, DARK, 2.0)
		"garden":
			_sky(Color(0.60, 0.80, 0.90), Color(0.90, 0.92, 0.80), 0.50)
			_slab(0.60, 0.10, 0.34, 0.36, Color(0.93, 0.78, 0.62))
			_poly([[0.57, 0.14], [0.77, -0.04], [0.97, 0.14]], Look.RED.lightened(0.1))
			_slab(0.72, 0.24, 0.08, 0.20, GLASS)
			_ground(0.48, LEAF)
			for i: int in 9:
				_oval(0.02 + i * 0.075, 0.47, 0.11, LEAF.darkened(0.12 + 0.08 * (i % 2)))
			_poly([[0.42, 1.0], [0.58, 1.0], [0.55, 0.62], [0.72, 0.50], [0.66, 0.50], [0.47, 0.60]], Color(0.88, 0.80, 0.66))
			for i: int in 7:
				_oval([0.10, 0.21, 0.30, 0.68, 0.80, 0.90, 0.75][i], [0.78, 0.90, 0.70, 0.76, 0.88, 0.72, 0.64][i], 0.026, [Look.GOLD, Look.RED, PALE][i % 3])
		"dock":
			_sky(DUSK[0], DUSK[1], 0.40)
			_oval(0.16, 0.24, 0.10, Color(1.0, 0.93, 0.70))
			_ground(0.40, Color(0.30, 0.52, 0.66))
			for i: int in 8:
				draw_line(_p(0.04 + i * 0.125, 0.47 + 0.05 * (i % 3)), _p(0.10 + i * 0.125, 0.47 + 0.05 * (i % 3)), Color(1, 1, 1, 0.55), 4.0)
			_slab(0.655, 0.06, 0.010, 0.34, WOOD, 2)
			_poly([[0.67, 0.08], [0.67, 0.34], [0.80, 0.34]], PALE)
			_poly([[0.48, 0.40], [0.88, 0.40], [0.82, 0.55], [0.54, 0.55]], Look.RED)
			_ground(0.66, WOOD)
			for i: int in 9:
				draw_line(_p(0.06 + i * 0.11, 0.66), _p(-0.08 + i * 0.145, 1.0), Color(INK, 0.55), 3.0)
			for x: float in [0.10, 0.88]:
				_slab(x, 0.52, 0.035, 0.22, WOOD.darkened(0.2), 5)
		"street":
			_sky(DUSK[0], DUSK[1], 0.60)
			for i: int in 4:
				var x := 0.02 + i * 0.245
				_slab(x, 0.10 + 0.05 * (i % 2), 0.22, 0.56, [Color(0.93, 0.72, 0.56), Color(0.70, 0.80, 0.74), PALE, Color(0.88, 0.62, 0.54)][i])
				for k: int in 2:
					_slab(x + 0.03 + k * 0.095, 0.20, 0.06, 0.13, GLASS)
				_slab(x + 0.08, 0.44, 0.06, 0.22, WOOD)
			_ground(0.66, Color(0.78, 0.72, 0.66))
			_flat(0, 0.78, 1, 0.22, Color(0.44, 0.42, 0.46))
			draw_line(_p(0, 0.78), _p(1, 0.78), INK, 3.0)
			for i: int in 6:
				_flat(0.03 + i * 0.18, 0.88, 0.09, 0.025, PALE)
			_slab(0.485, 0.18, 0.010, 0.56, DARK, 2)
			_oval(0.49, 0.17, 0.055, Color(1.0, 0.90, 0.55))
		"stalls":
			_sky(DUSK[0], DUSK[1], 0.72)
			_ground(0.72, Color(0.74, 0.60, 0.44))
			for i: int in 3:
				var x := 0.05 + i * 0.32
				_slab(x + 0.01, 0.30, 0.24, 0.30, DARK.lightened(0.12))
				_slab(x, 0.56, 0.26, 0.26, [WOOD, Color(0.52, 0.66, 0.60), WOOD][i])
				for k: int in 6:
					_poly([[x - 0.01 + k * 0.047, 0.16], [x + 0.037 + k * 0.047, 0.16], [x + 0.037 + k * 0.047, 0.34], [x + 0.013 + k * 0.047, 0.39], [x - 0.01 + k * 0.047, 0.34]], PALE if k % 2 else [Look.RED, Look.GOLD, Look.BLUE][i])
			for i: int in 13:
				var y := 0.09 - 0.05 * sin(PI * fmod(i / 4.0, 1.0))
				_oval(0.02 + i * 0.08, 0.08 - y * 0.3, 0.022, Color(1.0, 0.92, 0.55))
	draw_style_box(RetroScreen.box(Color.TRANSPARENT, INK, 4, 10), Rect2(Vector2.ZERO, size))
	if place != "":
		Look.tag(self, Vector2(10, 6), place, 22)
