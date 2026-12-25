class_name ChemTable
extends MiniView.Table
## P33-25, F4: the chemistry lab. Take a bottle off the shelf and pour it into the flask, one after the other. A bottle that
## is empty can be filled up again, and then everything that went in after it comes out as well. Nothing happens until
## somebody shakes it.

const TALL: float = 500.0
const SHELF: float = 232.0
const GLASS: Rect2 = Rect2(552, 112, 196, 242)
const MOUTH: Vector2 = Vector2(650, 112)
const POUR_S: float = 0.6
const WALL: Color = Color(0.70, 0.83, 0.79)
const TOP: Color = Color(0.25, 0.25, 0.29)
var _order: Array = []
var _held: int = -1
var _from: Vector2 = Vector2.ZERO
var _mouse: Vector2 = Vector2(-99, -99)
var _pouring: int = -1
var _t: float = 0.0  # left of the pouring
var _hand: Control


func verb() -> String:
	return "Shake it"


func todo() -> String:
	return "Pour the bottles into the flask, in the right order." if _order.is_empty() else ""


func lay_out() -> void:
	custom_minimum_size = Vector2(MiniView.WIDE, TALL)
	var n := (seen["bottles"] as Array).size()
	var wide := 92.0 if n == 5 else 112.0
	var from := 24.0 + (500.0 - n * wide - (n - 1) * 9.0) / 2.0
	for i: int in n:
		spots.append(Rect2(Vector2(from + i * (wide + 9.0), SHELF - 186), Vector2(wide, 186)))
	_order = kept.get_or_add("order", [])
	_hand = Control.new()
	_hand.size = spots[0].size
	_hand.pivot_offset = _hand.size / 2
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.draw.connect(func() -> void: MiniArt.bottle(_hand, Rect2(Vector2.ZERO, _hand.size), str(seen["bottles"][_held if _held >= 0 else _pouring]), seen["tint"][_held if _held >= 0 else _pouring], false))
	_hand.visible = false
	add_child(_hand)
	_count()


func usable(i: int) -> bool:
	return not shut and _pouring < 0 and i >= 0


func press(i: int) -> void:
	if i in _order:
		_order.resize(_order.find(i))
		Sfx.play_ui(get_tree(), "splash", -14.0, 1.3)
	else:
		_order.append(i)
		_pouring = i
		_t = POUR_S
		Sfx.play_ui(get_tree(), "splash", -8.0, 0.9 + _order.size() * 0.12)
	_held = -1
	_count()


func _count() -> void:
	pick = MixGame.number_of(_order) if _order.size() == spots.size() and _pouring < 0 else -1


## Press on a bottle and drag it to the flask, or click it and then click the flask.
func _gui_input(ev: InputEvent) -> void:
	var m := ev as InputEventMouse
	if m == null:
		return
	_mouse = m.position
	_over = _at(_mouse) if _held < 0 else -1
	var b := ev as InputEventMouseButton
	if b == null or b.button_index != MOUSE_BUTTON_LEFT or shut:
		return
	if _held >= 0:
		if GLASS.grow(34).has_point(_mouse):
			press(_held)
		elif b.pressed or _mouse.distance_to(_from) > 12.0:
			_held = -1  # back on the shelf
			Sfx.play_ui(get_tree(), "thunk", -12.0, 1.3)
	elif b.pressed and usable(_over):
		if _over in _order:
			press(_over)
		else:
			_held = _over
			_from = _mouse
			_over = -1
			Sfx.play_ui(get_tree(), "click", -6.0, 1.2)


func _process(delta: float) -> void:
	if shut:
		_held = -1
	if _pouring >= 0:
		_t -= delta
		if _t <= 0.0:
			_pouring = -1
			_count()
	_hand.visible = _held >= 0 or _pouring >= 0
	if _pouring >= 0:
		_hand.position = MOUTH + Vector2(-112, -60) - _hand.size / 2
		_hand.rotation = 1.95
	elif _held >= 0:
		var near := clampf(1.0 - _mouse.distance_to(MOUTH) / 260.0, 0.0, 1.0)
		_hand.position = _mouse - _hand.size / 2
		_hand.rotation = near * 0.7
	_hand.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var ci := get_canvas_item()
	RetroScreen.box(WALL, Look.INK, 3, 12).draw(ci, Rect2(Vector2.ZERO, size))
	for i: int in range(1, 11):  # tiles
		draw_line(Vector2(i * 72, 3), Vector2(i * 72, 430), Color(1, 1, 1, 0.22), 3.0)
	for i: int in range(1, 6):
		draw_line(Vector2(3, i * 72), Vector2(size.x - 3, i * 72), Color(1, 1, 1, 0.22), 3.0)
	RetroScreen.box(TOP, Look.INK, 3, 12).draw(ci, Rect2(0, 432, size.x, size.y - 432))
	draw_line(Vector2(6, 441), Vector2(size.x - 6, 441), Color(1, 1, 1, 0.16), 5.0)
	# the shelf
	for x: float in [60.0, 470.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x, SHELF + 12), Vector2(x + 22, SHELF + 12), Vector2(x + 11, SHELF + 50)]), MiniArt.WOOD.darkened(0.3))
	Look.slab(MiniArt.WOOD, 3, 4, 0, 0, 4).draw(ci, Rect2(14, SHELF, 520, 18))
	var mix := Color(0.75, 0.80, 0.70)
	for i: int in _order:
		mix = mix.lerp(Color.from_hsv(seen["tint"][i], 0.45, 0.85), 0.5)
	for i: int in spots.size():
		if i == _held or i == _pouring:
			continue
		MiniArt.bottle(self, spots[i], str(seen["bottles"][i]), seen["tint"][i], i in _order)
		if i == _over and usable(i):
			RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 12).draw(ci, spots[i].grow(4))
	# what went in, in that order
	draw_string(Fonts.bold(), Vector2(28, 318), "POURED", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Look.INK)
	for i: int in spots.size():
		var slot := Rect2(28 + i * 98.0, 330, 88, 84)
		var full := i < _order.size()
		RetroScreen.box(Look.PAPER if full else Color(1, 1, 1, 0.22), Look.INK if full else Color(Look.INK, 0.35), 3, 8).draw(ci, slot)
		draw_string(Fonts.bold(), slot.position + Vector2(7, 23), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Look.INK, 1.0 if full else 0.45))
		if full:
			MiniArt.symbol(self, slot.get_center() + Vector2(6, 4), 26, str(seen["bottles"][_order[i]]))
	# a flask on a ring, over a burner
	draw_line(Vector2(536, 60), Vector2(536, 436), Look.INK, 14.0)
	draw_line(Vector2(536, 60), Vector2(536, 436), Look.STEEL, 8.0)
	Look.slab(Look.STEEL, 3, 4, 0, 0, 2).draw(ci, Rect2(516, 424, 96, 14))
	for y: float in [126.0, 360.0]:
		draw_line(Vector2(536, y), Vector2(650, y), Look.INK, 12.0)
		draw_line(Vector2(536, y), Vector2(650, y), Look.STEEL, 6.0)
	Look.slab(Look.STEEL, 3, 4, 0, 0, 0).draw(ci, Rect2(556, 356, 188, 11))
	var hot := _order.size() / float(spots.size())
	var t := Time.get_ticks_msec() / 1000.0
	Look.slab(Look.STEEL, 3, 3, 0, 0, 0).draw(ci, Rect2(638, 406, 24, 32))
	Look.slab(Look.STEEL, 3, 4, 0, 0, 0).draw(ci, Rect2(614, 432, 72, 12))
	var tall := 26.0 + 9.0 * hot + sin(t * 9.0) * 3.0
	draw_colored_polygon(PackedVector2Array([Vector2(638, 405), Vector2(634, 392), Vector2(650, 405 - tall), Vector2(666, 392), Vector2(662, 405)]), Look.GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(644, 405), Vector2(643, 396), Vector2(650, 405 - tall * 0.55), Vector2(657, 396), Vector2(656, 405)]), Color(1.0, 0.95, 0.70))
	if _held >= 0:
		RetroScreen.box(Color(1, 1, 1, 0.12), Look.LIT, 4, 18).draw(ci, GLASS.grow(14))
	var fill := hot - (_t / POUR_S / spots.size() if _pouring >= 0 else 0.0)
	MiniArt.flask(self, GLASS, str(seen["page"]), fill, mix)
	if _pouring >= 0:
		draw_line(MOUTH + Vector2(-22, -40), MOUTH + Vector2(-4, 40), Color.from_hsv(seen["tint"][_pouring], 0.45, 0.88), 11.0, true)
	for i: int in 5 if hot > 0.0 else 0:  # it was bubbling before you came, too
		var up := fmod(t * 0.6 + i * 0.21, 1.0)
		draw_arc(Vector2(606 + i * 22, 344 - up * 150.0 * fill), 5.0 + i % 3, 0, TAU, 14, Color(1, 1, 1, 0.75 * (1.0 - up)), 2.5, true)
	var tag := Rect2(556, 456, 188, 34)
	RetroScreen.box(Look.PAPER, Look.INK, 3, 5).draw(ci, tag)
	draw_string(Fonts.bold(), tag.position + Vector2(0, 25), str(seen["page"]), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 21, Look.INK)
	draw_string(Fonts.hand(), Vector2(28, 478), "Wrong bottle? Click it on the shelf to take it out again.", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, 0.9))
