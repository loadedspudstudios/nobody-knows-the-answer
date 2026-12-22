class_name CaseFile
extends Control
## P29-02, P30-03: a case file: a thick card folder with its number on a tag. Pages are held at the top, so turning one
## flips it up and over. Used for the folder in the lobby, and for the open case during briefing and play.

signal closed

const DESIGN: Vector2 = Vector2(840, 664)
const PAGE: Rect2 = Rect2(24, 44, 792, 596)
const WIDTH: float = 712.0  # of a page's column
const FOOT: float = 92.0  # kept clear for the buttons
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
	_holder = Control.new()
	_holder.position = PAGE.position
	_holder.size = PAGE.size
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_close = _sticky("✕", Rect2(DESIGN.x - 82, 14, 54, 52), Look.BLUE)
	_close.pressed.connect(func() -> void: closed.emit())
	var foot := PAGE.end.y - 72.0
	var turn := UiKit.hbox(self, 10)
	turn.position = Vector2(PAGE.position.x + 40, foot)
	turn.size.y = 50
	_prev = _turner("◀", -1, turn)
	_next = _turner("▶", 1, turn)
	_count = PaperKit.write("", 21, turn, false, PaperKit.FAINT)
	_actions = HBoxContainer.new()
	_actions.alignment = BoxContainer.ALIGNMENT_END
	_actions.add_theme_constant_override("separation", 14)
	_actions.position = Vector2(PAGE.position.x + 290, foot)
	_actions.size = Vector2(PAGE.size.x - 314, 50)
	add_child(_actions)
	var tag := Control.new()  # above the pages
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.draw.connect(func() -> void: Look.tag(tag, Vector2(34, 8), _tab_text))
	add_child(tag)
	queue_redraw()


## Add one page and return the column its content goes in (WIDTH wide).
func add_page(title: String) -> VBoxContainer:
	var p := Control.new()
	p.size = PAGE.size
	p.pivot_offset = Vector2(PAGE.size.x / 2, 0)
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
	col.position = Vector2(40, 34)
	col.size = Vector2(WIDTH, PAGE.size.y - 54)
	col.custom_minimum_size.x = WIDTH
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(col)
	PaperKit.paragraph(title, 44, col, Rect2(0, 0, WIDTH, 60), false, 30)
	PaperKit.make(PaperKit.Bit.RULE, col, Vector2.ZERO, Vector2(col.size.x, 4))
	_holder.add_child(p)
	_holder.move_child(p, 0)  # later pages lie under earlier ones
	_pages.append(p)
	return col


## A button in the bottom right corner.
func add_action(text: String, cb: Callable, main: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 50)
	b.add_theme_font_override("font", Fonts.hand())
	b.add_theme_font_size_override("font_size", 25)
	Look.paint(b, Look.GREEN if main else Look.CARD, 9, 22)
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


func _turner(glyph: String, step: int, parent: Control) -> Button:
	var b := _sticky(glyph, Rect2(0, 0, 50, 50), Look.GOLD)
	b.custom_minimum_size = b.size
	b.pressed.connect(flip.bind(step))
	b.reparent(parent, false)
	return b


func _sticky(glyph: String, r: Rect2, color: Color) -> Button:
	var b := Button.new()
	b.text = glyph
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	Look.paint(b, color, 9, 0, 0)
	add_child(b)
	return b


func _draw() -> void:
	# The back cover peeks out behind, a little askew, as if somebody just dropped the file on the desk.
	draw_set_transform(Vector2(12, 6), 0.008)
	Look.frame(self, Rect2(10, 32, 820, 620), Look.FRAME.darkened(0.22), Look.FRAME.darkened(0.3), 16, 22)
	draw_set_transform(Vector2.ZERO)
	Look.frame(self, Rect2(8, 28, 824, 628), Look.FRAME, Look.FRAME.darkened(0.2), 16, 22)
