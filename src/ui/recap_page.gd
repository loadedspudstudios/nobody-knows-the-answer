class_name RecapPage
extends Control
## P27-05: page two of the results paper: how the case came together. The three key links with who found each half, and
## what turned out not to be true.

const ROW: float = 186.0
const PIECE: float = 0.36
const COL_X: float = 792.0

var _hint: Label


func _init() -> void:
	size = Newspaper.DESIGN
	custom_minimum_size = Newspaper.DESIGN


func print_page(r: Dictionary) -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	var recap: Dictionary = r["recap"]
	_type("THE DAILY CLUE", Vector2(48, 30), 16)
	_type("PAGE 2: WHO FOUND WHAT", Vector2(390, 30), 16, 400, HORIZONTAL_ALIGNMENT_CENTER)
	_type("CASE #%s" % r["number"], Vector2(890, 30), 16, 242, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("How it came together", Fonts.headline(), 34, Vector2(48, 62), 700)
	for i: int in (recap["links"] as Array).size():
		_link(recap["links"][i], 112.0 + i * ROW)
	_text("What wasn't true", Fonts.headline(), 34, Vector2(COL_X, 62), 340)
	var y := 116.0
	for u: Dictionary in recap["untrue"]:
		y = _untrue(str(u["title"]), str(u["truth"]), u["called"], true, y)
	for title: String in recap["wrong"]:
		y = _untrue(title, "That one was true.", false, false, y)
	_hint = _text("[Space] Back to the office", Fonts.hand(), 24, Vector2(COL_X, 660), 340)
	_hint.add_theme_color_override("font_color", PaperKit.STAMP_RED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func set_hint(words: String) -> void:
	if is_instance_valid(_hint):
		_hint.text = words


## Autotest: nothing runs off the page or into the next column.
func fits() -> bool:
	for l: Label in find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.text != "" and (l.get_visible_line_count() < l.get_line_count() or l.position.y + l.size.y > size.y - 6.0):
			push_warning("Recap page: no room for '%s'" % l.text)
			return false
	return true


func _link(k: Dictionary, y: float) -> void:
	_text(str(k["q"]).to_upper() + "?", Fonts.headline(), 30, Vector2(48, y + 62), 100)
	for i: int in (k["ends"] as Array).size():
		var x := 146.0 + i * 318.0
		var end: Dictionary = k["ends"][i]
		var piece := TextureRect.new()
		piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		piece.size = BoardPiece.SIZE * PIECE
		piece.position = Vector2(x, y + 4)
		_develop(piece, end["d"])
		piece.modulate = Color.WHITE if end["packed"] != "" or end["hung"] != "" else Color(1, 1, 1, 0.45)
		add_child(piece)
		var words := "Never left the desk."
		if end["packed"] != "":
			words = str(end["packed"]) if end["hung"] in ["", end["packed"]] else "%s, pinned by %s" % [end["packed"], end["hung"]]
		elif end["hung"] != "":
			words = "Pinned by %s" % end["hung"]
		_type(str(EvidenceType.SHORT.get(end["dept"], "")), Vector2(x + 160, y + 42), 17, 140)
		PaperKit.paragraph(words, 22, self, Rect2(x + 160, y + 64, 146, 84), false, 14)
	if k["tied"] != "":
		var twine := Twine.new()
		twine.color = InvestigationBoard.STRING_COLORS[k["type"]]
		twine.position = Vector2(146 + 75, y + 8)
		twine.size = Vector2(318, 30)
		add_child(twine)


## The same picture as on the board. One nobody pinned hasn't been drawn yet, so it may take a moment.
func _develop(piece: TextureRect, d: Dictionary) -> void:
	var tex := await BoardPiece.render(self, d)
	if tex and is_instance_valid(piece):
		piece.texture = tex


## A tick when the team said so on the board, a cross when they called an honest clue a liar, else nothing.
func _untrue(title: String, truth: String, called: bool, was: bool, y: float) -> float:
	if called or not was:
		var pen := Newspaper.Pen.new()
		pen.ok = called
		pen.position = Vector2(COL_X - 6, y + 4)
		pen.size = Vector2(36, 36)
		add_child(pen)
	var l := _type(title, Vector2(COL_X + 38, y), 15, 302)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size.x = 302
	PaperKit.paragraph(truth, 23, self, Rect2(COL_X + 38, y + 18, 302, 32), false, 14)
	return y + 59.0


func _text(words: String, font: Font, pt: int, at: Vector2, width: float) -> Label:
	var l := UiKit.label(words, pt, PaperKit.PENCIL, self)
	l.add_theme_font_override("font", font)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = width
	l.position = at
	l.size = Vector2(width, l.get_combined_minimum_size().y)
	return l


func _type(words: String, at: Vector2, pt: int, width: float = 330.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := _text(words, Fonts.press(), pt, at, width)
	l.horizontal_alignment = align
	return l


func _draw() -> void:
	var r := Rect2(12, 6, size.x - 24, size.y - 12)
	draw_rect(Rect2(r.position + Vector2(9, 9), r.size), Color(0.1, 0.07, 0.04, 0.25))
	draw_rect(r, Newspaper.NEWSPRINT)
	draw_rect(r, PaperKit.PAPER_EDGE.darkened(0.1), false, 1.4)
	draw_line(Vector2(48, 24), Vector2(1132, 24), PaperKit.PENCIL, 3.0)
	draw_line(Vector2(48, 56), Vector2(1132, 56), PaperKit.PENCIL, 1.0)
	draw_line(Vector2(COL_X - 18, 70), Vector2(COL_X - 18, 686), Color(PaperKit.PENCIL, 0.6), 1.0)
	for i: int in range(1, 3):
		draw_line(Vector2(48, 110 + i * ROW), Vector2(COL_X - 34, 110 + i * ROW), Color(PaperKit.PENCIL, 0.35), 1.0)


## The string they had between the two on the board.
class Twine:
	extends Control
	var color: Color

	func _draw() -> void:
		var pts := PackedVector2Array()
		for i: int in 25:
			var t := i / 24.0
			pts.append(Vector2(t * size.x, 4.0 * t * (1.0 - t) * size.y))
		draw_polyline(pts, color.darkened(0.35), 6.0, true)
		draw_polyline(pts, color, 3.5, true)
		for p: Vector2 in [pts[0], pts[-1]]:
			draw_circle(p, 7.0, PaperKit.STAMP_RED)
