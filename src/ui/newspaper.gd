class_name Newspaper
extends Control
## P29-11: the results page: the front page of The Daily Clue, laid out in columns with the finished board as the
## picture, the truth in typewriter print, and somebody's pen marks over what the agency said.

const DESIGN: Vector2 = Vector2(1180, 704)
const NEWSPRINT: Color = Color(0.925, 0.905, 0.845)
const RIGHT_PEN: Color = Color(0.16, 0.50, 0.24)
const HEAD: Rect2 = Rect2(44, 124, 1092, 92)
const LEFT_COL: Rect2 = Rect2(44, 250, 344, 400)
const PICTURE: Rect2 = Rect2(414, 254, 722, 176)
const FOOT_Y: float = 462.0

var _page: Control
var _hint: Label
var _head: Label


func _init() -> void:
	size = DESIGN
	custom_minimum_size = DESIGN


func print_edition(r: Dictionary, board: InvestigationBoard) -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_page = Front.new()
	_page.size = DESIGN
	_page.pivot_offset = DESIGN / 2
	add_child(_page)
	var solved: bool = r["solved"]
	_type("CASE #%s" % r["number"], Vector2(48, 113), 16)
	_type("LATE EDITION" if solved else "LATE, LIKE THE AGENCY", Vector2(890, 113), 16, 244, HORIZONTAL_ALIGNMENT_RIGHT)
	_type("The paper that reads you back", Vector2(390, 113), 16, 400, HORIZONTAL_ALIGNMENT_CENTER)
	var head := "Agency cracks case #%s!" % r["number"] if solved else "Agency baffled by %s" % str(r["title"])
	var pt := 58
	while pt > 30 and Fonts.headline().get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > 1080.0:
		pt -= 1
	_head = _text(head, Fonts.headline(), pt, PaperKit.PENCIL, HEAD.position, HEAD.size)
	_head.autowrap_mode = TextServer.AUTOWRAP_OFF
	_head.size = HEAD.size  # again: while it still wrapped it had grown tall, which centred it behind the picture
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var why := _type(str(r["reason"]), Vector2(44, 206), 18, 1092, HORIZONTAL_ALIGNMENT_CENTER)
	why.add_theme_color_override("font_color", PaperKit.PENCIL.lightened(0.12))
	if str(r.get("sealed", "")) == "":
		_story(r["solution"])
	else:
		_no_story(int(r.get("right", -1)), str(CaseTiers.of(int(r["difficulty"]))["letter"]))
	_picture(board)
	_verdict(r.get("chosen", {}), r.get("correct", {}), str(r.get("sealed", "")) != "")
	_score(r)
	_type("On the case: %s" % ", ".join(r["team"]), Vector2(48, 670), 15, 800)
	_hint = PaperKit.write("[Space] Back to the office", 22, _page, false, PaperKit.STAMP_RED)
	_hint.position = Vector2(780, 662)
	_hint.size = Vector2(356, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## Autotest: the headline shows and the whole story fits its column.
func fits() -> bool:
	if not HEAD.grow(0.5).encloses(_head.get_rect()):
		return false
	for l: Label in _page.find_children("*", "Label", false, false):
		if l.text != "" and l.get_combined_minimum_size().y > l.size.y + 0.5 or l.text != "" and l.get_visible_line_count() < l.get_line_count():
			return false
	return true


func set_hint(words: String) -> void:
	if is_instance_valid(_hint):
		_hint.text = words


func spin_in() -> void:
	_page.rotation = -TAU * 1.5
	_page.scale = Vector2.ONE * 0.05
	var tw := _page.create_tween().set_parallel()
	tw.tween_property(_page, "rotation", 0.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_page, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _text(words: String, font: Font, pt: int, color: Color, at: Vector2, area: Vector2) -> Label:
	var l := UiKit.label(words, pt, color, _page)
	l.add_theme_font_override("font", font)
	l.position = at
	l.size = area
	l.custom_minimum_size.x = area.x
	return l


func _type(words: String, at: Vector2, pt: int, width: float = 330.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := _text(words, Fonts.press(), pt, PaperKit.PENCIL, at, Vector2(width, 20))
	l.horizontal_alignment = align
	return l


## Left column: what really happened. The text shrinks a little for the longest confessions.
func _story(sol: Dictionary) -> void:
	_text("The truth", Fonts.headline(), 30, PaperKit.PENCIL, LEFT_COL.position + Vector2(0, -6), Vector2(LEFT_COL.size.x, 36))
	var words := "It was %s.\n\nHow: %s.\n\nWhy: %s.\n\n%s" % [sol["who"], sol["how"], sol["why"], sol["explanation"]]
	PaperKit.paragraph(words, 19, _page, Rect2(LEFT_COL.position + Vector2(0, 36), LEFT_COL.size - Vector2(0, 38)), true, 11)


## P32-05: a lost case from the last drawers. The answer stays in the file, so the team can come back for it.
func _no_story(right: int, letter: String) -> void:
	_text("The truth", Fonts.headline(), 30, PaperKit.PENCIL, LEFT_COL.position + Vector2(0, -6), Vector2(LEFT_COL.size.x, 36))
	_text("NOBODY KNOWS THE ANSWER", Fonts.headline(), 38, PaperKit.STAMP_RED, LEFT_COL.position + Vector2(0, 44), Vector2(LEFT_COL.size.x, 100))
	var words := "The case stays open. It's back in drawer %s, exactly as it was, apart from the coffee ring." % letter
	if right >= 0:
		words += "\n\nThe court will say only this: of Who, How and Why, the agency got %s right." % ["none", "one", "two"][mini(right, 2)]
	else:
		words += "\n\nThe court was asked how close the agency came. The court laughed."
	PaperKit.paragraph(words, 21, _page, Rect2(LEFT_COL.position + Vector2(0, 156), LEFT_COL.size - Vector2(0, 160)), true, 14)


func _picture(board: InvestigationBoard) -> void:
	var shot := TextureRect.new()
	shot.position = PICTURE.position + Vector2(6, 6)
	shot.size = PICTURE.size - Vector2(12, 12)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED  # P21-06: a bigger board still fits, edge to edge
	_page.add_child(shot)
	_type("The agency's board, exactly as they left it.", PICTURE.position + Vector2(0, PICTURE.size.y + 3), 14, PICTURE.size.x)
	if board:
		_develop(board, shot)


func _develop(board: InvestigationBoard, shot: TextureRect) -> void:
	var tex := await board.take_snapshot()
	if tex and is_instance_valid(shot):
		shot.texture = tex


## Middle column: the agency's answer, marked in pen.
func _verdict(chosen: Dictionary, correct: Dictionary, kept: bool = false) -> void:
	_text("What the agency said", Fonts.headline(), 24, PaperKit.PENCIL, Vector2(414, FOOT_Y), Vector2(400, 30))
	if chosen.is_empty():
		_type("Nothing. The clock ran out while they were still pointing at things.", Vector2(414, FOOT_Y + 42), 17, 380)
		return
	var y := FOOT_Y + 38.0
	for field: String in ["who", "how", "why"]:
		var ok: bool = correct.get(field, false)
		var said := str(chosen[field])
		_type(field.to_upper(), Vector2(452, y + 4), 14, 50).add_theme_color_override("font_color", PaperKit.FAINT.darkened(0.2))
		PaperKit.paragraph(said, 18, _page, Rect2(500, y - 2, 306, 48), true)
		var pen := Pen.new()
		pen.ok = ok
		pen.unknown = kept
		pen.position = Vector2(412, y - 6)
		pen.size = Vector2(36, 36)
		_page.add_child(pen)
		y += 50.0


## Right column: a score box torn off a different, less serious paper.
func _score(r: Dictionary) -> void:
	var parts: Dictionary = r.get("parts", {})
	_text("Score", Fonts.headline(), 24, PaperKit.PENCIL, Vector2(846, FOOT_Y), Vector2(120, 30))
	var big := _text(str(int(r["score"])), Fonts.headline(), 50, PaperKit.STAMP_RED, Vector2(990, FOOT_Y - 18), Vector2(146, 70))
	big.autowrap_mode = TextServer.AUTOWRAP_OFF
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var rows: Array = []
	if not parts.is_empty():
		rows = [["Solved", parts["solved"]], ["Board links", "%s  (%d of %d key)" % [parts["links"], int(parts.get("key_found", 0)), int(parts.get("key_total", 3))]],
			["Not true", _calls(parts)], ["Time", parts["time"]], ["Paper left", parts["paper"]]]
		if str(r.get("sealed", "")) == "none":
			rows[1][1] = "nobody's saying"
			rows[2][1] = "nobody's saying"
	rows.append(["Reputation", "+%d  (total %d)" % [int(r["rep"]), int(r["reputation"])]])
	var y := FOOT_Y + 52.0
	for row: Array in rows:
		_type(str(row[0]), Vector2(846, y), 16, 130)
		var v := str(row[1]) if row[1] is String else str(int(row[1]))
		_type(v, Vector2(970, y), 16, 166, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 22.5
	if r.get("gold", false):
		var badge := Badge.new()
		badge.position = Vector2(1040, 190)
		badge.size = Vector2(110, 110)
		_page.add_child(badge)


## P27-03: "10  (2 right)", and what a wrong one did to it.
static func _calls(parts: Dictionary) -> String:
	var wrong := int(parts.get("calls_wrong", 0))
	return "%d  (%d right%s)" % [int(parts.get("calls", 0)), int(parts.get("calls_right", 0)), ", %d wrong" % wrong if wrong > 0 else ""]


## The sheet itself: newsprint with a fold, the masthead and the column rules.
class Front:
	extends Control

	func _draw() -> void:
		var r := Rect2(12, 6, size.x - 24, size.y - 12)
		for i: int in 3:  # more pages behind the front one
			var off := Vector2(9 - i * 3, 9 - i * 3)
			draw_rect(Rect2(r.position + off, r.size), Color(0.1, 0.07, 0.04, 0.25) if i == 0 else NEWSPRINT.darkened(0.22 - i * 0.05))
		draw_rect(r, NEWSPRINT)
		draw_rect(r, PaperKit.PAPER_EDGE.darkened(0.1), false, 1.4)
		draw_rect(Rect2(r.position.x, size.y / 2 - 5, r.size.x, 5), Color(0.2, 0.15, 0.1, 0.05))  # the fold
		draw_rect(Rect2(r.position.x, size.y / 2, r.size.x, 5), Color(1, 1, 1, 0.16))
		var ink := PaperKit.PENCIL
		var a := 44.0
		var b := size.x - 44.0
		draw_string(Fonts.headline(), Vector2(a, 84), "The Daily Clue", HORIZONTAL_ALIGNMENT_CENTER, b - a, 72, ink)
		for x: float in [a, b - 176]:
			draw_rect(Rect2(x, 30, 176, 58), ink, false, 1.6)
		draw_multiline_string(Fonts.press(), Vector2(a + 6, 52), "WEATHER\nSuspicious", HORIZONTAL_ALIGNMENT_CENTER, 164, 17, -1, ink)
		draw_multiline_string(Fonts.press(), Vector2(b - 170, 52), "PRICE\nOne doughnut", HORIZONTAL_ALIGNMENT_CENTER, 164, 17, -1, ink)
		draw_line(Vector2(a, 102), Vector2(b, 102), ink, 3.0)
		draw_line(Vector2(a, 107), Vector2(b, 107), ink, 1.0)
		draw_line(Vector2(a, 135), Vector2(b, 135), ink, 1.0)
		draw_line(Vector2(a, 238), Vector2(b, 238), ink, 1.0)
		draw_line(Vector2(401, 250), Vector2(401, 648), Color(ink, 0.6), 1.0)
		draw_line(Vector2(829, FOOT_Y + 4), Vector2(829, 648), Color(ink, 0.6), 1.0)
		draw_line(Vector2(a, 658), Vector2(b, 658), ink, 1.0)
		draw_rect(PICTURE, Color(0.70, 0.55, 0.36))
		draw_rect(PICTURE, ink, false, 2.0)


## A tick, a cross or a question mark in felt pen.
class Pen:
	extends Control
	var ok: bool = false
	var unknown: bool = false  # P32-05: nobody is telling

	func _draw() -> void:
		if unknown:
			draw_string(Fonts.headline(), Vector2(0, 30), "?", HORIZONTAL_ALIGNMENT_CENTER, 36, 36, PaperKit.STAMP_RED)
		elif ok:
			draw_polyline(PackedVector2Array([Vector2(6, 18), Vector2(14, 28), Vector2(33, 3)]), RIGHT_PEN, 5.0, true)
		else:
			draw_line(Vector2(6, 5), Vector2(29, 29), PaperKit.STAMP_RED, 5.0, true)
			draw_line(Vector2(29, 4), Vector2(7, 30), PaperKit.STAMP_RED, 5.0, true)


class Badge:
	extends Control

	func _draw() -> void:
		var c := size / 2
		var pts := PackedVector2Array()
		for i: int in 28:
			pts.append(c + Vector2.from_angle(TAU * i / 28.0) * (54.0 if i % 2 else 46.0))
		draw_colored_polygon(pts, Palette.COLORS["mustard"])
		draw_arc(c, 39, 0, TAU, 32, Color(PaperKit.PENCIL, 0.7), 2.0, true)
		draw_set_transform(c, -0.18)
		draw_string(Fonts.headline(), Vector2(-50, -2), "GOLD", HORIZONTAL_ALIGNMENT_CENTER, 100, 24, PaperKit.PENCIL)
		draw_string(Fonts.headline(), Vector2(-50, 19), "BADGE", HORIZONTAL_ALIGNMENT_CENTER, 100, 18, PaperKit.PENCIL)
