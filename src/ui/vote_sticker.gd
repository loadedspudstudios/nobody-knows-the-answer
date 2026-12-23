class_name VoteSticker
extends BoardPiece
## P28-07: one vote sticker, with whatever its owner wrote on it. The mark is drawn by the game and says what the vote was,
## so approval is always a green tick and denial a red cross, whatever the words are.

const CUT: Vector2 = Vector2(236, 124)
const YES: Color = Color(0.24, 0.62, 0.27)
const NO: Color = Color(0.82, 0.19, 0.17)

var yes: bool = true
var words: String = ""


static func make(parent: Node, at: Vector2, is_yes: bool, text: String, degrees: float = 0.0) -> VoteSticker:
	var s := VoteSticker.new()
	s.position = at
	s.size = CUT
	s.pivot_offset = CUT / 2
	s.rotation_degrees = degrees
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(s)
	s.say(is_yes, text)
	return s


func say(is_yes: bool, text: String) -> void:
	yes = is_yes
	words = _in_pieces(text.to_upper())
	queue_redraw()


## A word too long for a sticker is cut in two rather than printed too small to read.
static func _in_pieces(text: String) -> String:
	var out: PackedStringArray = []
	for w: String in text.split(" ", false):
		while w.length() > 12:
			out.append(w.left(12))
			w = w.substr(12)
		out.append(w)
	return " ".join(out)


func _draw() -> void:
	var r := Rect2(Vector2(4, 4), size - Vector2(8, 10))
	var color := YES if yes else NO
	draw_style_box(RetroScreen.box(Color(0, 0, 0, 0.28), Color.TRANSPARENT, 0, 24), Rect2(r.position + Vector2(3, 7), r.size))
	draw_style_box(RetroScreen.box(Color.WHITE, INK, 3, 24), r)
	Look.gradient(get_canvas_item(), r.grow(-9), 16, color.lightened(0.10), color.darkened(0.08))
	var c := Vector2(r.position.x + 47, r.get_center().y)
	draw_circle(c, 29, Color.WHITE)
	var mark: Array = [[Vector2(-15, 1), Vector2(-4, 13), Vector2(16, -13)]] if yes else [[Vector2(-12, -12), Vector2(12, 12)], [Vector2(12, -12), Vector2(-12, 12)]]
	for l: Array in mark:
		var pts := PackedVector2Array(l.map(func(v: Vector2) -> Vector2: return c + v))
		draw_polyline(pts, color, 10, true)
		for p: Vector2 in pts:
			draw_circle(p, 5, color)
	_words(words, Fonts.bold(), Rect2(r.position.x + 82, r.position.y + 12, r.size.x - 98, r.size.y - 24), 38, Color.WHITE, 3)


## Slapped on: big and crooked for a moment, then flat.
func slap() -> void:
	scale = Vector2.ONE * 2.6
	modulate.a = 0.0
	var tilt := rotation
	rotation = tilt - 0.5
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.05)
	tw.parallel().tween_property(self, "scale", Vector2(0.92, 0.92), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "rotation", tilt, 0.15)
	tw.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
