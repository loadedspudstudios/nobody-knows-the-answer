extends CanvasLayer
## Office HUD: crosshair, interaction prompt, roster, session state, pause menu.

var _prompt: Label
var _roster: Label
var _state: Label
var _hint: Label
var _pause: PanelContainer
var _bound_player: Player = null


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var cross := ColorRect.new()
	cross.color = Color(1, 1, 1, 0.8)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross)
	UiKit.place(cross, Vector2(0.5, 0.5), Vector2(-3, -3), Vector2(6, 6))

	_prompt = _make_label(root, 26, Control.PRESET_CENTER)
	UiKit.place(_prompt, Vector2(0.5, 0.5), Vector2(-300, 40), Vector2(600, 40))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_roster = _make_label(root, 20, Control.PRESET_TOP_LEFT)
	UiKit.place(_roster, Vector2(0, 0), Vector2(16, 12), Vector2(300, 140))
	_state = _make_label(root, 20, Control.PRESET_TOP_RIGHT)
	UiKit.place(_state, Vector2(1, 0), Vector2(-280, 12), Vector2(264, 30))
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint = _make_label(root, 16, Control.PRESET_BOTTOM_LEFT)
	UiKit.place(_hint, Vector2(0, 1), Vector2(16, -36), Vector2(1200, 24))
	_hint.text = "WASD move · Shift run · E interact · LMB throw · Q place/drop · Tab ping · Esc menu   |   Y/N vote · F swap role · Space skip · M voice mode"
	_hint.modulate = Color(1, 1, 1, 0.7)

	_build_pause(root)
	Net.roster_changed.connect(_refresh_roster)
	var voice := get_parent().get_node_or_null("Voice") as VoiceChat
	if voice:
		voice.talking_changed.connect(func(_id: int, _t: bool) -> void: _refresh_roster())
		voice.mode_changed.connect(func(_m: int) -> void: _refresh_roster())
	Session.state_changed.connect(func(_n: Session.State, _o: Session.State) -> void: _refresh_state())
	_refresh_roster()
	_refresh_state()


func _make_label(parent: Control, size: int, preset: Control.LayoutPreset) -> Label:
	var l := Label.new()
	l.set_anchors_and_offsets_preset(preset)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func _process(_delta: float) -> void:
	if _bound_player == null or not is_instance_valid(_bound_player):
		for n: Node in get_tree().get_nodes_in_group("players"):
			var p := n as Player
			if p.is_local():
				_bound_player = p
				p.prompt_changed.connect(set_prompt)
				break


func set_prompt(text: String) -> void:
	_prompt.text = text


func _refresh_roster() -> void:
	var lines: PackedStringArray = ["THE NOBODY AGENCY (%d/4)" % Net.players.size()]
	var ids: Array = Net.players.keys()
	ids.sort()
	for id: int in ids:
		var tag := " (host)" if id == 1 else ""
		var voice := get_parent().get_node_or_null("Voice") as VoiceChat
		var talk := "  ))) talking" if voice and voice.is_talking(id) else ""
		lines.append("• %s%s%s" % [Net.players[id]["name"], tag, talk])
	var v := get_parent().get_node_or_null("Voice") as VoiceChat
	if v and v.available:
		lines.append("Voice: %s  [M] change" % VoiceChat.MODE_NAMES[v.mode])
	_roster.text = "\n".join(lines)


func _refresh_state() -> void:
	_state.text = "OFFICE: %s" % Session.state_name(Session.state)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_menu"):
		_set_paused(not _pause.visible)


func _set_paused(on: bool) -> void:
	_pause.visible = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	if _bound_player:
		_bound_player.input_enabled = not on


func _build_pause(root: Control) -> void:
	_pause = PanelContainer.new()
	_pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause.position = Vector2(-140, -90)
	_pause.custom_minimum_size = Vector2(280, 180)
	_pause.visible = false
	root.add_child(_pause)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_pause.add_child(box)
	# Rule of Three: Resume, Leave, Quit.
	for spec: Array in [["Resume", func() -> void: _set_paused(false)],
			["Leave office", func() -> void: Net.leave()],
			["Quit game", func() -> void: get_tree().quit()]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(240, 44)
		b.pressed.connect(spec[1])
		box.add_child(b)
