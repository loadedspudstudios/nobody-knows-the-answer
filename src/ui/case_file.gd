class_name CaseFile
extends Control
## P29-02: a case file: a stuffed manila folder on a clipboard. Pages are held by the clip at the top, so turning
## one flips it up and over. Used for the folder in the lobby, and for the open case during briefing and play.

signal closed

const DESIGN: Vector2 = Vector2(620, 706)
const PAGE: Rect2 = Rect2(54, 66, 510, 580)
const FLIP_S: float = 0.32

var page: int = 0
var _pages: Array[Control] = []
var _holder: Control
var _prev: Button
var _next: Button
var _count: Label
var _close: Button
var _actions: HBoxContainer
var _tab_text: String = ""
var _docked: String = ""  # the hint shown instead of buttons while the file is held at the side
var _tween: Tween


func _init() -> void:
	size = DESIGN
	custom_minimum_size = DESIGN


## `tab_text` goes on the folder's tab. The file starts empty: add pages, then call show_page(0).
func set_up(tab_text: String) -> void:
	_tab_text = tab_text
	page = 0
	_pages = []
	if _tween:
		_tween.kill()
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	# Loose sheets under the pages, each at its own angle.
	PaperKit.make(PaperKit.Bit.SHEET, self, PAGE.position + Vector2(-14, 8), PAGE.size, -1.6, Color(0.90, 0.80, 0.70))
	PaperKit.make(PaperKit.Bit.SHEET, self, PAGE.position + Vector2(13, 5), PAGE.size, 1.3, Color(0.86, 0.90, 0.92))
	PaperKit.make(PaperKit.Bit.SHEET, self, PAGE.position + Vector2(3, 6), PAGE.size, -0.5, Color(0.93, 0.90, 0.80))
	_holder = Control.new()
	_holder.position = PAGE.position
	_holder.size = PAGE.size
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	PaperKit.make(PaperKit.Bit.BOARD_CLIP, self, Vector2(PAGE.get_center().x - 95, 18), Vector2(190, 62), 0.0, Color(0.80, 0.64, 0.30))
	PaperKit.paperclip(self, Vector2(PAGE.position.x - 12, 404), -14)
	_close = _sticky("✕", Rect2(PAGE.end.x - 22, 38, 48, 44), PaperKit.TAB_BLUE)
	_close.pressed.connect(func() -> void: closed.emit())
	_prev = _sticky("◀", Rect2(PAGE.position.x - 34, PAGE.end.y - 66, 44, 44), Palette.COLORS["mustard"])
	_prev.pressed.connect(flip.bind(-1))
	_next = _sticky("▶", Rect2(PAGE.end.x - 10, PAGE.end.y - 66, 44, 44), Palette.COLORS["mustard"])
	_next.pressed.connect(flip.bind(1))
	_count = PaperKit.write("", 16, self, false, Color(0.36, 0.28, 0.18))
	_count.autowrap_mode = TextServer.AUTOWRAP_OFF
	_count.position = Vector2(PAGE.position.x, PAGE.end.y + 16)
	_actions = HBoxContainer.new()
	_actions.alignment = BoxContainer.ALIGNMENT_END
	_actions.add_theme_constant_override("separation", 12)
	_actions.position = Vector2(PAGE.position.x + 120, PAGE.end.y + 8)
	_actions.size = Vector2(PAGE.size.x - 120, 42)
	add_child(_actions)
	queue_redraw()


## Add one page and return the column its content goes in (width PAGE.size.x - 76).
func add_page(title: String, over: String = "") -> VBoxContainer:
	var p := Control.new()
	p.size = PAGE.size
	p.pivot_offset = Vector2(PAGE.size.x / 2, -6)  # the clip
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			flip(1)
		elif mb and mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			flip(1)
		elif mb and mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			flip(-1))
	PaperKit.make(PaperKit.Bit.SHEET, p, Vector2.ZERO, PAGE.size)
	var col := VBoxContainer.new()
	col.position = Vector2(38, 30)
	col.size = Vector2(PAGE.size.x - 76, PAGE.size.y - 54)
	col.custom_minimum_size.x = PAGE.size.x - 76
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(col)
	if over != "":
		PaperKit.write(over, 16, col, false, PaperKit.FAINT)
	PaperKit.write(title, 34, col).add_theme_constant_override("line_spacing", -6)
	PaperKit.make(PaperKit.Bit.RULE, col, Vector2.ZERO, Vector2(col.size.x, 4))
	_holder.add_child(p)
	_holder.move_child(p, 0)  # later pages lie under earlier ones
	_pages.append(p)
	return col


## A button along the foot of the folder.
func add_action(text: String, cb: Callable, main: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_override("font", Fonts.hand())
	b.add_theme_font_size_override("font_size", 22)
	_flat(b, Palette.COLORS["plant"] if main else Color(0.96, 0.92, 0.82), Color.WHITE if main else PaperKit.PENCIL)
	b.pressed.connect(cb)
	_actions.add_child(b)
	return b


func show_page(i: int) -> void:
	page = clampi(i, 0, maxi(0, _pages.size() - 1))
	for k: int in _pages.size():
		_pages[k].visible = k == page
		_pages[k].scale = Vector2.ONE
		_pages[k].modulate = Color.WHITE
		_pages[k].rotation = 0.0
	_refresh_tabs()


## How far down the sheet page `i` is filled.
func page_height(i: int) -> float:
	var col := _pages[i].find_children("*", "VBoxContainer", false, false)[0] as VBoxContainer
	return col.position.y + col.get_combined_minimum_size().y


func page_count() -> int:
	return _pages.size()


## Turn `step` pages. Going forward the top page lifts over the clip; going back it drops down again.
func flip(step: int, wrap: bool = false) -> void:
	if _pages.size() < 2:
		return
	var to := page + step
	if wrap:
		to = posmod(to, _pages.size())
	if to < 0 or to >= _pages.size() or to == page:
		return
	if _tween:
		_tween.kill()
		show_page(page)
	Sfx.play_ui(get_tree(), "paper", -8.0, randf_range(0.95, 1.12))
	var forward := to > page
	var moving := _pages[page] if forward else _pages[to]
	page = to
	_pages[to].visible = true
	_refresh_tabs()
	var gone := Vector2(1.03, 0.02)
	var shade := Color(0.72, 0.68, 0.62)
	if not forward:
		moving.scale = gone
		moving.modulate = shade
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN if forward else Tween.EASE_OUT)
	_tween.tween_property(moving, "scale", gone if forward else Vector2.ONE, FLIP_S)
	_tween.tween_property(moving, "modulate", shade if forward else Color.WHITE, FLIP_S)
	_tween.tween_property(moving, "rotation", 0.02 if forward else 0.0, FLIP_S)
	_tween.chain().tween_callback(show_page.bind(to))


func _refresh_tabs() -> void:
	_prev.visible = page > 0 and _docked == ""
	_next.visible = page < _pages.size() - 1 and _docked == ""
	_close.visible = _docked == ""
	_count.text = "page %d of %d%s" % [page + 1, _pages.size(), _docked] if _pages.size() > 1 else ""


## Without a mouse (during the briefing you are still walking around) the corner tabs only get in the way.
func set_docked(on: bool, hint: String = "") -> void:
	_docked = "   ·   " + hint if on else ""
	_refresh_tabs()
	for n: Node in find_children("*", "Control", true, false):
		if on:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP


func _sticky(glyph: String, r: Rect2, color: Color) -> Button:
	var b := Button.new()
	b.text = glyph
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	_flat(b, color, Color.WHITE if color == PaperKit.TAB_BLUE else PaperKit.PENCIL)
	add_child(b)
	return b


static func _flat(b: Button, color: Color, ink: Color) -> void:
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": color, "hover": color.lightened(0.16), "pressed": color.darkened(0.12), "disabled": color.lerp(Color.GRAY, 0.5)}[st]
		sb.set_corner_radius_all(2)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.shadow_color = Color(0.1, 0.07, 0.04, 0.3)
		sb.shadow_size = 3 if st != "pressed" else 1
		sb.shadow_offset = Vector2(2, 3)
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, ink)


## The manila folder itself, open flat behind the pages, with its name on the tab.
func _draw() -> void:
	var top := 34.0
	var body := PackedVector2Array([Vector2(16, top + 6), Vector2(30, top), Vector2(44, 6), Vector2(236, 6), Vector2(252, top), Vector2(590, top), Vector2(606, top + 8),
		Vector2(604, 690), Vector2(594, 700), Vector2(24, 702), Vector2(14, 692)])
	var under := PackedVector2Array()
	for p: Vector2 in body:
		under.append(p + Vector2(7, 9))
	draw_colored_polygon(under, Color(0.08, 0.05, 0.03, 0.35))
	draw_colored_polygon(body, PaperKit.MANILA)
	draw_colored_polygon(PackedVector2Array([Vector2(26, top + 14), Vector2(596, top + 14), Vector2(594, 690), Vector2(26, 692)]), PaperKit.MANILA.darkened(0.06))
	body.append(body[0])
	draw_polyline(body, PaperKit.MANILA_DARK, 2.5, true)
	draw_line(Vector2(26, 692), Vector2(594, 690), PaperKit.MANILA_DARK.lightened(0.15), 1.5)
	draw_rect(Rect2(62, 11, 160, 22), PaperKit.PAPER)
	draw_string(Fonts.typed(), Vector2(70, 28), _tab_text.left(18), HORIZONTAL_ALIGNMENT_LEFT, 148, 15, PaperKit.PENCIL)
