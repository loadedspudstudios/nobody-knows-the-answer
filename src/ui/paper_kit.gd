class_name PaperKit
extends Control
## P29-02: the bits of stationery every paper screen is made of: sheets, tape, paperclips, polaroids, sticky tabs,
## rubber stamps and evidence icons. Each bit is a Control that draws itself.

enum Bit { SHEET, TAPE, CLIP, TAB, STICKY, STAMP, PHOTO, ICON, RULE }

const PAPER: Color = Look.PAPER
const PAPER_EDGE: Color = Color(0.72, 0.60, 0.46)
const MANILA: Color = Color(0.905, 0.745, 0.510)
const MANILA_DARK: Color = Color(0.760, 0.565, 0.340)
const PENCIL: Color = Look.INK
const FAINT: Color = Color(0.50, 0.42, 0.36)
const STAMP_RED: Color = Look.RED
const TAB_BLUE: Color = Look.BLUE

var bit: Bit = Bit.SHEET
var tint: Color = PAPER
var text: String = ""
var picture: Texture2D = null
var kind: String = ""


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
	var w := Fonts.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 32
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
	for type: StringName in [&"Button", &"OptionButton"]:
		for st: String in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
			t.set_stylebox(st, type, Look.state_box(st, Look.CARD if not st.contains("pressed") else Look.GOLD, 9, 16, 6))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, type, Look.INK)
		t.set_color("font_disabled_color", type, Color(Look.INK, 0.5))
	for st: String in ["normal", "focus", "read_only"]:
		t.set_stylebox(st, &"LineEdit", RetroScreen.box(Color(1.0, 0.985, 0.95), Look.INK if st != "focus" else Look.BLUE, 3, 9, 14, 5))
	t.set_color("font_color", &"LineEdit", PENCIL)
	t.set_color("caret_color", &"LineEdit", STAMP_RED)
	t.set_color("font_placeholder_color", &"LineEdit", FAINT)
	t.set_stylebox("slider", &"HSlider", RetroScreen.box(Color(0.80, 0.70, 0.57), Look.INK, 3, 8, 0, 7))
	for st: String in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(st, &"HSlider", RetroScreen.box(Look.GOLD, Look.INK, 3, 8, 0, 7))
	var knob := _dot(Look.CARD)
	for st: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(st, &"HSlider", knob)
	t.set_icon("unchecked", &"CheckBox", _tick(false))
	t.set_icon("checked", &"CheckBox", _tick(true))
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(st, &"CheckBox", StyleBoxEmpty.new())
	t.set_stylebox("scroll", &"VScrollBar", RetroScreen.box(Color(0.80, 0.70, 0.57), Look.INK, 3, 10, 11, 0))
	for st: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(st, &"VScrollBar", RetroScreen.box(Look.GOLD if st == "grabber" else Look.LIT, Look.INK, 3, 10, 11, 20))
	t.set_stylebox("background", &"ProgressBar", RetroScreen.box(Color(0.80, 0.70, 0.57), Look.INK, 3, 9))
	t.set_stylebox("fill", &"ProgressBar", RetroScreen.box(Look.GREEN, Look.INK, 3, 9))
	_theme = t
	return t


static func _svg(shapes: String) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32'>%s</svg>" % shapes)
	return ImageTexture.create_from_image(img)


static func _dot(c: Color) -> Texture2D:
	return _svg("<circle cx='16' cy='16' r='13' fill='#%s' stroke='#%s' stroke-width='3'/>" % [c.to_html(false), Look.INK.to_html(false)])


static func _tick(on: bool) -> Texture2D:
	var ink := Look.INK.to_html(false)
	return _svg("<rect x='2.5' y='2.5' width='27' height='27' rx='7' fill='#%s' stroke='#%s' stroke-width='3'/>%s" % [
		(Look.GREEN if on else Look.CARD).to_html(false), ink, "<path d='M9 16 L14 22 L23 10' fill='none' stroke='white' stroke-width='4.5' stroke-linecap='round' stroke-linejoin='round'/>" if on else ""])


## The panel of a plain menu: a card in a thick wooden frame.
static func card_box() -> StyleBoxFlat:
	var sb := RetroScreen.box(PAPER, Look.FRAME, 12, 20, 30, 26)
	sb.border_blend = false
	sb.shadow_color = Color(Look.INK, 0.9)
	sb.shadow_size = 4
	return sb


## Words on paper: `typed` for things you read in full, otherwise a label. Big labels are titles, in bold.
static func write(words: String, size_pt: int, parent: Control, typed: bool = false, color: Color = PENCIL) -> Label:
	var l := UiKit.label(words, size_pt, color, parent)
	l.add_theme_font_override("font", Fonts.typed() if typed else (Fonts.bold() if size_pt >= 30 else Fonts.hand()))
	return l


## A raised button: every button on paper.
static func tab(words: String, cb: Callable, parent: Control, color: Color, size_pt: int = 22) -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Fonts.hand())
	b.add_theme_font_size_override("font_size", size_pt)
	Look.paint(b, color)
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	return b


## A line you write on: no box, just your own handwriting on the paper.
static func pen_line(parent: Control, size_pt: int, hint: String = "") -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	for st: String in ["normal", "focus", "read_only"]:
		e.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	e.add_theme_font_override("font", Fonts.scrawl())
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


## "VICTIM: / Bertha, a pumpkin": a small bold label with its value under it.
static func field(label_text: String, value: String, parent: Control, size_pt: int = 18) -> void:
	var v := UiKit.vbox(parent, -3)
	write(label_text.to_upper() + ":", size_pt - 3, v).add_theme_font_override("font", Fonts.bold())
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
			Look.slab(tint, 3 if bit == Bit.TAB or size.x < 60 else 0, 7 if bit == Bit.TAB else (minf(size.x, size.y) / 2 if size.x < 60 else 3.0), 0, 0, 3).draw(get_canvas_item(), r)
			if text != "":
				var f := Fonts.bold()
				var pt := 26 if bit == Bit.TAB else 20
				var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt)
				draw_string(f, Vector2((size.x - w.x) / 2, size.y / 2 + pt * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, Color.WHITE if bit == Bit.TAB else PENCIL)
		Bit.STAMP:
			var c := Color(tint, 0.92)
			draw_style_box(RetroScreen.box(Color(PAPER, 0.55), c, 4, 7), r)
			draw_string(Fonts.bold(), Vector2(16, size.y / 2 + 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, c)
		Bit.PHOTO:
			_photo(r)
		Bit.ICON:
			_icon(r, kind)
		Bit.RULE:
			draw_line(Vector2(0, 2), Vector2(size.x, 2), Color(PAPER_EDGE, 0.9), 2.0, true)


## A sheet of card: rounded corners, a soft shadow and a thin edge.
func _sheet(r: Rect2) -> void:
	var sb := Look.slab(tint, 2, minf(10.0, minf(size.x, size.y) * 0.12), 0, 0, 5, tint.darkened(0.42))
	sb.shine = 0.025
	sb.draw(get_canvas_item(), r)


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


func _photo(r: Rect2) -> void:
	var card := Look.slab(tint, 2, 6, 0, 0, 7, Color(0.45, 0.36, 0.30))
	card.shine = 0.02
	card.draw(get_canvas_item(), r)
	var foot := 32.0 if text != "" else 10.0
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
	elif kind.begins_with("scene:"):
		SceneArt.paint(self, inner, kind.trim_prefix("scene:"))
	else:
		_icon(inner, kind)
	draw_colored_polygon(PackedVector2Array([inner.position, inner.position + Vector2(inner.size.x * 0.35, 0), inner.position + Vector2(0, inner.size.y * 0.6)]), Color(1, 1, 1, 0.10))
	if text != "":
		var f := Fonts.hand()
		var pt := 22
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
	var back := (pal.get(backs.get(what, "beige"), Color.GRAY) as Color).lerp(Color(0.95, 0.93, 0.88), 0.35)
	Look.gradient(get_canvas_item(), r, 5.0, back.lightened(0.18), back.darkened(0.16))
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
