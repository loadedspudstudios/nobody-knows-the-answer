class_name InterviewUI
extends CanvasLayer
## Phase 10 screens.
## - Lead: the interview (pick a suspect, then 3 rounds of stance + question), the transcript, and the print button.
## - Behind the glass: a small non-modal card with the round's tell and the stress meter (P10-04). It only ever
##   shows what the host sent this client, which is nothing unless you're a teammate standing at the window.

var _panel: PanelContainer
var _obs: PanelContainer
var _tap_banner: Label
var _tap_t: float = 0.0
var _lead_open: bool = false


func _iv() -> Interrogation:
	return get_parent().get_node("Interrogation") as Interrogation


func _ready() -> void:
	layer = 6
	_panel = UiKit.panel(Color(0.9, 0.89, 0.93))
	_panel.visible = false
	add_child(_panel)
	UiKit.place(_panel, Vector2(0.5, 0.5), Vector2(-500, -310), Vector2(1000, 620))
	_obs = UiKit.panel(Color(0.12, 0.13, 0.17, 0.92), Color(0.55, 0.53, 0.6), 3)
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
	for c: Node in _panel.get_children():
		c.queue_free()
	var root := UiKit.vbox(_panel, 10)
	var head := UiKit.hbox(root, 16)
	UiKit.label("INTERROGATION ROOM B", 26, UiKit.INK, head)
	UiKit.label("● REC  CAM 1", 18, Color(0.8, 0.12, 0.1), head)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	UiKit.button("Close [Esc]", close, head).custom_minimum_size = Vector2(150, 40)
	var phase: String = v.get("phase", "")
	var sub := ""
	match phase:
		"pick":
			sub = "One interview per case. Who do you bring in?"
		"stance":
			sub = "%s · Round %d of %d · How do you play it?" % [v["name"], int(v["round"]) + 1, int(v["rounds"])]
		"question":
			sub = "%s · Round %d of %d · %s. Ask one question." % [v["name"], int(v["round"]) + 1, int(v["rounds"]), v["stance"]]
		"done":
			sub = {"cracked": "%s cracked. New evidence is in your Suspect Files.", "lawyer": "%s lawyered up. Too much pressure.",
				"clammed": "%s didn't crack. Not enough pressure on the right spot."}.get(v["result"], "%s") % v["name"]
	UiKit.label(sub, 20, UiKit.INK, root)
	var log_scroll := ScrollContainer.new()
	log_scroll.custom_minimum_size = Vector2(0, 340)
	log_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(log_scroll)
	var log_box := UiKit.vbox(log_scroll, 6)
	log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if (v.get("log", []) as Array).is_empty():
		UiKit.label("(The tape is rolling. Nobody has said anything yet. A teammate at the window outside can see their tells.)", 17, Color(0.35, 0.35, 0.4), log_box)
	for e: Dictionary in v.get("log", []):
		if e["who"] == "LEAD":
			UiKit.label("YOU (%s): %s" % [str(e["stance"]).to_lower(), e["text"]], 18, Color(0.2, 0.28, 0.55), log_box)
		else:
			UiKit.label("%s: \"%s\"" % [str(v["name"]).to_upper(), e["text"]], 19, UiKit.INK, log_box)
	log_scroll.call_deferred("set_v_scroll", 100000)
	var row := UiKit.hbox(root, 12)
	var choices: Array = v.get("choices", [])
	for i: int in choices.size():
		var b := UiKit.button(str(choices[i]), _choose.bind(phase, i), row)
		b.custom_minimum_size = Vector2(310, 52)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 17)
	if phase == "done":
		if v.get("can_print", false):
			UiKit.button("Print transcript (1 paper)", func() -> void: _iv().request_print_transcript.rpc_id(1), row).custom_minimum_size = Vector2(320, 48)
		else:
			UiKit.label("Transcript printed. Check the printer.", 18, UiKit.INK, row)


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
	UiKit.label("BEHIND THE GLASS", 16, Color(0.75, 0.73, 0.82), root)
	if str(v.get("name", "")) == "":
		UiKit.label("%s is picking a suspect..." % v.get("lead", "The Lead"), 18, Color.WHITE, root)
		return
	UiKit.label("%s · Round %d of %d" % [v["name"], mini(int(v["round"]) + 1, int(v["rounds"])), int(v["rounds"])], 20, Color.WHITE, root)
	var meter := ProgressBar.new()
	meter.max_value = float(v["lawyer_at"])
	meter.value = float(v["stress"])
	meter.show_percentage = false
	meter.custom_minimum_size = Vector2(360, 18)
	var fill := StyleBoxFlat.new()
	var s := float(v["stress"])
	fill.bg_color = Color(0.4, 0.75, 0.45) if s < float(v["crack_at"]) else (Color(0.95, 0.75, 0.25) if s < float(v["lawyer_at"]) - 1 else Color(0.9, 0.25, 0.2))
	meter.add_theme_stylebox_override("fill", fill)
	root.add_child(meter)
	UiKit.label("Stress %d · cracks at %d · lawyers up at %d" % [int(v["stress"]), int(v["crack_at"]), int(v["lawyer_at"])], 14, Color(0.8, 0.8, 0.85), root)
	if str(v.get("tell", "")) != "":
		UiKit.label("TELL: %s" % v["tell"], 17, Color(1.0, 0.86, 0.5), root)
	if str(v.get("result", "")) != "":
		UiKit.label({"cracked": "They cracked!", "lawyer": "They lawyered up.", "clammed": "They clammed up."}.get(v["result"], ""), 18, Color.WHITE, root)
	else:
		UiKit.label("Tell %s which question hits the sore spot. [E] on the glass to knock." % v.get("lead", "the Lead"), 14, Color(0.8, 0.8, 0.85), root)
	for c: Node in root.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
