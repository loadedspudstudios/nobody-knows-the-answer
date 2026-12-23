class_name CctvFeed
extends Control
## P12-02: one CCTV camera view, drawn flat in 2D: a high-corner view of a place built from simple shapes
## (the office kit's palette, washed out to security-camera blue-grey), with low-poly people walking their tracks
## at the scrubbed time. Used by the Intel's review screen and, through a SubViewport, by the room's monitor wall.
##
## Modes: "feed" (a case camera), "gag" (the 4th screen: the same pigeon, a screensaver, static, in turn),
## "denied" (everyone but the Intel: no footage ever reaches them), "standby" (no case running).
## Vocabulary (scenes, hats) must match tools/validate_cases.py.

const SCENES: Array[String] = ["gate", "hall", "room", "lot", "stage", "garden", "dock", "street", "stalls"]
const TINT: Color = Color(0.62, 0.7, 0.86)
const GAG_SECONDS: float = 8.0

var mode: String = "standby"
var feed: Dictionary = {}
var cast: Dictionary = {}
var time_min: float = 0.0  # minutes since midnight
var denied_text: String = "INTEL EYES ONLY"
var big: bool = false  # bigger text for the review screen
var _t: float = 0.0
var _noise_seed: int = 0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if mode != "feed" and is_visible_in_tree():
		_noise_seed += 1
		queue_redraw()


func show_feed(f: Dictionary, c: Dictionary, t: float) -> void:
	mode = "feed"
	feed = f
	cast = c
	time_min = t
	queue_redraw()


## P25-06: one captured frame ({feed, cast, at}), filling `r`.
static func framed(f: Dictionary, r: Rect2) -> CctvFeed:
	var c := CctvFeed.new()
	c.big = true
	c.position = r.position
	c.size = r.size
	c.show_feed(f["feed"], f["cast"], float(f["at"]))
	return c


func set_time(t: float) -> void:
	if absf(t - time_min) > 0.001:
		time_min = t
		queue_redraw()


static func wash(c: Color) -> Color:
	## Security-camera look: mostly desaturated, tinted blue-grey, but colours still tell people apart.
	var g := c.get_luminance()
	return Color(g, g, g).lerp(c, 0.7) * TINT.lerp(Color.WHITE, 0.35) + Color(0.03, 0.04, 0.07)


static func _pal(name: String) -> Color:
	return wash(Palette.COLORS.get(name, Color(0.6, 0.6, 0.6)))


# --- drawing -------------------------------------------------------------------------

func _draw() -> void:
	var s := size
	match mode:
		"feed":
			_draw_scene(str(feed.get("scene", "room")))
			_draw_people()
			_draw_overlay(str(feed.get("cam", "CAM")), str(feed.get("place", "")), Cctv.clock(time_min))
		"gag":
			var k := int(_t / GAG_SECONDS) % 3
			if k == 0:
				_draw_pigeon()
			elif k == 1:
				_draw_screensaver()
			else:
				_draw_static(1.0)
			_draw_overlay("CAM 04", ["Roof", "Lobby (asleep)", "Parking (?)"][k], "--:--")
		"denied":
			_draw_static(0.45)
			draw_rect(Rect2(Vector2(0, s.y * 0.38), Vector2(s.x, s.y * 0.24)), Color(0.05, 0.06, 0.1, 0.85))
			_text(denied_text, Vector2(0, s.y * 0.5 + _fs(22) * 0.35), _fs(22), Color(0.95, 0.4, 0.35), s.x, HORIZONTAL_ALIGNMENT_CENTER)
		_:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.06, 0.08, 0.14))
			_text("NO SIGNAL", Vector2(0, s.y * 0.5), _fs(20), Color(0.5, 0.6, 0.8), s.x, HORIZONTAL_ALIGNMENT_CENTER)


func _fs(base: int) -> int:
	return int(base * (1.0 if big else 0.8) * clampf(size.y / 220.0, 0.6, 1.6))


func _text(t: String, at: Vector2, fs: int, col: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, at, t, align, width, fs, col)


func _p(x: float, y: float) -> Vector2:
	return Vector2(x * size.x, y * size.y)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([_p(a.x, a.y), _p(b.x, b.y), _p(c.x, c.y), _p(d.x, d.y)]), col)


func _box(x: float, y: float, w: float, h: float, col: Color) -> void:
	draw_rect(Rect2(_p(x, y), _p(w, h)), col)


func _draw_scene(scene: String) -> void:
	## A high corner camera: back wall across the top, the floor as a trapezoid widening toward the lens.
	var outdoor := scene in ["gate", "lot", "garden", "dock", "street"]
	var wall := _pal("roomwall") if not outdoor else _pal("sky") * Color(0.55, 0.6, 0.75)
	var flo := _pal("floor") if not outdoor else _pal("carpet")
	draw_rect(Rect2(Vector2.ZERO, size), wall)
	_quad(Vector2(0.18, 0.36), Vector2(0.82, 0.36), Vector2(1.0, 1.0), Vector2(0.0, 1.0), flo)
	if not outdoor:
		_quad(Vector2(0, 0), Vector2(0.18, 0.36), Vector2(0.0, 1.0), Vector2(0, 1.0), _pal("wainscot"))
		_quad(Vector2(1, 0), Vector2(0.82, 0.36), Vector2(1.0, 1.0), Vector2(1, 1.0), _pal("wainscot"))
		_box(0.18, 0.3, 0.64, 0.06, _pal("wainscot"))
	match scene:
		"gate":
			for i: int in 9:
				_box(0.05 + i * 0.07, 0.18, 0.012, 0.24, _pal("charcoal"))
			_box(0.05, 0.2, 0.56, 0.02, _pal("charcoal"))
			_box(0.7, 0.3, 0.2, 0.28, _pal("cream"))  # guard booth
			_box(0.72, 0.34, 0.16, 0.1, _pal("sky"))
		"hall":
			for i: int in 3:
				_box(0.24 + i * 0.2, 0.14, 0.1, 0.22, _pal("darkwood"))
			_box(0.08, 0.6, 0.06, 0.3, _pal("plant"))
		"room":
			_box(0.3, 0.55, 0.4, 0.08, _pal("darkwood"))
			_box(0.32, 0.63, 0.04, 0.12, _pal("charcoal"))
			_box(0.64, 0.63, 0.04, 0.12, _pal("charcoal"))
			_box(0.75, 0.2, 0.14, 0.3, _pal("steel"))
		"lot":
			for i: int in 4:
				_quad(Vector2(0.25 + i * 0.16, 0.4), Vector2(0.26 + i * 0.16, 0.4), Vector2(0.12 + i * 0.27, 0.98), Vector2(0.1 + i * 0.27, 0.98), _pal("offwhite"))
			_box(0.62, 0.42, 0.16, 0.1, _pal("steel"))  # a parked car
			_box(0.64, 0.38, 0.11, 0.05, _pal("sky"))
		"stage":
			_box(0.25, 0.32, 0.5, 0.12, _pal("darkwood"))
			_box(0.48, 0.18, 0.01, 0.14, _pal("charcoal"))  # mic stand
			for i: int in 3:
				draw_circle(_p(0.2 + i * 0.3, 0.85), size.y * 0.05, _pal("cream"))  # tables
		"garden":
			for i: int in 5:
				draw_circle(_p(0.1 + i * 0.2, 0.32), size.y * 0.09, _pal("plant"))
			_box(0.45, 0.4, 0.1, 0.6, _pal("beige"))  # path
		"dock":
			_box(0.0, 0.36, 1.0, 0.2, _pal("blue"))
			_box(0.55, 0.38, 0.3, 0.08, _pal("offwhite"))  # the yacht
			_box(0.66, 0.24, 0.01, 0.14, _pal("charcoal"))
			_quad(Vector2(0.1, 0.56), Vector2(0.9, 0.56), Vector2(1.0, 1.0), Vector2(0.0, 1.0), _pal("wood"))
		"street":
			for i: int in 3:
				_box(0.08 + i * 0.32, 0.12, 0.22, 0.24, [_pal("cream"), _pal("beige"), _pal("mint")][i])
				_box(0.15 + i * 0.32, 0.24, 0.07, 0.12, _pal("darkwood"))
			_box(0.0, 0.62, 1.0, 0.14, _pal("charcoal"))
			_box(0.54, 0.54, 0.16, 0.08, _pal("navy"))  # a parked car
		"stalls":
			for i: int in 3:
				_box(0.12 + i * 0.27, 0.3, 0.2, 0.2, _pal("cream"))
				_box(0.1 + i * 0.27, 0.26, 0.24, 0.05, [_pal("coral"), _pal("mustard"), _pal("mint")][i])
			_text("7", _p(0.68, 0.42), _fs(16), _pal("charcoal"))


func _draw_people() -> void:
	var drawn: Array = []
	for tr: Dictionary in feed.get("tracks", []):
		var a := Cctv.minutes(tr["from"])
		var b := Cctv.minutes(tr["to"])
		if time_min < a or time_min > b:
			continue
		var pts: Array = tr["path"]
		var u := 0.0 if b == a else (time_min - a) / float(b - a)
		var seg := clampf(u * (pts.size() - 1), 0.0, pts.size() - 1.0)
		var i := mini(int(seg), pts.size() - 2)
		var f := seg - i
		var p0 := Vector2(pts[i][0], pts[i][1])
		var p1 := Vector2(pts[i + 1][0], pts[i + 1][1])
		drawn.append([p0.lerp(p1, f), tr["who"], p1.x - p0.x])
	drawn.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Vector2).y < (y[0] as Vector2).y)
	for d: Array in drawn:
		_figure(d[0], cast.get(d[1], {}), float(d[2]))


func _figure(at: Vector2, c: Dictionary, dir: float) -> void:
	## A chunky low-poly person (or cat) seen from above and in front. Smaller further from the lens.
	var depth := lerpf(0.55, 1.15, clampf((at.y - 0.36) / 0.64, 0.0, 1.0))
	var h := size.y * 0.36 * depth
	var foot := _p(at.x, at.y)
	var body := _pal(str(c.get("color", "steel")))
	var outline := Color(0.05, 0.06, 0.1)
	if c.get("shape", "person") == "cat":
		var r := h * 0.16
		draw_circle(foot + Vector2(0, -r), r * 1.2 + 1.5, outline)
		draw_circle(foot + Vector2(0, -r), r * 1.2, body)
		draw_circle(foot + Vector2(r * 1.2 * signf(dir + 0.001), -r * 2.0), r * 0.8, body)
		draw_line(foot + Vector2(-r * 1.2 * signf(dir + 0.001), -r), foot + Vector2(-r * 2.2 * signf(dir + 0.001), -r * 2.6), body, 3.0)
	else:
		var w := h * 0.34
		var torso := Rect2(foot + Vector2(-w / 2, -h * 0.78), Vector2(w, h * 0.62))
		draw_rect(torso.grow(1.5), outline)
		draw_rect(torso, body)
		draw_rect(Rect2(foot + Vector2(-w * 0.4, -h * 0.18), Vector2(w * 0.32, h * 0.18)), _pal("charcoal"))
		draw_rect(Rect2(foot + Vector2(w * 0.08, -h * 0.18), Vector2(w * 0.32, h * 0.18)), _pal("charcoal"))
		var head := foot + Vector2(0, -h * 0.88)
		var hr := h * 0.14
		draw_circle(head, hr + 1.5, outline)
		draw_circle(head, hr, wash(Palette.SKIN[1]))
		_hat(str(c.get("hat", "none")), head, hr)
	var tag := str(c.get("look", ""))
	if tag != "":
		var fs := _fs(11)
		var tw := ThemeDB.fallback_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at2 := foot + Vector2(-tw / 2, fs + 2)
		draw_rect(Rect2(at2 + Vector2(-3, -fs), Vector2(tw + 6, fs + 5)), Color(0.02, 0.03, 0.06, 0.7))
		_text(tag, at2, fs, Color(0.92, 0.95, 1.0))


func _hat(hat: String, head: Vector2, r: float) -> void:
	match hat:
		"cap":
			draw_rect(Rect2(head + Vector2(-r, -r * 1.05), Vector2(r * 2, r * 0.6)), _pal("navy"))
			draw_rect(Rect2(head + Vector2(0, -r * 0.55), Vector2(r * 1.3, r * 0.2)), _pal("navy"))
		"paper":
			draw_rect(Rect2(head + Vector2(-r * 0.9, -r * 2.0), Vector2(r * 1.8, r * 1.15)), _pal("white"))
		"hair":
			draw_rect(Rect2(head + Vector2(-r, -r * 1.1), Vector2(r * 2, r * 0.6)), _pal("mustard"))
		"glasses":
			draw_line(head + Vector2(-r * 0.8, -r * 0.1), head + Vector2(r * 0.8, -r * 0.1), _pal("black"), 2.0)
		"sunglasses":
			draw_rect(Rect2(head + Vector2(-r * 0.9, -r * 0.35), Vector2(r * 1.8, r * 0.45)), _pal("black"))
		"tophat":
			draw_rect(Rect2(head + Vector2(-r * 0.7, -r * 2.3), Vector2(r * 1.4, r * 1.4)), _pal("black"))
			draw_rect(Rect2(head + Vector2(-r * 1.1, -r * 1.0), Vector2(r * 2.2, r * 0.2)), _pal("black"))
		"helmet":
			draw_circle(head + Vector2(0, -r * 0.4), r * 1.35, _pal("red"))


func _draw_overlay(cam: String, place: String, stamp: String) -> void:
	var s := size
	for y: int in range(0, int(s.y), 4):  # scanlines
		draw_line(Vector2(0, y), Vector2(s.x, y), Color(0, 0, 0, 0.12), 1.0)
	var fs := _fs(15)
	draw_rect(Rect2(Vector2(6, 6), Vector2(ThemeDB.fallback_font.get_string_size(cam, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12, fs + 8)), Color(0.02, 0.03, 0.06, 0.75))
	_text(cam, Vector2(12, 8 + fs), fs, Color(0.95, 0.97, 1.0))
	_text(place, Vector2(12, 14 + fs * 2), _fs(12), Color(0.85, 0.9, 1.0, 0.85))
	_text(stamp, Vector2(0, s.y - 8), _fs(15), Color(0.95, 0.97, 1.0), s.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)
	if fmod(_t, 1.0) < 0.6 or mode == "feed":
		draw_circle(Vector2(s.x - 16, 16), 5, Color(1, 0.2, 0.15))


func _draw_pigeon() -> void:
	## The same pigeon. Every night. On the roof.
	draw_rect(Rect2(Vector2.ZERO, size), _pal("sky") * Color(0.6, 0.65, 0.8))
	draw_rect(Rect2(_p(0, 0.7), _p(1, 0.3)), _pal("slate"))
	var x := 0.5 + 0.3 * sin(_t * 0.8)
	var bob := absf(sin(_t * 6.0)) * size.y * 0.02
	var at := _p(x, 0.7) - Vector2(0, bob)
	var r := size.y * 0.09
	draw_circle(at + Vector2(0, -r), r, _pal("steel"))
	draw_circle(at + Vector2(r * 0.9 * signf(cos(_t * 0.8)), -r * 1.8), r * 0.55, _pal("slate"))
	draw_circle(at + Vector2(r * 1.15 * signf(cos(_t * 0.8)), -r * 1.9), r * 0.1, Color(0.9, 0.5, 0.2))
	_text("(the same pigeon)", _p(0.05, 0.95), _fs(12), Color(0.9, 0.92, 1.0, 0.7))


func _draw_screensaver() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.06))
	var t := "NOBODY KNOWS"
	var fs := _fs(20)
	var tw := ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var span := Vector2(maxf(1.0, size.x - tw - 10), maxf(1.0, size.y - fs - 10))
	var px := absf(fmod(_t * 60.0, span.x * 2.0) - span.x)
	var py := absf(fmod(_t * 41.0, span.y * 2.0) - span.y)
	var hue := fmod(_t * 0.1, 1.0)
	_text(t, Vector2(5 + px, 5 + fs + py), fs, Color.from_hsv(hue, 0.6, 1.0))


func _draw_static(alpha: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.1))
	var rng := RandomNumberGenerator.new()
	rng.seed = _noise_seed
	var cell := maxf(4.0, size.x / 48.0)
	for i: int in 420:
		var v := rng.randf()
		draw_rect(Rect2(Vector2(rng.randf() * size.x, rng.randf() * size.y), Vector2(cell, cell * 0.6)), Color(v, v, v * 1.05, alpha))
