class_name MiniArt
## Phase 33: the drawings the mini games and the Lead's manual share, so a page always shows what the other side sees.

const INK: Color = Look.INK
const SPILL: Dictionary = {  # what the dirt looks like: [colour, how it lies]
	"coffee": [Color(0.42, 0.25, 0.13), "ring"], "ink": [Color(0.13, 0.17, 0.42), "blot"],
	"flour": [Color(0.97, 0.95, 0.90), "dust"], "soot": [Color(0.16, 0.15, 0.17), "dust"],
	"jam": [Color(0.72, 0.10, 0.18), "seed"], "honey": [Color(0.93, 0.64, 0.14), "drip"],
}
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
