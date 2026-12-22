class_name SupervisorUI
extends CanvasLayer
## P19-03 screens: the Supervisor on the intercom (pick 1 of 3 replies) and the Bureaucrat's form (three boxes, three
## choices each). Same look and keys as the Break Room's pick-1-of-3 panel.

var picks: Array[int] = [-1, -1, -1]  # the form's boxes (public for tests)
var mode: String = ""  # "ask", "form" or ""
var _panel: Desk
var _boxes: Array = []  # rows of three buttons
var _verdict: Label
var _file: Button


func _calls() -> SupervisorCalls:
	return get_parent().get_node("SupervisorCalls") as SupervisorCalls


func _ready() -> void:
	layer = 6
	_panel = Desk.make(self, Vector2(1000, 560), Desk.Top.WOOD, 0.85)
	_panel.closed.connect(close)
	var c := _calls()
	c.asked.connect(_on_asked)
	c.form_opened.connect(_on_form)
	c.rejected.connect(_on_rejected)
	c.closed.connect(func(which: String) -> void:
		if which in ["", mode]:
			close())


func is_open() -> bool:
	return mode != ""


func close() -> void:
	if mode != "":
		_set_mode("")


func _set_mode(m: String) -> void:
	var was := mode != ""
	mode = m
	_panel.visible = m != ""
	if was == (m != ""):
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if was else Input.MOUSE_MODE_VISIBLE
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = was


# --- the intercom --------------------------------------------------------------------------------------

func _on_asked(question: String, options: Array) -> void:
	_panel.resize(Vector2(1000, 560), 0.85)
	_panel.lay_out("THE SUPERVISOR", "on the intercom")
	PaperKit.make(PaperKit.Bit.SHEET, _panel, Vector2(54, 98), Vector2(892, 178), -0.4)
	PaperKit.paragraph("“%s”" % question, 46, _panel, Rect2(86, 112, 828, 152), false, 24)
	_panel.row(Rect2(54, 304, 892, 222), options, answer)
	_set_mode("ask")


func answer(i: int) -> void:
	if mode != "ask":
		return
	_set_mode("")
	Sfx.play_ui(get_tree(), "click")
	_calls().request_answer.rpc_id(1, i)


# --- the form ---------------------------------------------------------------------------------------------

func _on_form(info: Dictionary) -> void:
	picks = [-1, -1, -1]
	_boxes = []
	_panel.resize(Vector2(1000, 690), 0.92)
	_panel.lay_out(str(info["title"]), "for %s" % Net.display_name(int(info["for"])))
	PaperKit.make(PaperKit.Bit.SHEET, _panel, Vector2(54, 94), Vector2(892, 470), -0.3)
	PaperKit.paragraph(str(info["line"]), 34, _panel, Rect2(82, 104, 836, 84), false, 20).add_theme_color_override("font_color", PaperKit.STAMP_RED)
	for r: int in 3:
		var spec: Dictionary = Barks.FORM_ROWS[r]
		var y := 200.0 + r * 118
		PaperKit.line("%d. %s" % [r + 1, spec["label"]], 32, _panel, Vector2(82, y + 28))
		var buttons: Array[PickCard] = []
		for i: int in 3:
			buttons.append(PickCard.make(_panel, Rect2(282 + i * 214, y, 204, 104), spec["options"][i], tick.bind(r, i)))
		_boxes.append(buttons)
	_file = PaperKit.tab("File it", file, _panel, Palette.COLORS["plant"], 36)
	_file.position = Vector2(54, 588)
	_file.size = Vector2(230, 68)
	_file.disabled = true
	_verdict = PaperKit.line("Tick one in each row.", 32, _panel, Vector2(312, 600), false, _panel.ink())
	_set_mode("form")


func tick(row: int, i: int) -> void:
	picks[row] = i
	for j: int in 3:
		(_boxes[row][j] as PickCard).choose(j == i)
	_file.disabled = picks.has(-1)
	Sfx.play_ui(get_tree(), "click")


func file() -> void:
	if mode == "form" and not picks.has(-1):
		_calls().request_file.rpc_id(1, picks)


func _on_rejected(box: int) -> void:
	if mode != "form":
		return
	_verdict.text = "REJECTED. Box %d: %s." % [box + 1, Barks.FORM_ROWS[box]["label"]]
	_verdict.add_theme_color_override("font_color", Palette.COLORS["mustard"])
	Sfx.play_ui(get_tree(), "vote_no")


func _unhandled_input(event: InputEvent) -> void:
	if mode == "":
		return
	if event.is_action_pressed("pause_menu"):
		close()
		get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if mode == "ask" and k and k.pressed and not k.echo and k.physical_keycode >= KEY_1 and k.physical_keycode <= KEY_3:
		answer(k.physical_keycode - KEY_1)
		get_viewport().set_input_as_handled()
