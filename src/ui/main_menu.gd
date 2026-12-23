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
	theme = PaperKit.theme()
	var bg := TextureRect.new()
	bg.texture = load("res://assets/textures/surf_cork.png")
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# P29-14: the menu is the agency's corkboard, with a few old cases still pinned to it.
	var wall := Control.new()
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wall)
	UiKit.fit(wall, Vector2(1280, 720), 1.0)
	var rim := Panel.new()  # the board's wooden frame
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wood := RetroScreen.box(Color.TRANSPARENT, Look.WOOD.lightened(0.10), 26, 0)
	wood.draw_center = false
	rim.add_theme_stylebox_override("panel", wood)
	add_child(rim)
	for bit: Array in [[Vector2(36, 40), -4.0, {"title": "GUS TAVISH", "kind": "mugshot", "pin": {"piece": "mug", "big": "GUS TAVISH", "fact": "Does not exist"}, "mug": {"skin": 0, "hair": "bald", "hair_color": "brown", "hat": "none", "face": "walrus", "glasses": "shades", "top": "coral"}}],
			[Vector2(214, 300), 3.0, {"title": "", "kind": "news", "pin": {"piece": "news", "big": "NOBODY SAW ANYTHING", "fact": "everybody agrees"}}],
			[Vector2(30, 470), -2.0, {"title": "", "kind": "print", "pin": {"piece": "print", "big": "THUMB", "fact": "ours, sorry"}}],
			[Vector2(1030, 36), 3.5, {"title": "Witness: A pigeon", "kind": "statement", "pin": {"piece": "quote", "big": "COO", "fact": "would not elaborate"}}],
			[Vector2(890, 250), -3.0, {"title": "", "kind": "map", "pin": {"piece": "map", "big": "WE ARE HERE", "fact": "probably"}}],
			[Vector2(1050, 400), 2.0, {"title": "", "kind": "mugshot", "pin": {"piece": "mug", "big": "NANA", "fact": "knows things"}, "mug": {"skin": 1, "hair": "bun", "hair_color": "grey", "hat": "none", "face": "none", "glasses": "round", "top": "mint"}}]]:
		var piece := BoardPiece.build(bit[2])
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piece.scale = Vector2.ONE * 0.47
		piece.position = bit[0]
		piece.rotation_degrees = bit[1]
		wall.add_child(piece)
	var page := Control.new()
	add_child(page)
	UiKit.fit(page, Vector2(480, 690), 0.94)
	page.draw.connect(func() -> void: Look.frame(page, Rect2(Vector2.ZERO, page.size), Look.FRAME, Look.PAPER, 16, 24))
	var box := VBoxContainer.new()
	box.position = Vector2(40, 26)
	box.size = Vector2(400, 640)
	box.add_theme_constant_override("separation", 10)
	page.add_child(box)
	var title := Label.new()
	title.text = "NOBODY KNOWS\nTHE ANSWER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Fonts.bold())
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_constant_override("line_spacing", -14)
	title.add_theme_color_override("font_color", BoardPiece.INK)
	box.add_child(title)
	_name_edit = _field(box, "Your name", str(Net.local_profile["name"]))
	_name_edit.max_length = Net.MAX_NAME_LEN
	_ip_edit = _field(box, "Friend's address (to join)", str(Net.local_profile.get("last_address", "127.0.0.1")))
	_pw_edit = _field(box, "Password (optional)", Net.password)
	_pw_edit.max_length = Net.MAX_PASSWORD_LEN
	for spec: Array in [["Host an office", func() -> void: _go(Net.Mode.HOST), Look.GREEN],
			["Rejoin the office" if Net.lost_connection else "Join an office", func() -> void: _go(Net.Mode.JOIN), Look.GOLD]]:
		var b := PaperKit.tab(spec[0], spec[1], box, spec[2], 32)
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(0, 64)
	var settings := SettingsPanel.new()  # P17-01
	settings.visible = false
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 10)
	box.add_child(last)
	for spec: Array in [["Settings", func() -> void:
				settings.visible = true
				page.visible = false, Look.CARD],
			["Quit", func() -> void: get_tree().quit(), Look.CARD]]:
		var b := PaperKit.tab(spec[0], spec[1], last, spec[2], 32)
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(0, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", PaperKit.STAMP_RED)
	box.add_child(_status)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(settings)
	UiKit.place(settings, Vector2(0.5, 0.5), Vector2(-340, -330), Vector2(680, 0))
	settings.closed.connect(func() -> void: page.visible = true)
	_status.text = Net.last_reason  # the reason arrives before this scene does, so it's read, not listened for


func _field(parent: Control, placeholder: String, value: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.text = value
	e.custom_minimum_size = Vector2(0, 50)
	e.add_theme_font_size_override("font_size", 26)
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
		Net.local_profile["cosmetics"] = Closet.clean((data as Dictionary).get("cosmetics", {}))
		Net.local_profile["titles"] = Titles.clean((data as Dictionary).get("titles", []))
		Net.local_profile["title"] = str((data as Dictionary).get("title", ""))
		Net.local_profile["rep"] = Net.clean_rep((data as Dictionary).get("rep", 0))
		Net.local_profile["intro"] = ComicIntro.clean((data as Dictionary).get("intro", {}))
		Net.local_profile["file"] = AgentFile.clean((data as Dictionary).get("file", {}))
		Net.local_profile["last_address"] = str((data as Dictionary).get("last_address", "127.0.0.1"))
		Net.local_profile["player_ids"] = (data as Dictionary).get("player_ids", [])
	if PlayerIdentity.ensure_ids(Net.local_profile):
		_save_profile()  # P16-01: the first run with player ids


func _save_profile() -> void:
	PlayerIdentity.save_profile(Net.local_profile)
