class_name GadgetUI
extends CanvasLayer
## P33-23: a mini game you play on the thing itself: the oscilloscope, the TV and its VCR, or the face board, set down on
## the desk in front of you. Opened by the thing (Gadget), never by a computer.

const PAD: float = 36.0
const TOP: float = 84.0
const HEAD: float = 58.0  # the line with the button

var _desk: Desk
var _kind: String = ""


func _ready() -> void:
	layer = 6
	_desk = Desk.make(self, Vector2(MiniView.WIDE + PAD * 2, 600), Desk.Top.WOOD, 0.95)
	_desk.closed.connect(close)
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func is_open() -> bool:
	return _desk.visible


func open(kind: String) -> void:
	var g := MiniGames.of(self).on_thing(kind)
	if g.is_empty() or is_open():
		return
	_kind = kind
	_desk.resize(Vector2(MiniView.WIDE + PAD * 2, TOP + HEAD + MiniView.tall(kind) + PAD), 0.95)
	_desk.lay_out(str(MiniGame.of(kind).title()))
	var view := MiniView.make(str(g["id"]))
	view.on_desk = true
	view.position = Vector2(PAD, TOP)
	view.size.x = MiniView.WIDE
	_desk.add_child(view)
	_desk.visible = true
	_set_modal(true)
	Sfx.play_ui(get_tree(), "thunk", -8.0)


func close() -> void:
	if not is_open():
		return
	_desk.visible = false
	_desk.lay_out("")
	_set_modal(false)


func _set_modal(on: bool) -> void:
	Activity.report(self, "station", on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = not on


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause_menu"):
		close()
		get_viewport().set_input_as_handled()
