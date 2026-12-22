class_name SignatureView
extends Control
## P20-02: the one big picture minigame each kind of case brings: the last seen trail, the getaway route, the leak trace
## and the time of death. Little text, big shapes. Everything drawn here is public to the role that owns the minigame;
## the right order and the right answer stay on the host.

const W: float = 762.0
const K: float = W / 700.0  # the pictures are drawn for 700
const PENS: Array[Color] = [Color(0.84, 0.29, 0.26), Look.GOLD, Color(0.28, 0.50, 0.80)]
const INK: Color = Look.INK
const BLANK: Color = Color(0.995, 0.965, 0.905)

static var _marks: Dictionary = {}  # dig id -> the sightings clicked so far, first to last

var _draw_me: Callable
var _k: float = 1.0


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


static func _canvas(parent: Control, size_px: Vector2, how: Callable, k: float = 1.0) -> SignatureView:
	var v := SignatureView.new()
	v.custom_minimum_size = size_px * k
	v.size = size_px * k
	v.clip_contents = true
	v._draw_me = how
	v._k = k
	parent.add_child(v)
	return v


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_k, _k))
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
		var seed_v := absi(id.hash() + stops[0]["label"].hash())
		_town(v, size_px, seed_v)
		for i: int in range(1, so_far.size()):
			v.draw_line(at.call(stops[so_far[i - 1]]), at.call(stops[so_far[i]]), PENS[0], 6, true)
		if not order.is_empty():
			for o: Dictionary in g["options"]:
				v.draw_dashed_line(at.call(stops[order[2]]), at.call(o), PENS[0], 5, 12, true, true)
		_rim(v, Rect2(Vector2.ZERO, size_px)))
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
		b.add_theme_font_size_override("font_size", 20)
		b.position = (at.call(stops[i]) as Vector2) - Vector2(70, 20)
		b.size = Vector2(140, 40)
	_label_stops(map, stops, so_far)
	if order.is_empty():
		return
	for i: int in (g["options"] as Array).size():
		var o: Dictionary = g["options"][i]
		var b := RetroScreen.button("⚑ " + str(o["label"]), pick.bind(i), map, true)
		b.disabled = not usable.call(i)
		b.add_theme_font_size_override("font_size", 20)
		b.size = Vector2(176, 40)
		b.position = ((at.call(o) as Vector2) - Vector2(88, 20)).clamp(Vector2(6, 6), size_px - Vector2(182, 46))


## A sheet of town map: beige streets round green blocks, with rooftops and trees.
static func _town(v: Control, px: Vector2, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	v.draw_rect(Rect2(Vector2.ZERO, px), Color(0.900, 0.820, 0.680))
	var x := -rng.randf_range(10, 60)
	while x < px.x:
		var w := rng.randf_range(76, 138)
		var y := -rng.randf_range(10, 40)
		while y < px.y:
			var h := rng.randf_range(54, 92)
			var r := Rect2(x, y, w, h).intersection(Rect2(Vector2(5, 5), px - Vector2(10, 10)))
			if r.size.x > 12 and r.size.y > 12:
				var c := Color(0.655, 0.725, 0.440).lerp(Color(0.760, 0.780, 0.540), rng.randf())
				Look.gradient(v.get_canvas_item(), r, 7, c.lightened(0.08), c.darkened(0.06))
				for i: int in rng.randi_range(0, 3):
					var p := r.position + Vector2(rng.randf_range(14, maxf(15, r.size.x - 14)), rng.randf_range(14, maxf(15, r.size.y - 14)))
					if rng.randf() < 0.35:
						Look.gradient(v.get_canvas_item(), Rect2(p - Vector2(13, 9), Vector2(26, 18)).intersection(r), 3, Color(0.86, 0.58, 0.40), Color(0.72, 0.42, 0.28))
					else:
						v.draw_circle(p + Vector2(1.5, 2.5), 8.5, Color(0.25, 0.30, 0.10, 0.3))
						v.draw_circle(p, 8.5, Color(0.330, 0.520, 0.230))
						v.draw_circle(p - Vector2(2, 2.5), 5, Color(0.460, 0.640, 0.310))
			y += h + 15
		x += w + 19


static func _rim(v: Control, r: Rect2) -> void:
	v.draw_style_box(RetroScreen.box(Color.TRANSPARENT, INK, 4, 10), r)


## A blank card with rounded corners; `_rim` goes on last.
static func _card(v: Control, r: Rect2, color: Color = BLANK) -> void:
	Look.gradient(v.get_canvas_item(), r, 10, color.lightened(0.05), color.darkened(0.03))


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
		_canvas(col, Vector2(224, 241), func(v: Control) -> void:
			_card(v, Rect2(0, 0, 224, 241))
			Look.gradient(v.get_canvas_item(), Rect2(0, 0, 224, 132), 10, Color(0.80, 0.84, 0.88), Color(0.64, 0.70, 0.76))
			v.draw_rect(Rect2(0, 118, 224, 14), Color(0.50, 0.44, 0.40))
			Look.slab(PENS[i], 4, 5, 0, 0, 3).draw(v.get_canvas_item(), Rect2(77, 30, 70, 92))
			v.draw_style_box(RetroScreen.box(Color.TRANSPARENT, PENS[i].darkened(0.25), 2, 3), Rect2(88, 42, 48, 30))
			v.draw_circle(Vector2(134, 82), 4.5, Look.PAPER)
			v.draw_rect(Rect2(84, 8, 56, 18), Color(0.25, 0.58, 0.36))
			_word(v, Vector2(112, 23), "EXIT", 16, Color.WHITE, Fonts.ui())
			v.draw_rect(Rect2(14, 136, 40, 28), PENS[2])  # a keycard
			v.draw_rect(Rect2(14, 142, 40, 6), INK)
			v.draw_rect(Rect2(14, 190, 30, 24), INK)  # a camera
			v.draw_colored_polygon(PackedVector2Array([Vector2(44, 202), Vector2(56, 192), Vector2(56, 214)]), INK)
			v.draw_circle(Vector2(24, 202), 6, Color(0.85, 0.25, 0.2))
			_fit(v, Rect2(64, 134, 154, 48), str(o["card"]))
			_fit(v, Rect2(64, 186, 154, 50), str(o["cam"]))
			_rim(v, Rect2(0, 0, 224, 241)), K)
		var b := RetroScreen.button(str(o["label"]), pick.bind(i), col, true)
		b.custom_minimum_size = Vector2(224 * K, 48)
		b.add_theme_font_size_override("font_size", 22)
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
		_canvas(col, Vector2(224, 206), func(v: Control) -> void:
			_card(v, Rect2(0, 0, 224, 206))
			Look.gradient(v.get_canvas_item(), Rect2(0, 0, 224, 42), 9, PENS[i].lightened(0.10), PENS[i].darkened(0.08))
			_word(v, Vector2(112, 31), "COPY %s" % "ABC"[i], 27, Look.ink_on(PENS[i]), Fonts.bold())
			_fit(v, Rect2(16, 56, 194, 140), str(o["copy"]), 21, Fonts.typed())
			_rim(v, Rect2(0, 0, 224, 206)), K)
		var b := RetroScreen.button("Sent to " + str(o["label"]), pick.bind(i), col, true)
		b.custom_minimum_size = Vector2(224 * K, 48)
		b.add_theme_font_size_override("font_size", 22)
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
		v.draw_circle(c, 9, INK), K)
	var col := UiKit.vbox(row, 9)
	for cl: Dictionary in g["clues"]:
		_canvas(col, Vector2(424, 79), func(v: Control) -> void:
			_card(v, Rect2(0, 0, 424, 79))
			_clue_icon(v, str(cl["icon"]), Vector2(44, 40))
			_fit(v, Rect2(92, 6, 310, 40), str(cl["big"]), 32)
			_fit(v, Rect2(92, 44, 310, 32), str(cl["fact"]), 21)
			_rim(v, Rect2(0, 0, 424, 79)), K)
	var picks := UiKit.hbox(parent, 14)
	for i: int in opts.size():
		var b := RetroScreen.button("", pick.bind(i), picks)
		b.text = str(opts[i]["label"])
		b.custom_minimum_size = Vector2(224 * K, 52)
		b.add_theme_font_size_override("font_size", 22)
		Look.paint(b, PENS[i])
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
