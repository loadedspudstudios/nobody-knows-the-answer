class_name ArchiveUI
extends CanvasLayer
## Phase 13 screen (any role holder, never ghosts): find-the-file in the Records Archive. Crank open 1 of 3 aisles,
## pick 1 of 3 shelves (by filing date), open 1 of 3 boxes (by code). Shows only what the host sent this client:
## the labels and this player's last result, never which aisle, shelf or box is right.
## P29-10: no computer in here. You work with the things themselves: aisle ends, shelves and cardboard boxes, laid
## out on the archive's counter, and the answer comes back stamped on a card.

const DESIGN: Vector2 = Vector2(1180, 690)
const GREEN_INK: Color = Color(0.18, 0.48, 0.28)

var _panel: Counter
var _view: Dictionary = {}
var _shelf: int = -1
var _lock_until: float = 0.0
var _box_buttons: Array[Button] = []
var _lock_label: Label


func _archive() -> Archive:
	return get_parent().get_node("Archive") as Archive


func _ready() -> void:
	layer = 6
	_panel = Counter.new()
	_panel.visible = false
	add_child(_panel)
	UiKit.fit(_panel, DESIGN, 0.95)
	_archive().view_changed.connect(_on_view)
	_archive().public_changed.connect(func() -> void:
		if _panel.visible:
			_build())
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func is_open() -> bool:
	return _panel.visible


func close() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
	_set_modal(false)


func _set_modal(on: bool) -> void:
	Activity.report(self, "room", on)  # P14-01
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = not on


func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible and event.is_action_pressed("pause_menu"):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _panel.visible:
		return
	var left := _lock_until - Time.get_ticks_msec() / 1000.0
	if _lock_label:
		_lock_label.text = "Dust everywhere. Try again in %ds" % ceili(left) if left > 0.0 else ""
	for b: Button in _box_buttons:
		if is_instance_valid(b):
			b.disabled = left > 0.0


func _on_view(v: Dictionary) -> void:
	if v.is_empty():
		_view = v
		close()
		return
	if int(v.get("open_aisle", -1)) != int(_view.get("open_aisle", -1)):
		_shelf = -1  # a different aisle: start the shelf pick again
	_view = v
	_lock_until = Time.get_ticks_msec() / 1000.0 + float(v.get("lock_s", 0.0))
	if v.get("open", false) and not _panel.visible:
		_panel.visible = true
		_set_modal(true)
		_build()
	elif _panel.visible:
		_build()


func _build() -> void:
	for c: Node in _panel.get_children():
		_panel.remove_child(c)
		c.queue_free()
	_box_buttons = []
	_lock_label = null
	var v := _view
	var a := _archive()
	var found: bool = v.get("found", false)
	PaperKit.tab("✕", close, _panel, PaperKit.TAB_BLUE).position = Vector2(1104, 24)
	PaperKit.line("RECORDS ARCHIVE", 25, _panel, Vector2(66, 36), true, Color(0.25, 0.17, 0.09))
	PaperKit.line("Preserve. Protect. Solve.", 20, _panel, Vector2(344, 38), false, Color(0.96, 0.86, 0.68))
	if found:
		_file_found(str(v.get("last", "")))
		return
	var open_aisle := int(v.get("open_aisle", 1))
	var jammed := int(v.get("jammed", -1))
	var on_ladder: bool = v.get("on_ladder", false)
	# 1. Aisle (cranking moves the shelving: mind your teammates).
	_heading("1", "Crank open an aisle", Vector2(44, 92))
	for i: int in 3:
		var t := _thing(Thing.Kind.AISLE, Rect2(44, 136 + i * 126, 330, 116), str(v["aisles"][i]))
		t.on = i == open_aisle
		t.disabled = t.on or jammed != -1
		t.pressed.connect(func() -> void:
			Sfx.play_ui(get_tree(), "click")
			a.request_crank.rpc_id(1, i))
	# 2. Shelf (filed Jan-Apr, May-Aug, Sep-Dec), the top one on top. That one needs the ladder.
	_heading("2", "Pick a shelf by filing date", Vector2(410, 92))
	for k: int in 3:
		var t := _thing(Thing.Kind.SHELF, Rect2(410, 136 + (2 - k) * 126, 360, 126), str(v["shelves"][k]))
		t.sub = ["bottom", "middle", "top" if on_ladder else "top: needs the ladder"][k]
		t.on = k == _shelf
		t.ladder = k == Archive.TOP_SHELF and not on_ladder
		t.pressed.connect(func() -> void:
			Sfx.play_ui(get_tree(), "click")
			_shelf = k
			_build())
	# 3. Box (by code).
	_heading("3", "Open a box", Vector2(806, 92))
	for j: int in 3:
		var t := _thing(Thing.Kind.BOX, Rect2(806, 136 + j * 126, 330, 118), str(v["boxes"][j]))
		t.disabled = _shelf == -1
		t.pressed.connect(func() -> void:
			Sfx.play_ui(get_tree(), "paper")
			a.request_pick.rpc_id(1, open_aisle, _shelf, j))
		if _shelf != -1:
			_box_buttons.append(t)
	_card(str(v.get("last", "")), jammed != -1)


func _heading(n: String, words: String, at: Vector2) -> void:
	var dot := PaperKit.make(PaperKit.Bit.STICKY, _panel, at, Vector2(32, 32), -4, Palette.COLORS["mustard"])
	dot.text = n
	PaperKit.line(words, 25, _panel, at + Vector2(44, -1), false, Color(0.98, 0.93, 0.83))


func _thing(kind: Thing.Kind, r: Rect2, words: String) -> Thing:
	var t := Thing.new()
	t.kind = kind
	t.words = words
	t.position = r.position
	t.size = r.size
	t.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_panel.add_child(t)
	return t


## The index card along the bottom: what to ask for, and what the last box turned out to hold.
func _card(last: String, moving: bool) -> void:
	var at := Vector2(44, 536)
	PaperKit.make(PaperKit.Bit.SHEET, _panel, at, Vector2(1092, 122), -0.3)
	PaperKit.paperclip(_panel, at + Vector2(18, -18), 6)
	var bad := last.begins_with("MISFILED")
	var words := last.trim_prefix("MISFILED!").strip_edges() if last != "" else ("The shelves are moving. Mind your toes." if moving else "Pick a shelf, then a box.")
	PaperKit.paragraph(words, 20, _panel, Rect2(at + Vector2(62, 14), Vector2(760 if bad else 980, 62)), true, 14)
	PaperKit.line("Somebody on the team has the reference: an aisle, a filing date and a box code. Ask them.", 20, _panel, at + Vector2(62, 82), false, PaperKit.FAINT.darkened(0.2))
	_lock_label = PaperKit.line("", 19, _panel, at + Vector2(800, 83), false, PaperKit.STAMP_RED)
	if bad:
		PaperKit.stamp(_panel, at + Vector2(886, 22), "MISFILED", -5)


func _file_found(last: String) -> void:
	PaperKit.make(PaperKit.Bit.SHEET, _panel, Vector2(300, 126), Vector2(580, 500), 2.0, PaperKit.MANILA_DARK)
	PaperKit.make(PaperKit.Bit.SHEET, _panel, Vector2(300, 126), Vector2(580, 500), -1.0, PaperKit.MANILA)
	PaperKit.make(PaperKit.Bit.SHEET, _panel, Vector2(326, 154), Vector2(528, 442), 0.6)
	PaperKit.paperclip(_panel, Vector2(352, 132), -5)
	PaperKit.line("Found it", 46, _panel, Vector2(400, 180))
	PaperKit.stamp(_panel, Vector2(640, 196), "FILE FOUND", 7, GREEN_INK)
	var words := last.trim_prefix("FOUND IT.").strip_edges() if last.begins_with("FOUND") or last.begins_with("Already") else "Somebody on the team already found this case's file."
	PaperKit.paragraph(words, 22, _panel, Rect2(366, 270, 450, 130), true)
	PaperKit.make(PaperKit.Bit.RULE, _panel, Vector2(366, 412), Vector2(450, 4))
	PaperKit.paragraph("It's at the station of whoever handles that kind of record. Ask them to read it out or print it.", 23, _panel, Rect2(366, 430, 450, 120))


## The archive's wooden counter with a brass name plate.
class Counter:
	extends Control

	func _draw() -> void:
		var wood := Palette.COLORS["wood"] as Color
		draw_style_box(RetroScreen.box(Color(0.05, 0.04, 0.03, 0.4), Color.TRANSPARENT, 0, 18), Rect2(Vector2(8, 12), size))
		draw_style_box(RetroScreen.box(wood.darkened(0.42), wood.darkened(0.62), 4, 16), Rect2(Vector2.ZERO, size))
		draw_style_box(RetroScreen.box(wood.darkened(0.26), wood.darkened(0.48), 2, 10), Rect2(14, 14, size.x - 28, size.y - 28))
		for i: int in 5:  # planks
			var y := 14 + (size.y - 28) * (i + 1) / 6.0
			draw_line(Vector2(16, y), Vector2(size.x - 16, y), wood.darkened(0.36), 2.0)
		draw_style_box(RetroScreen.box(Color(0.80, 0.64, 0.30), Color(0.52, 0.38, 0.14), 2, 5), Rect2(44, 28, 280, 42))
		for x: float in [53.0, 315.0]:
			draw_circle(Vector2(x, 49), 3.2, Color(0.45, 0.32, 0.12))


## One thing on the counter you can pick: the end of an aisle, a shelf, or a box.
class Thing:
	extends Button
	enum Kind { AISLE, SHELF, BOX }
	const CARD: Color = Color(0.80, 0.63, 0.42)
	var kind: Kind = Kind.BOX
	var words: String = ""
	var sub: String = ""
	var on: bool = false
	var ladder: bool = false

	func _draw() -> void:
		var lit := is_hovered() and not disabled
		var r := Rect2(Vector2.ZERO, size)
		match kind:
			Kind.AISLE:
				_aisle(r)
			Kind.SHELF:
				_shelf_row(r)
			Kind.BOX:
				_box(r)
		if kind == Kind.BOX and disabled:
			draw_rect(r, Color(0.20, 0.13, 0.08, 0.45))
		if lit or on:  # the same pale line the office uses for whatever you're about to touch
			draw_style_box(RetroScreen.box(Color.TRANSPARENT, Color(0.80, 0.94, 1.0) if lit else Palette.COLORS["mustard"], 4, 8), r.grow(3))

	func _label(at: Rect2, text_words: String, pt: int) -> void:
		draw_rect(Rect2(at.position + Vector2(2, 3), at.size), Color(0.1, 0.07, 0.04, 0.25))
		draw_rect(at, PaperKit.PAPER)
		draw_rect(at, PaperKit.PAPER_EDGE, false, 1.4)
		while pt > 12 and Fonts.typed().get_string_size(text_words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > at.size.x - 12:
			pt -= 1
		draw_string(Fonts.typed(), Vector2(at.position.x, at.get_center().y + pt * 0.34), text_words, HORIZONTAL_ALIGNMENT_CENTER, at.size.x, pt, PaperKit.PENCIL)

	func _aisle(r: Rect2) -> void:
		var steel := (Palette.COLORS["steel"] as Color).lightened(0.08)
		draw_style_box(RetroScreen.box(steel, steel.darkened(0.45), 3, 7), r)
		draw_rect(Rect2(8, 8, r.size.x - 16, 7), steel.lightened(0.22))
		_label(Rect2(100, 24, r.size.x - 116, 38), words, 19)
		draw_string(Fonts.hand(), Vector2(100, 95), "open" if on else "crank it", HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 116, 23, Color.WHITE if not disabled or on else Color(1, 1, 1, 0.45))
		var c := Vector2(52, r.size.y / 2 + 2)  # the hand wheel
		draw_circle(c + Vector2(2, 3), 33, Color(0, 0, 0, 0.22))
		draw_arc(c, 29, 0, TAU, 32, PaperKit.PENCIL, 9, true)
		draw_arc(c, 29, 0, TAU, 32, Palette.COLORS["coral"], 5, true)
		for i: int in 3:
			var d := Vector2.from_angle(TAU * i / 3.0 + (0.5 if on else -0.4))
			draw_line(c, c + d * 27, PaperKit.PENCIL, 6, true)
		draw_circle(c, 8, Palette.COLORS["coral"])

	func _shelf_row(r: Rect2) -> void:
		var steel := (Palette.COLORS["steel"] as Color)
		draw_rect(r, steel.darkened(0.52))
		draw_rect(Rect2(0, 0, 12, r.size.y), steel)
		draw_rect(Rect2(r.size.x - 12, 0, 12, r.size.y), steel)
		var y := r.size.y - 14.0
		for i: int in 4:  # what's on it
			var w := 66.0
			var h: float = [58.0, 50.0, 62.0, 54.0][(i + words.length()) % 4]
			var b := Rect2(26 + i * 80, y - h, w, h)
			var col := CARD.darkened(0.06 * (i % 3))
			draw_rect(b, col)
			draw_rect(Rect2(b.position, Vector2(w, 12)), col.lightened(0.14))
			draw_rect(b, col.darkened(0.45), false, 2)
			draw_rect(Rect2(b.position + Vector2(18, 22), Vector2(30, 14)), PaperKit.PAPER)
		draw_rect(Rect2(0, y, r.size.x, 14), steel.lightened(0.12))
		draw_rect(Rect2(0, y + 11, r.size.x, 3), steel.darkened(0.3))
		_label(Rect2(26, 10, 130, 30), words, 17)
		draw_string(Fonts.hand(), Vector2(168, 32), sub, HORIZONTAL_ALIGNMENT_LEFT, 180, 20, Palette.COLORS["mustard"] if ladder else Color(0.95, 0.95, 0.95))

	func _box(r: Rect2) -> void:
		var side := Rect2(10, 26, r.size.x - 20, r.size.y - 30)
		draw_rect(Rect2(side.position + Vector2(4, 6), side.size), Color(0, 0, 0, 0.22))
		draw_rect(side, CARD)
		draw_rect(side, CARD.darkened(0.5), false, 2.5)
		var up := 6.0 if is_hovered() and not disabled else 0.0  # the lid lifts when you reach for it
		var lid := Rect2(3, 6 - up, r.size.x - 6, 30)
		draw_rect(lid, CARD.lightened(0.16))
		draw_rect(lid, CARD.darkened(0.5), false, 2.5)
		_label(Rect2(66, 48, r.size.x - 132, 42), "BOX " + words, 24)
		draw_style_box(RetroScreen.box(CARD.darkened(0.55), Color.TRANSPARENT, 0, 6), Rect2(r.size.x / 2 - 24, 96, 48, 11))
