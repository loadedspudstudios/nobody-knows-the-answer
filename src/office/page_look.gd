class_name PageLook
extends Control
## P24-02: what makes each kind of page look like what it is, before you can read a word of it: tractor holes down the
## sides of a phone record, green bars on a bank printout, a staple in a transcript, a coloured band on a lab report.
## Drawn under the words. The words themselves are laid out by SheetRenderer, which asks inset() what room is left.

const BAND: float = 50.0
const GREEN_BAR: Color = Color(0.80, 0.91, 0.79)
const BLUE_BAR: Color = Color(0.86, 0.90, 0.95)
const LAB_COLORS: Dictionary = {"sequence": Color(0.80, 0.52, 0.10), "result": Color(0.72, 0.27, 0.30), "test": Color(0.12, 0.47, 0.42)}

var type: String = ""
var d: Dictionary = {}


## Room taken by the look itself: left, top, right, bottom.
static func inset(t: String) -> Vector4:
	match t:
		EvidenceType.BANK, EvidenceType.PHONE, EvidenceType.LOG:
			return Vector4(48, 24, 48, 24)
		EvidenceType.LAB, EvidenceType.TIMELINE, EvidenceType.SAMPLE, EvidenceType.IDENT, EvidenceType.CLASH, EvidenceType.CHANCE:
			return Vector4(28, BAND + 16, 28, 24)
		EvidenceType.PRINT:
			return Vector4(46, 40, 28, 24)
		EvidenceType.TRANSCRIPT:
			return Vector4(34, 46, 28, 24)
	return Vector4(28, 24, 28, 24)


## Where the picture goes, if this kind of page always has one.
static func has_picture(t: String, kind: String) -> bool:
	return t in [EvidenceType.PHOTO, EvidenceType.STILL, EvidenceType.PRINT, EvidenceType.MAP] or kind in ["photo", "print", "mugshot", "map"]


## One colour per kind of test, told apart by the title.
static func lab_color(title: String) -> Color:
	return LAB_COLORS["sequence"] if title.contains("sequence") else (LAB_COLORS["result"] if title.contains("result") else LAB_COLORS["test"])


func _draw() -> void:
	match type:
		EvidenceType.BANK, EvidenceType.PHONE, EvidenceType.LOG:
			_tractor(GREEN_BAR if type == EvidenceType.BANK else BLUE_BAR, type != EvidenceType.LOG)
		EvidenceType.LAB:
			_band(lab_color(str(d.get("title", ""))), "LAB REPORT")
		EvidenceType.IDENT:
			_band(EvidenceType.color(Roles.FIELD), "ID REPORT", false)
		EvidenceType.CLASH:
			_band(Look.RED, "CAN'T BOTH BE TRUE", false)
		EvidenceType.CHANCE:
			_band(Look.ORANGE, "WHO COULD HAVE DONE IT", false)
		EvidenceType.SAMPLE:
			for i: int in int(size.x / 34.0) + 2:  # a red striped evidence seal
				draw_colored_polygon(PackedVector2Array([Vector2(i * 34 - 34, BAND), Vector2(i * 34 - 17, BAND), Vector2(i * 34 + 17, 0), Vector2(i * 34, 0)]), Look.RED)
			_plate("EVIDENCE", 0.0)
		EvidenceType.TIMELINE:
			_ruler(Rect2(0, 0, size.x, BAND), Look.TAG)
		EvidenceType.PRINT:
			_ruler(Rect2(0, 0, size.x, 26), Color.WHITE)
			_side_ruler()
		EvidenceType.STATEMENT:
			_lines(PaperKit.PAPER_EDGE)
			_signature()
		EvidenceType.TRANSCRIPT:
			_lines(Color(0.62, 0.72, 0.84))
			draw_line(Vector2(20, 30), Vector2(52, 14), Color(0.30, 0.32, 0.36), 6.0, true)  # the staple
			draw_line(Vector2(21, 28), Vector2(51, 13), Color(0.80, 0.83, 0.87), 2.5, true)
			var c := size.x
			draw_colored_polygon(PackedVector2Array([Vector2(c - 44, 0), Vector2(c, 44), Vector2(c, 0)]), Color(0.35, 0.28, 0.22, 0.35))
			draw_colored_polygon(PackedVector2Array([Vector2(c - 44, 0), Vector2(c - 44, 44), Vector2(c, 44)]), PaperKit.PAPER.darkened(0.10))
		EvidenceType.MAP:
			for i: int in 3:  # folds
				var x := size.x * (i + 1) / 4.0
				draw_rect(Rect2(x, 0, size.x / 4.0, size.y), Color(0.20, 0.35, 0.15, 0.07 if i % 2 == 0 else 0.0))
				draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.25, 0.30, 0.18, 0.28), 2.0)
			draw_line(Vector2(0, size.y / 2), Vector2(size.x, size.y / 2), Color(0.25, 0.30, 0.18, 0.28), 2.0)
		EvidenceType.PROFILE:
			for i: int in 7:
				draw_line(Vector2(0, 90 + i * 34), Vector2(size.x, 90 + i * 34), Color(0.35, 0.45, 0.55, 0.22), 4.0 if i % 2 == 0 else 2.0)


## What the paper itself is made of.
static func paper(t: String) -> Color:
	match t:
		EvidenceType.PHOTO, EvidenceType.STILL, EvidenceType.PRINT:
			return Color(0.985, 0.985, 0.98)
		EvidenceType.BANK, EvidenceType.PHONE, EvidenceType.LOG:
			return Color(0.975, 0.975, 0.955)
		EvidenceType.MAP:
			return Color(0.89, 0.93, 0.80)
		EvidenceType.PROFILE:
			return Color(0.86, 0.89, 0.92)
	return PaperKit.PAPER


func _band(c: Color, words: String, flask_too: bool = true) -> void:
	Look.gradient(get_canvas_item(), Rect2(0, 0, size.x, BAND), 0, c.lightened(0.12), c)
	draw_line(Vector2(0, BAND), Vector2(size.x, BAND), Look.INK, 4.0)
	draw_string(Fonts.bold(), Vector2(28, 37), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)
	if not flask_too:
		return
	# a little flask, so nobody has to read it
	var at := Vector2(size.x - 48, 8)
	var flask := PackedVector2Array([at + Vector2(9, 0), at + Vector2(17, 0), at + Vector2(17, 12), at + Vector2(28, 34), at + Vector2(-2, 34), at + Vector2(9, 12)])
	draw_colored_polygon(flask, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([at + Vector2(4, 22), at + Vector2(22, 22), at + Vector2(27, 33), at + Vector2(-1, 33)]), c.lightened(0.35))


func _plate(words: String, y: float) -> void:
	var w := Fonts.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 36
	draw_style_box(RetroScreen.box(PaperKit.PAPER, Look.INK, 3, 6), Rect2((size.x - w) / 2, y + 6, w, BAND - 12))
	draw_string(Fonts.bold(), Vector2(0, y + 36), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Look.RED)
	draw_line(Vector2(0, y + BAND), Vector2(size.x, y + BAND), Look.INK, 3.0)


## Fan-fold computer paper: bars across, a strip of holes down each side.
func _tractor(bar: Color, bars: bool) -> void:
	if bars:
		var y := 92.0
		while y < size.y:
			draw_rect(Rect2(34, y, size.x - 68, 24), bar)
			y += 48.0
	for x: float in [17.0, size.x - 17.0]:
		var y := 16.0
		while y < size.y:
			draw_circle(Vector2(x, y), 7.5, Color(0.42, 0.36, 0.32))
			y += 33.0
	for x: float in [34.0, size.x - 34.0]:
		for i: int in int(size.y / 12.0):
			draw_line(Vector2(x, i * 12.0), Vector2(x, i * 12.0 + 6.0), Color(0.62, 0.60, 0.56), 1.5)


func _ruler(r: Rect2, c: Color) -> void:
	draw_rect(r, c)
	for i: int in int(r.size.x / 10.0) + 1:
		var tall := r.size.y * (0.62 if i % 5 == 0 else 0.32)
		draw_line(Vector2(i * 10.0, r.end.y), Vector2(i * 10.0, r.end.y - tall), Look.INK, 2.5 if i % 5 == 0 else 1.5)
	draw_line(Vector2(0, r.end.y), r.end, Look.INK, 3.0)


func _side_ruler() -> void:
	draw_rect(Rect2(0, 26, 26, size.y), Color.WHITE)
	for i: int in int(size.y / 10.0):
		draw_line(Vector2(26, 26 + i * 10.0), Vector2(26 - (16 if i % 5 == 0 else 8), 26 + i * 10.0), Look.INK, 2.5 if i % 5 == 0 else 1.5)
	draw_line(Vector2(26, 26), Vector2(26, size.y), Look.INK, 3.0)


func _lines(c: Color) -> void:
	var y := 130.0
	while y < size.y - 104.0:
		draw_line(Vector2(20, y), Vector2(size.x - 20, y), Color(c, 0.42), 1.5)
		y += 27.0
	draw_line(Vector2(22, 60), Vector2(22, size.y - 104), Color(Look.RED, 0.35), 2.0)


## Whoever said it signed it.
func _signature() -> void:
	var who := str(BoardPiece.describe(d)["who"])
	var x := size.x - 142.0
	var y := size.y - 34.0
	draw_line(Vector2(x, y), Vector2(size.x - 20, y), Look.INK, 2.0)
	draw_string(Fonts.hand(), Vector2(x, y + 17), "signed", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PaperKit.FAINT)
	var pt := 30
	while pt > 14 and Fonts.scrawl().get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > 118.0:
		pt -= 1
	draw_string(Fonts.scrawl(), Vector2(x + 4, y - 4), who, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, Look.BLUE.darkened(0.2))


## P24-01: the white sticker with the number, what it is, who sent it and what has been done to it.
class LabelBit:
	extends Control
	const SIZE: Vector2 = Vector2(236, 84)
	var d: Dictionary = {}

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, SIZE)
		var l: Dictionary = d.get("label", {})
		draw_style_box(RetroScreen.box(Color(0.16, 0.1, 0.05, 0.25), Color.TRANSPARENT, 0, 8), Rect2(Vector2(4, 5), SIZE))
		draw_style_box(RetroScreen.box(Color.WHITE, Look.INK, 3, 8), r)
		var block := Rect2(4, 4, 70, SIZE.y - 8)
		var from: Array = l.get("from", [])
		for i: int in from.size():
			draw_rect(Rect2(block.position + Vector2(0, block.size.y / from.size() * i), Vector2(block.size.x, block.size.y / from.size())), EvidenceType.color(from[i]))
		draw_line(Vector2(block.end.x, 3), Vector2(block.end.x, SIZE.y - 3), Look.INK, 3.0)
		var no := EvidenceType.number(d)
		if no == "":
			no = "#?"  # still in the machine
		draw_string(Fonts.bold(), Vector2(4, SIZE.y / 2 + 13), no, HORIZONTAL_ALIGNMENT_CENTER, 70, 38 if no.length() < 4 else 30, Look.INK)
		var x := block.end.x + 9.0
		var w := SIZE.x - x - 6.0
		var put := func(words: String, font: Font, pt: int, y: float, c: Color) -> void:
			while pt > 11 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > w:
				pt -= 1
			draw_string(font, Vector2(x, y), words, HORIZONTAL_ALIGNMENT_LEFT, w, pt, c)
		put.call(str(EvidenceType.NAMES.get(EvidenceType.of_sheet(d), "")), Fonts.bold(), 22, 25.0, Look.INK)
		var by := str(l.get("by", ""))
		put.call(EvidenceType.origin(d) + (" · " + by if by != "" else ""), Fonts.hand(), 18, 48.0, PaperKit.PENCIL)
		put.call(str(l.get("state", "")), Fonts.bold(), 20, 73.0, Look.RED)
