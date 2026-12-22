class_name InterviewUI
extends CanvasLayer
## Phase 10 screens.
## - Lead: the interview (pick a suspect, then 3 rounds of stance + question), the transcript, and the print button.
## - Behind the glass: a small non-modal card with the round's tell and the stress meter (P10-04). It only ever
##   shows what the host sent this client, which is nothing unless you're a teammate standing at the window.

var _panel: Desk
var _obs: PanelContainer
var _tap_banner: Label
var _tap_t: float = 0.0
var _lead_open: bool = false


func _iv() -> Interrogation:
	return get_parent().get_node("Interrogation") as Interrogation


func _ready() -> void:
	layer = 6
	_panel = Desk.make(self, Vector2(1180, 690), Desk.Top.STEEL, 0.95)
	_panel.closed.connect(close)
	_obs = UiKit.panel(PaperKit.PAPER, BoardPiece.INK, 4)
	_obs.visible = false
	_obs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_obs)
	UiKit.place(_obs, Vector2(1, 0), Vector2(-420, 90), Vector2(400, 260))
	_tap_banner = UiKit.outlined("", 30, null)
	_tap_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tap_banner.visible = false
	add_child(_tap_banner)
	UiKit.place(_tap_banner, Vector2(0.5, 0), Vector2(-400, 40), Vector2(800, 50))
	var iv := _iv()
	iv.lead_view_changed.connect(_on_lead)
	iv.observer_view_changed.connect(_on_observer)
	iv.glass_tapped.connect(_on_tap)
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close()
			_obs.visible = false)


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


func _process(delta: float) -> void:
	if _tap_t > 0.0:
		_tap_t -= delta
		_tap_banner.visible = _tap_t > 0.0


# --- Lead ---------------------------------------------------------------------------

func _on_lead(view: Dictionary) -> void:
	if view.is_empty():
		close()
		return
	if view.get("open", false) and not _panel.visible:
		_panel.visible = true
		_set_modal(true)
	if _panel.visible:
		_build_lead(view)


func _build_lead(v: Dictionary) -> void:
	var phase: String = v.get("phase", "")
	_panel.lay_out("INTERROGATION", "one interview per case" if phase == "pick" else "")
	_rec_light(Vector2(1000, 50))
	var choices: Array = v.get("choices", [])
	if phase == "pick":
		PaperKit.line("Who do you bring in?", 46, _panel, Vector2(54, 98), false, BoardPiece.INK)
		var cards := _panel.row(Rect2(54, 172, 1072, 470), choices, _choose_from.bind(phase))
		var mugs: Array = v.get("mugs", [])
		for i: int in cards.size():
			cards[i].show_face(mugs[i] if i < mugs.size() and not (mugs[i] as Dictionary).is_empty() else BoardPiece.random_face(str(choices[i])))
		return
	# The suspect across the table, and only the last thing said: the tape keeps the rest.
	var face: Dictionary = v.get("mug", {})
	var them := PickCard.make(_panel, Rect2(54, 98, 250, 330), str(v["name"]), Callable())
	them.show_face(face if not face.is_empty() else BoardPiece.random_face(str(v["name"])))
	them.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var said := ""
	var asked := ""
	for e: Dictionary in v.get("log", []):
		if e["who"] == "LEAD":
			asked = str(e["text"])
		else:
			said = str(e["text"])
	if asked != "":
		PaperKit.paragraph("You: " + asked, 27, _panel, Rect2(350, 98, 640, 62), false, 18)
	var bubble := Bubble.new()
	bubble.position = Vector2(326, 166)
	bubble.size = Vector2(800, 258)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(bubble)
	PaperKit.paragraph("“%s”" % said if said != "" else "...", 40, _panel, Rect2(382, 184, 718, 220), false, 20)
	if phase == "done":
		var end: Array = {"cracked": ["CRACKED!", "New evidence is in your Suspect Files.", Palette.COLORS["plant"]],
			"lawyer": ["LAWYERED UP", "Too much pressure.", PaperKit.STAMP_RED], "clammed": ["DIDN'T CRACK", "Not enough pressure on the sore spot.", PaperKit.STAMP_RED]}.get(v["result"], ["", "", PaperKit.PENCIL])
		PaperKit.make(PaperKit.Bit.SHEET, _panel, Vector2(54, 452), Vector2(1072, 200), -0.3)
		PaperKit.line(end[0], 64, _panel, Vector2(92, 474), true, end[2])
		PaperKit.line(end[1], 34, _panel, Vector2(94, 566))
		if v.get("can_print", false):
			var b := PaperKit.tab("Print it (1 paper)", func() -> void: _iv().request_print_transcript.rpc_id(1), _panel, PaperKit.TAB_BLUE, 34)
			b.position = Vector2(800, 510)
			b.size = Vector2(286, 84)
		else:
			PaperKit.line("It's at the printer.", 32, _panel, Vector2(830, 530))
		return
	var rounds := int(v["rounds"])
	PaperKit.line("Question %d of %d:  %s" % [int(v["round"]) + 1, rounds, "how do you play it?" if phase == "stance" else str(v["stance"])], 34, _panel, Vector2(54, 434), false, BoardPiece.INK)
	_panel.row(Rect2(54, 484, 1072, 178), choices, _choose_from.bind(phase))


func _rec_light(at: Vector2) -> void:
	var dot := PaperKit.line("● REC", 28, _panel, at - Vector2(20, 18), true, PaperKit.STAMP_RED)
	dot.create_tween().set_loops().tween_property(dot, "modulate:a", 0.25, 0.7).set_trans(Tween.TRANS_SINE)


func _choose_from(i: int, phase: String) -> void:
	_choose(phase, i)


func _choose(phase: String, i: int) -> void:
	var iv := _iv()
	match phase:
		"pick":
			iv.request_pick.rpc_id(1, i)
		"stance":
			iv.request_stance.rpc_id(1, i)
		"question":
			iv.request_question.rpc_id(1, i)
	Sfx.play_ui(get_tree(), "click")


func _on_tap(from_name: String) -> void:
	_tap_banner.text = "*TAP TAP TAP* %s is knocking on the glass!" % from_name
	_tap_t = 2.5
	_tap_banner.visible = true
	Sfx.play_ui(get_tree(), "thunk", -2.0, 1.4)


# --- behind the glass ----------------------------------------------------------------

func _on_observer(v: Dictionary) -> void:
	for c: Node in _obs.get_children():
		c.queue_free()
	_obs.visible = not v.is_empty()
	if v.is_empty():
		return
	var root := UiKit.vbox(_obs, 6)
	if str(v.get("name", "")) == "":
		PaperKit.write("%s is picking a suspect..." % v.get("lead", "The Lead"), 28, root)
		return
	PaperKit.write("%s  %d/%d" % [str(v["name"]).to_upper(), mini(int(v["round"]) + 1, int(v["rounds"])), int(v["rounds"])], 24, root, true)
	var meter := Stress.new()
	meter.custom_minimum_size = Vector2(360, 46)
	meter.stress = float(v["stress"])
	meter.crack = float(v["crack_at"])
	meter.lawyer = float(v["lawyer_at"])
	root.add_child(meter)
	if str(v.get("tell", "")) != "":
		PaperKit.write("Tell: " + str(v["tell"]), 28, root, false, PaperKit.STAMP_RED)
	if str(v.get("result", "")) != "":
		PaperKit.write({"cracked": "They cracked!", "lawyer": "They lawyered up.", "clammed": "They clammed up."}.get(v["result"], ""), 32, root)
	else:
		PaperKit.write("Warn %s: which question is it?  [E] knock" % v.get("lead", "the Lead"), 21, root, false, PaperKit.FAINT.darkened(0.25))
	for c: Node in root.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


## A speech bubble whose tail points at the booking photo.
class Bubble:
	extends BoardPiece

	func _draw() -> void:
		var r := Rect2(26, 4, size.x - 38, size.y - 20)
		var pts := BoardPiece._rect(r)
		for y: float in [118.0, 96.0, 74.0]:  # the tail, after the bottom left corner
			pts.append(Vector2(0.0 if y == 96.0 else r.position.x, y))
		_shape(pts, CARD)


## Pressure from calm to lawyer, with the sweet spot where they crack in between.
class Stress:
	extends Control
	var stress: float = 0.0
	var crack: float = 4.0
	var lawyer: float = 7.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var bar := Rect2(0, 0, size.x, 22)
		var at := bar.size.x * crack / lawyer
		draw_style_box(RetroScreen.box(Palette.COLORS["mint"], Look.INK, 0, 8), bar)
		draw_rect(Rect2(at, 0, bar.size.x - at - 14, 22), Look.GOLD)
		draw_style_box(RetroScreen.box(Look.RED, Look.INK, 0, 6), Rect2(bar.size.x - 16, 0, 16, 22))
		draw_style_box(RetroScreen.box(Color.TRANSPARENT, Look.INK, 4, 8), bar)
		var x := clampf(bar.size.x * stress / lawyer, 8.0, bar.size.x - 8.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 14), Vector2(x - 11, -8), Vector2(x + 11, -8)]), BoardPiece.INK)
		draw_string(Fonts.hand(), Vector2(at + 4, 44), "cracks", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PaperKit.PENCIL)
		draw_string(Fonts.hand(), Vector2(0, 44), "lawyer!", HORIZONTAL_ALIGNMENT_RIGHT, bar.size.x, 20, PaperKit.STAMP_RED)
