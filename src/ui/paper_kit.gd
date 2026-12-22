class_name PaperKit
extends Control
## P29-02: the bits of stationery every paper screen is made of: sheets, tape, paperclips, polaroids, sticky tabs,
## rubber stamps and evidence icons. Each bit is a Control that draws itself in flat palette colours.

enum Bit { SHEET, TAPE, CLIP, TAB, STICKY, STAMP, PHOTO, ICON, RULE, BOARD_CLIP }

const PAPER: Color = Color(0.965, 0.945, 0.875)
const PAPER_EDGE: Color = Color(0.80, 0.755, 0.64)
const MANILA: Color = Color(0.875, 0.755, 0.545)
const MANILA_DARK: Color = Color(0.70, 0.565, 0.375)
const PENCIL: Color = Color(0.24, 0.23, 0.26)
const FAINT: Color = Color(0.56, 0.52, 0.47)
const STAMP_RED: Color = Color(0.78, 0.20, 0.17)
const TAB_BLUE: Color = Color(0.45, 0.63, 0.83)

var bit: Bit = Bit.SHEET
var tint: Color = PAPER
var text: String = ""
var picture: Texture2D = null
var kind: String = ""
var seed_value: int = 1


static func make(b: Bit, parent: Control, pos: Vector2, size_px: Vector2, degrees: float = 0.0, color: Color = PAPER) -> PaperKit:
	var k := PaperKit.new()
	k.bit = b
	k.tint = color
	k.position = pos
	k.size = size_px
	k.custom_minimum_size = size_px
	k.pivot_offset = size_px / 2
	k.rotation_degrees = degrees
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.seed_value = int(pos.x * 7 + pos.y * 13 + size_px.x)
	if parent:
		parent.add_child(k)
	return k


static func tape(parent: Control, pos: Vector2, length: float, degrees: float) -> PaperKit:
	return make(Bit.TAPE, parent, pos, Vector2(length, 24), degrees, Color(0.93, 0.87, 0.66, 0.72))


static func paperclip(parent: Control, pos: Vector2, degrees: float) -> PaperKit:
	return make(Bit.CLIP, parent, pos, Vector2(20, 58), degrees, Color(0.60, 0.65, 0.70))


## A taped-on polaroid. `pic` is a photo; without one it shows an icon for the kind of evidence.
static func photo(parent: Control, pos: Vector2, size_px: Vector2, degrees: float, pic: Texture2D, what: String, caption: String = "") -> PaperKit:
	var k := make(Bit.PHOTO, parent, pos, size_px, degrees, Color(0.985, 0.98, 0.955))
	k.picture = pic
	k.kind = what
	k.text = caption
	return k


static func stamp(parent: Control, pos: Vector2, words: String, degrees: float, color: Color = STAMP_RED) -> PaperKit:
	var w := Fonts.typed().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 28
	var k := make(Bit.STAMP, parent, pos, Vector2(w, 42), degrees, color)
	k.text = words
	return k


static func icon(parent: Control, what: String, size_px: Vector2) -> PaperKit:
	var k := make(Bit.ICON, parent, Vector2.ZERO, size_px)
	k.kind = what
	return k


static var _theme: Theme


## P29-14: buttons, boxes, sliders and ticks for the plain menus (Esc, settings, main menu), as paper and pencil.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = Fonts.hand()
	t.default_font_size = 22
	var card := Color(0.93, 0.88, 0.76)
	for type: StringName in [&"Button", &"OptionButton"]:
		for st: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			var c: Color = {"normal": card, "hover": Color(0.80, 0.92, 0.98), "disabled": card.lerp(Color.GRAY, 0.35)}.get(st, Palette.COLORS["mustard"])
			var sb := RetroScreen.box(c, BoardPiece.INK, 3, 5, 14, 5)
			sb.shadow_color = Color(0.1, 0.07, 0.04, 0.25)
			sb.shadow_size = 2
			sb.shadow_offset = Vector2(2, 3)
			t.set_stylebox(st, type, sb)
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, type, BoardPiece.INK)
		t.set_color("font_disabled_color", type, Color(BoardPiece.INK, 0.5))
	for st: String in ["normal", "focus", "read_only"]:
		t.set_stylebox(st, &"LineEdit", RetroScreen.box(Color.WHITE, BoardPiece.INK if st != "focus" else Color(0.30, 0.55, 0.85), 3, 5, 12, 5))
	t.set_color("font_color", &"LineEdit", PENCIL)
	t.set_color("caret_color", &"LineEdit", STAMP_RED)
	t.set_color("font_placeholder_color", &"LineEdit", FAINT)
	t.set_stylebox("slider", &"HSlider", RetroScreen.box(Color(0.78, 0.73, 0.62), BoardPiece.INK, 2, 6, 0, 6))
	for st: String in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(st, &"HSlider", RetroScreen.box(Palette.COLORS["mustard"], BoardPiece.INK, 2, 6, 0, 6))
	var knob := _dot(Palette.COLORS["coral"])
	for st: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(st, &"HSlider", knob)
	t.set_icon("unchecked", &"CheckBox", _tick(false))
	t.set_icon("checked", &"CheckBox", _tick(true))
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(st, &"CheckBox", StyleBoxEmpty.new())
	t.set_stylebox("background", &"ProgressBar", RetroScreen.box(Color(0.78, 0.73, 0.62), BoardPiece.INK, 3, 6))
	t.set_stylebox("fill", &"ProgressBar", RetroScreen.box(Palette.COLORS["plant"], BoardPiece.INK, 3, 6))
	_theme = t
	return t


static func _dot(c: Color) -> Texture2D:
	var img := Image.create(26, 26, false, Image.FORMAT_RGBA8)
	for y: int in 26:
		for x: int in 26:
			var d := Vector2(x - 12.5, y - 12.5).length()
			img.set_pixel(x, y, Color((c if d < 9.0 else BoardPiece.INK) as Color, clampf(12.8 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


static func _tick(on: bool) -> Texture2D:
	var img := Image.create(28, 28, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(2, 2, 24, 24), BoardPiece.INK)
	img.fill_rect(Rect2i(5, 5, 18, 18), Color.WHITE)
	if on:
		for seg: Array in [[Vector2(8, 14), Vector2(12, 19)], [Vector2(12, 19), Vector2(20, 8)]]:
			for i: int in 24:
				var p := (seg[0] as Vector2).lerp(seg[1], i / 23.0)
				img.fill_rect(Rect2i(Vector2i(p) - Vector2i(1, 1), Vector2i(3, 3)), Palette.COLORS["red"])
	return ImageTexture.create_from_image(img)


## The panel of a plain menu: a sheet of card with a dark outline.
static func card_box() -> StyleBoxFlat:
	var sb := RetroScreen.box(PAPER, BoardPiece.INK, 5, 8, 24, 20)
	sb.shadow_color = Color(0.05, 0.04, 0.03, 0.35)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(7, 9)
	return sb


## Handwritten or typed text on paper.
static func write(words: String, size_pt: int, parent: Control, typed: bool = false, color: Color = PENCIL) -> Label:
	var l := UiKit.label(words, size_pt, color, parent)
	l.add_theme_font_override("font", Fonts.typed() if typed else Fonts.hand())
	if typed:
		l.add_theme_constant_override("line_spacing", 2)
	return l


## A sticky tab you can press: every button on paper.
static func tab(words: String, cb: Callable, parent: Control, color: Color, size_pt: int = 22) -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Fonts.hand())
	b.add_theme_font_size_override("font_size", size_pt)
	CaseFile._flat(b, color, PENCIL if color.get_luminance() > 0.5 else Color.WHITE)
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	return b


## A line you write on: no box, just handwriting on the paper.
static func pen_line(parent: Control, size_pt: int, hint: String = "") -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	for st: String in ["normal", "focus", "read_only"]:
		e.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	e.add_theme_font_override("font", Fonts.hand())
	e.add_theme_font_size_override("font_size", size_pt)
	e.add_theme_color_override("font_color", PENCIL)
	e.add_theme_color_override("caret_color", STAMP_RED)
	e.add_theme_color_override("font_placeholder_color", Color(FAINT, 0.8))
	parent.add_child(e)
	return e


## A single line of writing at a fixed spot (it never wraps).
static func line(words: String, size_pt: int, parent: Control, at: Vector2, typed: bool = false, color: Color = PENCIL) -> Label:
	var l := write(words, size_pt, parent, typed, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = at
	return l


## A paragraph in a box: the writing gets smaller, down to `least`, until all of it fits.
static func paragraph(words: String, size_pt: int, parent: Control, area: Rect2, typed: bool = false, least: int = 12) -> Label:
	var l := write(words, size_pt, parent, typed)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = area.position
	l.custom_minimum_size.x = area.size.x
	l.size = Vector2(area.size.x, 0)
	var pt := size_pt
	while pt > least and l.get_combined_minimum_size().y > area.size.y:
		pt -= 1
		l.add_theme_font_size_override("font_size", pt)
	l.size = area.size
	return l


## "VICTIM:  Bertha, a pumpkin": a faint handwritten label with its value in typewriter ink.
static func field(label_text: String, value: String, parent: Control, size_pt: int = 18) -> void:
	var v := UiKit.vbox(parent, -3)
	write(label_text.to_upper(), size_pt - 3, v, false, FAINT)
	write(value, size_pt, v, true)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	match bit:
		Bit.SHEET:
			_sheet(r)
		Bit.TAPE:
			_tape()
		Bit.CLIP:
			_clip()
		Bit.TAB, Bit.STICKY:
			_shadow(r, 3.0)
			draw_rect(r, tint)
			draw_rect(Rect2(0, 0, size.x, size.y * 0.16), tint.darkened(0.07))
			if text != "":
				var f := Fonts.hand()
				var pt := 26 if bit == Bit.TAB else 20
				var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt)
				draw_string(f, Vector2((size.x - w.x) / 2, size.y / 2 + pt * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, Color.WHITE if bit == Bit.TAB else PENCIL)
		Bit.STAMP:
			var c := Color(tint, 0.85)
			draw_rect(r.grow(-2), c, false, 3.0)
			draw_string(Fonts.typed(), Vector2(14, size.y / 2 + 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c)
		Bit.PHOTO:
			_photo(r)
		Bit.ICON:
			_icon(r, kind)
		Bit.RULE:
			draw_line(Vector2(0, 2), Vector2(size.x, 1), Color(PENCIL, 0.55), 1.8, true)
		Bit.BOARD_CLIP:
			_board_clip()


func _shadow(r: Rect2, drop: float) -> void:
	draw_rect(Rect2(r.position + Vector2(drop, drop + 1), r.size), Color(0.12, 0.08, 0.05, 0.22))


## A sheet with a slightly uneven, hand-cut edge.
func _sheet(r: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pts := PackedVector2Array()
	var corners: Array[Vector2] = [Vector2.ZERO, Vector2(r.size.x, 0), r.size, Vector2(0, r.size.y)]
	for i: int in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var out := (b - a).normalized().orthogonal()
		for s: int in 7:
			pts.append(a.lerp(b, s / 7.0) + out * rng.randf_range(-1.6, 1.6))
	var under := PackedVector2Array()
	for p: Vector2 in pts:
		under.append(p + Vector2(4, 5))
	draw_colored_polygon(under, Color(0.12, 0.08, 0.05, 0.20))
	draw_colored_polygon(pts, tint)
	pts.append(pts[0])
	draw_polyline(pts, PAPER_EDGE, 1.6, true)


func _tape() -> void:
	var n := 5
	var pts := PackedVector2Array()
	for i: int in n + 1:  # torn, zigzag ends
		pts.append(Vector2(4.0 if i % 2 else 0.0, size.y * i / n))
	for i: int in n + 1:
		pts.append(Vector2(size.x - (4.0 if i % 2 else 0.0), size.y * (n - i) / n))
	draw_colored_polygon(pts, tint)
	draw_rect(Rect2(5, size.y * 0.2, size.x - 10, 3), Color(1, 1, 1, 0.25))


func _clip() -> void:
	var w := size.x
	var h := size.y
	var path := PackedVector2Array()
	path.append(Vector2(w * 0.5 - 5.5, 17))
	path.append(Vector2(w * 0.5 - 5.5, h - 14))
	for i: int in 9:
		var a := PI - PI * i / 8.0
		path.append(Vector2(w * 0.5, h - 14) + Vector2(cos(a), sin(a)) * 5.5)
	path.append(Vector2(w * 0.5 + 5.5, 10))
	for i: int in 9:
		var a := -PI * i / 8.0
		path.append(Vector2(w * 0.5 - 2, 10) + Vector2(cos(a), sin(a)) * 7.5)
	path.append(Vector2(w * 0.5 - 9.5, h - 9))
	for i: int in 9:
		var a := PI - PI * i / 8.0
		path.append(Vector2(w * 0.5, h - 9) + Vector2(cos(a), sin(a)) * 9.5)
	path.append(Vector2(w * 0.5 + 9.5, 20))
	var under := PackedVector2Array()
	for p: Vector2 in path:
		under.append(p + Vector2(2, 2))
	draw_polyline(under, Color(0.12, 0.08, 0.05, 0.25), 3.0, true)
	draw_polyline(path, tint.darkened(0.25), 3.6, true)
	draw_polyline(path, tint.lightened(0.25), 1.8, true)


func _board_clip() -> void:
	var w := size.x
	var h := size.y
	var body := PackedVector2Array([Vector2(0, h), Vector2(0, h * 0.55), Vector2(w * 0.08, h * 0.4), Vector2(w * 0.3, h * 0.4),
		Vector2(w * 0.36, 0), Vector2(w * 0.64, 0), Vector2(w * 0.7, h * 0.4), Vector2(w * 0.92, h * 0.4), Vector2(w, h * 0.55), Vector2(w, h)])
	var under := PackedVector2Array()
	for p: Vector2 in body:
		under.append(p + Vector2(3, 5))
	draw_colored_polygon(under, Color(0.12, 0.08, 0.05, 0.28))
	draw_colored_polygon(body, tint)
	draw_rect(Rect2(4, h * 0.6, w - 8, 4), tint.lightened(0.35))
	draw_rect(Rect2(0, h - 7, w, 7), tint.darkened(0.25))
	draw_circle(Vector2(w / 2, h * 0.24), 6, tint.darkened(0.45))


func _photo(r: Rect2) -> void:
	_shadow(r, 4.0)
	draw_rect(r, tint)
	draw_rect(r, PAPER_EDGE, false, 1.2)
	var foot := 30.0 if text != "" else 10.0
	var inner := Rect2(9, 9, size.x - 18, size.y - 9 - foot)
	if picture:
		var ts := picture.get_size()
		var want := inner.size.x / inner.size.y
		var src := Rect2(Vector2.ZERO, ts)  # fill the frame, cropping whichever side is too long
		if ts.x / ts.y > want:
			src.size.x = ts.y * want
			src.position.x = (ts.x - src.size.x) / 2
		else:
			src.size.y = ts.x / want
			src.position.y = (ts.y - src.size.y) / 2
		draw_texture_rect_region(picture, inner, src)
	else:
		_icon(inner, kind)
	draw_colored_polygon(PackedVector2Array([inner.position, inner.position + Vector2(inner.size.x * 0.35, 0), inner.position + Vector2(0, inner.size.y * 0.6)]), Color(1, 1, 1, 0.10))
	if text != "":
		var f := Fonts.hand()
		var pt := 18
		while pt > 11 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > size.x - 10:
			pt -= 1
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
		draw_string(f, Vector2((size.x - w) / 2, size.y - 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, PENCIL)


## Flat little pictures for evidence that has no model: one per kind, so a card is recognisable before it is read.
func _icon(r: Rect2, what: String) -> void:
	var c := r.get_center()
	var u := minf(r.size.x, r.size.y) / 100.0
	var at := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * u
	var box := func(x: float, y: float, w: float, h: float, col: Color) -> void: draw_rect(Rect2(at.call(x, y), Vector2(w, h) * u), col)
	var pal := Palette.COLORS
	var backs: Dictionary = {"statement": "mustard", "mugshot": "coral", "photo": "steel", "print": "slate", "map": "mint", "email": "blue", "text": "blue",
		"post": "blue", "log": "navy", "record": "mint", "match": "coral", "lab": "sky", "freebie": "beige"}
	draw_rect(r, (pal.get(backs.get(what, "beige"), Color.GRAY) as Color).lerp(Color(0.95, 0.93, 0.88), 0.35))
	match what:
		"statement", "mugshot", "freebie":  # a person
			draw_circle(at.call(0, -12), 17 * u, PENCIL)
			draw_colored_polygon(PackedVector2Array([at.call(-34, 42), at.call(-28, 16), at.call(-12, 8), at.call(12, 8), at.call(28, 16), at.call(34, 42)]), PENCIL)
			if what == "statement":
				draw_circle(at.call(28, -26), 13 * u, Color.WHITE)
				for i: int in 3:
					draw_circle(at.call(22 + i * 6, -26), 2.2 * u, PENCIL)
		"email", "text", "post":
			box.call(-36, -22, 72, 48, Color.WHITE)
			draw_polyline(PackedVector2Array([at.call(-36, -22), at.call(0, 6), at.call(36, -22)]), PENCIL, 3 * u, true)
			draw_rect(Rect2(at.call(-36, -22), Vector2(72, 48) * u), PENCIL, false, 3 * u)
		"map":
			for i: int in 3:
				var x := -36.0 + i * 24
				var lift := 6.0 if i % 2 else 0.0
				draw_colored_polygon(PackedVector2Array([at.call(x, -26 + lift), at.call(x + 24, -32 + 6 - lift + 6), at.call(x + 24, 28 - lift + 6), at.call(x, 28 + lift)]), Color(0.95, 0.93, 0.84) if i % 2 else Color(0.87, 0.89, 0.76))
			draw_polyline(PackedVector2Array([at.call(-28, 16), at.call(-10, 2), at.call(6, 10), at.call(22, -10)]), pal["red"], 3 * u, true)
			draw_line(at.call(17, -15), at.call(27, -5), pal["red"], 4 * u)
			draw_line(at.call(27, -15), at.call(17, -5), pal["red"], 4 * u)
		"print":
			box.call(-26, -36, 52, 72, Color(0.96, 0.95, 0.9))
			for i: int in 4:
				draw_arc(at.call(0, 4), (6 + i * 6) * u, PI * 0.9, TAU + PI * 0.1, 18, PENCIL, 2.4 * u, true)
		"lab":
			draw_colored_polygon(PackedVector2Array([at.call(-9, -34), at.call(9, -34), at.call(9, -8), at.call(28, 34), at.call(-28, 34), at.call(-9, -8)]), Color.WHITE)
			draw_colored_polygon(PackedVector2Array([at.call(-17, 10), at.call(17, 10), at.call(28, 34), at.call(-28, 34)]), pal["plant"])
			box.call(-13, -38, 26, 6, PENCIL)
		"photo":
			box.call(-36, -20, 72, 48, PENCIL)
			box.call(-14, -30, 28, 12, PENCIL)
			draw_circle(at.call(0, 4), 17 * u, Color(0.9, 0.92, 0.95))
			draw_circle(at.call(0, 4), 10 * u, pal["navy"])
		"log":
			box.call(-34, -30, 68, 50, PENCIL)
			box.call(-29, -25, 58, 40, Color(0.12, 0.25, 0.2))
			for i: int in 4:
				box.call(-24, -20 + i * 9, [40, 28, 46, 20][i], 4, Color(0.45, 0.95, 0.6))
			box.call(-14, 22, 28, 8, PENCIL)
		_:  # records and matches: a ledger page
			box.call(-28, -36, 56, 72, Color(0.98, 0.97, 0.92))
			for i: int in 5:
				box.call(-21, -26 + i * 12, 26, 4, FAINT)
				box.call(12, -26 + i * 12, 10, 4, PENCIL)
			if what == "match":
				draw_circle(at.call(18, 24), 13 * u, pal["plant"])
				draw_polyline(PackedVector2Array([at.call(12, 24), at.call(17, 30), at.call(25, 18)]), Color.WHITE, 4 * u, true)
