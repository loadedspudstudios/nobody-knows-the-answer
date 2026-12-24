class_name InterviewUI
extends CanvasLayer
## Phase 10 screens.
## - Field: the interview (pick a suspect, then rounds of a question and how to ask it), the transcript, and the print button.
## - Behind the glass: a small non-modal card with the suspect's face, and what they do about the question Field points at
##   (P10-04, P33-14). It only ever
##   shows what the host sent this client, which is nothing unless you're a teammate standing at the window.

var _panel: Desk
var _obs: PanelContainer
var _tap_banner: Label
var _tap_t: float = 0.0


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
	UiKit.place(_obs, Vector2(1, 0), Vector2(-420, 90), Vector2(400, 400))
	_tap_banner = UiKit.outlined("", 30, null)
	_tap_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tap_banner.visible = false
	add_child(_tap_banner)
	UiKit.place(_tap_banner, Vector2(0.5, 0), Vector2(-400, 40), Vector2(800, 50))
	var iv := _iv()
	iv.talk_view_changed.connect(_on_talk)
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


# --- in the chair ---------------------------------------------------------------------------

func _on_talk(view: Dictionary) -> void:
	if view.is_empty():
		close()
		return
	if view.get("open", false) and not _panel.visible:
		_panel.visible = true
		_set_modal(true)
	if _panel.visible:
		_build_talk(view)


func _build_talk(v: Dictionary) -> void:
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
		if e["who"] == "FIELD":
			asked = str(e["text"])
		else:
			said = str(e["text"])
	if str(v.get("asked", "")) != "" and phase != "done":
		asked = str(v["asked"])
		said = ""
	if asked != "":
		PaperKit.paragraph("You: " + asked, 27, _panel, Rect2(350, 98, 640, 62), false, 18)
	var bubble := Bubble.new()
	bubble.position = Vector2(326, 166)
	bubble.size = Vector2(636, 258)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(bubble)
	PaperKit.paragraph("“%s”" % said if said != "" else "...", 40, _panel, Rect2(382, 184, 554, 220), false, 20)
	var cup := Cup.new()
	cup.what = str(v.get("drink", "TEA"))
	cup.position = Vector2(976, 176)
	cup.size = Vector2(150, 246)
	cup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(cup)
	if phase == "done":
		var end: Array = {"cracked": ["CRACKED!", "It's in your Witness Statements.", Palette.COLORS["plant"]],
			"lawyer": ["LAWYERED UP", "They have a short fuse.", PaperKit.STAMP_RED], "clammed": ["DIDN'T CRACK", "Watch their nerves, and check the chart.", PaperKit.STAMP_RED]}.get(v["result"], ["", "", PaperKit.PENCIL])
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
	var words := "How do you ask it?" if phase == "stance" else "point at each question. The Lead sees their nerves."
	var last: String = {"hit": "That hurt!  ", "way": "Right question, wrong way.  ", "miss": "Nothing there.  "}.get(v.get("note", ""), "") if phase == "question" else ""
	PaperKit.paragraph("%sRound %d of %d: %s" % [last, int(v["round"]) + 1, int(v["rounds"]), words], 32, _panel, Rect2(54, 432, 1072, 46), false, 22)
	var cards := _panel.row(Rect2(54, 484, 1072, 178), choices, _choose_from.bind(phase))
	if phase == "question":
		for i: int in cards.size():
			cards[i].mouse_entered.connect(func() -> void: _iv().request_point.rpc_id(1, i))
			cards[i].mouse_exited.connect(func() -> void: _iv().request_point.rpc_id(1, -1))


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
		PaperKit.write("%s is picking a suspect..." % v.get("by", "Field"), 28, root)
		return
	PaperKit.write("%s  %d/%d" % [str(v["name"]).to_upper(), mini(int(v["round"]) + 1, int(v["rounds"])), int(v["rounds"])], 24, root, true)
	var look := Nervous.new()
	look.mug = v["mug"] if not (v.get("mug", {}) as Dictionary).is_empty() else BoardPiece.random_face(str(v["name"]))
	look.signs = v.get("signs", [])
	look.level = int(v.get("level", 0))
	look.custom_minimum_size = Vector2(376, 270)
	root.add_child(look)
	var pips := Pips.new()
	pips.hits = int(v["hits"])
	pips.need = int(v["need"])
	pips.slips = int(v["slips"])
	pips.fuse = int(v["fuse"])
	pips.custom_minimum_size = Vector2(376, 40)
	root.add_child(pips)
	var by := str(v.get("by", "Field"))
	if str(v.get("result", "")) != "":
		PaperKit.write({"cracked": "They cracked!", "lawyer": "They lawyered up.", "clammed": "They clammed up."}.get(v["result"], ""), 32, root)
	elif str(v["phase"]) == "stance":
		PaperKit.write("%s picked one. Say how to ask it." % by, 23, root)
	elif bool(v.get("near", false)):
		PaperKit.write("Check the chart [T]. This one? Knock [E]", 23, root, false, PaperKit.STAMP_RED)
	else:
		PaperKit.write("Have %s point at the questions, one by one." % by, 23, root)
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


## What the suspect asked for. Only Field sees it.
class Cup:
	extends Control
	var what: String = "TEA"

	func _draw() -> void:
		MiniArt.cup(self, Rect2(0, 0, size.x, size.y - 44), what)
		draw_string(Fonts.bold(), Vector2(0, size.y - 10), what, HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Look.INK)


## The suspect through the glass. The harder the drawer, the smaller and shorter the signs.
class Nervous:
	extends BoardPiece
	var signs: Array = []
	var level: int = 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		draw_style_box(RetroScreen.box(Color(0.50, 0.60, 0.68), Look.INK, 4, 10), Rect2(Vector2.ZERO, size))
		draw_colored_polygon(PackedVector2Array([Vector2(40, 6), Vector2(90, 6), Vector2(20, size.y - 6), Vector2(6, size.y - 6), Vector2(6, 90)]), Color(1, 1, 1, 0.14))
		var on := level < MiniGame.BRUTAL or fmod(t, 2.2) < 1.2
		var k := 0.80
		var at := Vector2(size.x / 2, 122)
		if on and "SHAKING" in signs:
			at.x += sin(t * 46.0) * [5.0, 3.5, 2.0][level]
		draw_set_transform(at, 0.0, Vector2(k, k))
		_face(Vector2.ZERO)
		for s: String in signs if on else []:
			MiniArt.nerve(self, s, t, [1.25, 1.0, 0.72][level])
		draw_set_transform(Vector2.ZERO)


## How many times it hurt, and how much of the fuse is left (if they have one).
class Pips:
	extends Control
	var hits: int = 0
	var need: int = 1
	var slips: int = 0
	var fuse: int = 9

	func _draw() -> void:
		draw_string(Fonts.hand(), Vector2(0, 28), "Hurt", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, PaperKit.PENCIL)
		for i: int in need:
			draw_circle(Vector2(66 + i * 34, 20), 13, Look.INK)
			draw_circle(Vector2(66 + i * 34, 20), 10, Look.GOLD if i < hits else Look.CARD)
		if fuse > 3:
			return
		draw_string(Fonts.hand(), Vector2(190, 28), "Short fuse", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, PaperKit.STAMP_RED)
		for i: int in fuse:
			draw_circle(Vector2(310 + i * 34, 20), 13, Look.INK)
			draw_circle(Vector2(310 + i * 34, 20), 10, Look.RED if i < slips else Look.CARD)
