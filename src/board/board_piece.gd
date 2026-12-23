class_name BoardPiece
extends Control
## P29-13: what a printed item turns into when it is pinned: one object you can name from across the room, a few big
## words and one short fact (case data `pin`). The full page is still behind R. Everything is lit from above and has one
## dark outline and rounded corners, like every other screen (Look).

const SIZE: Vector2 = Vector2(420, 480)
const BOX: Rect2 = Rect2(14, 12, 384, 448)  # the piece itself; the rest is room for its shadow
const INK: Color = Look.INK
const CARD: Color = Look.CARD
const NEWSPRINT: Color = Color(0.90, 0.885, 0.83)
const LINE: float = 5.0
const SKIN: Array[Color] = [Color(0.96, 0.78, 0.64), Color(0.93, 0.72, 0.56), Color(0.80, 0.58, 0.42), Color(0.50, 0.33, 0.24)]
const HAIR: Dictionary = {"brown": Color(0.42, 0.26, 0.16), "red": Color(0.75, 0.33, 0.16), "black": Color(0.15, 0.13, 0.16),
	"grey": Color(0.66, 0.66, 0.68), "blond": Color(0.93, 0.76, 0.36)}
const FACE_PARTS: Dictionary = {"hair": ["bald", "short", "bob", "curly", "long", "spiky", "slick", "bun"], "hair_color": ["brown", "red", "black", "grey", "blond"],
	"hat": ["none", "none", "cap", "straw", "beanie"], "face": ["none", "none", "walrus", "goatee"], "glasses": ["none", "none", "shades", "round"],
	"top": ["blue", "navy", "coral", "mint", "mustard", "steel"]}

static var _cutouts: Dictionary = {}  # prop name -> Texture2D (null while it is being taken)

var piece: String = "quote"
var big: String = ""
var fact: String = ""
var who: String = ""  # quotes: whose words
var prop: Texture2D = null
var mug: Dictionary = {}
var no: String = ""  # P24-01: "#14", on a tag in the colour of the department it came from
var from: Array = []
var time: String = ""  # stills: burned into the picture
var title: String = ""
var ring: bool = false  # P26-05: somebody put a red ring round the thing that matters
var ticks: Array = []  # P26-06: the three things that fit
var ends: Array = []  # P26-08: the two things that clash


## The object, words and picture for a pinned sheet's data. Sheets without `pin` data (theories, selfies, interview
## transcripts) fall back to their title.
static func describe(d: Dictionary) -> Dictionary:
	var pin: Dictionary = d.get("pin", {})
	var kind := str(d.get("kind", ""))
	var title := str(d.get("title", ""))
	var out := {"piece": str(pin.get("piece", "")), "big": str(pin.get("big", "")), "fact": str(pin.get("fact", "")), "prop": str(pin.get("prop", "")), "who": ""}
	if kind == "mugshot":
		out["piece"] = "mug"
	elif kind == "theory":
		out = {"piece": "theory", "big": str(d.get("text", "")), "fact": "", "prop": "", "who": ""}
	elif out["piece"] == "":
		out["piece"] = {"statement": "quote", "print": "print", "map": "map", "photo": "photo", "log": "slip", "email": "slip"}.get(kind, "news")
	out["piece"] = EvidenceType.PIECE.get(EvidenceType.of_sheet(d), out["piece"])  # P24-02
	if out["big"] == "":
		out["big"] = title.trim_prefix("SUSPECT: ")
	if out["piece"] == "quote":
		out["who"] = title.get_slice(": ", title.get_slice_count(": ") - 1).get_slice(",", 0).get_slice(" (", 0)
	return out


static func build(d: Dictionary) -> BoardPiece:
	var b := BoardPiece.new()
	b.size = SIZE
	b.custom_minimum_size = SIZE
	var w := describe(d)
	b.piece = w["piece"]
	b.big = w["big"]
	b.fact = w["fact"]
	b.who = w["who"]
	b.prop = _cutouts.get(w["prop"])
	b.mug = d.get("mug", {})
	b.no = EvidenceType.number(d)
	b.from = (d.get("label", {}) as Dictionary).get("from", [])
	b.time = str(d.get("stamp", ""))
	b.title = str(d.get("title", ""))
	var pin: Dictionary = d.get("pin", {})
	b.ring = pin.get("ring", false)
	b.ticks = pin.get("ticks", [])
	b.ends = pin.get("ends", [])
	if b.piece in ["mug", "chance"] and b.mug.is_empty():
		b.mug = random_face(b.big)
	var frame: Dictionary = (d.get("pin", {}) as Dictionary).get("frame", {})
	if b.piece == "still" and not frame.is_empty():  # P25-06: the frame itself, with the number tag back on top
		b.add_child(CctvFeed.framed(frame, Rect2(33, 31, 346, 276)))
		var tag := BoardPiece.new()
		tag.size = SIZE
		tag.piece = "tag"
		tag.no = b.no
		tag.from = b.from
		b.add_child(tag)
	return b


## Somebody's face, always the same one for the same name.
static func random_face(seed_text: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_text.hash()
	var out := {"skin": rng.randi_range(0, SKIN.size() - 1)}
	for part: String in FACE_PARTS:
		var list: Array = FACE_PARTS[part]
		out[part] = list[rng.randi_range(0, list.size() - 1)]
	return out


## The piece as a texture with a see-through background (null when headless).
static func render(host: Node, d: Dictionary) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var want := str(describe(d)["prop"])
	if want != "":
		await _cut_out(host, want)
		if not is_instance_valid(host) or not host.is_inside_tree():
			return null
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE)
	vp.transparent_bg = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.add_child(build(d))
	host.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return null
	return _keep(vp, vp)


## A model on its own, with nothing behind it. Each one is taken once per session.
static func _cut_out(host: Node, prop_name: String) -> void:
	while _cutouts.has(prop_name) and _cutouts[prop_name] == null:
		await host.get_tree().process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():
			return
	if _cutouts.has(prop_name) or not prop_name.begins_with("PROP_") or not prop_name.is_valid_filename() \
			or not ResourceLoader.exists("res://assets/models/props/%s.glb" % prop_name):
		return
	_cutouts[prop_name] = null
	var v := EvidenceView.make(prop_name, Vector2(240, 190), false)
	v.visible = false
	v._vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.get_tree().root.add_child(v)
	for i: int in 3:
		await RenderingServer.frame_post_draw
	var tex := _keep(v._vp, v)
	if tex:
		_cutouts[prop_name] = tex
	else:
		_cutouts.erase(prop_name)


static func _keep(vp: SubViewport, done_with: Node) -> Texture2D:
	var img := vp.get_texture().get_image()
	done_with.queue_free()
	if img == null or img.is_empty():
		return null
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# --- drawing -------------------------------------------------------------------------------------

func _draw() -> void:
	match piece:
		"mug":
			_mugshot()
		"bag":
			_bag()
		"print":
			_fingerprint()
		"photo":
			_photo()
		"news":
			_news()
		"slip":
			_slip()
		"map":
			_map()
		"theory":
			_theory()
		"still":
			_still()
		"lab":
			_lab()
		"bank":
			_bank()
		"phone":
			_phone()
		"strip":
			_strip()
		"ident":
			_ident()
		"clash":
			_clash()
		"chance":
			_opportunity()
		"tag":
			pass
		_:
			_quote()
	if no != "":
		_number()


## P24-01: the evidence number, on a tag hanging over the top left corner.
func _number() -> void:
	var w := maxf(92.0, Fonts.bold().get_string_size(no, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x + 26.0)
	var r := Rect2(2, 2, w, 60)
	draw_colored_polygon(_rect(Rect2(r.position + Vector2(4, 6), r.size), 12), Color(0.12, 0.07, 0.03, 0.30))
	draw_colored_polygon(_rect(r, 12), EvidenceType.color(from[0]) if not from.is_empty() else CARD)
	if from.size() > 1:  # two departments, two colours
		var half := Rect2(r.get_center().x, r.position.y, w / 2, r.size.y)
		draw_colored_polygon(_rect(half, 12), EvidenceType.color(from[1]))
		draw_rect(Rect2(half.position, Vector2(14, half.size.y)), EvidenceType.color(from[1]))
	_outline(_rect(r, 12), 4.0)
	_words(no, Fonts.bold(), r.grow(-3), 50, INK, 1)


## A cut-out shape: soft shadow, a lit face, dark outline.
func _shape(pts: PackedVector2Array, color: Color) -> void:
	var under := PackedVector2Array()
	for p: Vector2 in pts:
		under.append(p + Vector2(8, 11))
	draw_colored_polygon(under, Color(0.12, 0.07, 0.03, 0.30))
	_tint(pts, color)
	_outline(pts)


## A face lit from above: a little lighter at the top, a little darker at the bottom.
func _tint(pts: PackedVector2Array, color: Color, much: float = 0.09) -> void:
	var lo := INF
	var hi := -INF
	for p: Vector2 in pts:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var cols := PackedColorArray()
	for p: Vector2 in pts:
		cols.append(color.lightened(much).lerp(color.darkened(much), (p.y - lo) / maxf(1.0, hi - lo)))
	draw_polygon(pts, cols)


func _outline(pts: PackedVector2Array, width: float = LINE) -> void:
	var ring := pts.duplicate()
	ring.append(pts[0])
	ring.append(pts[1])
	draw_polyline(ring, INK, width, true)


static func _rect(r: Rect2, corner: float = 18.0) -> PackedVector2Array:
	var rad := minf(corner, minf(r.size.x, r.size.y) * 0.25)
	var pts := PackedVector2Array()
	for k: int in 4:
		var c := Vector2(r.position.x + rad if k in [0, 3] else r.end.x - rad, r.position.y + rad if k < 2 else r.end.y - rad)
		for i: int in 6:
			pts.append(c + Vector2.from_angle(PI + PI / 2 * (k + i / 5.0)) * rad)
	return pts


static func _oval(c: Vector2, rx: float, ry: float, from: float = 0.0, to: float = TAU) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in 28:
		var a := lerpf(from, to, i / (28.0 if is_equal_approx(to - from, TAU) else 27.0))
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Words as big as they fit in a box, on one to `rows` lines.
func _words(text: String, font: Font, box: Rect2, most: int, color: Color = INK, rows: int = 2) -> void:
	if text == "":
		return
	var pt := most
	var lines: PackedStringArray = []
	while pt > 16:
		lines = _wrap(text, font, pt, box.size.x)
		if lines.size() <= rows and lines.size() * font.get_height(pt) * 0.86 <= box.size.y and not Array(lines).any(func(l: String) -> bool:
				return font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > box.size.x):
			break
		pt -= 2
	var step := font.get_height(pt) * 0.86
	var y := box.position.y + (box.size.y - step * lines.size()) / 2 + step * 0.5 + (font.get_ascent(pt) - font.get_descent(pt)) / 2
	for l: String in lines:
		draw_string(font, Vector2(box.position.x, y), l, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, pt, color)
		y += step


static func _wrap(text: String, font: Font, pt: int, width: float) -> PackedStringArray:
	var out: PackedStringArray = []
	var row := ""
	for w: String in text.split(" ", false):
		var longer := w if row == "" else row + " " + w
		if row != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > width:
			out.append(row)
			row = w
		else:
			row = longer
	out.append(row)
	if out.size() != 2:
		return out
	# Two lines: break after a comma if there is one, otherwise where the halves are most alike.
	var words := text.split(" ", false)
	var best := INF
	for i: int in range(1, words.size()):
		var a := " ".join(words.slice(0, i))
		var b := " ".join(words.slice(i))
		var wide := maxf(font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x, font.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x)
		var cost := wide - (width if a.ends_with(",") else 0.0)
		if wide <= width and cost < best:
			best = cost
			out = PackedStringArray([a, b])
	return out


func _picture(r: Rect2) -> void:
	if prop == null:
		return
	var ts := prop.get_size()
	var k := minf(r.size.x / ts.x, r.size.y / ts.y)
	draw_texture_rect(prop, Rect2(r.get_center() - ts * k / 2, ts * k), false)


# --- the objects ---------------------------------------------------------------------------------

## Something somebody said: a speech bubble with their name on it.
func _quote() -> void:
	var r := Rect2(BOX.position + Vector2(0, 14), Vector2(BOX.size.x, 372))
	var pts := _rect(r)
	for p: Vector2 in [Vector2(96, r.end.y), Vector2(92, 456), Vector2(170, r.end.y)]:  # the tail, between the bottom corners
		pts.insert(18, p)
	_shape(pts, CARD)
	var band := Rect2(r.position, Vector2(r.size.x, 78))
	Look.gradient(get_canvas_item(), band, 18, Look.BLUE.lightened(0.18), Look.BLUE)
	draw_line(Vector2(band.position.x, band.end.y), band.end, INK, LINE * 0.7)
	_outline(pts)
	_words(who.to_upper(), Fonts.bold(), band.grow_individual(-16, -20, -16, -4), 42, Color.WHITE, 1)
	_words("“%s”" % big, Fonts.bold(), Rect2(30, 110, 352, 178), 84, INK, 3)
	_words(fact, Fonts.hand(), Rect2(30, 296, 352, 90), 42, PaperKit.STAMP_RED)


## A sealed evidence baggie with the thing itself inside.
func _bag() -> void:
	var r := BOX
	var pts := _rect(r)
	_shape(pts, Color(0.80, 0.90, 0.95))
	draw_rect(Rect2(r.position + Vector2(20, 66), r.size - Vector2(40, 200)), Color(0.91, 0.965, 0.985))
	_picture(Rect2(30, 74, 352, 246))
	draw_colored_polygon(PackedVector2Array([Vector2(40, 84), Vector2(92, 84), Vector2(56, 300), Vector2(40, 300)]), Color(1, 1, 1, 0.45))
	draw_colored_polygon(PackedVector2Array([Vector2(106, 84), Vector2(118, 84), Vector2(82, 300), Vector2(70, 300)]), Color(1, 1, 1, 0.45))
	Look.gradient(get_canvas_item(), Rect2(r.position, Vector2(r.size.x, 42)), 18, Look.RED.lightened(0.1), Look.RED.darkened(0.08))  # the seal
	_words("EVIDENCE", Fonts.bold(), Rect2(110, 15, 192, 36), 30, Color.WHITE, 1)
	draw_line(Vector2(r.position.x, 54), Vector2(r.end.x, 54), Color(0.35, 0.55, 0.70), 4.0)
	_outline(pts)
	_label(Rect2(26, 322, 360, 126))


## A white label with the big words and the fact, stuck onto a piece.
func _label(r: Rect2) -> void:
	_tint(_rect(r, 12), CARD, 0.04)
	_outline(_rect(r, 12), LINE * 0.7)
	_words(big, Fonts.bold(), Rect2(r.position + Vector2(10, 6), Vector2(r.size.x - 20, r.size.y * 0.54)), 60, INK, 2 if big.length() > 15 else 1)
	_words(fact, Fonts.hand(), Rect2(r.position + Vector2(10, r.size.y * 0.58), Vector2(r.size.x - 20, r.size.y * 0.38)), 38, PaperKit.STAMP_RED, 1)


## A fingerprint card: one large print.
func _fingerprint() -> void:
	_shape(_rect(BOX), CARD)
	var c := Vector2(206, 172)
	draw_colored_polygon(_oval(c, 118, 146), Color(0.83, 0.87, 0.90))
	for i: int in 8:
		var k := (i + 0.6) / 8.0
		var gap := 0.10 + 0.16 * fposmod(i * 0.37, 1.0)  # broken ridges, or it reads as a target
		var a := -0.5 * PI + i * 1.9
		var ring := PackedVector2Array()
		for s: int in 40:
			var t := a + gap + (TAU - gap * 2.0) * s / 39.0
			ring.append(c + Vector2(0, 16) * (1.0 - k) + Vector2(cos(t) * 108 * k, sin(t) * 136 * k) + Vector2(sin(t * 3.0 + i) * 2.5, 0))
		draw_polyline(ring, INK, 7.0, true)
	if big == EvidenceType.INCONCLUSIVE:  # P24-04: somebody's thumb went right through it
		for i: int in 9:
			var y := 118.0 + i * 20.0
			var run := PackedVector2Array([Vector2(74 + i * 5, y + 44), Vector2(170, y + 14), Vector2(262, y - 2), Vector2(342 - i * 4, y - 34)])
			draw_polyline(run, Color(0.56, 0.58, 0.60, 0.80) if i % 2 == 0 else Color(0.83, 0.87, 0.90, 0.92), 21.0, true)
	_label(Rect2(26, 330, 360, 118))


## A polaroid.
func _photo() -> void:
	_shape(_rect(BOX), Color(0.99, 0.975, 0.94))
	var pic := Rect2(34, 32, 344, 270)
	Look.gradient(get_canvas_item(), pic, 12, Color(0.80, 0.68, 0.56), Color(0.52, 0.40, 0.36))
	Look.gradient(get_canvas_item(), Rect2(pic.position + Vector2(0, 196), Vector2(pic.size.x, 74)), 12, Color(0.50, 0.34, 0.26), Color(0.62, 0.42, 0.30))
	_picture(pic.grow(-8))
	if ring:
		red_ring(self, pic.get_center(), Vector2(126, 104))
	_outline(_rect(pic, 12), LINE * 0.7)
	_words(big, Fonts.bold(), Rect2(30, 308, 352, 84), 72, INK, 2 if big.length() > 15 else 1)
	_words(fact, Fonts.hand(), Rect2(30, 392, 352, 56), 40, PaperKit.STAMP_RED, 1)


## An article torn out of The Daily Clue.
func _news() -> void:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = big.hash()
	for i: int in 13:
		pts.append(Vector2(BOX.position.x + BOX.size.x * i / 12.0, BOX.position.y + rng.randf_range(0, 12)))
	for i: int in range(1, 13):
		pts.append(Vector2(BOX.end.x - rng.randf_range(0, 12), BOX.position.y + BOX.size.y * i / 12.0))
	for i: int in range(1, 13):
		pts.append(Vector2(BOX.end.x - BOX.size.x * i / 12.0, BOX.end.y - rng.randf_range(0, 14)))
	for i: int in range(1, 12):
		pts.append(Vector2(BOX.position.x + rng.randf_range(0, 12), BOX.end.y - BOX.size.y * i / 12.0))
	_shape(pts, NEWSPRINT)
	_words("The Daily Clue", Fonts.headline(), Rect2(40, 28, 332, 40), 32, INK, 1)
	draw_line(Vector2(36, 74), Vector2(376, 74), INK, 4.0)
	_words(big, Fonts.headline(), Rect2(36, 80, 340, 196), 92, INK, 3)
	draw_line(Vector2(36, 284), Vector2(376, 284), INK, 2.0)
	_words(fact, Fonts.bold(), Rect2(36, 290, 340, 88), 40, PaperKit.STAMP_RED)
	for i: int in 4:  # the small print nobody reads
		for col: int in 2:
			draw_rect(Rect2(40 + col * 174, 388 + i * 14, [158, 146, 158, 104][(i + col) % 4], 6), Color(INK, 0.28))


## Logs, messages and bank lines: a long strip off a till printer.
func _slip() -> void:
	var l := 54.0
	var r := 358.0
	var pts := PackedVector2Array()
	for i: int in 13:
		pts.append(Vector2(lerpf(l, r, i / 12.0), 12.0 if i % 2 else 26.0))
	for i: int in 13:
		pts.append(Vector2(lerpf(r, l, i / 12.0), 460.0 if i % 2 else 446.0))
	_shape(pts, Color(0.995, 0.995, 0.985))
	for i: int in 3:
		draw_rect(Rect2(l + 30, 48 + i * 18, [188, 244, 140][i], 8), Color(INK, 0.28))
	_dashes(112)
	_words(big, Fonts.bold(), Rect2(l + 14, 120, r - l - 28, 148), 80, INK, 3)
	_dashes(278)
	_words(fact, Fonts.bold(), Rect2(l + 14, 284, r - l - 28, 92), 40, PaperKit.STAMP_RED)
	var x := l + 34
	var i := 0
	while x < r - 36:  # barcode
		var w := [4.0, 9.0, 5.0, 3.0, 11.0][i % 5] as float
		draw_rect(Rect2(x, 386, w, 46), INK)
		x += w + [5.0, 4.0, 8.0][i % 3]
		i += 1


func _dashes(y: float) -> void:
	for i: int in 15:
		draw_rect(Rect2(70 + i * 18.6, y, 11, 4), INK)


## A folded map with a red X.
func _map() -> void:
	var pts := PackedVector2Array()
	for i: int in 5:
		pts.append(Vector2(BOX.position.x + BOX.size.x * i / 4.0, BOX.position.y + (18.0 if i % 2 else 0.0)))
	for i: int in 5:
		pts.append(Vector2(BOX.end.x - BOX.size.x * i / 4.0, BOX.end.y - (0.0 if i % 2 else 18.0)))
	_shape(pts, Color(0.72, 0.85, 0.66))
	for i: int in 4:
		if i % 2:
			var x := BOX.position.x + 96 * i
			draw_colored_polygon(PackedVector2Array([Vector2(x, 30), Vector2(x + 96, 12 if i < 3 else 12), Vector2(x + 96, 442), Vector2(x, 458)]), Color(0.1, 0.2, 0.1, 0.09))
	draw_colored_polygon(PackedVector2Array([Vector2(16, 210), Vector2(120, 180), Vector2(150, 90), Vector2(16, 60)]), Color(0.47, 0.71, 0.85))
	for road: Array in [[Vector2(30, 290), Vector2(200, 230), Vector2(382, 262)], [Vector2(214, 30), Vector2(200, 230), Vector2(232, 316)]]:
		draw_polyline(PackedVector2Array(road), INK, 26.0, true)
		draw_polyline(PackedVector2Array(road), Color(0.98, 0.95, 0.80), 17.0, true)
	for at: Vector2 in [Vector2(52, 236), Vector2(238, 62), Vector2(326, 64), Vector2(330, 280)]:
		var h := Rect2(at, Vector2(44, 34))
		_tint(_rect(h), Palette.COLORS["coral"])
		_outline(_rect(h), 4.0)
	for s: float in [-1.0, 1.0]:
		draw_line(Vector2(300 - 38, 172 - 38 * s), Vector2(300 + 38, 172 + 38 * s), INK, 24.0, true)
		draw_line(Vector2(300 - 36, 172 - 36 * s), Vector2(300 + 36, 172 + 36 * s), PaperKit.STAMP_RED, 15.0, true)
	_outline(pts)
	_label(Rect2(26, 322, 360, 116))


## A frame off a security tape.
func _still() -> void:
	_shape(_rect(BOX), Color(0.22, 0.23, 0.25))
	SheetRenderer.Still.paint(self, Rect2(30, 28, 352, 282), prop, time, 36)
	_outline(_rect(Rect2(30, 28, 352, 282), 4), LINE * 0.7)
	_words(big, Fonts.bold(), Rect2(30, 316, 352, 80), 66, Color.WHITE, 2 if big.length() > 15 else 1)
	_words(fact, Fonts.hand(), Rect2(30, 396, 352, 52), 40, Color(1.0, 0.84, 0.35), 1)


## A lab report: a coloured band for the kind of test, and what was in the tube.
func _lab() -> void:
	var c := PageLook.lab_color(title)
	_shape(_rect(BOX), CARD)
	Look.gradient(get_canvas_item(), Rect2(BOX.position, Vector2(BOX.size.x, 84)), 18, c.lightened(0.14), c)
	draw_line(Vector2(BOX.position.x, 96), Vector2(BOX.end.x, 96), INK, LINE * 0.7)
	_words("LAB REPORT", Fonts.bold(), Rect2(100, 34, 290, 56), 48, Color.WHITE, 1)
	_picture(Rect2(40, 104, 332, 158))
	for i: int in 3:  # the readout
		draw_line(Vector2(36, 276 + i * 12), Vector2(376, 276 + i * 12), Color(INK, 0.16), 2.0)
	var trace := PackedVector2Array()
	for i: int in 40:
		trace.append(Vector2(36 + i * 8.7, 298 - (26.0 if i % 11 == 6 else (10.0 if i % 11 in [5, 7] else 0.0)) - (i % 3) * 1.5))
	draw_polyline(trace, c, 5.0, true)
	_outline(_rect(BOX))
	_words(big, Fonts.bold(), Rect2(26, 306, 360, 90), 70, INK, 2 if big.length() > 15 else 1)
	_words(fact, Fonts.hand(), Rect2(26, 396, 360, 54), 40, PaperKit.STAMP_RED, 1)


## Fan-fold computer paper with bars across it and holes down the sides.
func _fanfold(bar: Color) -> void:
	_shape(_rect(BOX, 8), Color(0.985, 0.985, 0.965))
	for i: int in 5:
		draw_rect(Rect2(52, 62 + i * 82, 308, 41), bar)
	for x: float in [34.0, 378.0]:
		for i: int in 9:
			draw_circle(Vector2(x, 38 + i * 50), 9.5, Color(0.36, 0.27, 0.20))
	for x: float in [52.0, 360.0]:
		draw_line(Vector2(x, 14), Vector2(x, 458), Color(INK, 0.35), 2.5)


## Bank and purchase records.
func _bank() -> void:
	_fanfold(PageLook.GREEN_BAR)
	_words("$ $ $", Fonts.bold(), Rect2(110, 24, 240, 44), 44, Look.GREEN, 1)
	_words(big, Fonts.bold(), Rect2(60, 74, 292, 230), 80, INK, 3)
	draw_line(Vector2(64, 316), Vector2(348, 316), INK, 5.0)
	draw_line(Vector2(64, 325), Vector2(348, 325), INK, 2.5)
	_words(fact, Fonts.bold(), Rect2(60, 334, 292, 112), 46, PaperKit.STAMP_RED)


## A phone company printout.
func _phone() -> void:
	_fanfold(PageLook.BLUE_BAR)
	var c := Vector2(206, 104)  # the receiver
	draw_arc(c + Vector2(0, 52), 78, PI + 0.42, TAU - 0.42, 30, INK, 40, true)
	draw_arc(c + Vector2(0, 52), 78, PI + 0.42, TAU - 0.42, 30, Look.BLUE, 30, true)
	for s: float in [-1.0, 1.0]:
		var ear := _rect(Rect2(c + Vector2(72 * s - 29, 4), Vector2(58, 42)), 12)
		_tint(ear, Look.BLUE)
		_outline(ear, 5.0)
	_words(big, Fonts.bold(), Rect2(60, 164, 292, 158), 76, INK, 2)
	_dashes(330)
	_words(fact, Fonts.bold(), Rect2(60, 340, 292, 106), 46, PaperKit.STAMP_RED)


## Two times laid against each other on a ruler.
func _strip() -> void:
	_shape(_rect(BOX, 8), CARD)
	var r := Rect2(BOX.position, Vector2(BOX.size.x, 118))
	Look.gradient(get_canvas_item(), r, 0, Look.TAG.lightened(0.1), Look.TAG)
	for i: int in 17:
		var x := r.position.x + 8 + i * 23.0
		draw_line(Vector2(x, r.end.y), Vector2(x, r.end.y - (46.0 if i % 4 == 0 else 24.0)), INK, 5.0 if i % 4 == 0 else 3.0)
	draw_line(Vector2(r.position.x, r.end.y), r.end, INK, LINE)
	for x: float in [100.0, 306.0]:
		draw_line(Vector2(x, 130), Vector2(x, 166), INK, 5.0)
		draw_circle(Vector2(x, 170), 15, INK)
		draw_circle(Vector2(x, 170), 10, Look.RED)
	draw_line(Vector2(115, 170), Vector2(291, 170), Look.RED, 8.0)
	_outline(_rect(BOX, 8))
	_words(big, Fonts.bold(), Rect2(28, 194, 356, 150), 84, INK, 2)
	_words(fact, Fonts.bold(), Rect2(28, 350, 356, 98), 46, PaperKit.STAMP_RED)


## A quick loop of red marker that doesn't quite meet itself.
static func red_ring(on: CanvasItem, c: Vector2, r: Vector2, pen: float = 9.0) -> void:
	var pts := PackedVector2Array()
	for i: int in 46:
		var a := -1.1 + i * TAU * 1.06 / 45.0
		var k := 0.97 + 0.07 * i / 45.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y) * k)
	on.draw_polyline(pts, Look.RED, pen, true)


## P26-06: an identification report. Three things said about it, all three ticked.
func _ident() -> void:
	var c := EvidenceType.color(Roles.FIELD)
	_shape(_rect(BOX), CARD)
	Look.gradient(get_canvas_item(), Rect2(BOX.position, Vector2(BOX.size.x, 78)), 18, c.lightened(0.12), c)
	draw_line(Vector2(BOX.position.x, 90), Vector2(BOX.end.x, 90), INK, LINE * 0.7)
	_words("ID REPORT", Fonts.bold(), Rect2(100, 30, 290, 54), 48, INK, 1)
	for i: int in ticks.size():
		var y := 124.0 + i * 58.0
		draw_polyline(PackedVector2Array([Vector2(38, y), Vector2(54, y + 18), Vector2(84, y - 20)]), Look.GREEN, 12.0, true)
		_words(str(ticks[i]), Fonts.hand(), Rect2(98, y - 28, 284, 54), 40, INK, 1)
	draw_line(Vector2(34, 300), Vector2(378, 300), INK, 4.0)
	_outline(_rect(BOX))
	_words(big, Fonts.bold(), Rect2(26, 306, 360, 90), 70, INK, 2 if big.length() > 15 else 1)
	_words(fact, Fonts.hand(), Rect2(26, 396, 360, 54), 40, PaperKit.STAMP_RED, 1)


## P26-08: one of the two things that clash: its number in its department's colour, and its big words.
func clash_end(r: Rect2, end: Dictionary, most: int) -> void:
	_tint(_rect(r, 12), CARD.lightened(0.3), 0.04)
	_outline(_rect(r, 12), 4.0)
	var words := r.grow_individual(-12, -6, -12, -6)
	if str(end["no"]) != "":
		var tag := Rect2(r.position + Vector2(10, r.size.y / 2 - 27), Vector2(82, 54))
		var from_role: Array = end["from"]
		_tint(_rect(tag, 10), EvidenceType.color(from_role[0]) if not from_role.is_empty() else CARD, 0.05)
		_outline(_rect(tag, 10), 3.5)
		_words(str(end["no"]), Fonts.bold(), tag.grow(-3), 42, INK, 1)
		words = words.grow_individual(-88, 0, 0, 0)
	_words(str(end["big"]), Fonts.bold(), words, most, INK, 2)


func clash_cross(c: Vector2, r: float) -> void:
	for pen: Array in [[INK, r * 0.95], [Look.RED, r * 0.6]]:
		for s: float in [-1.0, 1.0]:
			draw_line(c + Vector2(-r, -r * s), c + Vector2(r, r * s), pen[0], pen[1], true)


## Two things that can't both be true.
func _clash() -> void:
	_shape(_rect(BOX), Color(0.95, 0.80, 0.76))
	_words("CAN'T BOTH BE TRUE", Fonts.bold(), Rect2(28, 22, 356, 56), 46, INK, 1)
	for i: int in mini(2, ends.size()):
		clash_end(Rect2(30, 84 + i * 208, 352, 152), ends[i], 60)
	clash_cross(Vector2(206, 264), 34)


## Somebody who could have done it.
func _opportunity() -> void:
	_shape(_rect(BOX), Look.GOLD)
	_words("OPPORTUNITY", Fonts.bold(), Rect2(34, 20, 344, 56), 50, INK, 1)
	var pic := Rect2(92, 82, 228, 216)
	draw_style_box(RetroScreen.box(Color(0.70, 0.79, 0.82), INK, 4, 12), pic)
	draw_set_transform(Vector2(206, 178) - Vector2(206, 176) * 0.72, 0.0, Vector2(0.72, 0.72))
	_face(Vector2(206, 176))
	draw_set_transform(Vector2.ZERO)
	_words(big, Fonts.bold(), Rect2(28, 306, 356, 68), 60, INK, 1)
	_words(fact, Fonts.bold(), Rect2(28, 374, 356, 74), 58, PaperKit.STAMP_RED.darkened(0.1), 1)


## The Lead's theory: a big pink sticky.
func _theory() -> void:
	var pts := PackedVector2Array([BOX.position, Vector2(BOX.end.x, BOX.position.y), Vector2(BOX.end.x, BOX.end.y - 54), Vector2(BOX.end.x - 54, BOX.end.y), Vector2(BOX.position.x, BOX.end.y)])
	var pink := Color(0.98, 0.62, 0.66)
	_shape(pts, pink)
	draw_colored_polygon(PackedVector2Array([Vector2(BOX.end.x, BOX.end.y - 54), Vector2(BOX.end.x - 54, BOX.end.y), Vector2(BOX.end.x - 54, BOX.end.y - 54)]), pink.darkened(0.2))
	_words("THEORY", Fonts.bold(), Rect2(34, 40, 344, 60), 54, INK, 1)
	draw_line(Vector2(44, 104), Vector2(368, 104), INK, 4.0)
	_words(big, Fonts.bold(), Rect2(34, 112, 344, 286), 84, INK, 5)


## A booking photo: height lines, a face, and the name on a board.
func _mugshot() -> void:
	var pts := _rect(BOX)
	_shape(pts, Color(0.74, 0.77, 0.80))
	for i: int in 6:
		var y := 40.0 + i * 50.0
		draw_line(Vector2(BOX.position.x, y), Vector2(BOX.end.x, y), Color(1, 1, 1, 0.75), 6.0 if i % 2 == 0 else 3.0)
	_face(Vector2(206, 176))
	_outline(pts)
	var sign := Rect2(40, 330, 332, 116)
	draw_style_box(RetroScreen.box(INK, INK, 0, 14), sign)
	draw_style_box(RetroScreen.box(Color.TRANSPARENT, Look.TAG, 3, 9), sign.grow(-7))
	_words(big.to_upper(), Fonts.bold(), Rect2(52, 338, 308, 64), 56, Color.WHITE, 1)
	_words(fact, Fonts.hand(), Rect2(52, 398, 308, 42), 38, Color(1.0, 0.84, 0.35), 1)


func _face(c: Vector2) -> void:
	var skin := SKIN[clampi(int(mug.get("skin", 0)), 0, SKIN.size() - 1)]
	var hair_c := HAIR.get(mug.get("hair_color"), HAIR["brown"]) as Color
	var hair := str(mug.get("hair", "short"))
	var top := Palette.COLORS.get(mug.get("top"), Palette.COLORS["steel"]) as Color
	var part := func(p: PackedVector2Array, col: Color) -> void:
		_tint(p, col, 0.12)
		_outline(p, 5.0)
	if hair in ["bob", "long"]:  # behind the head
		var low := 74.0 if hair == "bob" else 150.0
		part.call(PackedVector2Array([c + Vector2(-88, -20), c + Vector2(-66, -86), c + Vector2(0, -108), c + Vector2(66, -86), c + Vector2(88, -20), c + Vector2(92, low), c + Vector2(-92, low)]), hair_c)
	if hair == "bun":
		part.call(_oval(c + Vector2(0, -112), 36, 32), hair_c)
	if hair == "curly":
		for i: int in 9:
			part.call(_oval(c + Vector2.from_angle(PI + PI * i / 8.0) * Vector2(80, 84) + Vector2(0, -6), 30, 30), hair_c)
	part.call(PackedVector2Array([c + Vector2(-140, 176), c + Vector2(-122, 116), c + Vector2(-46, 88), c + Vector2(46, 88), c + Vector2(122, 116), c + Vector2(140, 176)]), top)
	part.call(_rect(Rect2(c + Vector2(-26, 62), Vector2(52, 40))), skin.darkened(0.12))
	for s: float in [-1.0, 1.0]:
		part.call(_oval(c + Vector2(76 * s, 6), 14, 20), skin)
	part.call(_oval(c, 74, 88), skin)
	match hair:  # the fringe
		"short", "bun":
			part.call(_oval(c + Vector2(0, -34), 76, 58, PI, TAU), hair_c)
		"bob", "long":
			part.call(PackedVector2Array([c + Vector2(-76, -18), c + Vector2(-60, -76), c + Vector2(0, -94), c + Vector2(60, -76), c + Vector2(76, -18), c + Vector2(30, -46), c + Vector2(-34, -46)]), hair_c)
		"slick":
			part.call(PackedVector2Array([c + Vector2(-76, -14), c + Vector2(-72, -70), c + Vector2(-20, -104), c + Vector2(56, -96), c + Vector2(80, -50), c + Vector2(72, -14), c + Vector2(56, -52), c + Vector2(-40, -56)]), hair_c)
		"spiky":
			part.call(PackedVector2Array([c + Vector2(-76, -20), c + Vector2(-90, -78), c + Vector2(-52, -70), c + Vector2(-46, -116), c + Vector2(-12, -82), c + Vector2(10, -124), c + Vector2(30, -82), c + Vector2(66, -108), c + Vector2(62, -66), c + Vector2(90, -64), c + Vector2(76, -20), c + Vector2(30, -50), c + Vector2(-30, -50)]), hair_c)
		"curly":
			for i: int in 4:
				part.call(_oval(c + Vector2(-48 + i * 32, -70), 24, 22), hair_c)
	var brow := 14.0 if str(mug.get("face")) == "brows" else 7.0
	for s: float in [-1.0, 1.0]:
		draw_circle(c + Vector2(30 * s, -4), 9.0, INK)
		draw_line(c + Vector2(14 * s, -28), c + Vector2(50 * s, -32), INK, brow, true)
	draw_polyline(PackedVector2Array([c + Vector2(2, 2), c + Vector2(14, 28), c + Vector2(-4, 30)]), INK, 5.0, true)
	match str(mug.get("face")):
		"walrus":
			part.call(PackedVector2Array([c + Vector2(0, 32), c + Vector2(34, 34), c + Vector2(60, 58), c + Vector2(24, 56), c + Vector2(0, 48), c + Vector2(-24, 56), c + Vector2(-60, 58), c + Vector2(-34, 34)]), hair_c)
		"goatee":
			draw_line(c + Vector2(-20, 48), c + Vector2(20, 48), INK, 6.0, true)
			part.call(PackedVector2Array([c + Vector2(-22, 60), c + Vector2(22, 60), c + Vector2(0, 104)]), hair_c)
		_:
			draw_line(c + Vector2(-24, 52), c + Vector2(22, 50), INK, 6.0, true)
	match str(mug.get("glasses")):
		"shades":
			for s: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(4 * s, -22), c + Vector2(66 * s, -22), c + Vector2(58 * s, 18), c + Vector2(16 * s, 18)]), INK)
				draw_line(c + Vector2(20 * s, -12), c + Vector2(34 * s, -12), Color(1, 1, 1, 0.7), 5.0)
			draw_line(c + Vector2(-70, -18), c + Vector2(70, -18), INK, 7.0)
		"round", "monocle":
			for s: float in [1.0] if mug["glasses"] == "monocle" else [-1.0, 1.0]:
				draw_circle(c + Vector2(31 * s, -4), 24.0, Color(0.85, 0.96, 1.0, 0.45))
				draw_arc(c + Vector2(31 * s, -4), 24.0, 0, TAU, 28, INK, 6.0, true)
			if mug["glasses"] == "round":
				draw_line(c + Vector2(-8, -6), c + Vector2(8, -6), INK, 6.0)
			else:
				draw_line(c + Vector2(50, 12), c + Vector2(62, 92), Palette.COLORS["gold"], 4.0, true)
	match str(mug.get("hat")):
		"cap":
			part.call(_oval(c + Vector2(0, -44), 80, 66, PI, TAU), top.darkened(0.15))
			part.call(_oval(c + Vector2(0, -42), 98, 14), top.darkened(0.3))
		"straw":
			part.call(_oval(c + Vector2(0, -52), 62, 62, PI, TAU), Color(0.92, 0.77, 0.42))
			part.call(_oval(c + Vector2(0, -50), 124, 20), Color(0.92, 0.77, 0.42))
			draw_line(c + Vector2(-58, -70), c + Vector2(58, -70), PaperKit.STAMP_RED, 12.0)
		"paper":
			part.call(PackedVector2Array([c + Vector2(-82, -44), c + Vector2(-64, -106), c + Vector2(0, -126), c + Vector2(64, -106), c + Vector2(82, -44)]), Color.WHITE)
			draw_line(c + Vector2(-78, -60), c + Vector2(78, -60), PaperKit.STAMP_RED, 10.0)
		"beanie":
			part.call(_oval(c + Vector2(0, -40), 80, 74, PI, TAU), top.lightened(0.15))
			part.call(_rect(Rect2(c + Vector2(-84, -58), Vector2(168, 26))), top.darkened(0.1))
		"helmet":
			part.call(_oval(c + Vector2(0, -34), 98, 88, PI, TAU), Color(0.27, 0.62, 0.85))
			for i: int in 3:
				draw_line(c + Vector2(-46 + i * 46, -104 if i != 1 else -114), c + Vector2(-54 + i * 54, -56), INK, 9.0, true)
			for s: float in [-1.0, 1.0]:
				draw_line(c + Vector2(80 * s, -34), c + Vector2(20 * s, 86), INK, 6.0, true)
		"visor":
			draw_line(c + Vector2(-78, -46), c + Vector2(78, -46), Palette.COLORS["mint"], 26.0)
			part.call(_oval(c + Vector2(0, -36), 100, 14), Palette.COLORS["plant"])
