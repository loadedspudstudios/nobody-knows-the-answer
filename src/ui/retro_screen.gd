class_name RetroScreen
extends Control
## P29-03, P30-03: every computer in the agency. A dark rounded monitor fills the view with the office still visible
## around it, and runs our own early-2000s desktop: blue title bar, browser tabs, an address bar, listing cards and a taskbar.
## Screens put their content in `body`; the theme restyles any plain Button, LineEdit or TextEdit inside.

signal closed

const DESIGN: Vector2 = Vector2(1240, 704)
const GLASS: Rect2 = Rect2(24, 22, 1192, 660)
const BLUE: Color = Color(0.165, 0.375, 0.760)
const NAVY: Color = Color(0.140, 0.225, 0.440)  # the taskbar
const BLUE_LIGHT: Color = Color(0.850, 0.890, 0.950)
const CREAM: Color = Color(0.965, 0.925, 0.850)
const LINE: Color = Color(0.700, 0.620, 0.520)
const GREEN: Color = Look.GREEN
const INK: Color = Color(0.165, 0.140, 0.150)
const MUTED: Color = Color(0.430, 0.390, 0.380)
const PHOSPHOR: Color = Color(0.36, 0.95, 0.55)

static var _theme: Theme

var tabs: HBoxContainer
var tray: Label  # right end of the address bar: paper left, tape time
var body: PanelContainer
var chips: HBoxContainer  # open "programs" on the taskbar
var _title: Label
var _address: Label
var _tab_bar: PanelContainer
var _clock: Label
var _glass: Control
var _balloon: PanelContainer
var _balloon_text: Label
var _balloon_tween: Tween


func _init() -> void:
	add_to_group("retro_screens")
	size = DESIGN
	custom_minimum_size = DESIGN
	theme = os_theme()
	_build()


## Pops the screen in with a quick CRT switch-on.
func power_on() -> void:
	if not is_inside_tree():
		return
	_glass.pivot_offset = _glass.size / 2
	_glass.scale = Vector2(1.0, 0.02)
	_glass.modulate = Color(2.0, 2.2, 2.4)
	var tw := create_tween().set_parallel()
	tw.tween_property(_glass, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_glass, "modulate", Color.WHITE, 0.22)


func set_app(title: String, address: String) -> void:
	_title.text = title
	_address.text = address


func show_tabs(on: bool) -> void:
	_tab_bar.visible = on


## Office news pops up as a balloon over the clock, because this screen covers the usual toast.
func balloon(text: String) -> void:
	if not is_visible_in_tree():
		return
	_balloon_text.text = text
	_balloon.reset_size()
	_balloon.position = GLASS.size - _balloon.get_combined_minimum_size() - Vector2(10, 42)
	_balloon.modulate.a = 1.0
	_balloon.visible = true
	if _balloon_tween:
		_balloon_tween.kill()
	_balloon_tween = create_tween()
	_balloon_tween.tween_interval(clampf(text.length() / 18.0, 3.0, 9.0))
	_balloon_tween.tween_property(_balloon, "modulate:a", 0.0, 0.5)
	_balloon_tween.tween_callback(_balloon.hide)


func clear_body() -> void:
	for c: Node in body.get_children():
		body.remove_child(c)
		c.queue_free()


func add_tab(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.theme_type_variation = &"TabButton"
	b.custom_minimum_size = Vector2(214, 32)
	b.pressed.connect(cb)
	tabs.add_child(b)
	return b


func add_chip(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.theme_type_variation = &"ChipButton"
	b.custom_minimum_size = Vector2(196, 30)
	b.pressed.connect(cb)
	chips.add_child(b)
	return b


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		var t := Time.get_time_dict_from_system()
		_clock.text = "%02d:%02d" % [t["hour"], t["minute"]]
		var d := get_tree().current_scene.get_node_or_null("Director") as Director
		if d and Session.state == Session.State.INVESTIGATION:  # the screen covers the case timer, so the taskbar shows it
			var left := int(d.clock_left if d.clock_paused else d.time_left())
			_clock.text = "Case closes in %d:%02d%s" % [left / 60, left % 60, " (paused)" if d.clock_paused else ""]


func _bar(parent: Control, color: Color, height: float, side: float = 8.0) -> HBoxContainer:
	var p := PanelContainer.new()
	var sb := Look.slab(color, 0, 1, side, 3, 0)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.y = height
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	return h


func _spacer(parent: Control) -> void:
	var s := Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(s)


func _text(parent: Control, size_pt: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size_pt)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	parent.add_child(l)
	return l


func _build() -> void:
	_glass = Control.new()
	_glass.position = GLASS.position
	_glass.size = GLASS.size
	_glass.clip_contents = true
	add_child(_glass)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	_glass.add_child(col)
	var head := _bar(col, BLUE, 38, 14)
	_title = _text(head, 21, Color.WHITE)
	_spacer(head)
	var x := Button.new()
	x.text = "✕"
	x.theme_type_variation = &"CloseButton"
	x.custom_minimum_size = Vector2(38, 30)
	x.pressed.connect(func() -> void: closed.emit())
	head.add_child(x)
	tabs = _bar(col, Color(0.690, 0.755, 0.850), 38)
	_tab_bar = tabs.get_parent() as PanelContainer
	tabs.add_theme_constant_override("separation", 3)
	var addr := _bar(col, BLUE_LIGHT, 36)
	_text(addr, 16, MUTED).text = "Address"
	var field := PanelContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_stylebox_override("panel", box(Color.WHITE, LINE, 2, 5, 10, 0))
	addr.add_child(field)
	_address = _text(field, 17, INK)
	tray = _text(addr, 18, INK)
	body = PanelContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_stylebox_override("panel", box(CREAM, CREAM, 0, 0, 14, 12))
	col.add_child(body)
	var bar := _bar(col, NAVY, 38, 5)
	var off := Button.new()
	off.text = "  Log off [Esc]  "
	off.theme_type_variation = &"StartButton"
	off.pressed.connect(func() -> void: closed.emit())
	bar.add_child(off)
	chips = HBoxContainer.new()
	chips.add_theme_constant_override("separation", 4)
	bar.add_child(chips)
	_spacer(bar)
	_clock = _text(bar, 18, Color.WHITE)
	_text(bar, 18, Color.WHITE).text = " "
	_balloon = PanelContainer.new()
	_balloon.visible = false
	_balloon.add_theme_stylebox_override("panel", Look.slab(Color(1.0, 0.97, 0.84), 3, 11, 16, 11, 6))
	_balloon.gui_input.connect(func(ev: InputEvent) -> void:  # click it away
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_balloon.hide())
	_glass.add_child(_balloon)
	_balloon_text = UiKit.label("", 18, INK, _balloon)
	_balloon_text.custom_minimum_size.x = 330
	_balloon_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glare := Glare.new()
	glare.set_anchors_preset(Control.PRESET_FULL_RECT)
	glare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.add_child(glare)


## The monitor: a dark rounded case with a thin lip and a power light.
func _draw() -> void:
	Look.frame(self, Rect2(Vector2.ZERO, size), Look.NIGHT.lightened(0.10), Color(0.05, 0.05, 0.08), 17, 26)
	draw_circle(Vector2(size.x - 46, size.y - 11), 3.6, Color(0.45, 0.95, 0.55))


## The soft shine over the glass, and its rounded corners.
class Glare:
	extends Control

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.62, 0), Vector2(size.x * 0.8, 0), Vector2(size.x * 0.55, size.y), Vector2(size.x * 0.37, size.y)]), Color(1, 1, 1, 0.025))
		draw_style_box(RetroScreen.box(Color.TRANSPARENT, Color(0.08, 0.09, 0.15), 7, 14), Rect2(Vector2.ZERO, size).grow(4))


static func box(bg: Color, border: Color, width: int, radius: int, side: float = 0.0, top: float = 0.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 10
	sb.content_margin_left = side
	sb.content_margin_right = side
	sb.content_margin_top = top
	sb.content_margin_bottom = top
	return sb


static func _button(t: Theme, type: StringName, normal: Color, border: Color, ink: Color, radius: int = 7, on: Color = Look.GOLD.lightened(0.25)) -> void:
	if type != &"Button":
		t.set_type_variation(type, &"Button")
	var states: Dictionary = {"normal": normal, "hover": normal.lightened(0.45) if normal.get_luminance() < 0.8 else Color(1.0, 0.96, 0.82), "pressed": on, "hover_pressed": on, "disabled": Color(0.87, 0.86, 0.82)}
	for st: String in states:
		var sb := Look.slab(states[st], 2, radius, 10, 4, 0.0 if st in ["pressed", "disabled"] else 2.0, border if st != "disabled" else Color(0.70, 0.66, 0.60))
		t.set_stylebox(st, type, sb)
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	for c: String in ["font_color", "font_hover_color", "font_focus_color"]:
		t.set_color(c, type, ink)
	t.set_color("font_pressed_color", type, INK if on.get_luminance() > 0.4 else Color.WHITE)
	t.set_color("font_hover_pressed_color", type, INK if on.get_luminance() > 0.4 else Color.WHITE)
	t.set_color("font_disabled_color", type, Color(0.55, 0.55, 0.55))


static func os_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = Fonts.ui()
	t.default_font_size = 19
	_button(t, &"Button", Look.CARD, LINE.darkened(0.45), INK)
	_button(t, &"GreenButton", GREEN, GREEN.darkened(0.5), Color.WHITE)
	_button(t, &"TabButton", Color(0.820, 0.860, 0.915), Color(0.42, 0.48, 0.60), MUTED, 7, CREAM.lightened(0.4))
	_button(t, &"ChipButton", Color(0.225, 0.345, 0.620), NAVY.darkened(0.4), Color.WHITE, 6, Color(0.36, 0.50, 0.80))
	_button(t, &"CardButton", Color(0.990, 0.965, 0.915), LINE.lightened(0.2), INK, 7, Color(1.0, 0.915, 0.660))
	_button(t, &"StartButton", GREEN, GREEN.darkened(0.5), Color.WHITE, 7)
	_button(t, &"CloseButton", BLUE.lightened(0.12), Color(0.80, 0.88, 1.0), Color.WHITE, 6)
	_button(t, &"PinButton", Color(0.99, 0.97, 0.93, 0.96), Look.INK, INK, 9)
	for type: StringName in [&"LineEdit", &"TextEdit"]:
		for st: String in ["normal", "focus", "read_only"]:
			t.set_stylebox(st, type, box(Color(1.0, 0.99, 0.97), LINE if st != "focus" else BLUE, 2, 6, 10, 4))
		t.set_color("font_color", type, INK)
		t.set_color("font_placeholder_color", type, Color(0.6, 0.62, 0.68))
		t.set_color("caret_color", type, INK)
	t.set_color("selection_color", &"LineEdit", Color(0.55, 0.72, 0.98))
	t.set_stylebox("scroll", &"VScrollBar", box(Color(0.86, 0.81, 0.74), Color.TRANSPARENT, 0, 6, 7, 0))
	for st: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(st, &"VScrollBar", box(Color(0.55, 0.64, 0.80) if st == "grabber" else BLUE, Color(0.36, 0.42, 0.56), 1, 6, 7, 8))
	_theme = t
	return t


## A listing card: picture on the left, title and one or two small lines on the right. Returns the button.
static func card(parent: Control, model: String, kind: String, title: String, sub: String, sub_color: Color = MUTED, big: Vector2 = Vector2(322, 78)) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"CardButton"
	b.toggle_mode = true
	b.custom_minimum_size = big
	b.tooltip_text = title
	parent.add_child(b)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_top = 6
	row.offset_right = -6
	row.offset_bottom = -7
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	if EvidenceView.has_model(model):
		var tex := TextureRect.new()
		tex.texture = EvidenceView.cached(model)
		if tex.texture == null:
			tex.ready.connect(_develop.bind(tex, model), CONNECT_ONE_SHOT)
		tex.custom_minimum_size = Vector2(82, 64)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tex)
	else:
		PaperKit.icon(row, kind, Vector2(82, 64))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var l := Label.new()
	l.text = title
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.max_lines_visible = 2
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.y = 42
	l.add_theme_font_override("font", Fonts.hand())
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_constant_override("line_spacing", -3)
	col.add_child(l)
	var s := Label.new()
	s.text = sub
	s.clip_text = true
	s.add_theme_font_size_override("font_size", 16)
	s.add_theme_color_override("font_color", sub_color)
	col.add_child(s)
	return b


## Take the evidence photo and drop it into a card once it is ready.
static func _develop(tex: TextureRect, model: String) -> void:
	var pic := await EvidenceView.photo(tex, model)
	if is_instance_valid(tex):
		tex.texture = pic


static func button(text: String, cb: Callable, parent: Control, green: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 36)
	if green:
		b.theme_type_variation = &"GreenButton"
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## The white page inside a program, with its own scrollbar. Returns the column to fill.
static func page(parent: Control, width: float = 0.0) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.995, 0.975, 0.935), LINE, 2, 9, 16, 10))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.x = width
	if width == 0.0:
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var v := UiKit.vbox(sc, 9)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


## A black pane with green terminal text, for results and match readouts.
static func terminal(parent: Control) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.05, 0.09, 0.08), Look.INK, 4, 9, 16, 10))
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	return v


static func print_line(parent: Control, text: String, size_pt: int = 24, color: Color = PHOSPHOR) -> Label:
	var l := UiKit.label(text, size_pt, color, parent)
	l.add_theme_font_override("font", Fonts.terminal())
	return l
