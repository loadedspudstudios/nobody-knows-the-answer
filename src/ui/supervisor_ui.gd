class_name SupervisorUI
extends CanvasLayer
## P19-03 screens: the Supervisor on the intercom (pick 1 of 3 replies) and the Bureaucrat's form (three boxes, three
## choices each). Same look and keys as the Break Room's pick-1-of-3 panel.

var picks: Array[int] = [-1, -1, -1]  # the form's boxes (public for tests)
var mode: String = ""  # "ask", "form" or ""
var _panel: PanelContainer
var _boxes: Array = []  # rows of three buttons
var _verdict: Label
var _file: Button


func _calls() -> SupervisorCalls:
	return get_parent().get_node("SupervisorCalls") as SupervisorCalls


func _ready() -> void:
	layer = 6
	_panel = UiKit.panel()
	_panel.visible = false
	add_child(_panel)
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


func _fresh(size: Vector2) -> VBoxContainer:
	for c: Node in _panel.get_children():
		_panel.remove_child(c)
		c.queue_free()
	UiKit.place(_panel, Vector2(0.5, 0.5), -size / 2, size)
	return UiKit.vbox(_panel, 14)


# --- the intercom --------------------------------------------------------------------------------------

func _on_asked(question: String, options: Array) -> void:
	var root := _fresh(Vector2(900, 330))
	UiKit.label("THE SUPERVISOR, ON THE INTERCOM", 24, Color(0.62, 0.16, 0.12), root)
	UiKit.label("\"%s\"" % question, 26, UiKit.INK, root)
	var row := UiKit.hbox(root, 14)
	for i: int in options.size():
		var b := UiKit.button("%d. %s" % [i + 1, options[i]], answer.bind(i), row)
		b.custom_minimum_size = Vector2(276, 110)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_NONE
	UiKit.label("Click, or press 1 to 3.   Esc: pretend you didn't hear", 15, Color(0.45, 0.42, 0.38), root)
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
	var root := _fresh(Vector2(900, 470))
	UiKit.label(info["title"], 26, UiKit.INK, root)
	UiKit.label("On behalf of: %s" % Net.display_name(int(info["for"])), 17, Color(0.45, 0.42, 0.38), root)
	UiKit.label(info["line"], 22, Color(0.62, 0.16, 0.12), root)
	for r: int in 3:
		var spec: Dictionary = Barks.FORM_ROWS[r]
		var row := UiKit.hbox(root, 12)
		var l := UiKit.label(spec["label"], 21, UiKit.INK, row)
		l.custom_minimum_size.x = 130
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		var buttons: Array[Button] = []
		for i: int in 3:
			var b := UiKit.button(spec["options"][i], tick.bind(r, i), row)
			b.custom_minimum_size = Vector2(228, 52)
			b.focus_mode = Control.FOCUS_NONE
			buttons.append(b)
		_boxes.append(buttons)
	var foot := UiKit.hbox(root, 14)
	_file = UiKit.button("File it", file, foot)
	_file.custom_minimum_size = Vector2(200, 48)
	_file.focus_mode = Control.FOCUS_NONE
	_file.disabled = true
	_verdict = UiKit.label("Tick one in each row. Esc: come back later", 17, Color(0.45, 0.42, 0.38), foot)
	_verdict.autowrap_mode = TextServer.AUTOWRAP_OFF
	_set_mode("form")


func tick(row: int, i: int) -> void:
	picks[row] = i
	for j: int in 3:
		UiKit.choose(_boxes[row][j], j == i)
	_file.disabled = picks.has(-1)
	Sfx.play_ui(get_tree(), "click")


func file() -> void:
	if mode == "form" and not picks.has(-1):
		_calls().request_file.rpc_id(1, picks)


func _on_rejected(box: int) -> void:
	if mode != "form":
		return
	_verdict.text = "REJECTED. See box %d: %s." % [box + 1, Barks.FORM_ROWS[box]["label"]]
	_verdict.add_theme_color_override("font_color", Color(0.75, 0.12, 0.1))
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
