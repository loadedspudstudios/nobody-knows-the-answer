class_name SceneArt
## P30-03: the picture on a case file's cover, "the scene". It shows only what the title already says: the pumpkin, the
## penguin, the empty spotlight. Never a clue. Drawn in a 200 x 200 square, keyed by case number.

const DARK: Color = Color(0.13, 0.12, 0.17)

static var _ci: RID
static var _to: Transform2D


static func paint(on: CanvasItem, r: Rect2, number: String) -> void:
	_ci = on.get_canvas_item()
	var k := minf(r.size.x, r.size.y) / 200.0
	_to = Transform2D(0.0, Vector2(k, k), 0.0, r.get_center() - Vector2(100, 100) * k)
	match number:
		"001":
			_back(r, Color(0.98, 0.80, 0.52), Color(0.62, 0.42, 0.24))
			_block(18, 148, 164, 22, Color(0.55, 0.34, 0.20))  # the empty plinth's rosette sits beside the prize
			for x: float in [-46.0, 46.0, -24.0, 24.0, 0.0]:
				_oval(100 + x, 106, 40, 46, Color(0.93, 0.50, 0.13).darkened(0.10 if absf(x) > 30 else 0.0))
			_poly([[92, 66], [90, 40], [106, 34], [112, 42], [104, 46], [108, 66]], Color(0.36, 0.52, 0.22))
			_rosette(156, 132, Color(0.20, 0.42, 0.78))
		"002":
			_back(r, Color(0.66, 0.74, 0.80), Color(0.36, 0.42, 0.50))
			_block(66, 14, 68, 70, Color(0.97, 0.95, 0.90))
			for i: int in 3:
				_block(76, 28 + i * 14, 48, 5, Color(0.55, 0.55, 0.60), 2)
			_block(36, 74, 128, 40, Color(0.24, 0.26, 0.33), 10)
			_block(52, 88, 96, 7, DARK, 3)
			for i: int in 8:
				_block(54 + i * 12, 112, 7, 44 + (i * 17) % 26, Color(0.97, 0.95, 0.90), 2)
			_oval(150, 102, 5, 5, Color(0.40, 0.90, 0.45))
		"003":
			_back(r, Color(0.96, 0.70, 0.45), Color(0.24, 0.40, 0.60))
			_oval(150, 60, 24, 24, Color(1.0, 0.90, 0.60))
			_poly([[22, 116], [178, 116], [152, 152], [44, 152]], Color(0.97, 0.95, 0.92))
			_block(62, 92, 74, 24, Color(0.97, 0.95, 0.92), 6)
			for i: int in 3:
				_oval(78 + i * 20, 104, 6, 6, Color(0.24, 0.42, 0.62))
			_block(94, 34, 5, 60, Color(0.45, 0.30, 0.20), 2)
			_block(70, 74, 42, 6, DARK, 3)  # a top hat, nobody under it
			_block(78, 48, 26, 28, DARK, 4)
			_block(78, 66, 26, 6, Look.RED, 1)
			_block(0, 150, 200, 50, Color(0.18, 0.36, 0.58), 1)
		"004":
			_back(r, Color(0.42, 0.18, 0.46), Color(0.16, 0.08, 0.22))
			for i: int in 6:
				_oval(24 + i * 31, 28 + (i * 37) % 34, 6, 6, [Look.GOLD, Color(0.95, 0.40, 0.55), Color(0.40, 0.80, 0.90)][i % 3])
			_microphone(100, 40, -0.35)
		"005":
			_back(r, Color(0.20, 0.26, 0.46), Color(0.10, 0.12, 0.24))
			_poly([[106, 58], [200, 22], [200, 84]], Color(1.0, 0.92, 0.55, 0.65))
			_poly([[94, 58], [0, 30], [0, 78]], Color(1.0, 0.92, 0.55, 0.35))
			_poly([[78, 76], [122, 76], [134, 172], [66, 172]], Color(0.96, 0.94, 0.90))
			_poly([[75, 100], [125, 100], [128, 124], [72, 124]], Look.RED)
			_poly([[69, 148], [131, 148], [134, 172], [66, 172]], Look.RED)
			_block(80, 44, 40, 30, Color(1.0, 0.88, 0.45), 4)
			_poly([[74, 46], [126, 46], [100, 20]], Look.RED)
			_block(70, 72, 60, 8, DARK, 3)
			_oval(100, 188, 92, 24, Color(0.24, 0.26, 0.30))
		"006":
			_back(r, Color(0.98, 0.83, 0.62), Color(0.80, 0.55, 0.36))
			_oval(100, 162, 74, 18, Color(0.55, 0.24, 0.24))
			_oval(100, 156, 58, 12, Color(0.80, 0.42, 0.38))
			_cat(100, 96)
		"007":
			_back(r, Color(0.36, 0.42, 0.62), Color(0.18, 0.20, 0.34))
			_poly([[70, 0], [130, 0], [176, 168], [24, 168]], Color(1.0, 0.95, 0.75, 0.20))
			_block(48, 142, 104, 40, Color(0.68, 0.16, 0.22), 10)
			_oval(100, 144, 48, 12, Color(0.82, 0.24, 0.30))
			_oval(100, 104, 38, 38, Look.GOLD.darkened(0.2))
			_oval(100, 102, 31, 31, Look.GOLD.lightened(0.15))
			for p: Vector2 in [Vector2(90, 92), Vector2(110, 92), Vector2(90, 112), Vector2(110, 112)]:
				_oval(p.x, p.y, 5, 5, Color(0.45, 0.28, 0.10))
		"008":
			_back(r, Color(0.62, 0.84, 0.95), Color(0.30, 0.55, 0.74))
			_oval(100, 178, 84, 20, Color(0.94, 0.97, 1.0))
			_oval(80, 170, 17, 8, Look.ORANGE)
			_oval(120, 170, 17, 8, Look.ORANGE)
			_poly([[56, 88], [34, 134], [44, 142], [66, 112]], DARK)
			_poly([[144, 88], [166, 134], [156, 142], [134, 112]], DARK)
			_oval(100, 118, 48, 52, DARK.lightened(0.05))
			_oval(100, 128, 34, 41, Color(0.98, 0.97, 0.94))
			_oval(100, 62, 36, 35, DARK.lightened(0.05))
			_oval(86, 68, 17, 19, Color(0.98, 0.97, 0.94))
			_oval(114, 68, 17, 19, Color(0.98, 0.97, 0.94))
			for x: float in [88.0, 112.0]:
				_oval(x, 64, 5.5, 6.5, DARK)
				_oval(x + 1.5, 61.5, 2, 2, Color.WHITE)
			_poly([[90, 74], [110, 74], [100, 88]], Look.ORANGE)
		"009":
			_back(r, Color(0.98, 0.76, 0.48), Color(0.70, 0.34, 0.18))
			_block(66, 74, 68, 108, Look.RED, 18)
			_poly([[70, 84], [130, 84], [114, 50], [86, 50]], Look.RED)
			_block(82, 22, 36, 32, Color(0.96, 0.92, 0.84), 6)
			_block(66, 104, 68, 50, Color(0.98, 0.93, 0.82), 2)
			_oval(100, 122, 13, 10, DARK)  # shh: a keyhole
			_poly([[95, 124], [105, 124], [110, 146], [90, 146]], DARK)
		"010":
			_back(r, Color(0.20, 0.24, 0.44), Color(0.10, 0.11, 0.24))
			_poly([[84, 0], [116, 0], [160, 168], [40, 168]], Color(0.95, 0.97, 1.0, 0.38))
			_oval(100, 168, 60, 14, Color(0.80, 0.84, 0.95))
			for x: float in [0.0, 182.0]:
				_block(x, 0, 18, 200, Color(0.62, 0.12, 0.18), 3)
			_block(97, 86, 6, 80, DARK, 2)
			_oval(100, 168, 22, 6, DARK)
			_oval(100, 74, 11, 14, Color(0.50, 0.52, 0.60))
			_block(94, 84, 12, 14, DARK, 3)
		"011":
			_back(r, Color(0.66, 0.85, 0.95), Color(0.80, 0.90, 0.70))
			_poly([[0, 96], [200, 168], [200, 200], [0, 200]], Color(0.46, 0.68, 0.32))  # the hill, and the cheese on its way
			_oval(112, 92, 42, 42, Color(0.93, 0.68, 0.20))
			_oval(106, 88, 34, 35, Color(0.99, 0.84, 0.42))
			for h: Vector3 in [Vector3(94, 74, 7), Vector3(118, 86, 9), Vector3(98, 104, 6), Vector3(120, 108, 4)]:
				_oval(h.x, h.y, h.z, h.z, Color(0.86, 0.62, 0.20))
			for i: int in 3:
				_block(20 + i * 6, 58 + i * 16, 34, 5, Color(1, 1, 1, 0.85), 2)
		"012":
			_back(r, Color(0.96, 0.66, 0.70), Color(0.62, 0.26, 0.40))
			for b: Array in [[62.0, 82.0, Look.GOLD, "1"], [134.0, 70.0, Color(0.36, 0.66, 0.86), "1"], [104.0, 136.0, Color(0.52, 0.76, 0.46), ""]]:
				_oval(b[0], b[1], 34, 34, b[2])
				_oval(b[0], b[1], 21, 21, Color(0.99, 0.97, 0.93))
				if b[3] == "1":
					_block(b[0] - 3, b[1] - 12, 6, 24, DARK, 2)
			_poly([[104, 124], [112, 140], [96, 140]], Color(0.40, 0.66, 0.90))  # the third ball has sprung a leak
			_oval(104, 141, 8, 7, Color(0.40, 0.66, 0.90))
		"013":
			_back(r, Color(0.70, 0.86, 0.94), Color(0.40, 0.62, 0.34))
			_oval(100, 178, 84, 16, Color(0.34, 0.56, 0.30))
			_poly([[62, 172], [138, 172], [126, 118], [74, 118]], Color(0.32, 0.33, 0.38))
			_oval(100, 118, 27, 9, DARK)  # a badger suit with nobody in the neck
			_oval(142, 74, 32, 28, Color(0.97, 0.96, 0.93))
			for x: float in [128.0, 156.0]:
				_oval(x, 72, 8, 22, DARK)
				_oval(x, 74, 3, 3, Color.WHITE)
			_oval(142, 98, 7, 5, DARK)
		"014":
			_back(r, Color(0.98, 0.84, 0.86), Color(0.86, 0.60, 0.64))
			_poly([[92, 146], [108, 146], [114, 178], [86, 178]], Color(0.86, 0.92, 0.96))
			_oval(100, 178, 44, 9, Color(0.86, 0.92, 0.96))
			_poly([[34, 70], [166, 70], [142, 140], [58, 140]], Color(0.72, 0.16, 0.26))
			_poly([[34, 70], [166, 70], [159, 92], [41, 92]], Color(0.99, 0.95, 0.88))
			_poly([[41, 92], [159, 92], [151, 114], [49, 114]], Color(0.98, 0.80, 0.34))
			_oval(100, 68, 66, 16, Color(1.0, 0.98, 0.94))
			_oval(100, 58, 26, 11, Color(0.94, 0.90, 0.84))  # and the dent somebody left in it
			_oval(148, 54, 8, 8, Look.RED)
		"015":
			_back(r, Color(0.98, 0.80, 0.56), Color(0.56, 0.50, 0.54))
			_block(24, 56, 152, 106, Look.RED, 12)
			for y: float in [66.0, 108.0]:
				for i: int in 4:
					_block(34 + i * 35, y, 28, 24, Color(0.74, 0.88, 0.94), 4)
			_block(24, 97, 152, 6, Color(0.99, 0.94, 0.82), 1)
			_block(74, 36, 52, 24, DARK, 4)
			_block(86, 42, 5, 12, Look.GOLD, 1)
			_block(98, 42, 14, 4, Look.GOLD, 1)
			_block(98, 50, 14, 4, Look.GOLD, 1)
			for x: float in [58.0, 142.0]:
				_oval(x, 162, 17, 17, DARK)
				_oval(x, 162, 7, 7, Color(0.78, 0.78, 0.82))
		"016":
			_back(r, Color(0.30, 0.34, 0.52), Color(0.14, 0.15, 0.28))
			_block(0, 156, 200, 7, Color(0.72, 0.72, 0.78), 2)
			for i: int in 8:
				_block(6 + i * 25, 163, 14, 8, Color(0.46, 0.30, 0.20), 2)
			_block(40, 92, 88, 40, Color(0.24, 0.50, 0.36), 14)
			_block(116, 66, 46, 68, Color(0.20, 0.42, 0.30), 6)
			_block(126, 76, 26, 24, Color(1.0, 0.88, 0.50), 3)
			_block(54, 64, 17, 32, DARK, 3)
			_block(48, 58, 29, 10, Look.GOLD, 3)
			for x: float in [58.0, 94.0, 140.0]:
				_oval(x, 142, 16, 16, Look.RED)
				_oval(x, 142, 6, 6, Look.GOLD)
			for p: Vector3 in [Vector3(66, 42, 9), Vector3(82, 28, 13), Vector3(106, 18, 16)]:
				_oval(p.x, p.y, p.z, p.z * 0.8, Color(0.90, 0.90, 0.95, 0.85))
		"017":
			_back(r, Color(0.80, 0.78, 0.74), Color(0.46, 0.44, 0.48))
			_block(36, 26, 128, 152, Color(0.97, 0.95, 0.90), 4)
			_block(48, 38, 104, 20, DARK, 2)  # the front page, and nobody's picture on it
			_block(48, 68, 56, 62, Color(0.74, 0.74, 0.76), 2)
			_oval(76, 90, 14, 15, Color(0.97, 0.95, 0.90))
			_poly([[54, 130], [98, 130], [92, 108], [60, 108]], Color(0.97, 0.95, 0.90))
			for i: int in 5:
				_block(112, 70 + i * 12, 40, 5, Color(0.58, 0.58, 0.62), 1)
			for i: int in 3:
				_block(48, 140 + i * 11, 104, 5, Color(0.58, 0.58, 0.62), 1)
		"018":
			_back(r, Color(0.52, 0.44, 0.62), Color(0.26, 0.20, 0.36))
			_block(44, 24, 112, 154, Color(0.60, 0.38, 0.24), 6)
			_block(54, 34, 44, 134, Color(0.72, 0.48, 0.30), 4)
			_block(102, 34, 44, 134, DARK, 4)  # one door open, and it's dark in there
			_oval(116, 84, 7, 9, Color.WHITE)
			_oval(133, 84, 7, 9, Color.WHITE)
			_oval(118, 86, 3, 4, DARK)
			_oval(135, 86, 3, 4, DARK)
			_oval(91, 102, 4, 4, Look.GOLD)
		_:
			_back(r, Color(0.86, 0.80, 0.70), Color(0.56, 0.48, 0.42))
			_oval(88, 86, 42, 42, DARK)
			_oval(88, 86, 32, 32, Color(0.80, 0.92, 0.96))
			_poly([[114, 118], [124, 108], [168, 152], [156, 164]], Color(0.50, 0.30, 0.18))


static func _back(r: Rect2, top: Color, bottom: Color) -> void:
	Look.gradient(_ci, r, 3.0, top, bottom)


static func _shade(pts: PackedVector2Array, c: Color) -> void:
	var lo := INF
	var hi := -INF
	for p: Vector2 in pts:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var cols := PackedColorArray()
	for p: Vector2 in pts:
		cols.append(c.lightened(0.16).lerp(c.darkened(0.20), (p.y - lo) / maxf(1.0, hi - lo)))
	RenderingServer.canvas_item_add_polygon(_ci, _to * pts, cols)
	var ring := _to * pts
	ring.append(ring[0])
	var edge := PackedColorArray()
	edge.resize(ring.size())
	edge.fill(Color(c.darkened(0.35), c.a * 0.8))
	RenderingServer.canvas_item_add_polyline(_ci, ring, edge, 1.4, true)


static func _oval(x: float, y: float, rx: float, ry: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in 28:
		pts.append(Vector2(x, y) + Vector2.from_angle(TAU * i / 28.0) * Vector2(rx, ry))
	_shade(pts, c)


static func _poly(at: Array, c: Color) -> void:
	var pts := PackedVector2Array()
	for p: Array in at:
		pts.append(Vector2(p[0], p[1]))
	_shade(pts, c)


static func _block(x: float, y: float, w: float, h: float, c: Color, rad: float = 5.0) -> void:
	var pts := PackedVector2Array()
	for k: int in 4:
		var mid := Vector2(x + w - rad if k in [0, 3] else x + rad, y + rad if k in [0, 1] else y + h - rad)
		for i: int in 5:
			pts.append(mid + Vector2.from_angle(-PI / 2 * (k + i / 4.0)) * rad)
	_shade(pts, c)


static func _rosette(x: float, y: float, c: Color) -> void:
	_poly([[x - 12, y], [x - 16, y + 40], [x - 2, y + 32]], c.darkened(0.2))
	_poly([[x + 12, y], [x + 16, y + 40], [x + 2, y + 32]], c.darkened(0.2))
	_oval(x, y, 20, 20, c)
	_oval(x, y, 11, 11, Color(0.98, 0.95, 0.88))


static func _microphone(x: float, y: float, tilt: float) -> void:
	var was := _to
	_to = _to * Transform2D(tilt, Vector2(x, y + 60)) * Transform2D(0.0, Vector2(-x, -y - 60))
	_poly([[x - 13, y + 40], [x + 13, y + 40], [x + 8, y + 128], [x - 8, y + 128]], DARK)
	_oval(x, y + 20, 28, 30, Color(0.74, 0.76, 0.82))
	_block(x - 24, y + 30, 48, 12, Look.GOLD, 5)
	_to = was


static func _cat(x: float, y: float) -> void:
	var c := Color(0.42, 0.40, 0.46)
	_oval(x, y + 44, 38, 30, c)
	for s: float in [-1.0, 1.0]:
		_poly([[x + 40 * s, y - 16], [x + 36 * s, y - 56], [x + 8 * s, y - 32]], c)
	_oval(x, y - 2, 44, 38, c)
	for s: float in [-1.0, 1.0]:
		_oval(x + 17 * s, y - 6, 10, 11, Color(0.72, 0.88, 0.36))
		_oval(x + 17 * s, y - 6, 3.5, 9, DARK)
	_poly([[x - 6, y + 10], [x + 6, y + 10], [x, y + 17]], Color(0.95, 0.60, 0.62))
