class_name ForensicsUI
extends CanvasLayer
## Phase 11 lab screen (Forensic only): microscope compare, UV sweep, reagent order, then the results.
## Shows only what the host sent this client: option labels and UV spot positions, never which one is right.
## P29-03: runs on the lab's old computer (RetroScreen); results print on a green terminal.

var _panel: RetroScreen
var _view: Dictionary = {}
var _order: Array = []
var _lock_until: float = 0.0
var _lock_label: Label
var _buttons: Array[Button] = []


func _lab() -> ForensicsLab:
	return get_parent().get_node("ForensicsLab") as ForensicsLab


func _ready() -> void:
	layer = 6
	_panel = RetroScreen.new()
	_panel.visible = false
	add_child(_panel)
	UiKit.fit(_panel, RetroScreen.DESIGN)
	UiKit.backdrop(_panel)
	_panel.set_app("LabRat 98", "C:\\LABRAT\\SAMPLES\\TODAY.SMP")
	_panel.show_tabs(false)
	_panel.add_chip("LabRat 98", _keep_chip).button_pressed = true
	_panel.closed.connect(close)
	_lab().view_changed.connect(_on_view)
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func _keep_chip() -> void:
	(_panel.chips.get_child(0) as Button).button_pressed = true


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


func _process(_delta: float) -> void:
	if not _panel.visible or _lock_label == null:
		return
	var left := _lock_until - Time.get_ticks_msec() / 1000.0
	_lock_label.text = "Locked: %ds" % ceili(left) if left > 0.0 else ""
	for b: Button in _buttons:
		if is_instance_valid(b):
			b.disabled = left > 0.0


func _on_view(v: Dictionary) -> void:
	_view = v
	if v.is_empty():
		close()
		return
	_lock_until = Time.get_ticks_msec() / 1000.0 + float(v.get("lock_s", 0.0))
	if v.get("open", false) and not _panel.visible:
		_panel.visible = true
		_panel.power_on()
		_set_modal(true)
	if _panel.visible:
		_order = []
		_build()


func _build() -> void:
	_panel.clear_body()
	_buttons = []
	var v := _view
	var root := UiKit.vbox(_panel.body, 10)
	var top := UiKit.hbox(root, 14)
	if EvidenceView.has_model("PROP_EvSample"):
		top.add_child(EvidenceView.make("PROP_EvSample", Vector2(190, 128)))
	var info := UiKit.vbox(top, 6)
	info.custom_minimum_size.x = 880
	UiKit.label("Sample: %s" % v["sample"], 21, UiKit.INK, info)
	var steps := UiKit.hbox(info, 6)
	for i: int in 3:
		var names: Array[String] = ["1  Microscope", "2  UV sweep", "3  Reagents"]
		var past := int(v["index"]) > i
		var now := int(v["index"]) == i
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", RetroScreen.box(RetroScreen.GREEN if past else (RetroScreen.BLUE if now else Color(0.86, 0.85, 0.80)), RetroScreen.LINE, 1, 3, 14, 5))
		steps.add_child(chip)
		UiKit.label(("✔ " if past else "") + names[i], 18, Color.WHITE if past or now else RetroScreen.MUTED, chip).autowrap_mode = TextServer.AUTOWRAP_OFF
	if str(v.get("last", "")) != "":
		UiKit.label(v["last"], 19, Color(0.45, 0.25, 0.2) if v["last"].contains("FOAM") or v["last"].begins_with("No") or v["last"].begins_with("That") else Color(0.2, 0.45, 0.3), info)
	if v.has("prompt"):
		UiKit.label(v["prompt"], 19, UiKit.INK, root)
	match str(v["step"]):
		"microscope":
			var row := UiKit.hbox(root, 14)
			for i: int in (v["options"] as Array).size():
				_buttons.append(_choice(row, v["options"][i], func() -> void: _lab().request_microscope.rpc_id(1, i)))
		"uv":
			var sweep := UvSweep.new()
			sweep.spots = v["spots"]
			sweep.custom_minimum_size = Vector2(1120, 212)
			sweep.swabbed.connect(func(i: int) -> void:
				if Time.get_ticks_msec() / 1000.0 >= _lock_until:
					_lab().request_uv.rpc_id(1, i))
			root.add_child(sweep)
			UiKit.label("Move the lamp with the mouse. Click a glowing spot to swab it.", 17, Color(0.35, 0.4, 0.5), root)
		"reagents":
			var row := UiKit.hbox(root, 14)
			var shown := UiKit.label("Order: (pick 3)", 18, UiKit.INK, null)
			for i: int in (v["options"] as Array).size():
				var b := _choice(row, v["options"][i], func() -> void: pass)
				b.pressed.connect(func() -> void:
					if _order.has(i):
						return
					_order.append(i)
					shown.text = "Order: " + " → ".join(_order.map(func(k: int) -> String: return str(v["options"][k])))
					if _order.size() == 3:
						_lab().request_reagents.rpc_id(1, _order.duplicate())
						_order = [])
				_buttons.append(b)
			root.add_child(shown)
			_buttons.append(RetroScreen.button("Clear", func() -> void:
				_order = []
				shown.text = "Order: (pick 3)", root))
		"done":
			var sv := RetroScreen.terminal(root)
			RetroScreen.print_line(sv, "C:\\LABRAT> COMPARE.EXE /PRINTS", 22, RetroScreen.PHOSPHOR.darkened(0.3))
			RetroScreen.print_line(sv, "FINGERPRINT ANALYSIS", 26)
			RetroScreen.print_line(sv, "Match: %.1f%%" % float(v["match"]), 40, Color(0.75, 1.0, 0.8))
			RetroScreen.print_line(sv, "Subject: %s" % v["readout"], 28)
			RetroScreen.print_line(sv, "Status: report in your Lab Request tab. Print it to share it.", 22, RetroScreen.PHOSPHOR.darkened(0.15))
			UiKit.label("One sample per case. The rest of the team only sees 'ANALYZING...' on the monitor until you print.", 17, Color(0.35, 0.4, 0.5), root)
	_lock_label = UiKit.label("", 18, Color(0.75, 0.2, 0.15), root)


func _choice(parent: Control, text: String, cb: Callable) -> Button:
	var b := RetroScreen.button(text, cb, parent)
	b.custom_minimum_size = Vector2(362, 60)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(func() -> void: Sfx.play_ui(get_tree(), "click"))
	return b


## P11-03: the UV lamp. A dark panel; a violet circle follows the mouse and lights up any stain under it.
class UvSweep:
	extends Control
	signal swabbed(index: int)
	const LAMP_R: float = 70.0
	var spots: Array = []
	var _lamp: Vector2 = Vector2(-999, -999)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_lamp = (event as InputEventMouseMotion).position
			queue_redraw()
		elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var hit := _spot_under(_lamp)
			if hit >= 0:
				swabbed.emit(hit)

	func _spot_pos(i: int) -> Vector2:
		var p: Array = spots[i]["pos"]
		return Vector2(float(p[0]) * size.x, float(p[1]) * size.y)

	func _spot_under(at: Vector2) -> int:
		for i: int in spots.size():
			if _spot_pos(i).distance_to(at) < LAMP_R * 0.6:
				return i
		return -1

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.1, 0.18))
		draw_rect(Rect2(Vector2(20, 20), size - Vector2(40, 40)), Color(0.2, 0.18, 0.26), false, 2.0)
		if _lamp.x < 0:
			draw_string(ThemeDB.fallback_font, Vector2(30, size.y / 2), "Move the UV lamp over the item...", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.6, 0.55, 0.8))
			return
		draw_circle(_lamp, LAMP_R, Color(0.45, 0.25, 0.85, 0.35))
		for i: int in spots.size():
			var at := _spot_pos(i)
			var d := at.distance_to(_lamp)
			if d < LAMP_R:
				var a := 1.0 - d / LAMP_R
				draw_circle(at, 16.0 + 6.0 * a, Color(0.75, 1.0, 0.85, 0.35 + 0.6 * a))
				draw_string(ThemeDB.fallback_font, at + Vector2(-220, 38), str(spots[i]["label"]), HORIZONTAL_ALIGNMENT_CENTER, 440, 15, Color(0.95, 0.95, 1.0, 0.4 + 0.6 * a))
		draw_arc(_lamp, LAMP_R, 0, TAU, 32, Color(0.75, 0.6, 1.0), 2.0)
