extends Control
## P1-02: minimal main menu. Name + address fields and three buttons (Host, Join, Quit).
## Command line (for testing): -- --host | --join=127.0.0.1 [--name=Bob] [--port=24680] [--autotest]

const PROFILE_PATH: String = "user://profile.json"

var _name_edit: LineEdit
var _ip_edit: LineEdit
var _pw_edit: LineEdit
var _status: Label

static var _args_used: bool = false


func _ready() -> void:
	Fonts.warm()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_load_profile()
	_build_ui()
	var args := _args()
	if args.has("name"):
		_name_edit.text = args["name"]
	if args.has("port"):
		Net.port = int(args["port"])
	if args.has("password"):
		_pw_edit.text = args["password"]
	if _args_used:
		return  # --host and --join act once: after leaving, being kicked or losing the host, the menu stays put
	_args_used = true
	if args.has("host"):
		_go.call_deferred(Net.Mode.HOST)
	elif args.has("join"):
		_ip_edit.text = args["join"] if args["join"] != "" else "127.0.0.1"
		_go.call_deferred(Net.Mode.JOIN)


static func _args() -> Dictionary:
	var out := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else ""
	return out


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Palette.COLORS["beige"]
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-220, -220)
	box.custom_minimum_size = Vector2(440, 0)
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var title := Label.new()
	title.text = "NOBODY KNOWS\nTHE ANSWER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Palette.COLORS["charcoal"])
	box.add_child(title)
	_name_edit = _field(box, "Your name", str(Net.local_profile["name"]))
	_name_edit.max_length = Net.MAX_NAME_LEN
	_ip_edit = _field(box, "Host address (for Join)", str(Net.local_profile.get("last_address", "127.0.0.1")))
	_pw_edit = _field(box, "Office password (optional)", Net.password)
	_pw_edit.max_length = Net.MAX_PASSWORD_LEN
	for spec: Array in [["Host an office", func() -> void: _go(Net.Mode.HOST)],
			["Rejoin the office" if Net.lost_connection else "Join an office", func() -> void: _go(Net.Mode.JOIN)],
			["Quit", func() -> void: get_tree().quit()]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(0, 48)
		b.pressed.connect(spec[1])
		box.add_child(b)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", Palette.COLORS["coral"])
	box.add_child(_status)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var settings := SettingsPanel.new()  # P17-01
	settings.visible = false
	add_child(settings)
	UiKit.place(settings, Vector2(0.5, 0.5), Vector2(-340, -330), Vector2(680, 0))
	var gear := UiKit.button("Settings", func() -> void:
		settings.visible = true
		box.visible = false, self)
	gear.custom_minimum_size = Vector2(160, 44)
	UiKit.place(gear, Vector2(1, 1), Vector2(-184, -68), Vector2(160, 44))
	settings.closed.connect(func() -> void: box.visible = true)
	_status.text = Net.last_reason  # the reason arrives before this scene does, so it's read, not listened for


func _field(parent: Control, placeholder: String, value: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.text = value
	e.custom_minimum_size = Vector2(0, 40)
	parent.add_child(e)
	return e


func _go(mode: Net.Mode) -> void:
	Net.mode = mode
	Net.address = _ip_edit.text.strip_edges()
	Net.password = _pw_edit.text.strip_edges()
	if mode == Net.Mode.JOIN:
		Net.local_profile["last_address"] = Net.address
	Net.local_profile["name"] = Net._clean_name(_name_edit.text)
	_save_profile()
	get_tree().change_scene_to_file("res://scenes/office/office.tscn")


func _load_profile() -> void:
	if not FileAccess.file_exists(PROFILE_PATH):
		if PlayerIdentity.ensure_ids(Net.local_profile):
			_save_profile()
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROFILE_PATH))
	if data is Dictionary:
		Net.local_profile["name"] = Net._clean_name(str((data as Dictionary).get("name", "Intern")))
		Net.local_profile["cosmetics"] = Net._clean_cosmetics((data as Dictionary).get("cosmetics", {}))
		Net.local_profile["last_address"] = str((data as Dictionary).get("last_address", "127.0.0.1"))
		Net.local_profile["player_ids"] = (data as Dictionary).get("player_ids", [])
	if PlayerIdentity.ensure_ids(Net.local_profile):
		_save_profile()  # P16-01: the first run with player ids


func _save_profile() -> void:
	PlayerIdentity.save_profile(Net.local_profile)
