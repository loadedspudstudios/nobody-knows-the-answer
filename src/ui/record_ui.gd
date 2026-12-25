class_name RecordUI
extends Control
## P21-02: one old case on a desk (team photo, worst mistake, what the agency said, its board) and the binder with all
## of them. The host decides how much of a record you get: the accusation and the board are sealed if you weren't there.

signal closed

const DESIGN: Vector2 = Vector2(1180, 716)
const ROWS: int = 7

var rows: Array = []  # the binder, newest first
var record: Dictionary = {}
var _desk: Desk
var _page: int = 0
var _board_spot: TextureRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var d := _director()
	d.index_received.connect(func(list: Array) -> void:
		rows = list.duplicate()
		rows.reverse()
		if visible and record.is_empty():
			_show_binder())
	d.record_received.connect(func(r: Dictionary) -> void:
		if visible:
			record = r
			_show_record())
	d.record_board_received.connect(func(id: int, pic: Texture2D) -> void:
		if visible and int(record.get("id", 0)) == id and is_instance_valid(_board_spot):
			_board_spot.texture = pic)


func _director() -> Director:
	return get_tree().current_scene.get_node("Director") as Director


## `id` 0 = the binder.
func open(id: int) -> void:
	record = {}
	_page = 0
	visible = true
	if _desk == null:
		_desk = Desk.make(self, DESIGN, Desk.Top.WOOD, 0.95)
		_desk.closed.connect(close)
	_desk.visible = true
	_desk.lay_out("CASE ARCHIVE")
	_director().request_index.rpc_id(1)
	if id > 0:
		read(id)


func read(id: int) -> void:
	_director().request_record.rpc_id(1, id)


func close() -> void:
	if not visible:
		return
	visible = false
	_desk.visible = false
	closed.emit()


# --- the binder -------------------------------------------------------------------------------

func _show_binder() -> void:
	record = {}
	var solved := rows.filter(func(r: Dictionary) -> bool: return r["solved"]).size()
	_desk.lay_out("CASE ARCHIVE", "%d cases, %d solved. We don't talk about the others." % [rows.size(), solved])
	PaperKit.make(PaperKit.Bit.SHEET, _desk, Vector2(46, 92), Vector2(1088, 540), 0.5, PaperKit.MANILA)
	PaperKit.make(PaperKit.Bit.SHEET, _desk, Vector2(52, 90), Vector2(1076, 536), 0.0)
	for i: int in ROWS:
		var at := _page * ROWS + i
		if at < rows.size():
			_row(rows[at], Rect2(70, 104 + i * 73, 1040, 66))
	var pages := maxi(1, ceili(rows.size() / float(ROWS)))
	_turner("◀ Newer", _page > 0, 46, func() -> void: _flip(-1))
	_turner("Older ▶", _page < pages - 1, 914, func() -> void: _flip(1))
	var n := PaperKit.line("Page %d of %d" % [_page + 1, pages], 26, _desk, Vector2(490, 652), false, _desk.ink())
	n.size = Vector2(200, 34)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _flip(step: int) -> void:
	_page += step
	_show_binder()


func _row(r: Dictionary, at: Rect2) -> void:
	var b := PaperKit.tab("", read.bind(int(r["id"])), _desk, Look.CARD)
	b.position = at.position
	b.size = at.size
	PaperKit.line("#%s" % r["number"], 32, b, Vector2(18, 10), false, PaperKit.STAMP_RED)
	PaperKit.paragraph(str(r["title"]), 28, b, Rect2(104, 3, 560, 34))
	PaperKit.paragraph(str(r["mistake"]) if r["mistake"] != "" else "Filed before anybody wrote things down.", 20, b, Rect2(104, 34, 600, 26)).add_theme_color_override("font_color", PaperKit.FAINT.darkened(0.15))
	PaperKit.line(str(r["when"]).get_slice("T", 0), 20, b, Vector2(724, 21), false, PaperKit.FAINT)
	PaperKit.stamp(b, Vector2(846, 11), "GOLD" if r["gold"] else ("SOLVED" if r["solved"] else "FAILED"), -2, _verdict_color(r))
	var s := PaperKit.line(str(int(r["score"])), 34, b, Vector2(962, 9))
	s.size = Vector2(60, 40)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


static func _verdict_color(r: Dictionary) -> Color:
	return Look.GOLD.darkened(0.28) if r["gold"] else (Look.GREEN if r["solved"] else PaperKit.STAMP_RED)


func _turner(words: String, on: bool, x: float, cb: Callable) -> void:
	var b := PaperKit.tab(words, cb, _desk, Look.GOLD, 26)
	b.position = Vector2(x, 644)
	b.size = Vector2(220, 50)
	b.disabled = not on


# --- one record -------------------------------------------------------------------------------

func _show_record() -> void:
	var r := record
	_board_spot = null
	_desk.lay_out("CASE #%s" % r["number"], str(r["title"]))
	_photo(r)
	var caught: Dictionary = (_director().agency_public.get("caught", {}) as Dictionary).get(str(r["number"]), {})
	if not caught.is_empty():  # P34-12
		CaughtRow.make(_desk, Vector2(690, 8), caught, _desk.ink())
	_people(r["people"])
	_facts(r)
	_accusation(r)
	var i := _place_of(int(r["id"]))
	_turner("◀ Newer", i > 0, 46, func() -> void: read(int(rows[i - 1]["id"])))
	_turner("Older ▶", i >= 0 and i < rows.size() - 1, 392, func() -> void: read(int(rows[i + 1]["id"])))
	var all := PaperKit.tab("All cases", func() -> void:
		_page = maxi(0, i) / ROWS
		_show_binder(), _desk, Look.CARD, 26)
	all.position = Vector2(276, 644)
	all.size = Vector2(106, 50)


func _place_of(id: int) -> int:
	for i: int in rows.size():
		if int(rows[i]["id"]) == id:
			return i
	return -1


func _photo(r: Dictionary) -> void:
	var people: Array = r["people"]
	var pic := PaperKit.photo(_desk, Vector2(46, 92), Vector2(566, 322), -0.8, null, "photo", "")
	if people.is_empty():
		PaperKit.paragraph("No photo. Nobody had a camera yet.", 26, pic, Rect2(30, 256, 500, 40))
		return
	var tex := await TeamPhoto.take(self, people)
	if tex and is_instance_valid(pic):
		var t := TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.position = Vector2(14, 14)
		t.size = Vector2(538, 294)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.add_child(t)


func _people(people: Array) -> void:
	var w := 278.0
	for i: int in mini(4, people.size()):
		var p: Dictionary = people[i]
		var at := Vector2(46 + (i % 2) * (w + 10), 424 + (i / 2) * 106)
		PaperKit.make(PaperKit.Bit.SHEET, _desk, at, Vector2(w, 98), [-0.6, 0.5, 0.4, -0.5][i])
		PaperKit.paragraph(str(p["name"]), 30, _desk, Rect2(at + Vector2(14, 4), Vector2(w - 28, 36)))
		PaperKit.paragraph(Titles.title_name(p["title"]) if str(p["title"]) != "" else "Untitled", 23, _desk, Rect2(at + Vector2(14, 37), Vector2(w - 28, 29))).add_theme_color_override("font_color", PaperKit.STAMP_RED)
		PaperKit.paragraph(Roles.display(p["roles"]), 19, _desk, Rect2(at + Vector2(14, 66), Vector2(w - 28, 26)), false, 10).add_theme_color_override("font_color", PaperKit.FAINT.darkened(0.15))


func _facts(r: Dictionary) -> void:
	PaperKit.make(PaperKit.Bit.SHEET, _desk, Vector2(636, 92), Vector2(498, 262), 0.6)
	PaperKit.paperclip(_desk, Vector2(1090, 78), 4)
	var cat: Dictionary = CaseLibrary.CATEGORIES.get(str(r["category"]), {})
	var facts: Array = [["Filed", str(r["when"]).get_slice("T", 0)], ["Type", str(cat.get("name", "Unknown"))],
		["Took", ResumeStore.clock(float(r["seconds"])) if float(r["seconds"]) >= 0.0 else "Too long"], ["Score", str(int(r["score"]))]]
	for i: int in facts.size():
		var at := Vector2(660 + (i % 2) * 150, 104 + (i / 2) * 58)
		PaperKit.line(str(facts[i][0]).to_upper(), 17, _desk, at, false, PaperKit.FAINT)
		PaperKit.line(str(facts[i][1]), 25, _desk, at + Vector2(0, 17))
	PaperKit.stamp(_desk, Vector2(974, 128), "GOLD BADGE" if r["gold"] else ("SOLVED" if r["solved"] else "FAILED"), -7, _verdict_color(r))
	PaperKit.make(PaperKit.Bit.STICKY, _desk, Vector2(656, 228), Vector2(458, 112), -0.6, Color(0.985, 0.87, 0.42))
	PaperKit.line("WORST MISTAKE", 18, _desk, Vector2(676, 236), false, PaperKit.STAMP_RED)
	PaperKit.paragraph(str(r["mistake"]) if r["mistake"] != "" else "Nobody wrote it down. That was the mistake.", 29, _desk, Rect2(676, 257, 420, 76), false, 18)


func _accusation(r: Dictionary) -> void:
	PaperKit.make(PaperKit.Bit.SHEET, _desk, Vector2(636, 364), Vector2(498, 330), -0.3)
	PaperKit.line("WHAT THE AGENCY SAID", 18, _desk, Vector2(658, 374), false, PaperKit.FAINT)
	if r["sealed"]:
		PaperKit.stamp(_desk, Vector2(812, 470), "SEALED", -6)
		PaperKit.paragraph("Only the people who worked this case may read it. It might come up again." if not (r["people"] as Array).is_empty()
			else "This one is older than the filing cabinet.", 23, _desk, Rect2(690, 540, 390, 90)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	var chosen: Dictionary = r["chosen"]
	if chosen.is_empty():
		PaperKit.paragraph("Nothing. The clock beat them to it.", 26, _desk, Rect2(658, 404, 450, 60))
	var y := 398.0
	for f: String in (["who", "how", "why"] if not chosen.is_empty() else []):
		var pen := Newspaper.Pen.new()
		pen.ok = r["correct"].get(f, false)
		pen.unknown = r.get("kept", false)
		pen.position = Vector2(652, y)
		pen.size = Vector2(32, 32)
		_desk.add_child(pen)
		PaperKit.line(f.to_upper(), 19, _desk, Vector2(690, y + 6), false, PaperKit.FAINT)
		PaperKit.paragraph(str(chosen.get(f, "?")), 22, _desk, Rect2(738, y, 378, 44), false, 13)
		y += 46.0
	var frame := PaperKit.make(PaperKit.Bit.SHEET, _desk, Vector2(654, 542), Vector2(462, 140), 0.0, PaperKit.MANILA)
	PaperKit.line("Their board", 19, frame, Vector2(10, 2), false, PaperKit.FAINT.darkened(0.2))
	_board_spot = TextureRect.new()
	_board_spot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_board_spot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_board_spot.position = Vector2(8, 28)
	_board_spot.size = Vector2(446, 104)
	frame.add_child(_board_spot)
