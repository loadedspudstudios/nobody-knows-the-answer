class_name AnswerUI
extends CanvasLayer
## P34-01: writing WHO, HOW or WHY for the Supervisor's window. Lead only. The first two can be changed as often as you
## like; the third hands all of it in, so it has to be held for three seconds while everyone sees FINAL ANSWER?

const DESIGN: Vector2 = Vector2(1140, 640)

var _desk: Desk
var _field: String = ""
var _pick: String = ""
var _go: Button
var _holding: bool = false


func _ready() -> void:
	layer = 6
	_desk = Desk.make(self, DESIGN, Desk.Top.WOOD, 0.86)
	_desk.closed.connect(close)
	_inv().accusation_options_changed.connect(close)  # not the Lead any more, or a new case
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func is_open() -> bool:
	return _desk.visible


func open(field: String) -> void:
	if is_open() or _inv().accusation_options.is_empty() or _inv().submitted:
		return
	_field = field
	_pick = str(_inv().taped_picks.get(field, ""))
	_desk.visible = true
	_set_modal(true)
	Sfx.play_ui(get_tree(), "paper", -6.0)
	_lay_out()


func _last() -> bool:
	return _inv().taped.size() == 2 and not _field in _inv().taped


func _lay_out() -> void:
	var inv := _inv()
	_desk.lay_out(AnswerSpot.ASK[_field], "One shot. Who, How and Why must all be right.")
	var options: Array = inv.accusation_options[_field]
	var w := (DESIGN.x - 88.0 - 52.0) / 3.0
	for i: int in 3:
		var at := Rect2(44 + i * (w + 26), 104, w, 268)
		if i >= options.size():  # P32-02
			PaperKit.make(PaperKit.Bit.SHEET, _desk, at.position + Vector2(12, 30), at.size - Vector2(24, 60), 1.5, PaperKit.MANILA)
			PaperKit.paragraph("The Supervisor crossed one off already.", 34, _desk, Rect2(at.position + Vector2(40, 78), at.size - Vector2(80, 130)), false, 22).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			continue
		var token := str(options[i][0])
		var card := PickCard.make(_desk, at, str(options[i][1]), func() -> void:
			if _holding:
				return
			_pick = token
			Sfx.play_ui(get_tree(), "click")
			_lay_out())
		if _field == "who":
			card.show_face(BoardPiece.mug_of(get_tree(), str(options[i][1])))
		card.choose(token == _pick)
	# P15-03: what the team pinned in this slot, as a reminder only.
	var board := get_tree().get_first_node_in_group("board") as InvestigationBoard
	var pinned := board.slot_contents(_field) if board else []
	PaperKit.make(PaperKit.Bit.SHEET, _desk, Vector2(44, 392), Vector2(DESIGN.x - 88, 92), -0.3)
	PaperKit.paragraph("On the board under %s: %s" % [_field.to_upper(), "; ".join(pinned) if not pinned.is_empty() else "nothing"], 28, _desk, Rect2(66, 402, DESIGN.x - 132, 72), false, 17)
	_go = PaperKit.tab("Hold to hand it all in (3 s)" if _last() else "Tape it on the window", Callable(), _desk, Look.RED if _last() else Look.GREEN, 36)
	_go.position = Vector2(DESIGN.x / 2 - 260, 510)
	_go.size = Vector2(520, 88)
	_go.disabled = _pick == ""
	if _last():
		_go.button_down.connect(_hold)
		_go.button_up.connect(_let_go)
	else:
		_go.pressed.connect(func() -> void:
			inv.request_tape.rpc_id(1, _field, _pick)
			close())


func _hold() -> void:
	_holding = true
	_inv().request_final.rpc_id(1, {_field: _pick})


func _let_go() -> void:
	if _holding:
		_holding = false
		if not _inv().submitted:
			_inv().request_final_cancel.rpc_id(1)


func close() -> void:
	if not is_open():
		return
	_let_go()
	_desk.visible = false
	_desk.lay_out("")
	_set_modal(false)


func _set_modal(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = not on


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause_menu"):
		close()
		get_viewport().set_input_as_handled()
