class_name PatternView
extends Control
## P25-03, P25-04: what a lab comparison looks at, drawn from a few numbers (`look`): ridges, tread, weave, scratches,
## bands. The same numbers always draw the same picture, so a sample and its true reference really are the same thing
## and the player can tell by eye. `over` lays a reference on top of the sample, the way a comparison microscope does.

const PAPER: Color = Color(0.975, 0.955, 0.905)
const INK: Color = Color(0.17, 0.15, 0.20)
const OVER: Color = Color(0.90, 0.18, 0.22, 0.72)
const CLOTH: Array[Color] = [Color(0.93, 0.62, 0.62), Color(0.32, 0.46, 0.68), Color(0.35, 0.55, 0.40), Color(0.90, 0.72, 0.32), Color(0.26, 0.25, 0.30), Color(0.92, 0.88, 0.80), Color(0.72, 0.27, 0.27), Color(0.55, 0.42, 0.62)]
const HAIR: Array[Color] = [Color(0.25, 0.18, 0.14), Color(0.86, 0.66, 0.32), Color(0.62, 0.30, 0.16), Color(0.72, 0.72, 0.74), Color(0.85, 0.48, 0.14), Color(0.90, 0.40, 0.60)]

var test: String = "print"
var look: Array = []
var over: Array = []  # a reference laid over it, or []
var framed: bool = true  # a line round it; not for what lies under a lens
var worn: bool = false  # a sample from a crime scene: some of it is missing


static func make(kind: String, numbers: Array, size_px: Vector2, scene: bool = false) -> PatternView:
	var v := PatternView.new()
	v.test = kind
	v.look = numbers
	v.worn = scene
	v.custom_minimum_size = size_px
	v.size = size_px
	v.clip_contents = true
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func lay_over(numbers: Array) -> void:
	over = numbers
	queue_redraw()


func _n(of: Array, i: int, otherwise: int = 0) -> int:
	return int(of[i]) if i < of.size() else otherwise


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var k := minf(size.x, size.y) / 200.0
	draw_set_transform(size / 2, 0.0, Vector2(k, k))  # every picture is drawn in a 200 x 200 square round (0, 0)
	_picture(look, INK, false)
	if not over.is_empty():
		_picture(over, OVER, true)
	draw_set_transform(Vector2.ZERO)
	if worn:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7 + _n(look, 0) * 31 + _n(look, 1)
		for i: int in 4:
			draw_circle(Vector2(rng.randf_range(0.1, 0.9) * size.x, rng.randf_range(0.1, 0.9) * size.y), size.y * rng.randf_range(0.03, 0.075), PAPER)
	if framed:
		draw_rect(Rect2(Vector2.ZERO, size), Look.INK, false, 3.0)


func _picture(l: Array, c: Color, top: bool) -> void:
	match test:
		"print":
			_ridges(l, c)
		"casing":
			_casing(l, c)
		"shoe":
			_tread(l, c)
		"fabric":
			_weave(l, c, top)
		"hair":
			_hair(l, c, top)
		"toolmark":
			_scratches(l, c)
		"blood":
			_wells(l, c, top)
		"dna":
			_bands(l, c)


## look: [0 arch, 1 loop, 2 whorl; lean in degrees; 0-2 how wide the ridges sit; height of a scar, or 0]
func _ridges(l: Array, c: Color) -> void:
	var lean := deg_to_rad(_n(l, 1))
	var gap := 7.5 + _n(l, 2) * 1.8
	for i: int in range(1, int(94.0 / gap)):
		var r := i * gap
		var pts := PackedVector2Array()
		for s: int in 49:
			var a := TAU * s / 48.0
			var p := Vector2(cos(a) * r * 0.74, sin(a) * r)
			match _n(l, 0):
				0:  # arch: hills
					p = Vector2(-70.0 + s * 2.95, -84.0 + r * 1.75 - 34.0 * exp(-pow((s - 24.0) / 9.0, 2.0)))
				1:  # loop: ridges that turn back and leave by the same side
					p = Vector2(-r * 0.62 + s / 12.0 * r * 0.0, 90.0) if s == 0 else Vector2(cos(PI + PI * (s - 1) / 47.0) * r * 0.62, -10.0 + sin(PI + PI * (s - 1) / 47.0) * r * 0.9)
				_:
					p = Vector2(cos(a), sin(a) * 1.25) * (r * 0.70 + a / TAU * gap * 0.70)
			pts.append(p.rotated(lean))
		if _n(l, 0) == 1:
			pts.append(Vector2(r * 0.62, 90.0).rotated(lean))
		var shown := PackedVector2Array()
		for p: Vector2 in pts:
			if (p / Vector2(72, 94)).length() < 1.0:
				shown.append(p)
			else:
				_stroke(shown, c, 3.0)
				shown = PackedVector2Array()
		_stroke(shown, c, 3.0)
	if _n(l, 3) != 0:
		draw_line(Vector2(-60, _n(l, 3)), Vector2(56, _n(l, 3) - 26), PAPER, 7.0)


func _stroke(pts: PackedVector2Array, c: Color, w: float) -> void:
	if pts.size() > 1:
		draw_polyline(pts, c, w, true)


## look: [angle of the breech lines; firing pin 0 round, 1 square, 2 star; how many lines]
func _casing(l: Array, c: Color) -> void:
	draw_arc(Vector2.ZERO, 88, 0, TAU, 64, c, 5.0, true)
	draw_arc(Vector2.ZERO, 76, 0, TAU, 64, c, 2.0, true)
	var n := _n(l, 2, 6)
	var turn := deg_to_rad(_n(l, 0))
	for i: int in n:
		var x := lerpf(-62.0, 62.0, i / maxf(1.0, n - 1.0))
		var h := sqrt(maxf(0.0, 74.0 * 74.0 - x * x))
		if absf(x) < 26.0:
			draw_line(Vector2(x, -h).rotated(turn), Vector2(x, -28).rotated(turn), c, 2.5, true)
			draw_line(Vector2(x, 28).rotated(turn), Vector2(x, h).rotated(turn), c, 2.5, true)
		else:
			draw_line(Vector2(x, -h).rotated(turn), Vector2(x, h).rotated(turn), c, 2.5, true)
	match _n(l, 1):
		0:
			draw_circle(Vector2.ZERO, 17, c)
		1:
			draw_colored_polygon(PackedVector2Array([Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)]), c)
		_:
			var star := PackedVector2Array()
			for i: int in 10:
				star.append(Vector2.from_angle(TAU * i / 10.0 - PI / 2) * (22.0 if i % 2 == 0 else 9.0))
			draw_colored_polygon(star, c)


## look: [sole: 0 bars, 1 waves, 2 dots, 3 diamonds, 4 knitted; heel: 0 round, 1 square; length 0-2]
func _tread(l: Array, c: Color) -> void:
	var long := 78.0 + _n(l, 2) * 8.0
	var sole := PackedVector2Array()
	for i: int in 33:
		var a := TAU * i / 32.0
		var wide := 36.0 if sin(a) < 0 else 27.0
		sole.append(Vector2(cos(a) * wide, sin(a) * long - 2))
	draw_polyline(sole, c, 4.0, true)
	var y := -long + 14.0
	while y < long * 0.42:
		var half := 30.0 * sqrt(maxf(0.0, 1.0 - pow((y + 2) / long, 2.0))) - 2.0
		match _n(l, 0):
			0:
				draw_line(Vector2(-half, y), Vector2(half, y), c, 5.0)
			1:
				var w := PackedVector2Array()
				for i: int in 13:
					w.append(Vector2(lerpf(-half, half, i / 12.0), y + (4.0 if i % 2 == 0 else -4.0)))
				draw_polyline(w, c, 3.5, true)
			2:
				for x: float in [-0.75, -0.25, 0.25, 0.75]:
					draw_circle(Vector2(half * x, y), 3.8, c)
			3:
				for x: float in [-0.6, 0.0, 0.6]:
					var m := Vector2(half * x, y)
					draw_colored_polygon(PackedVector2Array([m + Vector2(0, -6), m + Vector2(6, 0), m + Vector2(0, 6), m + Vector2(-6, 0)]), c)
			_:
				for x: float in [-0.7, -0.25, 0.2, 0.65]:
					var m := Vector2(half * x, y)
					draw_line(m + Vector2(-5, -5), m + Vector2(1, 4), c, 3.5)
					draw_line(m + Vector2(7, -5), m + Vector2(1, 4), c, 3.5)
		y += 13.0
	if _n(l, 1) == 0:
		draw_circle(Vector2(0, long * 0.70), 17, c)
	else:
		draw_rect(Rect2(-17, long * 0.52, 34, 28), c)


## look: [weave: 0 knitted, 1 stripes, 2 check, 3 herringbone; first colour; second colour]
func _weave(l: Array, _c: Color, top: bool) -> void:
	var a := CLOTH[_n(l, 1) % CLOTH.size()]
	var b := CLOTH[_n(l, 2) % CLOTH.size()]
	var from := 0.0 if top else -100.0  # a reference covers the right half: does the pattern carry on?
	var area := Rect2(from, -100, 100.0 - from, 200)
	draw_rect(area, a)
	match _n(l, 0):
		0:
			for j: int in 11:
				for i: int in 13:
					var m := Vector2(-96 + i * 16.0, -92 + j * 18.0)
					if m.x - 6 >= from:
						draw_line(m + Vector2(-6, -7), m + Vector2(0, 6), b, 4.5, true)
						draw_line(m + Vector2(6, -7), m + Vector2(0, 6), b.darkened(0.12), 4.5, true)
		1:
			for i: int in 7:
				draw_rect(Rect2(from, -94 + i * 29.0, area.size.x, 13), b)
		2:
			for i: int in 5:
				var x := -92.0 + i * 40.0
				if x + 17 > from:
					draw_rect(Rect2(maxf(x, from), -100, minf(17, x + 17 - from), 200), Color(b, 0.6))
				draw_rect(Rect2(from, -92 + i * 40.0, area.size.x, 17), Color(b, 0.6))
		_:
			for i: int in 6:
				for j: int in 14:
					var x := -100.0 + i * 34.0
					if x >= from - 1:
						var up := 12.0 if i % 2 == 0 else -12.0
						draw_line(Vector2(x, -96 + j * 15.0 + up / 2), Vector2(x + 34, -96 + j * 15.0 - up / 2), b, 4.0, true)
	if top:
		draw_line(Vector2(0, -100), Vector2(0, 100), OVER, 3.0)


## look: [colour; how curly 0-3; core: 0 none, 1 solid line, 2 dotted; thickness 0-2]
func _hair(l: Array, _c: Color, top: bool) -> void:
	var col := HAIR[_n(l, 0) % HAIR.size()]
	var w := 16.0 + _n(l, 3, 1) * 7.0
	var pts := PackedVector2Array()
	for i: int in 61:
		var x := -100.0 + i * 200.0 / 60.0
		if top and x < 0:
			continue
		pts.append(Vector2(x, sin(i * 0.105 * (1 + _n(l, 1))) * 14.0 * _n(l, 1)))
	draw_polyline(pts, Look.INK, w + 6.0, true)
	draw_polyline(pts, col, w, true)
	match _n(l, 2):
		1:
			draw_polyline(pts, col.darkened(0.55), w * 0.26, true)
		2:
			for i: int in range(1, pts.size(), 4):
				draw_circle(pts[i], w * 0.17, col.darkened(0.55))
	if top:
		draw_line(Vector2(0, -100), Vector2(0, 100), OVER, 3.0)


## look: the gaps between the scratches, left to right
func _scratches(l: Array, c: Color) -> void:
	var total := 0
	for g: Variant in l:
		total += int(g)
	var x := -total / 2.0
	for i: int in l.size() + 1:
		draw_line(Vector2(x - 8, -78 + (i % 3) * 9), Vector2(x + 8, 78 - (i % 2) * 14), c, 4.0 + (i % 2) * 2.5, true)
		if i < l.size():
			x += int(l[i])


## look: [does it clump with A, with B, with D] as 0 or 1
func _wells(l: Array, c: Color, top: bool) -> void:
	var red := Color(0.72, 0.12, 0.14)
	for i: int in 3:
		var at := Vector2(-64 + i * 64, 6)
		if top:
			draw_arc(at, 31, 0, TAU, 40, c, 4.0, true)
			draw_string(Fonts.bold(), at + Vector2(-9, 62), "✔" if _n(l, i) == _n(look, i) else "✘", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c)
			continue
		draw_circle(at, 28, Color.WHITE)
		draw_arc(at, 28, 0, TAU, 40, Look.INK, 3.0, true)
		if _n(l, i) == 1:  # clumped: spots
			for j: int in 9:
				draw_circle(at + Vector2.from_angle(j * 2.4) * (4.0 + j * 2.1), 4.6, red)
		else:
			draw_circle(at, 21, red)
		draw_string(Fonts.bold(), at + Vector2(-7, -38), "ABD"[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Look.INK)


## look: where the bands sit, 0 to 100
func _bands(l: Array, c: Color) -> void:
	for g: Variant in l:
		var y := -86.0 + int(g) * 1.72
		draw_rect(Rect2(-46, y - 4, 92, 8 if int(g) % 2 == 0 else 5), c)
	for x: float in [-58.0, 58.0]:
		draw_line(Vector2(x, -96), Vector2(x, 96), Color(c, 0.35), 2.0)
