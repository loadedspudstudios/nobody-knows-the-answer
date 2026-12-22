class_name SettingsPanel
extends PanelContainer
## P17-01: the settings screen, used from the Esc menu and the main menu. Four tabs; everything applies as you change it.

signal closed

const TABS: Array[String] = ["Audio", "Voice", "Video", "Controls"]
const WIDTH: float = 640.0
const LABEL_W: float = 210.0
const KEY_HELP: Array[Array] = [
	["Move / run", "WASD / Shift"], ["Use, sit, pick up", "E"], ["Put down / throw", "Q / left click"], ["Read what you're holding", "Right click"],
	["Ping", "Tab"], ["Quick call", "Hold C"], ["Chat", "Enter"], ["Talk (hold or toggle) / mute", "V / M"], ["Notebook (in a case)", "N"], ["Case file (in a case)", "G"], ["Menu", "Esc"],
]

var _tab: int = 0
var _tabs: Array[Button] = []
var _body: VBoxContainer
var _meter: ProgressBar
var _meter_note: Label
var _own_mic: VoiceMic  # made here when no office is running


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.PAPER
	sb.border_color = UiKit.INK
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(18)
	add_theme_stylebox_override("panel", sb)
	var box := UiKit.vbox(self, 12)
	box.custom_minimum_size = Vector2(WIDTH, 540)
	var top := UiKit.hbox(box, 8)
	for i: int in TABS.size():
		var b := _button(TABS[i], func() -> void: show_tab(i), top)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tabs.append(b)
	_body = UiKit.vbox(box, 10)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_button("Done", close, box)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			show_tab(_tab)
		else:
			_stop_test())
	show_tab(0)


func _exit_tree() -> void:
	_stop_test()


func close() -> void:
	_stop_test()
	visible = false
	closed.emit()


func show_tab(i: int) -> void:
	_stop_test()
	_tab = i
	_meter = null
	for t: int in _tabs.size():
		UiKit.choose(_tabs[t], t == i)
	for c: Node in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	match i:
		0:
			_slider("Everything", "master", 0.0, 1.0)
			_slider("Music", "music", 0.0, 1.0)
			_slider("Sounds", "sfx", 0.0, 1.0)
			_slider("Voices", "voice", 0.0, 1.0)
			_note("Music steps back by itself while someone near you is talking. One friend too loud? Turn just them down in the Esc menu.")
		1:
			_voice_tab()
		2:
			_choice("Quality", "quality", Quality.NAMES)
			_choice("Frame rate limit", "fps_cap", ["30", "60", "No limit"])
			_slider("3D sharpness", "render_scale", 0.5, 1.0)
			_check("Fullscreen", "fullscreen")
			_check("VSync (no tearing)", "vsync")
			_check("Rest in the background", "background_throttle")
			_note("Resting drops the game to %d frames a second while another window is in front. Fan too loud? Try Medium and a 60 limit first." % Settings.BACKGROUND_FPS)
		3:
			_slider("Mouse speed", "mouse_sens", 0.2, 3.0)
			_check("Flip up and down", "invert_y")
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 24)
			_body.add_child(grid)
			for k: Array in KEY_HELP:
				for t: String in k:
					var l := UiKit.label(t, 16, UiKit.INK, grid)
					l.autowrap_mode = TextServer.AUTOWRAP_OFF


# --- voice -----------------------------------------------------------------------------------------------

func _voice_tab() -> void:
	if not VoiceMic.supported():
		_note("Voice isn't available on this system. Enter opens the chat, and holding C makes a quick call.")
		return
	_devices("Microphone", "input_device", AudioServer.get_input_device_list())
	_devices("Speakers", "output_device", AudioServer.get_output_device_list())
	_choice("Talking", "voice_mode", VoiceMic.MODE_NAMES)
	_check("Mute my microphone [M]", "mic_muted")
	_choice("Noise removal", "denoise", VoiceMic.DENOISE_NAMES)
	_slider("Open the mic above", "vox_db", VoiceMic.FLOOR_DB, -10.0)
	var row := _row("Your level")
	_meter = ProgressBar.new()
	_meter.min_value = VoiceMic.FLOOR_DB
	_meter.max_value = -10.0  # the same scale as the slider above it, so the two line up
	_meter.show_percentage = false
	_meter.custom_minimum_size = Vector2(300, 22)
	row.add_child(_meter)
	var test := _button("Test my mic: hear yourself", _toggle_test, _body)
	test.name = "Test"
	_meter_note = _note("")
	_say_test()


func _mic() -> VoiceMic:
	return get_tree().get_first_node_in_group("voice_mic") as VoiceMic


func _toggle_test() -> void:
	var mic := _mic()
	if mic == null:
		if DisplayServer.get_name() == "headless":
			return
		_own_mic = VoiceMic.new()
		add_child(_own_mic)
		mic = _own_mic
	mic.set_testing(not mic.testing)
	_say_test()


func _stop_test() -> void:
	if not is_inside_tree():
		return
	var mic := _mic()
	if mic and mic.testing:
		mic.set_testing(false)
	if _own_mic:
		_own_mic.queue_free()
		_own_mic = null


func _say_test() -> void:
	var mic := _mic()
	var testing := mic != null and mic.testing
	(_body.get_node("Test") as Button).text = "Stop the test" if testing else "Test my mic: hear yourself"
	_meter_note.text = "" if testing else "During the test you hear yourself about half a second late, and nobody else hears you."


func _process(_delta: float) -> void:
	if _meter == null or not is_visible_in_tree():
		return
	var mic := _mic()
	_meter.value = mic.level_db() if mic else VoiceMic.FLOOR_DB
	if mic and mic.testing:
		_meter_note.text = "No microphone answered. Pick another one above, or check your system's microphone permission." if not mic.working() \
			else ("Your voice is getting through." if mic.sending() else "Say something. If this doesn't change, move the slider left.")


# --- rows --------------------------------------------------------------------------------------------------

func _row(text: String) -> HBoxContainer:
	var row := UiKit.hbox(_body, 12)
	var l := UiKit.label(text, 18, UiKit.INK, row)
	l.custom_minimum_size.x = LABEL_W
	return row


func _note(text: String) -> Label:
	var l := UiKit.label(text, 15, Color(0.3, 0.3, 0.36), _body)
	l.custom_minimum_size.x = WIDTH
	return l


func _button(text: String, cb: Callable, parent: Control) -> Button:
	var b := UiKit.button(text, cb, parent)
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 18)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _slider(text: String, key: String, lo: float, hi: float) -> void:
	var row := _row(text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 100.0
	s.value = Settings.num(key)
	s.custom_minimum_size = Vector2(300, 28)
	s.focus_mode = Control.FOCUS_NONE
	row.add_child(s)
	var l := UiKit.label("", 16, UiKit.INK, row)
	var show := func() -> void:
		var v := Settings.num(key)
		l.text = "%d dB" % roundi(v) if key == "vox_db" else ("%.1fx" % v if key == "mouse_sens" else "%d%%" % roundi(v * 100.0))
	show.call()
	s.value_changed.connect(func(v: float) -> void:
		Settings.put(key, v)
		show.call())


func _choice(text: String, key: String, names: Array) -> void:
	var row := _row(text)
	var buttons: Array[Button] = []
	for i: int in names.size():
		var b := _button(names[i], func() -> void:
			Settings.put(key, i)
			for k: int in buttons.size():
				UiKit.choose(buttons[k], k == i), row)
		UiKit.choose(b, Settings.pick(key) == i)
		b.custom_minimum_size.x = 110
		buttons.append(b)


func _check(text: String, key: String) -> void:
	var b := CheckBox.new()
	b.text = text
	b.button_pressed = Settings.on(key)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 18)
	for c: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, UiKit.INK)
	b.toggled.connect(func(now: bool) -> void: Settings.put(key, now))
	_body.add_child(b)


func _devices(text: String, key: String, list: PackedStringArray) -> void:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(400, 36)
	o.clip_text = true
	o.focus_mode = Control.FOCUS_NONE
	for d: String in list:
		o.add_item(d)
		if d == str(Settings.value(key)):
			o.selected = o.item_count - 1
	o.item_selected.connect(func(i: int) -> void: Settings.put(key, list[i]))
	_row(text).add_child(o)
