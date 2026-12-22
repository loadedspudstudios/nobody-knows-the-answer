class_name SignatureView
extends Control
## P20-02: the one big picture minigame each kind of case brings: the last seen trail, the getaway route, the leak trace
## and the time of death. Little text, big shapes. Everything drawn here is public to the role that owns the minigame;
## the right order and the right answer stay on the host.

const W: float = 700.0
const PENS: Array[Color] = [Color(0.91, 0.42, 0.36), Color(0.95, 0.73, 0.25), Color(0.30, 0.55, 0.80)]
const INK: Color = Color(0.16, 0.14, 0.17)

static var _marks: Dictionary = {}  # dig id -> the sightings clicked so far, first to last

var _draw_me: Callable


static func is_signature(action: String) -> bool:
	return action in ["trail", "getaway", "leak", "death_window"]


## `order` is the solved trail ([] until then); `pick(i)` and `send(order)` go to the host.
static func build(g: Dictionary, parent: Control, order: Array, usable: Callable, locked: bool, pick: Callable, send: Callable) -> void:
	match str(g["action"]):
		"trail":
			_trail(g, parent, order, usable, locked, pick, send)
		"getaway":
			_getaway(g, parent, usable, pick)
		"leak":
			_leak(g, parent, usable, pick)
		"death_window":
			_death(g, parent, usable, pick)


static func _canvas(parent: Control, size_px: Vector2, how: Callable) -> SignatureView:
	var v := SignatureView.new()
	v.custom_minimum_size = size_px
	v.size = size_px
	v.clip_contents = true
	v._draw_me = how
	parent.add_child(v)
	return v


func _draw() -> void:
	if _draw_me.is_valid():
		_draw_me.call(self)


static func _word(v: Control, at: Vector2, words: String, pt: int, color: Color = INK, font: Font = null) -> void:
	var f := font if font else Fonts.hand()
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
	v.draw_string(f, at - Vector2(w / 2, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, color)


# --- Missing: put three sightings in order, then say where the trail ends -----------------------------

static func _trail(g: Dictionary, parent: Control, order: Array, usable: Callable, locked: bool, pick: Callable, send: Callable) -> void:
	var size_px := Vector2(W, 292)
	UiKit.label("Click the sightings, first to last." if order.is_empty() else "Where did the trail end?", 22, PENS[2].darkened(0.2), parent)
	var stops: Array = g["stops"]
	var at := func(o: Dictionary) -> Vector2: return Vector2(float(o["pos"][0]), float(o["pos"][1])) * size_px
	var id := str(g["id"])
	var so_far: Array = order if not order.is_empty() else _marks.get_or_add(id, [])  # the live list, shared with the buttons
	var map := _canvas(parent, size_px, func(v: Control) -> void:
		v.draw_rect(Rect2(Vector2.ZERO, size_px), Color(0.80, 0.87, 0.72))
		var road := Color(0.95, 0.92, 0.82)
		var seed_v := absi(id.hash() + stops[0]["label"].hash())
		for i: int in 3:
			var y := size_px.y * (0.2 + 0.3 * i) + float((seed_v >> i) % 24)
			v.draw_line(Vector2(0, y), Vector2(size_px.x, y + 14 - (seed_v >> (i + 3)) % 28), road, 22)
			var x := size_px.x * (0.2 + 0.3 * i) + float((seed_v >> (i + 6)) % 40)
			v.draw_line(Vector2(x, 0), Vector2(x + 18 - (seed_v >> (i + 9)) % 36, size_px.y), road, 18)
		for i: int in 14:  # rooftops and trees
			var p := Vector2(float((seed_v / (i + 1)) % 680), float((seed_v / (i + 3)) % 262)) + Vector2(10, 14)
			if i % 3 == 0:
				v.draw_rect(Rect2(p, Vector2(34, 24)), Color(0.80, 0.62, 0.50))
			else:
				v.draw_circle(p, 9, Color(0.55, 0.70, 0.48))
		for i: int in range(1, so_far.size()):
			v.draw_line(at.call(stops[so_far[i - 1]]), at.call(stops[so_far[i]]), PENS[0], 6, true)
		if not order.is_empty():
			for o: Dictionary in g["options"]:
				v.draw_dashed_line(at.call(stops[order[2]]), at.call(o), PENS[0], 5, 12, true, true)
		v.draw_rect(Rect2(Vector2.ZERO, size_px), INK, false, 4))
	for i: int in stops.size():
		var b := RetroScreen.button("", func() -> void:
			if so_far.has(i):
				so_far.erase(i)
			else:
				so_far.append(i)
			_label_stops(map, stops, so_far)
			map.queue_redraw()
			if so_far.size() == 3:
				var done := so_far.duplicate()
				so_far.clear()
				send.call(done), map)
		b.name = "Stop%d" % i
		b.disabled = locked or not order.is_empty()
		b.add_theme_font_size_override("font_size", 17)
		b.position = (at.call(stops[i]) as Vector2) - Vector2(70, 20)
		b.size = Vector2(140, 40)
	_label_stops(map, stops, so_far)
	if order.is_empty():
		return
	for i: int in (g["options"] as Array).size():
		var o: Dictionary = g["options"][i]
		var b := RetroScreen.button("⚑ " + str(o["label"]), pick.bind(i), map, true)
		b.disabled = not usable.call(i)
		b.add_theme_font_size_override("font_size", 17)
		b.size = Vector2(176, 40)
		b.position = ((at.call(o) as Vector2) - Vector2(88, 20)).clamp(Vector2(6, 6), size_px - Vector2(182, 46))


static func _label_stops(map: Control, stops: Array, so_far: Array) -> void:
	for i: int in stops.size():
		var b := map.get_node("Stop%d" % i) as Button
		b.text = ("%d. %s" % [so_far.find(i) + 1, stops[i]["label"]]) if so_far.has(i) else str(stops[i]["label"])


# --- Theft: three ways out, checked against the keycards and the cameras -------------------------------

static func _getaway(g: Dictionary, parent: Control, usable: Callable, pick: Callable) -> void:
	var row := UiKit.hbox(parent, 14)
	for i: int in (g["options"] as Array).size():
		var o: Dictionary = g["options"][i]
		var col := UiKit.vbox(row, 8)
		_canvas(col, Vector2(224, 262), func(v: Control) -> void:
			v.draw_rect(Rect2(0, 0, 224, 262), Color(0.99, 0.97, 0.90))
			v.draw_rect(Rect2(0, 0, 224, 132), Color(0.72, 0.79, 0.84))
			v.draw_rect(Rect2(0, 118, 224, 14), Color(0.50, 0.44, 0.40))
			v.draw_rect(Rect2(77, 30, 70, 90), INK)
			v.draw_rect(Rect2(82, 35, 60, 85), PENS[i])
			v.draw_circle(Vector2(133, 80), 4, INK)
			v.draw_rect(Rect2(84, 8, 56, 18), Color(0.25, 0.58, 0.36))
			_word(v, Vector2(112, 23), "EXIT", 16, Color.WHITE, Fonts.ui())
			v.draw_rect(Rect2(14, 146, 40, 28), PENS[2])  # a keycard
			v.draw_rect(Rect2(14, 152, 40, 6), INK)
			v.draw_rect(Rect2(14, 206, 30, 24), INK)  # a camera
			v.draw_colored_polygon(PackedVector2Array([Vector2(44, 218), Vector2(56, 208), Vector2(56, 230)]), INK)
			v.draw_circle(Vector2(24, 218), 6, Color(0.85, 0.25, 0.2))
			_fit(v, Rect2(64, 142, 154, 52), str(o["card"]))
			_fit(v, Rect2(64, 202, 154, 52), str(o["cam"]))
			v.draw_rect(Rect2(0, 0, 224, 262), INK, false, 4))
		var b := RetroScreen.button(str(o["label"]), pick.bind(i), col, true)
		b.custom_minimum_size = Vector2(224, 46)
		b.add_theme_font_size_override("font_size", 18)
		b.clip_text = true
		b.disabled = not usable.call(i)


## Words that wrap inside a box, as big as they can be.
static func _fit(v: Control, r: Rect2, words: String, most: int = 22, font: Font = null) -> void:
	var f := font if font else Fonts.hand()
	var pt := most
	while pt > 12 and f.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, pt).y > r.size.y:
		pt -= 1
	v.draw_multiline_string(f, r.position + Vector2(0, f.get_ascent(pt)), words, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, pt, -1, INK)


# --- Espionage: three copies of one memo, each with its own typo ----------------------------------------

static func _leak(g: Dictionary, parent: Control, usable: Callable, pick: Callable) -> void:
	var row := UiKit.hbox(parent, 14)
	for i: int in (g["options"] as Array).size():
		var o: Dictionary = g["options"][i]
		var col := UiKit.vbox(row, 8)
		_canvas(col, Vector2(224, 262), func(v: Control) -> void:
			v.draw_rect(Rect2(0, 0, 224, 262), Color(0.995, 0.985, 0.94))
			v.draw_rect(Rect2(0, 0, 224, 42), PENS[i])
			_word(v, Vector2(112, 30), "COPY %s" % "ABC"[i], 26, INK)
			_fit(v, Rect2(16, 56, 194, 194), str(o["copy"]), 21, Fonts.typed())
			v.draw_rect(Rect2(0, 0, 224, 262), INK, false, 4))
		var b := RetroScreen.button("Sent to " + str(o["label"]), pick.bind(i), col, true)
		b.custom_minimum_size = Vector2(224, 46)
		b.add_theme_font_size_override("font_size", 18)
		b.clip_text = true
		b.disabled = not usable.call(i)


# --- Murder: a clock face with three windows, and what the body, the watch and the dinner say -----------

static func _death(g: Dictionary, parent: Control, usable: Callable, pick: Callable) -> void:
	var row := UiKit.hbox(parent, 16)
	var opts: Array = g["options"]
	_canvas(row, Vector2(256, 256), func(v: Control) -> void:
		var c := Vector2(128, 128)
		v.draw_circle(c, 126, INK)
		v.draw_circle(c, 119, Color(0.99, 0.97, 0.90))
		for i: int in opts.size():
			var a := _angle(str(opts[i]["from"]))
			var b := _angle(str(opts[i]["to"]))
			if b < a:
				b += TAU
			var pts := PackedVector2Array([c])
			for k: int in 21:
				pts.append(c + Vector2.from_angle(lerpf(a, b, k / 20.0)) * 84)
			v.draw_colored_polygon(pts, PENS[i])
			var knob := c + Vector2.from_angle((a + b) / 2) * 84  # ten minutes is a thin slice, so it gets a knob
			v.draw_circle(knob, 13, INK)
			v.draw_circle(knob, 10, PENS[i])
		for h: int in 12:
			var d := Vector2.from_angle(TAU * h / 12.0 - PI / 2)
			v.draw_line(c + d * 110, c + d * 118, INK, 4)
		for h: int in [12, 3, 6, 9]:
			_word(v, c + Vector2.from_angle(TAU * h / 12.0 - PI / 2) * 101 + Vector2(0, 8), str(h), 24)
		v.draw_circle(c, 9, INK))
	var col := UiKit.vbox(row, 9)
	for cl: Dictionary in g["clues"]:
		_canvas(col, Vector2(424, 79), func(v: Control) -> void:
			v.draw_rect(Rect2(0, 0, 424, 79), Color(0.99, 0.97, 0.90))
			_clue_icon(v, str(cl["icon"]), Vector2(44, 40))
			_fit(v, Rect2(92, 6, 310, 40), str(cl["big"]), 32)
			_fit(v, Rect2(92, 44, 310, 32), str(cl["fact"]), 21)
			v.draw_rect(Rect2(0, 0, 424, 79), INK, false, 4))
	var picks := UiKit.hbox(parent, 14)
	for i: int in opts.size():
		var b := RetroScreen.button("", pick.bind(i), picks)
		b.text = str(opts[i]["label"])
		b.custom_minimum_size = Vector2(224, 50)
		b.add_theme_font_size_override("font_size", 22)
		b.add_theme_stylebox_override("normal", RetroScreen.box(PENS[i], INK, 3, 6))
		b.add_theme_stylebox_override("hover", RetroScreen.box(PENS[i].lightened(0.25), INK, 3, 6))
		b.disabled = not usable.call(i)


static func _angle(hhmm: String) -> float:
	return TAU * float(Cctv.minutes(hhmm) % 720) / 720.0 - PI / 2


static func _clue_icon(v: Control, what: String, c: Vector2) -> void:
	match what:
		"temp":
			v.draw_line(c + Vector2(0, -28), c + Vector2(0, 14), INK, 18, true)
			v.draw_circle(c + Vector2(0, 20), 15, INK)
			v.draw_line(c + Vector2(0, -26), c + Vector2(0, 14), Color.WHITE, 10, true)
			v.draw_line(c + Vector2(0, -4), c + Vector2(0, 14), PENS[0], 10, true)
			v.draw_circle(c + Vector2(0, 20), 11, PENS[0])
		"watch":
			v.draw_rect(Rect2(c + Vector2(-12, -36), Vector2(24, 72)), Color(0.55, 0.38, 0.26))
			v.draw_circle(c, 25, INK)
			v.draw_circle(c, 20, Color.WHITE)
			v.draw_line(c, c + Vector2(0, -14), INK, 4)
			v.draw_line(c, c + Vector2(10, 4), INK, 4)
			v.draw_line(c + Vector2(-14, -10), c + Vector2(12, 16), PENS[0], 2)
		_:  # the last meal
			v.draw_circle(c, 30, INK)
			v.draw_circle(c, 26, Color.WHITE)
			v.draw_circle(c, 17, Color(0.88, 0.86, 0.80))
			v.draw_circle(c + Vector2(-3, 2), 11, PENS[1])
			v.draw_line(c + Vector2(26, -26), c + Vector2(26, 28), INK, 5)
