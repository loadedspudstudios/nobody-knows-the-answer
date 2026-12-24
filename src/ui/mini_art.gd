class_name MiniArt
## Phase 33: the drawings the mini games and the Lead's manual share, so a page always shows what the other side sees.

const INK: Color = Look.INK
const SPILL: Dictionary = {  # what the dirt looks like: [colour, how it lies]
	"coffee": [Color(0.42, 0.25, 0.13), "ring"], "ink": [Color(0.13, 0.17, 0.42), "blot"],
	"flour": [Color(0.97, 0.95, 0.90), "dust"], "soot": [Color(0.16, 0.15, 0.17), "dust"],
	"jam": [Color(0.72, 0.10, 0.18), "seed"], "honey": [Color(0.93, 0.64, 0.14), "drip"],
}
const GLOW: Array[Color] = [Color(0.45, 1.0, 0.50), Color(0.40, 0.75, 1.0), Color(1.0, 0.66, 0.25)]
const BAND: Array[Color] = [Color(0.20, 0.42, 0.75), Color(0.80, 0.22, 0.20)]
const WOOD: Color = Color(0.45, 0.33, 0.25)  # the tray itself
const TRAY: Dictionary = {"cards": Color(0.93, 0.95, 0.97), "tickets": Color(0.97, 0.88, 0.66), "notes": Color(0.78, 0.89, 0.74)}


## One picture in the margin of the manual.
static func pic(on: CanvasItem, r: Rect2, what: Array) -> void:
	var c := r.get_center()
	var k := minf(r.size.x, r.size.y)
	match str(what[0]):
		"dirt":
			for i: int in 3:
				spill(on, c + Vector2.from_angle(i * 2.1) * k * 0.14, k * 0.30, str(what[1]), i * 7)
		"shape":
			mark(on, c, k, {"shape": what[1], "lean": 0, "lines": 0, "scar": false, "smudge": false}, 0.0)
		"lean":
			mark(on, c, k, {"shape": 2, "lean": what[1], "lines": 0, "scar": false, "smudge": false}, 26.0)
		"lines":
			for i: int in 3 if what[1] == 1 else 6:
				var x: float = c.x + (i - (1.0 if what[1] == 1 else 2.5)) * k * (0.28 if what[1] == 1 else 0.13)
				on.draw_line(Vector2(x, c.y - k * 0.36), Vector2(x, c.y + k * 0.36), INK, k * (0.13 if what[1] == 1 else 0.045), true)
		"scar":
			mark(on, c, k, {"shape": 1, "lean": 0, "lines": 0, "scar": what[1], "smudge": false}, 0.0)
		"stamp":
			seal(on, c, k * 0.36, int(what[1]))
		"count":
			counts(on, c, k * 0.9, str(what[1]), int(what[2]))
		"digits":
			on.draw_string(Fonts.bold(), Vector2(r.position.x, c.y + k * 0.16), "135" if what[1] == 1 else "246", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(k * 0.46), INK)
		"band":
			Look.slab(BAND[int(what[1])], 3, 6, 0, 0, 0).draw(on.get_canvas_item(), Rect2(c - Vector2(k * 0.44, k * 0.16), Vector2(k * 0.88, k * 0.32)))
		"ground":
			ground(on, Rect2(r.position + Vector2(6, 2), r.size - Vector2(12, 4)), str(what[1]))
		"glow":
			var at := Rect2(c - Vector2(k, k) * 0.5, Vector2(k, k))
			on.draw_style_box(RetroScreen.box(Color(0.10, 0.06, 0.20), INK, 2, 6), at)
			if int(what[1]) == -1:
				glow(on, c, k * 0.40, Color(0.85, 0.80, 1.0), int(what[2]))
			else:
				on.draw_circle(c, k * 0.32, GLOW[int(what[1])])
		"wave":
			on.draw_style_box(RetroScreen.box(Color(0.08, 0.14, 0.10), INK, 2, 6), r)
			wave(on, r.grow(-3), {"shape": what[1], "tall": 1, "fast": 0, "shiver": 0, "tint": 0}, 0.0, 3.0)
		"nerve":
			var z := minf(r.size.x / 280.0, r.size.y / 230.0)
			on.draw_set_transform(r.get_center(), 0.0, Vector2(z, z))
			_fill(on, PackedVector2Array([Vector2(-110, 150), Vector2(-90, 106), Vector2(-26, 84), Vector2(26, 84), Vector2(90, 106), Vector2(110, 150)]), Color(0.80, 0.78, 0.74), 7.0)
			_fill(on, _round(Vector2.ZERO, 74, 88), Color(0.98, 0.93, 0.85), 7.0)
			for s: float in [-1.0, 1.0]:
				on.draw_circle(Vector2(28 * s, -10), 8, INK)
			on.draw_line(Vector2(-20, 44), Vector2(20, 44), INK, 7.0, true)
			nerve(on, str(what[1]), 0.35, 1.35)
			on.draw_set_transform(Vector2.ZERO)
		"fit":
			fit(on, r, str(what[1]), {"color": 2, "top": what[2], "dent": -1, "many": 2, "sticker": -1})
		"thing":
			thing(on, Rect2(c - Vector2(k, k) * 0.5, Vector2(k, k)), str(what[1]), int(what[2]))
		"sound":
			sound(on, c, k * 0.42, int(what[1]))
		"symbols":
			var n := what.size() - 1
			var wide := minf(r.size.x / n, r.size.y * 1.25)
			for i: int in n:
				if str(what[i + 1]) != "":  # room between two pairs
					symbol(on, Vector2(r.position.x + wide * (i + 0.5), c.y), minf(wide, r.size.y) * 0.44, str(what[i + 1]))
		_:  # part of a face
			var f := {"hat": "none", "glasses": "none", "beard": "none", "hair": "short", "top": "plain", "tall": true, "look": 1}
			if str(what[0]) == "hat":
				f["hair"] = "bald"
			f[what[0]] = what[1]
			face(on, Rect2(c - Vector2(k * 0.78, k * 0.5), Vector2(k * 1.56, k)), f)


# --- lift the print ------------------------------------------------------------------------

## A blob of whatever is all over the object.
static func spill(on: CanvasItem, at: Vector2, radius: float, what: String, seed_n: int, alpha: float = 1.0) -> void:
	var c: Color = SPILL[what][0]
	c.a = alpha
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	match str(SPILL[what][1]):
		"dust":
			var bits: Array = []
			for i: int in 26:
				bits.append([at + Vector2.from_angle(rng.randf() * TAU) * radius * sqrt(rng.randf()) * 1.1, radius * rng.randf_range(0.10, 0.26)])
			for b: Array in bits if what == "flour" else []:  # white on paper needs an edge
				on.draw_circle(b[0], b[1] + radius * 0.05, Color(0.62, 0.56, 0.50, alpha))
			for b: Array in bits:
				on.draw_circle(b[0], b[1], Color(c, alpha * (1.0 if what == "flour" else 0.8)))
		"ring":
			on.draw_colored_polygon(_blob(at, radius, rng, 0.10), Color(c, alpha * 0.82))
			on.draw_arc(at, radius * 0.84, 0, TAU, 30, Color(c.darkened(0.35), alpha), radius * 0.13, true)
		"seed":
			on.draw_colored_polygon(_blob(at, radius, rng, 0.22), Color(c, alpha * 0.93))
			for i: int in 7:
				on.draw_circle(at + Vector2.from_angle(rng.randf() * TAU) * radius * rng.randf() * 0.75, radius * 0.07, Color(c.darkened(0.55), alpha))
		"drip":
			on.draw_colored_polygon(_blob(at, radius, rng, 0.06), Color(c, alpha * 0.93))
			on.draw_line(at, at + Vector2(0, radius * 1.35), Color(c, alpha * 0.93), radius * 0.42, true)
			on.draw_circle(at + Vector2(0, radius * 1.35), radius * 0.24, Color(c, alpha * 0.93))
			on.draw_arc(at, radius * 0.62, PI * 1.1, PI * 1.6, 12, Color(1, 1, 0.92, alpha * 0.8), radius * 0.12, true)
		_:
			on.draw_colored_polygon(_blob(at, radius, rng, 0.38), Color(c, alpha * 0.93))


static func _blob(at: Vector2, radius: float, rng: RandomNumberGenerator, rough: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := rng.randf() * TAU
	for i: int in 28:
		var t := TAU * i / 28.0
		out.append(at + Vector2.from_angle(t) * radius * (1.0 + rough * (0.6 * sin(3.0 * t + a) + 0.4 * sin(7.0 * t + a * 2.0))))
	return out


## A print `size_px` high, leaning `lean` degrees to one side.
static func mark(on: CanvasItem, at: Vector2, size_px: float, m: Dictionary, lean: float, ink: Color = INK) -> void:
	var k := size_px / 200.0
	var turn := deg_to_rad(lean) * (-1.0 if int(m["lean"]) == 0 else 1.0)
	var thick := int(m["lines"]) == 1
	var tries: Array = [[Vector2.ZERO, 1.0]]
	if m["smudge"]:
		tries = [[Vector2(-7, 3), 0.30], [Vector2(6, -4), 0.30], [Vector2(15, 5), 0.22], [Vector2(24, 0), 0.16]]
	for t: Array in tries:
		on.draw_set_transform(at + (t[0] as Vector2) * k, turn, Vector2(k, k))
		var c := Color(ink, ink.a * float(t[1]))
		var gap := 16.0 if thick else 9.5
		for i: int in range(1, int(94.0 / gap) + 1):
			_ridge(on, int(m["shape"]), i * gap, gap, c, 8.0 if thick else 3.4)
		if m["scar"]:
			on.draw_line(Vector2(-56, 30), Vector2(52, 2), Color(0.98, 0.97, 0.93, t[1]), 15.0, true)
			on.draw_line(Vector2(-56, 40), Vector2(52, 12), c, 2.5, true)
			on.draw_line(Vector2(-56, 20), Vector2(52, -8), c, 2.5, true)
	on.draw_set_transform(Vector2.ZERO)


static func _ridge(on: CanvasItem, shape: int, r: float, gap: float, c: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for s: int in 41:
		var q := s / 40.0
		match shape:
			0:  # arch: hills, one on top of the other
				pts.append(Vector2(lerpf(-72, 72, q), -104.0 + r * 2.0 - 40.0 * exp(-pow((q - 0.5) / 0.17, 2.0))))
			1:  # loop: in, round and out again
				if q < 0.2 or q > 0.8:
					var down := (0.2 - q) / 0.2 if q < 0.2 else (q - 0.8) / 0.2
					pts.append(Vector2(r * 0.66 * (-1.0 if q < 0.5 else 1.0), lerpf(-14.0, 92.0, down)))
				else:
					var a := PI + PI * (q - 0.2) / 0.6
					pts.append(Vector2(cos(a) * r * 0.66, -14.0 + sin(a) * r * 0.86))
			_:  # whorl: round and round
				var a := TAU * q
				pts.append(Vector2(cos(a) * 0.70, sin(a) * 0.95) * (r + q * gap))
	var run := PackedVector2Array()
	for p: Vector2 in pts:
		if (p / Vector2(66, 92)).length() <= 1.0:
			run.append(p)
			continue
		if run.size() > 1:
			on.draw_polyline(run, c, w, true)
		run = PackedVector2Array()
	if run.size() > 1:
		on.draw_polyline(run, c, w, true)


# --- find the fake -------------------------------------------------------------------------

static func seal(on: CanvasItem, c: Vector2, r: float, which: int) -> void:
	var pts := PackedVector2Array()
	for i: int in 48 if which == 0 else (10 if which == 1 else 4):
		var n := 48.0 if which == 0 else (10.0 if which == 1 else 4.0)
		var rad := r * (1.0 if which == 0 else ((1.12 if i % 2 == 0 else 0.50) if which == 1 else 1.22))
		pts.append(c + Vector2.from_angle(TAU * i / n - PI / 2 + (PI / 4 if which == 2 else 0.0)) * rad)
	on.draw_colored_polygon(pts, Color(Look.RED, 0.25))
	pts.append(pts[0])
	on.draw_polyline(pts, Look.RED, maxf(3.0, r * 0.13), true)


static func counts(on: CanvasItem, c: Vector2, wide: float, tray: String, n: int) -> void:
	for i: int in n:
		var x := c.x + (i - (n - 1) / 2.0) * wide * 0.30
		match tray:
			"cards":
				on.draw_line(Vector2(x - wide * 0.05, c.y + wide * 0.13), Vector2(x + wide * 0.05, c.y - wide * 0.13), INK, wide * 0.08, true)
			"tickets":
				on.draw_circle(Vector2(x, c.y), wide * 0.105, INK)
				on.draw_circle(Vector2(x, c.y), wide * 0.065, Color(0.42, 0.36, 0.34))
			_:
				on.draw_circle(Vector2(x, c.y), wide * 0.075, Look.GREEN)
				on.draw_arc(Vector2(x, c.y), wide * 0.075, 0, TAU, 20, INK, 2.0, true)


## One thing off the tray.
static func item(on: CanvasItem, r: Rect2, tray: String, it: Dictionary) -> void:
	var ci := on.get_canvas_item()
	Look.slab(TRAY[tray], 3, 10, 0, 0, 4).draw(ci, r)
	var band := Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, r.size.y * 0.13))
	on.draw_style_box(RetroScreen.box(BAND[int(it["band"])], BAND[int(it["band"])], 0, 7), band)
	var name: String = FakeGame.TRAYS[tray]["kinds"][int(it["kind"])]
	name = name.to_upper() if it["caps"] else name.to_lower()
	var pt := int(minf(34.0, r.size.x * 0.19))
	on.draw_string(Fonts.bold(), Vector2(r.position.x, r.position.y + r.size.y * 0.35), name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, pt, INK)
	counts(on, Vector2(r.get_center().x, r.position.y + r.size.y * 0.54), minf(130.0, r.size.x * 0.62), tray, int(it["count"]))
	var left := int(it["side"]) == 0
	var far := minf(r.size.x * 0.24, 62.0)
	seal(on, Vector2(r.position.x + far if left else r.end.x - far, r.end.y - r.size.y * 0.21), r.size.y * 0.125, int(it["stamp"]))
	on.draw_string(Fonts.typed(), Vector2(r.get_center().x if left else r.position.x + 8, r.end.y - r.size.y * 0.14), str(it["serial"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x / 2 - 12, 28, INK)
	if it["worn"]:
		var e := Vector2(r.end.x + 2, r.position.y - 2)
		var cut := 26.0
		on.draw_colored_polygon(PackedVector2Array([e, e + Vector2(-cut - 6, 0), e + Vector2(-cut * 0.45, cut * 0.55), e + Vector2(0, cut + 6)]), WOOD)
		on.draw_polyline(PackedVector2Array([e + Vector2(-cut - 6, 2), e + Vector2(-cut * 0.45, cut * 0.55), e + Vector2(-2, cut + 6)]), INK, 3.0, true)


# --- follow the details --------------------------------------------------------------------

static func _pen(on: CanvasItem, pts: PackedVector2Array, w: float) -> void:
	on.draw_polyline(pts, INK, w, true)
	var again := PackedVector2Array()  # a sketch goes over its own lines
	for i: int in pts.size():
		again.append(pts[i] + Vector2(sin(i * 2.3), cos(i * 1.7)) * w * 0.55)
	on.draw_polyline(again, Color(INK, 0.45), w * 0.6, true)


static func _round(c: Vector2, rx: float, ry: float, from: float = 0.0, to: float = TAU) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in 25:
		var a := lerpf(from, to, i / 24.0)
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func _fill(on: CanvasItem, pts: PackedVector2Array, c: Color, w: float) -> void:
	on.draw_colored_polygon(pts, c)
	var line := pts.duplicate()
	line.append(pts[0])
	_pen(on, line, w)


## A pencil sketch, drawn for a card 184 x 118. The dashed line is how tall "tall" is.
static func face(on: CanvasItem, r: Rect2, f: Dictionary) -> void:
	var k := minf(r.size.x / 184.0, r.size.y / 118.0)
	var o := r.get_center() - Vector2(92, 59) * k
	var paper := Color(0.965, 0.945, 0.895)
	var grey := Color(0.62, 0.59, 0.56)
	on.draw_set_transform(o, 0.0, Vector2(k, k))
	on.draw_rect(Rect2(0, 0, 184, 118), paper)
	for i: int in 12:
		on.draw_line(Vector2(4 + i * 15.0, 27), Vector2(12 + i * 15.0, 27), Color(Look.RED, 0.75), 2.5)
	var c := Vector2(92, 47 if f["tall"] else 72)
	var side := -1.0 if int(f["look"]) == 0 else 1.0
	# shoulders
	var body := PackedVector2Array([Vector2(c.x - 58, 116), Vector2(c.x - 48, minf(114.0, c.y + 38)), Vector2(c.x - 14, c.y + 26), Vector2(c.x + 14, c.y + 26), Vector2(c.x + 48, minf(114.0, c.y + 38)), Vector2(c.x + 58, 116)])
	_fill(on, body, Color(0.86, 0.83, 0.78), 2.2)
	var y0 := c.y + 33
	match str(f["top"]):
		"stripes":
			var y := y0
			while y < 115.0:
				on.draw_line(Vector2(c.x - 42, y), Vector2(c.x + 42, y), INK, 4.0)
				y += 9.0
		"spots":
			var y := y0 + 1.0
			var odd := false
			while y < 114.0:
				for x: int in range(-3, 4):
					on.draw_circle(Vector2(c.x + x * 14.0 + (7.0 if odd else 0.0), y), 3.2, INK)
				y += 10.0
				odd = not odd
	var hair := str(f["hair"])
	if hair == "long":
		_fill(on, PackedVector2Array([c + Vector2(-26, -6), c + Vector2(-20, -26), c + Vector2(20, -26), c + Vector2(26, -6), c + Vector2(33, 36), c + Vector2(-33, 36)]), grey, 2.0)
	elif hair == "curly":
		for i: int in 11:
			_fill(on, _round(c + Vector2.from_angle(PI * 0.86 + PI * 1.28 * i / 10.0) * Vector2(25, 25), 9, 9), grey, 1.6)
	for s: float in [-1.0, 1.0]:
		_fill(on, _round(c + Vector2(23 * s, 2), 4, 6), paper, 1.8)
	_fill(on, _round(c, 23, 27), paper, 2.4)
	match hair:
		"short":
			_fill(on, _round(c + Vector2(0, -9), 24, 20, PI, TAU), grey, 2.0)
		"long":
			_fill(on, PackedVector2Array([c + Vector2(-23, -5), c + Vector2(-17, -25), c + Vector2(0, -31), c + Vector2(17, -25), c + Vector2(23, -5), c + Vector2(4, -17)]), grey, 2.0)
		"curly":
			for i: int in 4:
				_fill(on, _round(c + Vector2(-16 + i * 10.6, -21), 8, 7), grey, 1.6)
		_:
			on.draw_arc(c + Vector2(-8, -14), 7, PI * 1.05, PI * 1.5, 8, Color(INK, 0.5), 2.0, true)
	var look := Vector2(8 * side, 0)
	for s: float in [-1.0, 1.0]:
		on.draw_circle(c + look + Vector2(9 * s, -3), 2.8, INK)
		on.draw_line(c + look + Vector2(5 * s, -11), c + look + Vector2(14 * s, -11), INK, 2.2, true)
	_pen(on, PackedVector2Array([c + look + Vector2(1 * side, 0), c + look + Vector2(13 * side, 8), c + look + Vector2(2 * side, 10)]), 2.2)
	on.draw_line(c + look * 0.8 + Vector2(-7, 17), c + look * 0.8 + Vector2(7, 17), INK, 2.2, true)
	match str(f["beard"]):
		"walrus":
			_fill(on, PackedVector2Array([c + look + Vector2(0, 10), c + look + Vector2(14, 12), c + look + Vector2(19, 21), c + look + Vector2(5, 17), c + look + Vector2(0, 16), c + look + Vector2(-5, 17), c + look + Vector2(-19, 21), c + look + Vector2(-14, 12)]), INK, 1.6)
		"goatee":
			_fill(on, PackedVector2Array([c + look * 0.8 + Vector2(-8, 21), c + look * 0.8 + Vector2(8, 21), c + look * 0.8 + Vector2(0, 38)]), INK, 1.6)
	match str(f["glasses"]):
		"round":
			for s: float in [-1.0, 1.0]:
				_pen(on, _round(c + look + Vector2(9 * s, -3), 8, 8), 2.4)
		"shades":
			for s: float in [-1.0, 1.0]:
				_fill(on, PackedVector2Array([c + look + Vector2(1 * s, -9), c + look + Vector2(18 * s, -9), c + look + Vector2(15 * s, 4), c + look + Vector2(4 * s, 4)]), INK, 1.6)
			on.draw_line(c + Vector2(-23, -8), c + Vector2(23, -8), INK, 3.0, true)
	match str(f["hat"]):
		"cap":
			_fill(on, _round(c + Vector2(0, -13), 25, 21, PI, TAU), Color(0.80, 0.77, 0.72), 2.2)
			_fill(on, _round(c + Vector2(24 * side, -13), 19, 4), INK, 1.6)
		"bowler":
			_fill(on, _round(c + Vector2(0, -16), 20, 23, PI, TAU), INK, 2.0)
			_fill(on, _round(c + Vector2(0, -15), 33, 5), INK, 2.0)
	on.draw_set_transform(Vector2.ZERO)


# --- match the pattern, the lamp and the bottles -----------------------------------------------

## What a sample was found on.
static func ground(on: CanvasItem, r: Rect2, what: String) -> void:
	var c: Color = {"MUD": Color(0.45, 0.31, 0.20), "CARPET": Color(0.66, 0.25, 0.27), "GLASS": Color(0.72, 0.88, 0.93)}[what]
	on.draw_style_box(RetroScreen.box(c, INK, 3, 8), r)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in int(r.size.x * r.size.y / 420.0):
		var p := r.position + Vector2(rng.randf_range(8, r.size.x - 8), rng.randf_range(7, r.size.y - 7))
		match what:
			"MUD":
				on.draw_circle(p, rng.randf_range(2, 4.5), c.darkened(0.25))
			"CARPET":
				on.draw_line(p, p + Vector2(rng.randf_range(-4, 4), -6), c.lightened(0.22), 2.0)
	if what == "GLASS":
		for x: float in [0.18, 0.30, 0.70]:
			on.draw_line(r.position + Vector2(r.size.x * x, r.size.y * 0.85), r.position + Vector2(r.size.x * x + r.size.y * 0.35, r.size.y * 0.15), Color(1, 1, 1, 0.8), 4.0, true)


## Something that glows under the lamp: 0 rings, 1 stars, 2 drops.
static func glow(on: CanvasItem, at: Vector2, r: float, c: Color, shape: int) -> void:
	match shape:
		0:
			for k: float in [0.30, 0.62, 0.95]:
				on.draw_arc(at, r * k, 0, TAU, 28, c, r * 0.13, true)
		1:
			for i: int in 3:
				var m := at + Vector2.from_angle(TAU * i / 3.0 - PI / 2) * r * 0.55
				var pts := PackedVector2Array()
				for j: int in 10:
					pts.append(m + Vector2.from_angle(TAU * j / 10.0 - PI / 2) * r * (0.46 if j % 2 == 0 else 0.19))
				on.draw_colored_polygon(pts, c)
		_:
			for i: int in 3:
				var m := at + Vector2.from_angle(TAU * i / 3.0 + PI / 2) * r * 0.55
				on.draw_circle(m + Vector2(0, r * 0.08), r * 0.26, c)
				on.draw_colored_polygon(PackedVector2Array([m + Vector2(-r * 0.22, 0), m + Vector2(0, -r * 0.48), m + Vector2(r * 0.22, 0)]), c)


static func _oval(c: Vector2, rx: float, ry: float, turn: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in 24:
		out.append(c + Vector2(cos(TAU * i / 24.0) * rx, sin(TAU * i / 24.0) * ry).rotated(turn))
	return out


## The odd symbols on the bottles, in lookalike pairs.
static func symbol(on: CanvasItem, c: Vector2, r: float, what: String) -> void:
	var w := maxf(2.0, r * 0.20)
	match what:
		"moon", "banana":
			var pts := PackedVector2Array()
			var fat := 0.62 if what == "moon" else 0.30
			var from := -2.2 if what == "moon" else -1.5
			var to := 1.6 if what == "moon" else 1.0
			for i: int in 17:
				pts.append(c + Vector2.from_angle(lerpf(from, to, i / 16.0) + PI) * r)
			for i: int in range(15, 0, -1):
				var a := lerpf(from, to, i / 16.0)
				pts.append(c + Vector2.from_angle(a + PI) * r * (1.0 - (1.0 - fat) * sin(PI * i / 16.0)))
			on.draw_colored_polygon(pts, INK)
			if what == "banana":
				var tip := c + Vector2.from_angle(to + PI) * r
				on.draw_line(tip, tip + Vector2(r * 0.34, -r * 0.16), INK, w * 1.6, true)
			else:
				on.draw_circle(c + Vector2(r * 0.40, 0), r * 0.17, INK)
		"fish", "whale":
			var big := 0.42 if what == "fish" else 0.56
			on.draw_colored_polygon(_oval(c + Vector2(-r * 0.15, 0), r * 0.72, r * big), INK)
			var t := c + Vector2(r * 0.50, 0)
			if what == "fish":
				on.draw_colored_polygon(PackedVector2Array([t, t + Vector2(r * 0.48, -r * 0.42), t + Vector2(r * 0.48, r * 0.42)]), INK)
			else:
				on.draw_line(t, t + Vector2(r * 0.40, -r * 0.45), INK, w * 1.4, true)
				for x: float in [-0.25, 0.25]:
					on.draw_arc(c + Vector2(-r * 0.25 + x * r * 0.75, -r * 0.72), r * 0.19, PI, TAU, 10, INK, w * 0.8, true)
			on.draw_circle(c + Vector2(-r * 0.52, -r * 0.10), r * 0.10, Look.PAPER)
		"sun", "flower":
			on.draw_circle(c, r * 0.36, INK)
			for i: int in 8 if what == "sun" else 6:
				var d := Vector2.from_angle(TAU * i / (8.0 if what == "sun" else 6.0))
				if what == "sun":
					on.draw_line(c + d * r * 0.52, c + d * r, INK, w, true)
				else:
					on.draw_circle(c + d * r * 0.66, r * 0.30, INK)
			if what == "flower":
				on.draw_circle(c, r * 0.24, Look.PAPER)
		_:  # key, spoon
			var top := c + Vector2(-r * 0.50, 0)
			on.draw_line(top, c + Vector2(r * 0.95, 0), INK, w * 1.1, true)
			if what == "key":
				on.draw_arc(top, r * 0.34, 0, TAU, 24, INK, w * 1.2, true)
				for x: float in [0.60, 0.88]:
					on.draw_line(c + Vector2(r * x, 0), c + Vector2(r * x, r * 0.36), INK, w, true)
			else:
				on.draw_colored_polygon(_oval(top, r * 0.48, r * 0.32), INK)


const TINT: Array[Color] = [Color(0.45, 1.0, 0.50), Color(1.0, 0.66, 0.25)]  # WaveGame.TINTS


## A wave across r. `w`: WaveGame's wave.
static func wave(on: CanvasItem, r: Rect2, w: Dictionary, t: float, thick: float) -> void:
	var pts := PackedVector2Array()
	var n := int(r.size.x / 3.0)
	var high := r.size.y * (0.42 if int(w["tall"]) == 1 else 0.15)
	var bumps := 6.5 if int(w["fast"]) == 1 else 2.0
	for i: int in n + 1:
		var u := i / float(n)
		var at := fposmod(u * bumps - t * (1.4 if int(w["fast"]) == 1 else 0.35), 1.0)
		var y := sin(at * TAU)
		if int(w["shape"]) == 1:
			y = 1.0 - 4.0 * absf(at - 0.5)
		elif int(w["shape"]) == 2:
			y = 1.0 if at < 0.5 else -1.0
		if int(w["shiver"]) == 1:
			y += sin(u * 190.0 + t * 40.0) * (0.22 if int(w["tall"]) == 1 else 0.5)
		pts.append(Vector2(r.position.x + u * r.size.x, r.get_center().y - y * high))
	on.draw_polyline(pts, TINT[int(w["tint"])], thick, true)


const NOTE: Array[Color] = [Color(0.90, 0.38, 0.34), Color(0.48, 0.70, 0.95), Color(0.98, 0.97, 0.94)]  # MessageGame.PAPERS


## A letter of a ransom note: a symbol cut out of something, glued on crooked.
static func cutting(on: CanvasItem, c: Vector2, side: float, what: String, paper: int, crooked: float) -> void:
	on.draw_set_transform(c, crooked)
	var h := side / 2
	var pts := PackedVector2Array([Vector2(-h, -h * 0.9), Vector2(h * 0.9, -h), Vector2(h, h * 0.85), Vector2(-h * 0.85, h)])
	on.draw_colored_polygon(pts, NOTE[paper])
	pts.append(pts[0])
	on.draw_polyline(pts, INK, 2.5, true)
	symbol(on, Vector2.ZERO, h * 0.68, what)
	on.draw_set_transform(Vector2.ZERO)


const TOP: Array[Color] = [Color(0.86, 0.22, 0.20), Color(0.22, 0.45, 0.85), Color(0.97, 0.80, 0.25), Color(0.97, 0.96, 0.93)]  # CameraGame.TOPS


## Somebody on a security camera. `at`: between their feet, `h`: how tall, `hat`: none, cap or top hat.
static func walker(on: CanvasItem, at: Vector2, h: float, top: int, hat: int, right: bool, t: float) -> void:
	var way := 1.0 if right else -1.0
	var step := sin(t * 6.0) * h * 0.09
	for s: float in [-1.0, 1.0]:
		on.draw_line(at + Vector2(0, -h * 0.36), at + Vector2(s * step + s * h * 0.05, 0), INK, h * 0.10, true)
	_fill(on, PackedVector2Array([at + Vector2(-h * 0.13, -h * 0.70), at + Vector2(h * 0.13, -h * 0.70), at + Vector2(h * 0.17, -h * 0.32), at + Vector2(-h * 0.17, -h * 0.32)]), TOP[top], 3.0)
	var head := at + Vector2(way * h * 0.02, -h * 0.81)
	on.draw_circle(head, h * 0.125, INK)
	on.draw_circle(head, h * 0.105, Color(0.93, 0.76, 0.62))
	on.draw_circle(head + Vector2(way * h * 0.06, 0), h * 0.018, INK)
	if hat == 1:
		_fill(on, _round(head + Vector2(0, -h * 0.03), h * 0.125, h * 0.12, PI, TAU), Color(0.45, 0.47, 0.52), 2.5)
		on.draw_line(head + Vector2(0, -h * 0.03), head + Vector2(way * h * 0.21, -h * 0.03), INK, h * 0.035, true)
	elif hat == 2:
		on.draw_rect(Rect2(head + Vector2(-h * 0.09, -h * 0.28), Vector2(h * 0.18, h * 0.22)), INK)
		on.draw_line(head + Vector2(-h * 0.16, -h * 0.07), head + Vector2(h * 0.16, -h * 0.07), INK, h * 0.04, true)


## A file with a code on it. `f`: RecordGame's file.
static func record(on: CanvasItem, r: Rect2, letter: String, f: Dictionary, sticker: String) -> void:
	var ci := on.get_canvas_item()
	var tab := Rect2(r.position + Vector2(r.size.x * 0.55, 0), Vector2(r.size.x * 0.36, 26))
	Look.slab([Look.GOLD, Color(0.40, 0.62, 0.90)][int(f["tab"])], 3, 6, 0, 0, 0).draw(ci, tab)
	var body := Rect2(r.position + Vector2(0, 15), r.size - Vector2(0, 15))
	Look.slab(Look.TAG, 3, 6, 0, 0, 3).draw(ci, body)
	var label := Rect2(body.position + Vector2(8, 10), Vector2(body.size.x * (0.52 if sticker != "" else 1.0) - 16, body.size.y - 20))
	on.draw_style_box(RetroScreen.box(Look.PAPER, INK, 2, 4), label)
	on.draw_string(Fonts.bold(), Vector2(label.position.x, label.get_center().y + 13), "%s-%d" % [letter, int(f["digit"])], HORIZONTAL_ALIGNMENT_CENTER, label.size.x, 36 if label.size.x > 70 else 30, INK)
	if sticker != "":
		var c := Vector2(body.position.x + body.size.x * 0.75, body.get_center().y)
		var s := minf(body.size.x * 0.20, body.size.y * 0.36)
		on.draw_circle(c, s * 1.22, INK)
		on.draw_circle(c, s * 1.22 - 2.5, Color.WHITE)
		symbol(on, c, s * 0.85, sticker)


const SKIN: Array[Color] = [Color(0.93, 0.55, 0.70), Color(0.95, 0.82, 0.35), Color(0.42, 0.68, 0.90)]  # TestGame.COLORS


## A dish with something in it. `t`: seconds, for the bubbles and the smoke. `skin`: 0 still, 1 bubbles, 2 smoke.
static func dish(on: CanvasItem, c: Vector2, r: float, color: int, skin: int, t: float) -> void:
	on.draw_colored_polygon(_oval(c + Vector2(0, r * 0.10), r * 1.06, r * 0.52), INK)
	on.draw_colored_polygon(_oval(c, r, r * 0.46), Color(0.90, 0.95, 0.97))
	on.draw_colored_polygon(_oval(c, r * 0.80, r * 0.33), SKIN[color].darkened(0.25))
	on.draw_colored_polygon(_oval(c + Vector2(0, -r * 0.04), r * 0.76, r * 0.29), SKIN[color])
	for i: int in 7 if skin > 0 else 0:
		var at := fmod(t * 0.55 + i * 0.37, 1.0)
		var x := sin(i * 2.4) * r * 0.55
		if skin == 1:
			var b := Vector2(c.x + x, c.y - r * 0.02 - at * r * 0.42)
			on.draw_circle(b, r * (0.06 + 0.06 * at), SKIN[color].lightened(0.35))
			on.draw_arc(b, r * (0.06 + 0.06 * at), 0, TAU, 18, INK, 2.0, true)
		else:
			on.draw_circle(Vector2(c.x + x * 0.7 + sin(t * 2.0 + i) * 6.0, c.y - at * r * 1.15), r * (0.09 + 0.15 * at), Color(0.35, 0.35, 0.38, 0.55 * (1.0 - at)))


## One piece of something that went through the shredder, the right way up. Every rip looks the same on purpose.
static func ripped(on: CanvasItem, r: Rect2, thing: String, p: Dictionary) -> void:
	var base: Color = {"LETTER": Look.PAPER, "RECEIPT": Color(0.95, 0.96, 0.97), "T-SHIRT": Color(0.66, 0.82, 0.86)}[thing]
	var pts := PackedVector2Array()
	var teeth := 7
	for i: int in teeth + 1:
		pts.append(Vector2(r.position.x + (0.0 if i % 2 == 0 else 6.0), lerpf(r.position.y, r.end.y, i / float(teeth))))
	for i: int in range(teeth, -1, -1):
		pts.append(Vector2(r.end.x - (6.0 if i % 2 == 0 else 0.0), lerpf(r.position.y, r.end.y, i / float(teeth))))
	on.draw_colored_polygon(pts, base)
	var faint := base.darkened(0.16)
	var inside := r.grow_individual(-8, -4, -8, -4)
	match int(p["paper"]):
		1:
			for x: int in int(inside.size.x / 13.0):
				on.draw_rect(Rect2(inside.position.x + x * 13.0, inside.position.y, 6, inside.size.y), faint)
		2:
			for y: int in int(inside.size.y / 13.0):
				for x: int in int(inside.size.x / 13.0):
					on.draw_circle(inside.position + Vector2(x * 13.0 + 7, y * 13.0 + 7), 2.8, faint)
	if p["ring"]:
		on.draw_arc(r.position + Vector2(r.size.x * 0.52, r.size.y * 0.76), minf(r.size.x, r.size.y) * 0.19, 0, TAU, 32, Color(0.45, 0.26, 0.12, 0.85), 5.0, true)
	var size := int(clampf(r.size.x * 0.17, 15, 26))
	for y: float in [0.26, 0.92]:  # says nothing, but shows which way is up
		on.draw_string(Fonts.hand(), Vector2(r.position.x + 8, r.position.y + r.size.y * y), {"LETTER": "blah blah", "RECEIPT": "9.99 7.77", "T-SHIRT": "GO TEAM"}[thing], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16, size, INK)
	var s := minf(r.size.x * 0.20, r.size.y * 0.17)
	symbol(on, Vector2(r.position.x + s + 8, r.position.y + r.size.y * 0.50), s, str(p["left"]))
	symbol(on, Vector2(r.end.x - s - 8, r.position.y + r.size.y * 0.50), s, str(p["right"]))
	if p["clip"]:
		var c := Vector2(r.position.x + r.size.x * 0.5, r.position.y + 4)
		on.draw_style_box(RetroScreen.box(Color.TRANSPARENT, INK, 3, 7), Rect2(c - Vector2(9, 12), Vector2(18, 38)))
		on.draw_style_box(RetroScreen.box(Color.TRANSPARENT, Look.RED, 3, 5), Rect2(c - Vector2(5, 7), Vector2(10, 26)))
	pts.append(pts[0])
	on.draw_polyline(pts, INK, 3.0, true)


## A bottle off the shelf, its symbol on the label. `gone`: already poured.
static func bottle(on: CanvasItem, r: Rect2, what: String, tint: float, gone: bool) -> void:
	var c := Color.from_hsv(tint, 0.45, 0.92)
	var body := Rect2(r.position + Vector2(0, r.size.y * 0.26), Vector2(r.size.x, r.size.y * 0.74))
	var neck := Rect2(r.position + Vector2(r.size.x * 0.33, r.size.y * 0.07), Vector2(r.size.x * 0.34, r.size.y * 0.24))
	on.draw_style_box(RetroScreen.box(Color(0.93, 0.96, 0.97), INK, 4, 6), neck)
	on.draw_style_box(RetroScreen.box(Color(0.93, 0.96, 0.97), INK, 4, 18), body)
	if not gone:
		on.draw_style_box(RetroScreen.box(c, c, 0, 14), Rect2(body.position + Vector2(5, body.size.y * 0.18), body.size - Vector2(10, body.size.y * 0.18 + 5)))
	on.draw_style_box(RetroScreen.box(Color(0.55, 0.38, 0.24), INK, 3, 4), Rect2(neck.position - Vector2(3, r.size.y * 0.07), Vector2(neck.size.x + 6, r.size.y * 0.10)))
	var label := Rect2(body.position + Vector2(8, body.size.y * 0.24), Vector2(body.size.x - 16, body.size.y * 0.54))
	on.draw_style_box(RetroScreen.box(Look.PAPER, INK, 3, 4), label)
	symbol(on, label.get_center(), minf(label.size.x, label.size.y) * 0.38, what)


## The thing they pour into: ROUND, POINTY or SQUARE FLASK. `fill` 0 to 1.
static func flask(on: CanvasItem, r: Rect2, which: String, fill: float, c: Color) -> void:
	var glass := Color(0.90, 0.95, 0.97)
	var mid := r.position.x + r.size.x / 2
	var top := r.position.y
	var low := r.end.y
	var neck := r.size.x * 0.13
	var pts := PackedVector2Array()
	match which.get_slice(" ", 0):
		"ROUND":
			for i: int in 33:
				var a := lerpf(-PI / 2 + 0.30, PI * 1.5 - 0.30, i / 32.0)
				pts.append(Vector2(mid + cos(a) * r.size.x * 0.46, low - r.size.x * 0.46 + sin(a) * r.size.x * 0.46))
		"POINTY":
			pts = PackedVector2Array([Vector2(mid + neck, top + r.size.y * 0.32), Vector2(r.end.x, low), Vector2(r.position.x, low), Vector2(mid - neck, top + r.size.y * 0.32)])
		_:
			pts = PackedVector2Array([Vector2(mid + neck, top + r.size.y * 0.40), Vector2(r.end.x - 8, top + r.size.y * 0.40), Vector2(r.end.x - 8, low), Vector2(r.position.x + 8, low), Vector2(r.position.x + 8, top + r.size.y * 0.40), Vector2(mid - neck, top + r.size.y * 0.40)])
	pts.append(Vector2(mid - neck, top))
	pts.append(Vector2(mid + neck, top))
	on.draw_colored_polygon(pts, glass)
	if fill > 0.0:
		var level := PackedVector2Array([Vector2(r.position.x - 5, low - r.size.y * 0.62 * fill), Vector2(r.end.x + 5, low - r.size.y * 0.62 * fill), Vector2(r.end.x + 5, low + 5), Vector2(r.position.x - 5, low + 5)])
		for part: PackedVector2Array in Geometry2D.intersect_polygons(pts, level):
			on.draw_colored_polygon(part, c)
	pts.append(pts[0])
	on.draw_polyline(pts, INK, 5.0, true)


# --- D1, D2 ------------------------------------------------------------------------------------

## How somebody sounds on the phone: a mouth and what comes out. 0 sniffing, 1 shouting, 2 whispering.
static func sound(on: CanvasItem, c: Vector2, r: float, which: int) -> void:
	on.draw_circle(c, r, INK)
	on.draw_circle(c, r * 0.90, Color(0.98, 0.80, 0.62))
	var eye := Vector2(r * 0.34, -r * 0.22)
	match which:
		0:
			for s: float in [-1.0, 1.0]:
				on.draw_arc(c + eye * Vector2(s, 1), r * 0.18, 0.2, PI - 0.2, 10, INK, r * 0.10, true)
			on.draw_circle(c + Vector2(r * 0.46, r * 0.22), r * 0.17, Color(0.36, 0.66, 0.95))
			on.draw_arc(c + Vector2(0, r * 0.66), r * 0.26, PI + 0.3, TAU - 0.3, 10, INK, r * 0.10, true)
		1:
			for s: float in [-1.0, 1.0]:
				on.draw_line(c + Vector2(s * r * 0.56, -r * 0.48), c + Vector2(s * r * 0.18, -r * 0.22), INK, r * 0.12, true)
			on.draw_circle(c + Vector2(0, r * 0.32), r * 0.36, INK)
			on.draw_circle(c + Vector2(0, r * 0.44), r * 0.18, Look.RED)
		_:
			for s: float in [-1.0, 1.0]:
				on.draw_circle(c + eye * Vector2(s, 1), r * 0.12, INK)
			on.draw_circle(c + Vector2(0, r * 0.34), r * 0.12, INK)
			on.draw_line(c + Vector2(0, r * 0.14), c + Vector2(0, r * 0.86), INK, r * 0.30, true)
			on.draw_line(c + Vector2(0, r * 0.18), c + Vector2(0, r * 0.84), Color(0.98, 0.80, 0.62), r * 0.18, true)


## Where things stand in TapeGame's rooms, as shares of the picture.
const PLACES: Dictionary = {
	"HOUSE": {"CLOCK": Rect2(0.44, 0.06, 0.15, 0.24), "PICTURE": Rect2(0.19, 0.12, 0.17, 0.28), "LAMP": Rect2(0.03, 0.42, 0.16, 0.34), "FLOWERS": Rect2(0.33, 0.37, 0.15, 0.28),
		"MUGS": Rect2(0.52, 0.45, 0.18, 0.19), "DOOR": Rect2(0.79, 0.17, 0.18, 0.56), "BOX": Rect2(0.20, 0.74, 0.17, 0.22), "CAT": Rect2(0.44, 0.72, 0.16, 0.24), "PIZZA": Rect2(0.66, 0.77, 0.18, 0.18)},
	"OFFICE": {"DOOR": Rect2(0.03, 0.17, 0.18, 0.56), "CLOCK": Rect2(0.28, 0.06, 0.15, 0.24), "PICTURE": Rect2(0.56, 0.08, 0.17, 0.28), "LAMP": Rect2(0.33, 0.33, 0.16, 0.32),
		"MUGS": Rect2(0.52, 0.45, 0.18, 0.19), "BIN": Rect2(0.80, 0.50, 0.16, 0.28), "BOX": Rect2(0.70, 0.77, 0.17, 0.20), "CAT": Rect2(0.45, 0.72, 0.16, 0.24), "PIZZA": Rect2(0.22, 0.78, 0.18, 0.18)},
	"BACKYARD": {"DOOR": Rect2(0.04, 0.16, 0.18, 0.56), "SOCKS": Rect2(0.40, 0.14, 0.26, 0.24), "LAMP": Rect2(0.24, 0.42, 0.15, 0.32), "GNOMES": Rect2(0.43, 0.49, 0.22, 0.26),
		"FLOWERS": Rect2(0.68, 0.46, 0.14, 0.28), "BIN": Rect2(0.83, 0.47, 0.15, 0.28), "BOX": Rect2(0.13, 0.77, 0.17, 0.20), "CAT": Rect2(0.40, 0.76, 0.15, 0.22), "PIZZA": Rect2(0.66, 0.79, 0.18, 0.17)},
}


static func room(on: CanvasItem, r: Rect2, which: String) -> void:
	var out := which == "BACKYARD"
	var floor_y := r.position.y + r.size.y * 0.68
	on.draw_rect(r, {"HOUSE": Color(0.86, 0.74, 0.55), "OFFICE": Color(0.62, 0.74, 0.76), "BACKYARD": Color(0.60, 0.82, 0.95)}[which])
	on.draw_rect(Rect2(r.position.x, floor_y, r.size.x, r.end.y - floor_y), {"HOUSE": Color(0.62, 0.36, 0.25), "OFFICE": Color(0.42, 0.45, 0.50), "BACKYARD": Color(0.47, 0.70, 0.33)}[which])
	if out:
		for i: int in 14:  # a fence, and a washing line
			on.draw_rect(Rect2(r.position.x + i * r.size.x / 14.0 + 2, floor_y - r.size.y * 0.24, r.size.x / 14.0 - 4, r.size.y * 0.24), Color(0.80, 0.62, 0.42))
		on.draw_line(r.position + Vector2(r.size.x * 0.24, r.size.y * 0.15), r.position + Vector2(r.size.x * 0.97, r.size.y * 0.15), INK, 3.0)
		return
	for i: int in 9:
		on.draw_rect(Rect2(r.position.x + i * r.size.x / 9.0, r.position.y, r.size.x / 22.0, floor_y - r.position.y), Color(1, 1, 1, 0.10))
	on.draw_line(Vector2(r.position.x, floor_y), Vector2(r.end.x, floor_y), INK, 4.0)
	var top := Rect2(r.position + r.size * Vector2(0.29, 0.64), r.size * Vector2(0.44, 0.05))  # the table
	for x: float in [top.position.x + 14, top.end.x - 26]:
		on.draw_rect(Rect2(x, top.end.y, 12, r.size.y * 0.13), Color(0.30, 0.19, 0.13))
	on.draw_style_box(RetroScreen.box(Color(0.45, 0.29, 0.19), INK, 3, 4), top)


## Room for three on the tape. A picture in the manual only has to fit what is on it.
static func _side_by_side(r: Rect2, state: int) -> float:
	return 3.0 if r.size.x > r.size.y * 1.05 else maxf(1.3, state + 1.0)


## One thing in one of its three states (TapeGame.STATES).
static func thing(on: CanvasItem, r: Rect2, what: String, state: int) -> void:
	var c := r.get_center()
	var k := minf(r.size.x, r.size.y)
	var ink := maxf(2.0, k * 0.045)
	match what:
		"CLOCK":
			on.draw_circle(c, k * 0.48, INK)
			on.draw_circle(c, k * 0.42, Color.WHITE)
			for i: int in 12:
				var d := Vector2.from_angle(i * TAU / 12)
				on.draw_line(c + d * k * 0.34, c + d * k * 0.40, INK, ink * (1.0 if i % 3 == 0 else 0.5))
			on.draw_line(c, c + Vector2.from_angle([0.0, PI / 2, PI][state]) * k * 0.22, INK, ink * 1.7, true)
			on.draw_line(c, c + Vector2(0, -k * 0.32), INK, ink, true)
			on.draw_circle(c, ink, Look.RED)
		"PICTURE":
			on.draw_set_transform(c, [0.0, 0.42, PI][state])
			var f := Rect2(-k * 0.46, -k * 0.38, k * 0.92, k * 0.76)
			on.draw_style_box(RetroScreen.box(Color(0.72, 0.89, 0.98), Color(0.80, 0.56, 0.16), int(maxf(3, k * 0.09)), 2), f)
			on.draw_circle(Vector2(k * 0.20, -k * 0.14), k * 0.09, Look.GOLD)
			on.draw_colored_polygon(PackedVector2Array([Vector2(-k * 0.36, k * 0.27), Vector2(-k * 0.10, -k * 0.12), Vector2(k * 0.08, k * 0.10), Vector2(k * 0.18, 0), Vector2(k * 0.36, k * 0.27)]), Color(0.30, 0.56, 0.30))
			on.draw_set_transform(Vector2.ZERO)
		"LAMP":
			var foot := Vector2(c.x, r.end.y - k * 0.04)
			if state == 0:
				on.draw_circle(foot + Vector2(0, -k * 0.66), k * 0.50, Color(1.0, 0.95, 0.55, 0.45))
			if state == 2:
				on.draw_set_transform(Vector2(c.x - k * 0.40, r.end.y - k * 0.20), PI / 2)
			else:
				on.draw_set_transform(foot)
			on.draw_line(Vector2.ZERO, Vector2(0, -k * 0.56), INK, ink * 2.0, true)
			on.draw_rect(Rect2(-k * 0.20, -k * 0.07, k * 0.40, k * 0.09), INK)
			var shade := PackedVector2Array([Vector2(-k * 0.17, -k * 0.92), Vector2(k * 0.17, -k * 0.92), Vector2(k * 0.32, -k * 0.50), Vector2(-k * 0.32, -k * 0.50)])
			_fill(on, shade, Color(1.0, 0.93, 0.42) if state == 0 else Color(0.55, 0.42, 0.52), ink)
			on.draw_set_transform(Vector2.ZERO)
		"FLOWERS":
			var pot := Vector2(c.x, r.end.y)
			for i: int in state + 1:
				var head := pot + Vector2((i - state / 2.0) * k * 0.32, -k * (0.86 if i % 2 == 0 else 0.72))
				on.draw_line(pot + Vector2(0, -k * 0.30), head, Color(0.24, 0.50, 0.22), ink * 1.4, true)
				for a: int in 5:
					on.draw_circle(head + Vector2.from_angle(a * TAU / 5 - PI / 2) * k * 0.10, k * 0.085, Color(0.92, 0.30, 0.42))
				on.draw_circle(head, k * 0.07, Look.GOLD)
			_fill(on, PackedVector2Array([pot + Vector2(-k * 0.22, -k * 0.36), pot + Vector2(k * 0.22, -k * 0.36), pot + Vector2(k * 0.15, 0), pot + Vector2(-k * 0.15, 0)]), Color(0.78, 0.42, 0.25), ink)
		"DOOR":
			if r.size.y < r.size.x * 1.2:  # a small square picture in the manual
				r = Rect2(c - Vector2(k * 0.26, k * 0.5), Vector2(k * 0.52, k))
			on.draw_rect(r.grow(ink), INK)
			on.draw_rect(r, Color(0.08, 0.07, 0.10))
			var w: float = r.size.x * [1.0, 0.68, 0.24][state]
			var slope: float = r.size.y * [0.0, 0.05, 0.10][state]
			_fill(on, PackedVector2Array([r.position, r.position + Vector2(w, slope), r.position + Vector2(w, r.size.y - slope), r.position + Vector2(0, r.size.y)]), Color(0.70, 0.30, 0.24), ink)
			on.draw_circle(r.position + Vector2(w * 0.82, r.size.y * 0.52), maxf(2.0, r.size.x * 0.06), Look.GOLD)
		"MUGS":
			var m := minf(r.size.x / _side_by_side(r, state), r.size.y * 0.9)
			for i: int in state + 1:
				var at := Vector2(c.x + (i - state / 2.0) * m - m * 0.36, r.end.y - m * 0.78)
				on.draw_arc(at + Vector2(m * 0.62, m * 0.40), m * 0.20, -PI / 2, PI / 2, 10, INK, ink * 1.3, true)
				on.draw_style_box(RetroScreen.box([Look.RED, Look.BLUE, Look.GREEN][i], INK, int(maxf(2, ink * 0.8)), 3), Rect2(at, Vector2(m * 0.62, m * 0.78)))
		"BIN":
			on.draw_set_transform(Vector2(c.x, r.end.y) if state < 2 else Vector2(c.x - k * 0.42, r.end.y - k * 0.26), 0.0 if state < 2 else PI / 2)
			if state > 0:
				for i: int in 4:
					on.draw_circle(Vector2((i - 1.5) * k * 0.15, -k * (0.80 if i % 2 == 0 else 0.88)), k * 0.12, INK)
					on.draw_circle(Vector2((i - 1.5) * k * 0.15, -k * (0.80 if i % 2 == 0 else 0.88)), k * 0.09, Color.WHITE)
			_fill(on, PackedVector2Array([Vector2(-k * 0.32, -k * 0.74), Vector2(k * 0.32, -k * 0.74), Vector2(k * 0.24, 0), Vector2(-k * 0.24, 0)]), Color(0.55, 0.60, 0.64), ink)
			for i: int in 3:
				on.draw_line(Vector2((i - 1) * k * 0.15, -k * 0.62), Vector2((i - 1) * k * 0.12, -k * 0.10), INK, ink * 0.7, true)
			on.draw_set_transform(Vector2.ZERO)
		"GNOMES":
			var m := minf(r.size.x / _side_by_side(r, state), r.size.y * 0.62)
			for i: int in state + 1:
				var at := Vector2(c.x + (i - state / 2.0) * m, r.end.y)
				_fill(on, PackedVector2Array([at + Vector2(-m * 0.30, 0), at + Vector2(-m * 0.22, -m * 0.62), at + Vector2(m * 0.22, -m * 0.62), at + Vector2(m * 0.30, 0)]), Look.BLUE, ink)
				on.draw_circle(at + Vector2(0, -m * 0.70), m * 0.24, INK)
				on.draw_circle(at + Vector2(0, -m * 0.70), m * 0.19, Color(0.98, 0.80, 0.62))
				_fill(on, PackedVector2Array([at + Vector2(-m * 0.22, -m * 0.62), at + Vector2(m * 0.22, -m * 0.62), at + Vector2(0, -m * 0.22)]), Color.WHITE, ink * 0.8)
				_fill(on, PackedVector2Array([at + Vector2(-m * 0.28, -m * 0.80), at + Vector2(m * 0.28, -m * 0.80), at + Vector2(0, -m * 1.50)]), Look.RED, ink)
		"SOCKS":
			var m := minf(r.size.x / _side_by_side(r, state), r.size.y)
			for i: int in state + 1:
				var at := Vector2(c.x + (i - state / 2.0) * m - m * 0.24, r.position.y + r.size.y * 0.04)
				_fill(on, PackedVector2Array([at, at + Vector2(m * 0.34, 0), at + Vector2(m * 0.34, m * 0.52), at + Vector2(m * 0.66, m * 0.66), at + Vector2(m * 0.62, m * 0.88), at + Vector2(0, m * 0.82)]), [Look.RED, Look.GOLD, Look.GREEN][i], ink)
				on.draw_line(at + Vector2(0, m * 0.16), at + Vector2(m * 0.34, m * 0.16), Color.WHITE, ink * 1.4)
		"BOX":
			on.draw_style_box(RetroScreen.box(Color(0.80, 0.60, 0.38), INK, int(ink), 2), Rect2(r.position + Vector2(0, r.size.y * 0.2), r.size * Vector2(1, 0.8)))
			on.draw_rect(Rect2(c.x - k * 0.10, r.position.y + r.size.y * 0.2 + ink, k * 0.20, r.size.y * 0.8 - ink * 2), Color(0.93, 0.80, 0.58))
		"CAT":
			var at := Vector2(c.x, r.end.y)
			on.draw_arc(at + Vector2(k * 0.34, -k * 0.24), k * 0.22, -PI / 2, PI / 2, 12, INK, ink * 2.4, true)
			on.draw_colored_polygon(_oval(at + Vector2(0, -k * 0.28), k * 0.32, k * 0.30), Color(0.24, 0.23, 0.27))
			for s: float in [-1.0, 1.0]:
				on.draw_colored_polygon(PackedVector2Array([at + Vector2(s * k * 0.24, -k * 0.66), at + Vector2(s * k * 0.22, -k * 0.96), at + Vector2(s * k * 0.02, -k * 0.80)]), Color(0.24, 0.23, 0.27))
			on.draw_circle(at + Vector2(0, -k * 0.66), k * 0.24, Color(0.24, 0.23, 0.27))
			for s: float in [-1.0, 1.0]:
				on.draw_circle(at + Vector2(s * k * 0.10, -k * 0.68), k * 0.055, Color(0.75, 0.95, 0.40))
		"PIZZA":
			on.draw_style_box(RetroScreen.box(Color(0.92, 0.88, 0.80), INK, int(ink), 3), r)
			_fill(on, PackedVector2Array([c + Vector2(-k * 0.40, -k * 0.30), c + Vector2(k * 0.40, -k * 0.30), c + Vector2(0, k * 0.40)]), Color(0.98, 0.78, 0.32), ink)
			for d: Vector2 in [Vector2(-0.16, -0.12), Vector2(0.15, -0.14), Vector2(0.0, 0.12)]:
				on.draw_circle(c + d * k, k * 0.08, Look.RED)


## D3: a van, a suitcase or a toolbox with everything a witness could say about it (FitsGame).
static func fit(on: CanvasItem, r: Rect2, what: String, x: Dictionary) -> void:
	var paint: Color = [Color(0.86, 0.28, 0.24), Color(0.30, 0.52, 0.85), Color(0.97, 0.78, 0.24)][int(x["color"])]
	var wide := minf(r.size.x * 0.92, r.size.y * 1.75)
	var b := Rect2(r.get_center().x - wide / 2, r.end.y - wide * 0.52, wide, wide * 0.42)  # the body
	var ink := maxf(2.0, wide * 0.014)
	var n := int(x["many"])
	var box := func(at: Rect2, c: Color, round_px: float) -> void: on.draw_style_box(RetroScreen.box(c, INK, int(ceilf(ink)), int(round_px)), at)
	match what:
		"van":
			if x["top"] == 1:
				for i: int in 3:
					box.call(Rect2(b.position.x + wide * (0.10 + i * 0.24), b.position.y - wide * 0.07, wide * 0.035, wide * 0.08), INK, 1)
				box.call(Rect2(b.position.x + wide * 0.06, b.position.y - wide * 0.095, wide * 0.60, wide * 0.04), Color(0.62, 0.62, 0.65), 2)
			_fill(on, PackedVector2Array([b.position, b.position + Vector2(wide * 0.74, 0), b.position + Vector2(wide * 0.88, wide * 0.19), b.position + Vector2(wide, wide * 0.23), b.end, Vector2(b.position.x, b.end.y)]), paint, ink)
			_fill(on, PackedVector2Array([b.position + Vector2(wide * 0.66, wide * 0.05), b.position + Vector2(wide * 0.73, wide * 0.05), b.position + Vector2(wide * 0.83, wide * 0.19), b.position + Vector2(wide * 0.66, wide * 0.19)]), Color(0.75, 0.90, 0.96), ink)
			for i: int in n:
				var d := Rect2(b.position.x + wide * (0.63 - (i + 1) * 0.135), b.position.y + wide * 0.05, wide * 0.115, wide * 0.31)
				box.call(d, paint.lightened(0.16), 3)
				on.draw_circle(d.position + d.size * Vector2(0.80, 0.55), ink * 1.4, INK)
			for u: float in [0.20, 0.80]:
				on.draw_circle(Vector2(b.position.x + wide * u, b.end.y), wide * 0.085, INK)
				on.draw_circle(Vector2(b.position.x + wide * u, b.end.y), wide * 0.040, Color(0.75, 0.75, 0.77))
		"case":
			on.draw_arc(Vector2(b.get_center().x, b.position.y), wide * 0.10, PI, TAU, 16, INK, ink * 3.4, true)
			if x["top"] == 1:
				var h := Vector2(b.position.x + wide * 0.25, b.position.y)
				box.call(Rect2(h + Vector2(-wide * 0.15, -wide * 0.03), Vector2(wide * 0.30, wide * 0.035)), Color(0.30, 0.24, 0.22), 4)
				box.call(Rect2(h + Vector2(-wide * 0.085, -wide * 0.14), Vector2(wide * 0.17, wide * 0.12)), Color(0.30, 0.24, 0.22), 6)
			box.call(b, paint, wide * 0.05)
			for i: int in n:
				var at := b.position + Vector2(wide * (0.5 + (i - (n - 1) / 2.0) * 0.20) - wide * 0.03, 0)
				box.call(Rect2(at, Vector2(wide * 0.06, b.size.y)), Color(0.42, 0.27, 0.18), 1)
				box.call(Rect2(at + Vector2(-wide * 0.012, wide * 0.05), Vector2(wide * 0.084, wide * 0.07)), Look.GOLD, 2)
		_:
			on.draw_arc(Vector2(b.get_center().x, b.position.y), wide * 0.16, PI, TAU, 18, INK, ink * 3.4, true)
			if x["top"] == 1:
				box.call(Rect2(b.position.x + wide * 0.52, b.position.y - wide * 0.06, wide * 0.32, wide * 0.045), Color(0.75, 0.52, 0.30), 2)
				box.call(Rect2(b.position.x + wide * 0.82, b.position.y - wide * 0.125, wide * 0.07, wide * 0.13), Color(0.55, 0.57, 0.60), 2)
			box.call(b, paint, 5)
			for i: int in n:
				var tall := b.size.y * 0.80 / 3.0
				var d := Rect2(b.position.x + wide * 0.30, b.position.y + b.size.y * 0.10 + i * tall, wide * 0.40, tall * 0.86)
				box.call(d, paint.lightened(0.18), 2)
				box.call(Rect2(d.get_center() - Vector2(wide * 0.05, wide * 0.012), Vector2(wide * 0.10, wide * 0.026)), INK, 1)
	if int(x["sticker"]) >= 0:
		var at: Vector2 = b.position + b.size * (Vector2(0.115, 0.28) if what == "van" else Vector2(0.86, 0.30))
		on.draw_circle(at, wide * 0.068, INK)
		on.draw_circle(at, wide * 0.060, Color.WHITE)
		symbol(on, at, wide * 0.044, FitsGame.PICTURES[int(x["sticker"])])
	if int(x["dent"]) >= 0:  # a dent with a plaster on it
		var at := b.position + b.size * Vector2(0.09 if x["dent"] == 0 else (0.95 if what == "van" else 0.91), 0.80)
		on.draw_circle(at, wide * 0.055, paint.darkened(0.45))
		on.draw_set_transform(at, 0.7)
		for turn: float in [0.0, PI / 2]:
			on.draw_set_transform(at, 0.7 + turn)
			box.call(Rect2(-wide * 0.055, -wide * 0.017, wide * 0.11, wide * 0.034), Color(0.98, 0.84, 0.68), 3)
		on.draw_set_transform(Vector2.ZERO)


## D5: what a nervous suspect does, around a head at (0, 0) that is 74 by 88 (BoardPiece._face). `big` is how much of it.
static func nerve(on: CanvasItem, what: String, t: float, big: float) -> void:
	match what:
		"SWEATING":
			for i: int in 4:
				var at: Vector2 = [Vector2(-60, -52), Vector2(-88, 4), Vector2(58, -58), Vector2(90, -6)][i]
				at.y += fmod(t * 34.0 + i * 11.0, 34.0)
				var k := 11.0 * big
				_fill(on, PackedVector2Array([at + Vector2(0, -k * 1.7), at + Vector2(k * 0.75, -k * 0.2), at + Vector2(k * 0.6, k * 0.7), at + Vector2(0, k), at + Vector2(-k * 0.6, k * 0.7), at + Vector2(-k * 0.75, -k * 0.2)]), Color(0.45, 0.78, 0.98), 4.0)
		"HUMMING":
			for i: int in 3:
				var at: Vector2 = [Vector2(100, 34), Vector2(128, -20), Vector2(98, -72)][i] + Vector2(0, sin(t * 5.0 + i * 2.0) * 6.0)
				var k := 11.0 * big
				on.draw_circle(at, k, INK)
				on.draw_line(at + Vector2(k * 0.8, 0), at + Vector2(k * 0.8, -k * 3.2), INK, 5.0, true)
				on.draw_line(at + Vector2(k * 0.8, -k * 3.2), at + Vector2(k * 2.2, -k * 2.4), INK, 7.0, true)
		"BLUSHING":
			for s: float in [-1.0, 1.0]:
				on.draw_circle(Vector2(42 * s, 24), 21.0 * big, Color(0.93, 0.25, 0.24, 0.72))
		"SHAKING":
			for s: float in [-1.0, 1.0]:
				for i: int in 2:
					var c := Vector2((52 + i * 20) * s, sin(t * 40.0) * 3.0)
					on.draw_arc(c, 58, (0.0 if s > 0 else PI) - 0.55 * big, (0.0 if s > 0 else PI) + 0.55 * big, 10, INK, 7.0, true)
		"GULPING":
			var y := 78.0 + fmod(t, 1.0) * 14.0
			_fill(on, _round(Vector2(0, y), 14.0 * big, 12.0 * big), Color(0.98, 0.93, 0.85), 5.0)
			on.draw_string(Fonts.bold(), Vector2(46, 92), "GULP", HORIZONTAL_ALIGNMENT_LEFT, -1, int(40 * big), INK)
		"TAPPING":
			for i: int in 4:
				var up := maxf(0.0, sin(t * 9.0 - i * 0.8)) * 14.0
				on.draw_style_box(RetroScreen.box(Color(0.98, 0.88, 0.76), INK, 4, 9), Rect2(-126 + i * 21.0 * big, 104 - up, 20 * big, 46))
			on.draw_string(Fonts.bold(), Vector2(-132, 92), "TAP TAP", HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * big), INK)


## What they asked for in the interrogation room.
static func cup(on: CanvasItem, r: Rect2, what: String) -> void:
	var w := minf(r.size.x * 0.62, r.size.y * 0.75)
	var c := Vector2(r.get_center().x, r.end.y)
	match what:
		"WATER":
			_fill(on, PackedVector2Array([c + Vector2(-w * 0.42, -w * 1.15), c + Vector2(w * 0.42, -w * 1.15), c + Vector2(w * 0.32, -w * 0.05), c + Vector2(-w * 0.32, -w * 0.05)]), Color(0.92, 0.97, 1.0), 4.0)
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.36, -w * 0.80), c + Vector2(w * 0.36, -w * 0.80), c + Vector2(w * 0.29, -w * 0.09), c + Vector2(-w * 0.29, -w * 0.09)]), Color(0.55, 0.80, 0.95))
		"COFFEE":  # a paper cup with a lid
			_fill(on, PackedVector2Array([c + Vector2(-w * 0.40, -w * 1.05), c + Vector2(w * 0.40, -w * 1.05), c + Vector2(w * 0.28, -w * 0.05), c + Vector2(-w * 0.28, -w * 0.05)]), Color.WHITE, 4.0)
			_fill(on, PackedVector2Array([c + Vector2(-w * 0.38, -w * 0.80), c + Vector2(w * 0.38, -w * 0.80), c + Vector2(w * 0.32, -w * 0.38), c + Vector2(-w * 0.32, -w * 0.38)]), Color(0.60, 0.40, 0.26), 3.0)
			_fill(on, PackedVector2Array([c + Vector2(-w * 0.46, -w * 1.18), c + Vector2(w * 0.46, -w * 1.18), c + Vector2(w * 0.46, -w * 1.04), c + Vector2(-w * 0.46, -w * 1.04)]), Color(0.30, 0.24, 0.22), 3.0)
		_:  # a cup, a saucer and the string of the tea bag
			_fill(on, _round(c + Vector2(0, -w * 0.10), w * 0.72, w * 0.10), Color.WHITE, 4.0)
			on.draw_arc(c + Vector2(w * 0.46, -w * 0.48), w * 0.17, -PI * 0.6, PI * 0.6, 14, INK, w * 0.09, true)
			_fill(on, _round(c + Vector2(0, -w * 0.72), w * 0.48, w * 0.58, 0, PI), Color(0.93, 0.56, 0.42), 4.0)
			on.draw_line(c + Vector2(-w * 0.18, -w * 0.72), c + Vector2(-w * 0.24, -w * 0.46), Color.WHITE, 3.0, true)
			_fill(on, PackedVector2Array([c + Vector2(-w * 0.34, -w * 0.46), c + Vector2(-w * 0.14, -w * 0.46), c + Vector2(-w * 0.14, -w * 0.26), c + Vector2(-w * 0.34, -w * 0.26)]), Color(0.95, 0.90, 0.55), 2.5)


## L4: a judge behind the bench.
static func judge(on: CanvasItem, r: Rect2, look: String) -> void:
	var k := minf(r.size.x / 226.0, r.size.y / 344.0)
	on.draw_set_transform(r.get_center(), 0.0, Vector2(k, k))
	var skin := Color(0.97, 0.80, 0.68)
	var wig := Color(0.95, 0.93, 0.88)
	if look == "A BIG WIG":
		for s: float in [-1.0, 1.0]:
			for i: int in 5:
				_fill(on, _round(Vector2(62 * s, -74 + i * 30.0), 24, 18), wig, 3.5)
	_fill(on, PackedVector2Array([Vector2(-104, 110), Vector2(-84, 30), Vector2(-26, 8), Vector2(26, 8), Vector2(84, 30), Vector2(104, 110)]), Color(0.42, 0.18, 0.22), 4.0)
	_fill(on, PackedVector2Array([Vector2(-20, 12), Vector2(20, 12), Vector2(12, 66), Vector2(-12, 66)]), Color.WHITE, 3.0)
	for s: float in [-1.0, 1.0]:
		_fill(on, _round(Vector2(52 * s, -48), 10, 14), skin, 3.0)
	_fill(on, _round(Vector2(0, -52), 52, 62), skin, 4.0)
	match look:
		"A BIG WIG":
			for i: int in 5:
				_fill(on, _round(Vector2(-48 + i * 24.0, -104 - (8 if i in [1, 2, 3] else 0)), 20, 18), wig, 3.5)
		"A SMALL HAT":
			_fill(on, _round(Vector2(0, -98), 54, 24, PI, TAU), Color(0.45, 0.40, 0.38), 3.0)
			_fill(on, PackedVector2Array([Vector2(-24, -118), Vector2(24, -118), Vector2(20, -152), Vector2(-20, -152)]), INK, 3.0)
			_fill(on, _round(Vector2(0, -117), 38, 7), INK, 3.0)
		_:
			on.draw_arc(Vector2(-16, -84), 20, PI * 1.05, PI * 1.45, 10, Color.WHITE, 5.0, true)
	for s: float in [-1.0, 1.0]:
		on.draw_circle(Vector2(18 * s, -54), 5, INK)
		on.draw_line(Vector2(7 * s, -66), Vector2(31 * s, -74), INK, 6.0, true)
		_pen(on, _round(Vector2(18 * s, -53), 14, 12), 2.5)
	_fill(on, _round(Vector2(0, -36), 9, 12), skin.darkened(0.08), 2.5)
	on.draw_arc(Vector2(0, -2), 16, PI * 1.2, PI * 1.8, 10, INK, 4.0, true)
	_fill(on, PackedVector2Array([Vector2(-113, 96), Vector2(113, 96), Vector2(113, 168), Vector2(-113, 168)]), Color(0.55, 0.36, 0.22), 4.0)
	on.draw_rect(Rect2(-113, 96, 226, 14), Color(0.70, 0.48, 0.30))
	on.draw_set_transform(r.get_center() + Vector2(66, 66) * k, -0.5, Vector2(k, k))
	_fill(on, PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(6, 52), Vector2(-6, 52)]), Color(0.75, 0.52, 0.30), 3.0)
	_fill(on, PackedVector2Array([Vector2(-26, -26), Vector2(26, -26), Vector2(26, 4), Vector2(-26, 4)]), Color(0.62, 0.40, 0.22), 3.0)
	on.draw_set_transform(Vector2.ZERO)


## L5: one thing that happened last night (TimelineGame.WHAT).
static func happened(on: CanvasItem, r: Rect2, what: int) -> void:
	var k := minf(r.size.x, r.size.y) / 100.0
	on.draw_set_transform(r.get_center(), 0.0, Vector2(k, k))
	match what:
		0:  # bell
			on.draw_circle(Vector2(0, 34), 9, INK)
			_fill(on, PackedVector2Array([Vector2(-34, 28), Vector2(-24, 8), Vector2(-22, -16), Vector2(-10, -34), Vector2(10, -34), Vector2(22, -16), Vector2(24, 8), Vector2(34, 28)]), Look.GOLD, 4.0)
			for s: float in [-1.0, 1.0]:
				on.draw_arc(Vector2(26 * s, -18), 18, -0.7 if s > 0 else PI - 0.7, 0.7 if s > 0 else PI + 0.7, 10, INK, 4.0, true)
		1:  # dog
			_fill(on, _round(Vector2(0, 0), 30, 32), Color(0.80, 0.58, 0.36), 4.0)
			for s: float in [-1.0, 1.0]:
				_fill(on, _oval(Vector2(30 * s, -8), 10, 24, -0.25 * s), Color(0.50, 0.32, 0.20), 3.5)
				on.draw_circle(Vector2(11 * s, -8), 4.5, INK)
			_fill(on, _round(Vector2(0, 16), 17, 14), Color(0.96, 0.86, 0.70), 3.0)
			on.draw_circle(Vector2(0, 8), 6, INK)
			on.draw_arc(Vector2(0, 14), 9, 0.3, PI - 0.3, 10, INK, 3.0, true)
		2:  # a light bulb, off
			_fill(on, _round(Vector2(0, -10), 28, 30), Color(0.62, 0.62, 0.66), 4.0)
			_fill(on, PackedVector2Array([Vector2(-13, 18), Vector2(13, 18), Vector2(10, 40), Vector2(-10, 40)]), Color(0.42, 0.42, 0.46), 3.5)
			on.draw_polyline(PackedVector2Array([Vector2(-10, 14), Vector2(-8, -10), Vector2(0, -2), Vector2(8, -10), Vector2(10, 14)]), INK, 3.0, true)
			on.draw_line(Vector2(-40, 34), Vector2(40, -42), Look.RED, 7.0, true)
		3:  # car
			_fill(on, PackedVector2Array([Vector2(-44, 20), Vector2(-44, 0), Vector2(-26, -4), Vector2(-14, -24), Vector2(16, -24), Vector2(28, -4), Vector2(44, 2), Vector2(44, 20)]), Color(0.36, 0.60, 0.82), 4.0)
			_fill(on, PackedVector2Array([Vector2(-18, -4), Vector2(-10, -18), Vector2(12, -18), Vector2(20, -4)]), Color(0.86, 0.94, 0.98), 3.0)
			for s: float in [-1.0, 1.0]:
				_fill(on, _round(Vector2(24 * s, 22), 10, 10), Color(0.30, 0.28, 0.28), 3.5)
				on.draw_line(Vector2(20 * s, -34), Vector2(32 * s, -44), Look.RED, 5.0, true)
			on.draw_line(Vector2(0, -32), Vector2(0, -47), Look.RED, 5.0, true)
		4:  # a bin on its side
			_fill(on, PackedVector2Array([Vector2(-36, 0), Vector2(14, -10), Vector2(14, 34), Vector2(-36, 28)]), Color(0.55, 0.62, 0.62), 4.0)
			for x: float in [-22.0, -8.0]:
				on.draw_line(Vector2(x, 0), Vector2(x, 28), INK, 3.0, true)
			_fill(on, _round(Vector2(14, 12), 8, 23), Color(0.34, 0.36, 0.38), 3.5)
			_fill(on, _oval(Vector2(36, -26), 18, 6, 0.7), Color(0.66, 0.72, 0.72), 3.5)
			_fill(on, _round(Vector2(34, 28), 8, 7), Color(0.62, 0.78, 0.40), 3.0)
		5:  # a note
			on.draw_polyline(PackedVector2Array([Vector2(-16, 26), Vector2(-16, -30), Vector2(26, -38), Vector2(26, 16)]), INK, 7.0, true)
			on.draw_line(Vector2(-16, -20), Vector2(26, -28), INK, 7.0, true)
			_fill(on, _oval(Vector2(-26, 28), 14, 10, -0.3), Color(0.80, 0.50, 0.78), 4.0)
			_fill(on, _oval(Vector2(16, 18), 14, 10, -0.3), Color(0.80, 0.50, 0.78), 4.0)
		6:  # a broken window
			_fill(on, PackedVector2Array([Vector2(-36, -38), Vector2(36, -38), Vector2(36, 38), Vector2(-36, 38)]), Color(0.72, 0.52, 0.34), 4.0)
			on.draw_rect(Rect2(-27, -29, 54, 58), Color(0.74, 0.90, 0.96))
			var star := PackedVector2Array()
			for i: int in 14:
				star.append(Vector2.from_angle(i * TAU / 14) * (24.0 if i % 2 == 0 else 11.0))
			_fill(on, star, Color(0.24, 0.28, 0.36), 3.0)
		7:  # telephone
			_fill(on, PackedVector2Array([Vector2(-32, 34), Vector2(-22, -8), Vector2(22, -8), Vector2(32, 34)]), Look.RED, 4.0)
			_fill(on, _round(Vector2(0, 14), 13, 13), Color.WHITE, 3.0)
			_pen(on, PackedVector2Array([Vector2(-34, -18), Vector2(-20, -30), Vector2(20, -30), Vector2(34, -18)]), 15.0)
			on.draw_polyline(PackedVector2Array([Vector2(-34, -18), Vector2(-20, -30), Vector2(20, -30), Vector2(34, -18)]), Look.RED, 8.0, true)
		8:  # cat
			for s: float in [-1.0, 1.0]:
				_fill(on, PackedVector2Array([Vector2(8 * s, -22), Vector2(32 * s, -42), Vector2(32 * s, -4)]), Color(0.45, 0.42, 0.44), 3.5)
			_fill(on, _round(Vector2(0, 2), 33, 30), Color(0.45, 0.42, 0.44), 4.0)
			for s: float in [-1.0, 1.0]:
				_fill(on, _round(Vector2(13 * s, -6), 8, 9), Look.GOLD, 2.5)
				on.draw_line(Vector2(13 * s, -13), Vector2(13 * s, 1), INK, 3.0, true)
				on.draw_line(Vector2(22 * s, 10), Vector2(44 * s, 6 + 4 * s), INK, 2.5, true)
			_fill(on, _round(Vector2(0, 17), 9, 10), Color(0.90, 0.45, 0.45), 3.0)
		_:  # door
			_fill(on, PackedVector2Array([Vector2(-26, -40), Vector2(26, -40), Vector2(26, 40), Vector2(-26, 40)]), Color(0.62, 0.40, 0.24), 4.0)
			for y: float in [-30.0, 6.0]:
				on.draw_rect(Rect2(-16, y, 32, 26), INK, false, 3.0)
			on.draw_circle(Vector2(18, 0), 4.5, Look.GOLD)
			for i: int in 3:
				on.draw_line(Vector2(34, -20 + i * 18), Vector2(46, -26 + i * 24), INK, 4.0, true)
	on.draw_set_transform(Vector2.ZERO)


## L5: which kind of clock hangs in the room.
static func clock(on: CanvasItem, r: Rect2, which: String) -> void:
	var k := minf(r.size.x / 110.0, r.size.y / 140.0)
	on.draw_set_transform(r.get_center(), 0.0, Vector2(k, k))
	var wood := Color(0.66, 0.44, 0.26)
	var c := Vector2.ZERO
	match which:
		"CUCKOO CLOCK":
			_fill(on, PackedVector2Array([Vector2(-34, -14), Vector2(34, -14), Vector2(34, 40), Vector2(-34, 40)]), wood, 4.0)
			_fill(on, PackedVector2Array([Vector2(-50, -8), Vector2(0, -58), Vector2(50, -8), Vector2(38, -4), Vector2(0, -40), Vector2(-38, -4)]), Color(0.46, 0.62, 0.36), 4.0)
			on.draw_circle(Vector2(0, -20), 9, INK)
			_fill(on, _round(Vector2(4, -20), 7, 6), Look.GOLD, 2.5)
			for s: float in [-1.0, 1.0]:
				on.draw_line(Vector2(12 * s, 42), Vector2(12 * s, 54), INK, 3.0, true)
				_fill(on, _oval(Vector2(12 * s, 59), 5, 8), Color(0.45, 0.32, 0.20), 2.5)
			c = Vector2(0, 14)
		"ALARM CLOCK":
			for s: float in [-1.0, 1.0]:
				on.draw_line(Vector2(24 * s, 40), Vector2(34 * s, 56), INK, 8.0, true)
				_fill(on, _oval(Vector2(26 * s, -38), 18, 12, 0.6 * s), Look.GOLD, 4.0)
			_fill(on, _round(Vector2(0, 8), 44, 44), Look.RED, 4.0)
			c = Vector2(0, 8)
		_:
			_fill(on, PackedVector2Array([Vector2(-30, 66), Vector2(-30, -30), Vector2(30, -30), Vector2(30, 66)]), Color(0.74, 0.70, 0.64), 4.0)
			_fill(on, PackedVector2Array([Vector2(-38, -30), Vector2(0, -68), Vector2(38, -30)]), Color(0.42, 0.50, 0.62), 4.0)
			_fill(on, _round(Vector2(0, 66), 11, 20, PI, TAU), Color(0.42, 0.28, 0.18), 3.5)
			c = Vector2(0, 0)
	var big := 32.0 if which == "ALARM CLOCK" else 22.0
	_fill(on, _round(c, big, big), Color.WHITE, 3.5)
	on.draw_line(c, c + Vector2(0, -big * 0.72), INK, 4.0, true)
	on.draw_line(c, c + Vector2(big * 0.5, big * 0.15), INK, 4.5, true)
	on.draw_set_transform(Vector2.ZERO)


## L6: two people who don't agree.
static func argue(on: CanvasItem, r: Rect2, words: String) -> void:
	var k := minf(r.size.x / 260.0, r.size.y / 150.0)
	on.draw_set_transform(r.get_center(), 0.0, Vector2(k, k))
	for s: float in [-1.0, 1.0]:
		var mouth := Vector2(62 * s, -6)
		_fill(on, PackedVector2Array([mouth + Vector2(-10 * s, 30), mouth + Vector2(34 * s, 72), mouth + Vector2(16 * s, 30)]), Look.GOLD if s < 0 else Color(0.62, 0.80, 0.94), 4.0)
		_fill(on, _round(mouth, 60, 42), Look.GOLD if s < 0 else Color(0.62, 0.80, 0.94), 4.0)
		on.draw_string(Fonts.bold(), mouth + Vector2(-55, 9), words if s < 0 else "NO!", HORIZONTAL_ALIGNMENT_CENTER, 110, 26, INK)
	on.draw_set_transform(Vector2.ZERO)


## P33-26: what a table lies on: the tray, the drawer, the clipboard, the notepad, or beside the phone it is said on.
static func top(on: Control, what: String) -> void:
	var ci := on.get_canvas_item()
	var all := Rect2(Vector2.ZERO, on.size)
	match what:
		"tray":
			Look.slab(Look.GOLD.darkened(0.35), 3, 10, 0, 0, 3).draw(ci, all)
			RetroScreen.box(Color(0.20, 0.32, 0.58), Look.INK, 2, 6).draw(ci, all.grow(-6))
		"drawer":
			Look.slab(Color(0.55, 0.60, 0.66), 3, 8, 0, 0, 3).draw(ci, all)
			RetroScreen.box(Color(0.33, 0.37, 0.42), Look.INK, 2, 4).draw(ci, all.grow(-7))
		"clipboard":
			Look.slab(WOOD.lightened(0.18), 3, 12, 0, 0, 3).draw(ci, all)
			RetroScreen.box(Look.PAPER, Look.INK, 2, 3).draw(ci, Rect2(8, 10, all.size.x - 16, all.size.y - 18))
			RetroScreen.box(Color(0.72, 0.75, 0.80), Look.INK, 3, 6).draw(ci, Rect2(all.size.x / 2 - 80, -8, 160, 26))
			on.draw_circle(Vector2(all.size.x / 2, 3), 6, Look.INK)
		"pad":
			Look.slab(Color(1.0, 0.95, 0.70), 3, 6, 0, 0, 3).draw(ci, all)
			for y: int in range(52, int(all.size.y) - 6, 24):
				on.draw_line(Vector2(5, y), Vector2(all.size.x - 5, y), Color(0.45, 0.62, 0.85, 0.45), 2.0)
			RetroScreen.box(Look.RED, Look.INK, 3, 5).draw(ci, Rect2(0, -4, all.size.x, 12))
		"phone":  # the receiver is off, and lies along the bottom
			Look.slab(Look.CARD, 3, 12, 0, 0, 3).draw(ci, all)
			var y := all.size.y - 52.0
			var cord := PackedVector2Array()
			for i: int in 121:
				cord.append(Vector2(330 + i * 1.7, y + 8 + sin(i * 0.95) * 9.0))
			on.draw_polyline(cord, Look.INK, 5.0, true)
			on.draw_polyline(cord, Color(0.30, 0.31, 0.36), 2.0, true)
			for side: int in 2:
				RetroScreen.box(Look.RED, Look.INK, 3, 14).draw(ci, Rect2(28 + side * 236, y - 22, 66, 56))
				for k: int in 6:
					on.draw_circle(Vector2(48 + side * 236 + (k % 3) * 13, y + 9 + (k / 3) * 12), 3.0, Look.INK)
			RetroScreen.box(Look.RED, Look.INK, 3, 12).draw(ci, Rect2(40, y - 30, 278, 30))
			on.draw_rect(Rect2(52, y - 20, 254, 6), Color(1, 1, 1, 0.25))
			RetroScreen.box(Color(0.30, 0.31, 0.36), Look.INK, 3, 14).draw(ci, Rect2(530, y - 32, 226, 76))
			for k: int in 12:
				RetroScreen.box(Color.WHITE, Look.INK, 2, 4).draw(ci, Rect2(550 + (k % 6) * 32, y - 20 + (k / 6) * 28, 25, 21))
