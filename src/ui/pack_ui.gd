class_name PackUI
extends CanvasLayer
## P24-03: nothing reaches the board just by being read on a screen. The label printer has a label ready: put it on the
## thing and it is packed, numbered and on its way. Physical samples come out at your own desk in a clear bag, papers at
## the big printer. One sheet of paper either way; the bag costs nothing.
## The host still decides everything: this only sends the same print request as always.

const DESIGN: Vector2 = Vector2(1060, 640)
const ITEM_AT: Rect2 = Rect2(96, 104, 420, 480)
const LABEL_SIZE: Vector2 = Vector2(330, 118)
const LABEL_AT: Vector2 = Vector2(652, 236)

var _desk: Desk
var _item: Dictionary = {}
var _slip: String = ""
var _tag: Sticker = null
var _grab: Variant = null  # Vector2 while the label is in your hand
var _stuck: bool = false


func _ready() -> void:
	layer = 6
	_desk = Desk.make(self, DESIGN, Desk.Top.WOOD, 0.88)
	_desk.closed.connect(close)
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func is_open() -> bool:
	return _desk.visible


## `slip`: the request slip this answers, if any.
func open(item: Dictionary, slip: String = "") -> void:
	_item = item
	_slip = slip
	_grab = null
	_stuck = false
	_desk.lay_out("PACK IT", "Stick the label on it  ·  1 sheet of paper")
	var d := _preview()
	var piece := BoardPiece.build(d)
	piece.position = ITEM_AT.position
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk.add_child(piece)
	_dress(piece, d)
	var machine := Machine.new()
	machine.position = Vector2(630, 330)
	machine.size = Vector2(374, 210)
	machine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk.add_child(machine)
	_tag = Sticker.new()
	_tag.d = d
	_tag.size = LABEL_SIZE
	_tag.position = LABEL_AT
	_tag.mouse_default_cursor_shape = Control.CURSOR_DRAG
	_tag.gui_input.connect(_on_tag_input)
	_desk.add_child(_tag)
	var hint := PaperKit.line(_hint(d), 25, _desk, Vector2(612, 566), false, _desk.ink())
	hint.size.x = 410
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if str(d["label"]["state"]) == EvidenceType.NOT_COMPARED:
		_warn("Nobody has compared this print yet.")
	_desk.visible = true
	get_viewport().gui_release_focus()  # or Space would press the station button behind us again


func close() -> void:
	_desk.visible = false


func _hint(d: Dictionary) -> String:
	return "Comes out in a bag, on your desk." if EvidenceType.of_sheet(d) == EvidenceType.SAMPLE else "Comes out at the big printer."


func _warn(words: String) -> void:
	var note := PaperKit.make(PaperKit.Bit.STICKY, _desk, Vector2(640, 96), Vector2(350, 84), 1.5, InvestigationBoard.STICKY)
	PaperKit.paragraph(words, 25, note, Rect2(14, 10, 322, 66))


## What it will look like, from this player's own copy. The host builds the real one.
func _preview() -> Dictionary:
	var inv := _inv()
	var got: Dictionary = inv.compares.get(_item["id"], {})
	var who := ""
	for i: int in got:
		if got[i]:
			who = str(inv.suspects[i])
	var pin: Dictionary = (_item.get("pin", {}) as Dictionary).duplicate()
	if who != "":
		pin["fact"] = "it's %s" % who
	var kind := str(_item["kind"])
	return {"title": _item["title"], "kind": kind, "text": "", "stamp": _item.get("timestamp", ""), "type": _item["type"], "pin": pin,
		"label": {"from": [_item["role"]], "by": Net.display_name(multiplayer.get_unique_id()), "state": EvidenceType.state_of(_item, got, who)}}


## The thing in the bag needs its picture taken the first time.
func _dress(piece: BoardPiece, d: Dictionary) -> void:
	var want := str(BoardPiece.describe(d)["prop"])
	if want == "" or DisplayServer.get_name() == "headless" or BoardPiece._cutouts.get(want) != null:
		return
	await BoardPiece._cut_out(self, want)
	if is_instance_valid(piece):
		piece.prop = BoardPiece._cutouts.get(want)
		piece.queue_redraw()


# --- the label ---------------------------------------------------------------------------------------

func _on_tag_input(ev: InputEvent) -> void:
	if _stuck:
		return
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if ev.is_pressed():
			_grab = (ev as InputEventMouseButton).position
			_tag.lifted = true
			_tag.queue_redraw()
		elif _grab != null:
			_drop()
	elif ev is InputEventMouseMotion and _grab != null:
		_tag.position = (_tag.position + (ev as InputEventMouseMotion).position - (_grab as Vector2)).clamp(Vector2(20, 60), DESIGN - LABEL_SIZE - Vector2(20, 20))


func _drop() -> void:
	_grab = null
	_tag.lifted = false
	_tag.queue_redraw()
	if ITEM_AT.grow(20).has_point(_tag.position + LABEL_SIZE / 2):
		_stick()
	else:  # it curls back into the machine
		_desk.create_tween().tween_property(_tag, "position", LABEL_AT, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _stick() -> void:
	if _stuck or not is_open():
		return
	_stuck = true
	Sfx.play_ui(get_tree(), "note")
	var tw := _desk.create_tween()
	tw.tween_property(_tag, "scale", Vector2(1.08, 0.92), 0.06)
	tw.tween_property(_tag, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _slip != "":
		(get_parent().get_node("Leads") as Leads).request_answer.rpc_id(1, _slip, str(_item["id"]))
	else:
		_inv().request_print.rpc_id(1, str(_item["id"]))
	await get_tree().create_timer(0.55).timeout
	if _stuck:
		close()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed("pause_menu"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if not _stuck and _tag:  # hands full of coffee: let the label find its own way
			_desk.create_tween().tween_property(_tag, "position", ITEM_AT.get_center() - LABEL_SIZE / 2 + Vector2(0, 40), 0.16)
			_stick()
		get_viewport().set_input_as_handled()


## The label as it comes out of the machine: the same one that ends up on the page, larger.
class Sticker:
	extends PageLook.LabelBit
	var lifted: bool = false

	func _draw() -> void:
		var k := size.x / SIZE.x
		draw_set_transform(Vector2(-4, -8) if lifted else Vector2.ZERO, -0.03 if lifted else 0.0, Vector2(k, k))
		super._draw()


## The label printer, seen from above.
class Machine:
	extends Control

	func _draw() -> void:
		var r := Rect2(Vector2(0, 0), size)
		var under := Look.slab(Palette.COLORS["mustard"] as Color, 5, 22, 0, 0, 9)
		under.draw(get_canvas_item(), r)
		draw_style_box(RetroScreen.box(Look.INK, Look.INK, 0, 6), Rect2(14, 10, size.x - 28, 20))  # the slot
		draw_style_box(RetroScreen.box(Color(0.55, 0.72, 0.50), Look.INK, 4, 8), Rect2(26, 48, 168, 54))
		draw_string(Fonts.terminal(), Vector2(38, 86), "LABEL OK", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Look.INK)
		for i: int in 15:
			var at := Vector2(30 + (i % 5) * 34, 118 + (i / 5) * 28)
			draw_style_box(RetroScreen.box(Look.CARD, Look.INK, 2, 5), Rect2(at, Vector2(27, 21)))
		draw_circle(Vector2(290, 128), 58, Look.INK)
		draw_circle(Vector2(290, 128), 52, Look.CARD)
		draw_circle(Vector2(290, 128), 22, Look.INK)
		draw_string(Fonts.bold(), Vector2(214, 62), "NOBODY-MATIC", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.INK)
