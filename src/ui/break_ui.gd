class_name BreakUI
extends CanvasLayer
## Phase 18 screens: the pick-1-of-3 panel every Break Room activity shares, the filing challenge, and the short
## messages (countdowns, laps, new records). Lobby only; everything closes when a case starts.

const NOTE_S: float = 3.5

var question: Dictionary = {}  # what is being asked (public for tests)
var filing: Dictionary = {}  # the running filing game: {mode, partner, sheets, i, end_ms}
var _panel: PanelContainer
var _bar: ProgressBar
var _until_ms: int = 0
var _modal: bool = false
var _notes: VBoxContainer
var _big: Label
var _file_panel: PanelContainer
var _paper: PanelContainer
var _paper_text: Label
var _clock: Label
var _tally: Label
var _lane: Control
var _fall: float = 0.0  # 0 = top, 1 = on the floor


func _games() -> BreakGames:
	return get_parent().get_node("BreakGames") as BreakGames


func _filing_game() -> FilingGame:
	return _games().game("filing") as FilingGame


func _ready() -> void:
	layer = 6
	_panel = UiKit.panel()
	_panel.visible = false
	add_child(_panel)
	UiKit.place(_panel, Vector2(0.5, 0.5), Vector2(-430, -190), Vector2(860, 380))
	_notes = VBoxContainer.new()
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notes.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(_notes)
	UiKit.place(_notes, Vector2(0.5, 0), Vector2(-450, 120), Vector2(900, 160))
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_big = UiKit.outlined("", 110, holder)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(_big, Vector2(0.5, 0.35), Vector2(-400, -80), Vector2(800, 160))
	_build_filing()
	var g := _games()
	g.asked.connect(_on_asked)
	g.closed.connect(close)
	g.note.connect(_on_note)
	_filing_game().began.connect(_on_filing)
	_filing_game().tally.connect(_on_tally)
	_filing_game().ended.connect(_on_filing_end)


func is_open() -> bool:
	return _modal


func _set_modal(on: bool) -> void:
	if on == _modal:
		return
	_modal = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = not on


## Everything away (a case is starting, or the host closed the question).
func close() -> void:
	question = {}
	filing = {}
	_panel.visible = false
	_file_panel.visible = false
	_set_modal(false)


# --- pick 1 of 3 ---------------------------------------------------------------------------------------

func _on_asked(q: Dictionary) -> void:
	question = q
	for c: Node in _panel.get_children():
		_panel.remove_child(c)
		c.queue_free()
	var root := UiKit.vbox(_panel, 14)
	UiKit.label(q["title"], 28, UiKit.INK, root)
	UiKit.label(q["text"], 21, Color(0.3, 0.26, 0.22), root)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 12
	_bar.max_value = 1.0
	_bar.visible = float(q["seconds"]) > 0.0
	root.add_child(_bar)
	_until_ms = Time.get_ticks_msec() + int(float(q["seconds"]) * 1000)
	var row := UiKit.hbox(root, 14)
	for i: int in (q["options"] as Array).size():
		var b := UiKit.button("%d. %s" % [i + 1, q["options"][i]], answer.bind(i), row)
		b.custom_minimum_size = Vector2(262, 84)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_NONE
	UiKit.label("Click, or press 1 to %d.   Esc: never mind" % (q["options"] as Array).size(), 15, Color(0.45, 0.42, 0.38), root)
	_panel.visible = true
	_set_modal(true)


func answer(i: int) -> void:
	if question.is_empty():
		return
	question = {}
	_panel.visible = false
	_set_modal(false)
	Sfx.play_ui(get_tree(), "click")
	_games().request_answer.rpc_id(1, i)


func _unhandled_input(event: InputEvent) -> void:
	if not _modal:
		return
	if event.is_action_pressed("pause_menu"):
		if not filing.is_empty():
			_filing_game().request_quit.rpc_id(1)
		answer(-1)
		get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.physical_keycode >= KEY_1 and k.physical_keycode <= KEY_3:
		var i := k.physical_keycode - KEY_1
		if not filing.is_empty():
			file_sheet(i)
		elif i < (question.get("options", []) as Array).size():
			answer(i)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not question.is_empty() and _bar.visible:
		_bar.value = clampf((_until_ms - Time.get_ticks_msec()) / (float(question["seconds"]) * 1000.0), 0.0, 1.0)
	if not filing.is_empty():
		_tick_filing(delta)


# --- messages ---------------------------------------------------------------------------------------------

func _on_note(text: String, big: bool) -> void:
	if big:
		_big.text = text
		_big.modulate.a = 1.0
		Sfx.play_ui(get_tree(), "ding" if text.is_valid_int() else "whoosh", -6.0)
		var t := _big.create_tween()
		t.tween_property(_big, "modulate:a", 0.0, 0.8).set_delay(0.3)
		return
	while _notes.get_child_count() >= 3:
		var old := _notes.get_child(0)
		_notes.remove_child(old)
		old.queue_free()
	var l := UiKit.outlined(text, 24, _notes)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(NOTE_S)
	tw.tween_callback(l.queue_free)


# --- the filing challenge -----------------------------------------------------------------------------------

func _build_filing() -> void:
	_file_panel = UiKit.panel(Color(0.93, 0.89, 0.8))
	_file_panel.visible = false
	add_child(_file_panel)
	UiKit.place(_file_panel, Vector2(0.5, 0.5), Vector2(-430, -275), Vector2(860, 550))
	var root := UiKit.vbox(_file_panel, 10)
	var head := UiKit.hbox(root, 24)
	UiKit.label("FILING CHALLENGE", 26, UiKit.INK, head)
	_clock = UiKit.label("", 26, Color(0.7, 0.15, 0.12), head)
	_tally = UiKit.label("", 22, UiKit.INK, head)
	_lane = Control.new()
	_lane.custom_minimum_size = Vector2(0, 390)
	_lane.clip_contents = true
	root.add_child(_lane)
	_paper = UiKit.panel(Color(0.99, 0.98, 0.94), Color(0.35, 0.35, 0.4), 2)
	_lane.add_child(_paper)
	_paper.custom_minimum_size = Vector2(380, 110)
	_paper_text = UiKit.label("", 24, UiKit.INK, _paper)
	_paper_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paper_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var row := UiKit.hbox(root, 14)
	for i: int in 3:
		var b := UiKit.button("%d. %s" % [i + 1, FilingGame.CABINETS[i]], file_sheet.bind(i), row)
		b.custom_minimum_size = Vector2(262, 70)
		b.focus_mode = Control.FOCUS_NONE


func _on_filing(info: Dictionary) -> void:
	close()
	filing = info.duplicate()
	filing["i"] = 0
	filing["end_ms"] = Time.get_ticks_msec() + int(float(info["seconds"]) * 1000)
	_on_tally(0, 0 if info["partner"] != "" else -1)
	_file_panel.visible = true
	_set_modal(true)
	_show_sheet()


func _show_sheet() -> void:
	_fall = 0.0
	var i: int = filing["i"]
	_paper.visible = i < (filing["sheets"] as Array).size()
	if _paper.visible:
		_paper_text.text = filing["sheets"][i]
		_paper.rotation = randf_range(-0.05, 0.05)


## Sheets fall faster as you go: 5 s for the first, 2 s from about the 20th.
static func fall_seconds(i: int) -> float:
	return maxf(2.0, 5.0 - i * 0.15)


func _tick_filing(delta: float) -> void:
	var left := maxi(0, (int(filing["end_ms"]) - Time.get_ticks_msec()) / 1000 + 1)
	_clock.text = "%d s" % left
	_fall += delta / fall_seconds(filing["i"])
	_paper.position = Vector2((_lane.size.x - _paper.size.x) / 2 + sin(_fall * 5.0) * 60.0, lerpf(-60.0, _lane.size.y - 30.0, _fall))
	if _fall >= 1.0:
		file_sheet(-1)


func file_sheet(cabinet: int) -> void:
	if filing.is_empty() or int(filing["i"]) >= (filing["sheets"] as Array).size():
		return
	_filing_game().request_file.rpc_id(1, filing["i"], cabinet)
	filing["i"] = int(filing["i"]) + 1
	_show_sheet()


func _on_tally(mine: int, theirs: int) -> void:
	if filing.is_empty():
		return
	if theirs < 0:
		_tally.text = "Filed: %d" % mine
	elif int(filing["mode"]) == FilingGame.Mode.COOP:
		_tally.text = "You + %s: %d" % [filing["partner"], mine + theirs]
	else:
		_tally.text = "You %d : %d %s" % [mine, theirs, filing["partner"]]
	if _file_panel.visible:
		Sfx.play_ui(get_tree(), "paper", -8.0)


func _on_filing_end(text: String) -> void:
	close()
	if text != "":
		_on_note(text, false)
