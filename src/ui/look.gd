class_name Look
## P30-03: the shared colours and shapes of every screen (docs/08_Art_Style.md): thick rounded frames, soft top-lit
## faces and a dark outline. Everything that is a panel, card, button or name tag is drawn by one of these.

const INK: Color = Color(0.180, 0.129, 0.110)
const PAPER: Color = Color(0.972, 0.925, 0.842)
const CARD: Color = Color(0.985, 0.950, 0.885)
const FRAME: Color = Color(0.850, 0.660, 0.425)  # case files and forms
const TAG: Color = Color(0.930, 0.735, 0.450)
const WOOD: Color = Color(0.330, 0.205, 0.140)
const STEEL: Color = Color(0.520, 0.580, 0.665)
const NIGHT: Color = Color(0.150, 0.170, 0.250)  # computer cases
const GREEN: Color = Color(0.290, 0.545, 0.225)
const RED: Color = Color(0.770, 0.165, 0.175)
const BLUE: Color = Color(0.180, 0.385, 0.735)
const GOLD: Color = Color(0.945, 0.690, 0.250)
const ORANGE: Color = Color(0.930, 0.560, 0.180)
const LIT: Color = Color(0.72, 0.90, 1.0)  # the line round whatever you are about to press


## A raised, rounded block: soft shadow, dark outline, a face lit from above and a pale upper edge.
class SlabBox:
	extends StyleBox
	var face: Color = PAPER
	var edge: Color = INK
	var width: float = 3.0
	var radius: float = 10.0
	var drop: float = 4.0
	var shine: float = 0.10  # how much lighter the top is than the bottom
	var _ring: StyleBoxFlat
	var _gleam: StyleBoxFlat

	func _draw(ci: RID, r: Rect2) -> void:
		if _ring == null:
			_ring = _flat(edge, width, radius)
			_ring.shadow_color = Color(0.09, 0.05, 0.03, 0.38)
			_ring.shadow_size = int(ceilf(drop * 0.8))
			_ring.shadow_offset = Vector2(0, drop * 0.7)
			_gleam = _flat(Color(1, 1, 1, 0.42), 0, maxf(1.0, radius - width))
			_gleam.border_width_top = 2
			_gleam.shadow_size = 0
		if drop > 0.0:
			_ring.draw_center = true
			_ring.bg_color = edge
			_ring.draw(ci, r)
		var inner := r.grow(-width * 0.6)
		Look.gradient(ci, inner, maxf(1.0, radius - width * 0.6), face.lightened(shine), face.darkened(shine * 0.9))
		if shine > 0.0:
			_gleam.draw(ci, r.grow(-width))
		if width > 0.0:
			var line := _flat(edge, width, radius)
			line.draw(ci, r)

	static func _flat(c: Color, w: float, rad: float) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = c
		sb.set_border_width_all(int(roundf(w)))
		sb.set_corner_radius_all(int(rad))
		sb.corner_detail = 8
		return sb


## A rounded rectangle that goes from one colour at the top to another at the bottom.
static func gradient(ci: RID, r: Rect2, radius: float, top: Color, bottom: Color) -> void:
	if r.size.x <= 2.0 or r.size.y <= 2.0:
		return
	var rad := minf(radius, minf(r.size.x, r.size.y) / 2.0 - 0.01)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for k: int in 4:
		var c := Vector2(r.end.x - rad if k in [0, 3] else r.position.x + rad, r.position.y + rad if k in [0, 1] else r.end.y - rad)
		for i: int in 7:
			var p := c + Vector2.from_angle(-PI / 2 * (k + i / 6.0)) * rad
			pts.append(p)
			cols.append(top.lerp(bottom, clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
	RenderingServer.canvas_item_add_polygon(ci, pts, cols)


static func slab(face: Color, width: float = 3.0, radius: float = 10.0, side: float = 14.0, top: float = 6.0, drop: float = 4.0, edge: Color = INK) -> SlabBox:
	var sb := SlabBox.new()
	sb.face = face
	sb.edge = edge
	sb.width = width
	sb.radius = radius
	sb.drop = drop
	sb.content_margin_left = side
	sb.content_margin_right = side
	sb.content_margin_top = top
	sb.content_margin_bottom = top
	return sb


## The thick frame every big screen has: outline, coloured rim, inner outline, face.
static func frame(on: CanvasItem, r: Rect2, rim: Color, face: Color, rim_px: float = 16.0, radius: float = 22.0) -> void:
	var ci := on.get_canvas_item()
	var outer := slab(rim, 4, radius, 0, 0, 14)
	outer.shine = 0.16
	outer.draw(ci, r)
	var inner := slab(face, 3, maxf(4.0, radius - rim_px * 0.6), 0, 0, 0, rim.darkened(0.55))
	inner.shine = 0.03
	inner.draw(ci, r.grow(-rim_px))


const TAG_H: float = 46.0


## The name tag on a frame's top left corner. Returns where it ends.
static func tag(on: CanvasItem, at: Vector2, words: String, pt: int = 27) -> float:
	var f := Fonts.bold()
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x + 44.0
	slab(TAG, 3, 8, 0, 0, 5).draw(on.get_canvas_item(), Rect2(at, Vector2(w, TAG_H)))
	on.draw_string(f, at + Vector2(22, TAG_H / 2 + pt * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, INK)
	return at.x + w


## Dresses a button in one colour, with a pale ring while you point at it.
static func paint(b: Button, color: Color, radius: float = 9.0, side: float = 16.0, top: float = 5.0) -> void:
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, state_box(st, color, radius, side, top))
	var ink := ink_on(color)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.55))


static func state_box(st: String, color: Color, radius: float, side: float, top: float) -> StyleBox:
	if st == "focus":
		return StyleBoxEmpty.new()
	var c: Color = {"hover": color.lightened(0.18), "pressed": color.darkened(0.12), "hover_pressed": color.darkened(0.06), "disabled": color.lerp(Color(0.72, 0.67, 0.62), 0.6)}.get(st, color)
	return slab(c, 3, radius, side, top, 1.0 if st in ["pressed", "disabled"] else 4.0)


static func ink_on(color: Color) -> Color:
	return INK if color.get_luminance() > 0.52 else Color.WHITE


## A dark rounded plate behind a line of text over the 3D view (the prompt, a toast).
static func pill(l: Label) -> void:
	l.add_theme_stylebox_override("normal", RetroScreen.box(Color(INK, 0.80), Color(TAG, 0.9), 2, 14, 18, 5))
	l.add_theme_constant_override("outline_size", 0)
	l.visible = false


## Shrinks a pill round its words. `at` is its anchor on the screen, `y` how far below it the top sits, `most` the
## widest it may get before the words wrap.
static func hug(l: Label, at: Vector2, y: float, most: float = 840.0) -> void:
	l.visible = l.text != ""
	l.custom_minimum_size = Vector2.ZERO
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var w := minf(l.get_minimum_size().x, most)
	if l.get_minimum_size().x > most:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = most
	UiKit.place(l, at, Vector2(-w / 2, y), Vector2(w, 0))
