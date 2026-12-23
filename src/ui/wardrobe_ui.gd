class_name WardrobeUI
extends Control
## P2-02/P2-03: customization with a live preview. P31-06 sorts it into sections: your clothes, you, and your
## comic intro; P28-02 adds your emotes, your vote stickers and the things on your desk. More than six things to choose from scroll. A locked one shows what opens it (P21-04). The strip under
## your reflection is the title you wear (P21-03).
## Each change is a host request; the host checks it (lobby only, unlocked, in range) and updates the roster.

signal closed

const GRID: Rect2 = Rect2(256, 98, 506, 480)
const SHOWN: int = 6  # how many cards fit before the scrollbar comes out
const SECTIONS: Array[Array] = [
	["Clothes", ["hat", "outfit", "face", "neck", "pants", "shoes"]],
	["You", ["body", "skin", "style", "hair"]],
	["Comic intro", ["in", "back", "sound", "line"]],
	["Emotes", ["emote0", "emote1", "emote2"]],
	["Stickers", ["yes", "no"]],
	["Desk", ["desk0", "desk1", "desk2"]],
]
const INTRO: int = 2
const EMOTES: int = 3
const STICKERS: int = 4
const DESK: int = 5
const FILE_NAMES: Dictionary = {"emote0": "Emote 1", "emote1": "Emote 2", "emote2": "Emote 3", "yes": "Approval", "no": "Denial",
	"desk0": "By the lamp", "desk1": "Monitor, left", "desk2": "Monitor, right"}
const REPLAY_S: float = 4.0  # the mirror runs your entrance again after this long

var _current: Dictionary = {}
var _intro: Dictionary = {}
var _file: Dictionary = {}  # P28-01
var _title: String = ""
var _section: int = 0
var _tab: String = "hat"
var _last: Array[String] = ["hat", "body", "in", "emote0", "yes", "desk0"]  # the tab each section was left on
var _preview: Node3D
var _stage: SubViewport
var _desk: Desk
var _grid: Control
var _tabs: Dictionary = {}
var _title_label: Label
var _section_tabs: Array[Button] = []
var _behind: ColorRect
var _wind: ComicIntro.Wind
var _own: LineEdit
var _show: RevealSequence
var _glass: TextureRect  # the mirror
var _desk_stage: SubViewport  # P28-09: the mirror shows a desk instead of you
var _desk_things: Node3D
var _sample: VoteSticker  # P28-07: the mirror shows your sticker
var _title_arrows: Array[Button] = []
var _again_ms: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func _me() -> Dictionary:
	return Net.players.get(multiplayer.get_unique_id(), {})


func _rep() -> int:
	var d := get_tree().current_scene.get_node("Director") as Director
	return maxi(int(d.agency_public.get("reputation", 0)), int(_me().get("rep", 0)))


func open() -> void:
	for c: Node in get_children():
		c.queue_free()
	_current = Closet.clean(_me().get("cosmetics", Net.local_profile["cosmetics"]))
	_title = str(_me().get("title", ""))
	_intro = ComicIntro.clean(_me().get("intro", Net.local_profile["intro"]))
	_file = AgentFile.clean(Net.local_profile["file"])  # ours, also when the host has taken the words down for tonight
	_desk_stage = null
	_desk = Desk.make(self, Vector2(1180, 690), Desk.Top.WOOD, 0.95)
	_desk.visible = true
	_desk.closed.connect(close)
	_desk.lay_out("WARDROBE")
	_tabs.clear()  # last visit's buttons went with last visit's desk
	_section_tabs = []
	for i: int in SECTIONS.size():
		var b := PaperKit.tab(SECTIONS[i][0], show_section.bind(i), _desk, Look.CARD, 26)
		b.position = Vector2(240 + i * 142, 24)
		b.size = Vector2(133, 54)
		_section_tabs.append(b)
	var rep := PaperKit.line("Reputation: %d" % _rep(), 25, _desk, Vector2(52, 616), false, _desk.ink())
	rep.name = "Rep"
	_grid = Control.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk.add_child(_grid)
	_stage = UiKit.stage(Vector2i(400, 480), Color(0.74, 0.77, 0.80))
	add_child(_stage)
	_preview = CharacterLook.instantiate()
	_preview.rotation.y = 0.4
	_stage.add_child(_preview)
	CharacterLook.apply(_preview, _current)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.08, 3.6)
	cam.fov = 36
	_stage.add_child(cam)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", Look.slab(Look.GOLD.darkened(0.06), 4, 16, 0, 0, 6))
	frame.position = Vector2(784, 94)
	frame.size = Vector2(344, 408)
	_desk.add_child(frame)
	_behind = ColorRect.new()
	_behind.position = Vector2(796, 106)
	_behind.size = Vector2(320, 384)
	_desk.add_child(_behind)
	var tex := TextureRect.new()
	tex.texture = _stage.get_texture()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.position = Vector2(796, 106)
	tex.size = Vector2(320, 384)
	_desk.add_child(tex)
	_glass = tex
	_sample = VoteSticker.make(_desk, tex.position + (tex.size - VoteSticker.CUT) / 2, true, "", -5.0)
	_wind = ComicIntro.Wind.new()
	_wind.position = tex.position
	_wind.size = tex.size
	_desk.add_child(_wind)
	_build_title_strip()
	var done := PaperKit.tab("Done", close, _desk, Look.GREEN, 36)
	done.position = Vector2(784, 594)
	done.size = Vector2(344, 66)
	_section = -1
	show_tab(_tab)
	visible = true


func show_section(i: int) -> void:
	show_tab(_last[i])


func show_tab(cat: String) -> void:
	_tab = cat
	for i: int in SECTIONS.size():
		if cat in SECTIONS[i][1] and i != _section:
			_open_section(i)
	_last[_section] = cat
	for k: String in _tabs:
		Look.paint(_tabs[k], Look.GOLD if k == cat else Look.CARD)
	for c: Node in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_own = null
	match _section:
		INTRO:
			_intro_cards(cat)
		EMOTES:
			_emote_cards(cat)
		STICKERS:
			_sticker_cards(cat)
		DESK:
			_desk_cards(cat)
		_:
			_closet_cards(cat)


func _open_section(i: int) -> void:
	_section = i
	for k: int in _section_tabs.size():
		Look.paint(_section_tabs[k], Look.GOLD if k == i else Look.CARD)
	for b: Button in _tabs.values():
		_desk.remove_child(b)
		b.queue_free()
	_tabs = {}
	for cat: String in SECTIONS[i][1]:
		var b := PaperKit.tab(FILE_NAMES.get(cat, ComicIntro.NAMES.get(cat, Closet.NAMES.get(cat, ""))), show_tab.bind(cat), _desk, Look.CARD, 26 if i == DESK else 30)
		b.position = Vector2(48, 98 + _tabs.size() * 66)
		b.size = Vector2(188, 56)
		_tabs[cat] = b
	var play := _desk.get_node_or_null("Play") as Button
	if play == null:
		play = PaperKit.tab("", _wide_button, _desk, Look.BLUE, 34)
		play.name = "Play"
		play.position = Vector2(256, 594)
		play.size = Vector2(506, 66)
	play.text = {INTRO: "▶  Play my intro", EMOTES: "▶  Show me again", DESK: "Leave this spot empty"}.get(i, "")
	play.visible = play.text != ""
	_mirror()
	_show_title()


func _wide_button() -> void:
	match _section:
		INTRO:
			play_intro()
		EMOTES:
			_play_emote(true)
		DESK:
			_put_on_desk(AgentFile.NOTHING)


func _closet_cards(cat: String) -> void:
	var items: Array = Closet.ITEMS[cat]
	var order: Array = Closet.ORDER.get(cat, range(items.size()))
	var rolls := items.size() > SHOWN
	var scroll := ScrollContainer.new()
	scroll.position = GRID.position - Vector2(4, 8)
	scroll.size = GRID.size + Vector2(12, 16)
	scroll.theme = PaperKit.theme()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS if rolls else ScrollContainer.SCROLL_MODE_DISABLED
	_grid.add_child(scroll)
	var w := (GRID.size.x - (48 if rolls else 18)) / 2
	var h := (GRID.size.y - 28) / 3
	var sheet := Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_PASS
	sheet.custom_minimum_size = Vector2(w * 2 + 18 + 8, 16 + ceili(items.size() / 2.0) * (h + 14) - 14)
	scroll.add_child(sheet)
	var cards: Array[PickCard] = []
	for n: int in order.size():
		var i: int = order[n]
		var at := Rect2(Vector2(4 + (n % 2) * (w + 18), 8 + (n / 2) * (h + 14)), Vector2(w, h))
		var c := PickCard.make(sheet, at, str(items[i][0]), Callable())
		if cat in ["skin", "hair"]:
			c.art.swatch = (Palette.SKIN if cat == "skin" else Palette.HAIR)[i]
		if not Closet.unlocked(cat, i, _rep(), _me().get("titles", [])):
			c.art.lock = ("Needs " if Closet.rule(cat, i).has("rep") else "Title: ") + Closet.rule_text(cat, i)
			c.disabled = true
		c.set_meta(&"item", i)
		c.choose(int(_current.get(cat, 0)) == i)
		c.pressed.connect(func() -> void:
			_pick(cat, i)
			for k: PickCard in cards:
				k.choose(int(k.get_meta(&"item")) == i))
		cards.append(c)
	if rolls:  # open where the thing you wear is
		var row := order.find(int(_current.get(cat, 0))) / 2
		scroll.set_deferred("scroll_vertical", maxi(0, int((row - 1) * (h + 14))))


# --- the comic intro (P31-07) --------------------------------------------------------------------------

func _intro_cards(cat: String) -> void:
	var parts: Array = ComicIntro.PARTS[cat]
	var words := cat == "line"
	var h := (GRID.size.y - 28 - (74 if words else 0)) / 3
	var cards: Array[PickCard] = []
	for i: int in 3:
		var at := Rect2(GRID.position + Vector2(0, i * (h + 14)), Vector2(GRID.size.x, h))
		var c := PickCard.make(_grid, at, parts[i][0], _pick_intro.bind(cat, i))
		c.art.fact = parts[i][1]
		if cat == "back":
			var show := ColorRect.new()
			show.position = Vector2(18, 18)
			show.size = Vector2(190, h - 44)
			show.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ComicIntro.paint(show, i, _color(), Vector2(0.5, 0.5), show.size.x / show.size.y)
			c.art.add_child(show)
			c.art.indent = 200.0
		c.choose(int(_intro[cat]) == i)
		c.pressed.connect(func() -> void:
			for k: int in 3:
				cards[k].choose(k == i))
		cards.append(c)
	if not words:
		return
	_own = LineEdit.new()
	_own.theme = PaperKit.theme()
	_own.add_theme_font_override("font", Fonts.scrawl())
	_own.add_theme_font_size_override("font_size", 32)
	_own.placeholder_text = "Write your own, up to %d letters" % ComicIntro.MAX_CHARS
	_own.max_length = ComicIntro.MAX_CHARS
	_own.text = _intro["text"]
	_own.position = Vector2(GRID.position.x + 3, GRID.end.y - 62)
	_own.size = Vector2(GRID.size.x - 12, 58)
	_grid.add_child(_own)
	_own.focus_entered.connect(func() -> void:
		if int(_intro["line"]) != ComicIntro.OWN:
			cards[ComicIntro.OWN].pressed.emit())
	_own.focus_exited.connect(_keep_words)
	_own.text_submitted.connect(func(_t: String) -> void: _own.release_focus())


func _keep_words() -> void:
	if _section == STICKERS:
		_keep_sticker()
	elif _own and is_instance_valid(_own) and ComicIntro.clean({"text": _own.text})["text"] != _intro["text"]:
		_intro["text"] = _own.text
		_intro = ComicIntro.clean(_intro)
		_send_intro()


func _pick_intro(cat: String, i: int) -> void:
	_intro[cat] = i
	_send_intro()
	if cat == "sound":
		ComicIntro.sound(get_tree(), i, 1)
	_mirror()


# --- the agent file (P28-02) ---------------------------------------------------------------------------

func _slot() -> int:
	return int(_tab.right(1))


func _nine(names: Array, picked: int, cb: Callable) -> Array[PickCard]:
	var cards: Array[PickCard] = []
	var each := (GRID.size - Vector2(24, 24)) / 3
	for i: int in names.size():
		var c := PickCard.make(_grid, Rect2(GRID.position + Vector2(i % 3, i / 3) * (each + Vector2(12, 12)), each), names[i], cb.bind(i))
		c.choose(i == picked)
		cards.append(c)
	return cards


func _emote_cards(_cat: String) -> void:
	var cards := _nine(Emotes.LIST.map(func(e: Array) -> String: return e[0]), int(_file["emotes"][_slot()]), _pick_emote)
	for i: int in cards.size():
		cards[i].show_icon(Icons.emote(Emotes.ICONS[i]))
	_play_emote(false)
	_show_title()


func _pick_emote(i: int) -> void:
	_file["emotes"] = AgentFile.put(_file["emotes"], _slot(), i)
	_send_file()
	show_tab(_tab)
	_play_emote(true)


func _play_emote(aloud: bool) -> void:
	var e: Array = Emotes.LIST[int(_file["emotes"][_slot()])]
	var ap := CharacterLook.animator(_preview)
	if ap == null or not ap.has_animation(e[2]):
		return
	for c: Dictionary in ap.animation_finished.get_connections():
		ap.animation_finished.disconnect(c["callable"])
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	ap.stop()
	ap.play(e[2])
	ap.queue("Idle")
	_preview.rotation.y = 0.2
	_again_ms = Time.get_ticks_msec() + int((float(e[3]) + 1.6) * 1000)
	if aloud:
		for s: Array in e[4]:
			var tw := _glass.create_tween()  # goes with the mirror
			tw.tween_interval(maxf(float(s[0]), 0.01))
			tw.tween_callback(func() -> void: Sfx.play_ui(get_tree(), s[1], float(s[2]) - 4.0, s[3]))


func _desk_cards(_cat: String) -> void:
	var cards := _nine(DeskToy.LIST.map(func(t: Array) -> String: return t[0]), int(_file["desk"][_slot()]), _put_on_desk)
	for i: int in cards.size():
		cards[i].art.what = DeskToy.LIST[i][2]
		cards[i].art.take_picture()
	_dress_desk()
	_show_title()


func _put_on_desk(i: int) -> void:
	_file["desk"] = AgentFile.put(_file["desk"], _slot(), i)
	_send_file()
	Sfx.play_ui(get_tree(), "thunk", -12.0)
	show_tab(_tab)


## A desk like the one you will claim, with your things on it.
func _dress_desk() -> void:
	if _desk_stage == null:
		_desk_stage = UiKit.stage(Vector2i(400, 480), Color(0.80, 0.72, 0.60))
		add_child(_desk_stage)
		for m: Array in [["PROP_Desk", Vector3.ZERO, 0.0], ["PROP_CRTMonitor", Vector3(0, 0.78, -0.15), 0.0], ["PROP_Keyboard", Vector3(0, 0.78, 0.12), 0.0], ["PROP_DeskLamp", Vector3(-0.6, 0.78, -0.15), PI - 0.5]]:
			var model := Toon.model(m[0])
			model.position = m[1]
			model.rotation.y = m[2]
			_desk_stage.add_child(model)
		var plate := NamePlate.make("", "")
		plate.position = Vector3(-0.3, 0.78, 0.3)
		_desk_stage.add_child(plate)
		plate.show_owner(multiplayer.get_unique_id())
		var cam := Camera3D.new()
		cam.fov = 38
		_desk_stage.add_child(cam)
		cam.look_at_from_position(Vector3(-0.50, 1.60, 1.72), Vector3(-0.33, 1.04, 0))
		_desk_things = Node3D.new()
		_desk_stage.add_child(_desk_things)
	for c: Node in _desk_things.get_children():
		c.queue_free()
	for spot: int in AgentFile.SLOTS:
		var kind := int(_file["desk"][spot])
		if kind != AgentFile.NOTHING:
			var thing := Toon.model(DeskToy.LIST[kind][2])
			thing.position = DeskItems.SPOTS[spot][0]
			thing.rotation.y = DeskItems.SPOTS[spot][1]
			_desk_things.add_child(thing)


func _sticker_cards(kind: String) -> void:
	var h := (GRID.size.y - 28 - 74) / 3
	for i: int in AgentFile.SLOTS:
		var c := PickCard.make(_grid, Rect2(GRID.position + Vector2(0, i * (h + 14)), Vector2(GRID.size.x, h)), _file[kind][i], _pick_sticker.bind(i))
		c.art.fact = ""
		c.art.big = _file[kind][i]
		c.choose(i == int(_file[kind + "_pick"]))
	_own = LineEdit.new()
	_own.theme = PaperKit.theme()
	_own.add_theme_font_override("font", Fonts.scrawl())
	_own.add_theme_font_size_override("font_size", 32)
	_own.placeholder_text = "Write your own, up to %d letters" % AgentFile.MAX_CHARS
	_own.max_length = AgentFile.MAX_CHARS
	_own.text = _file[kind][int(_file[kind + "_pick"])]
	_own.position = Vector2(GRID.position.x + 3, GRID.end.y - 62)
	_own.size = Vector2(GRID.size.x - 12, 58)
	_grid.add_child(_own)
	_own.focus_entered.connect(func() -> void: _own.select_all.call_deferred())
	_own.text_changed.connect(func(t: String) -> void: _sample.say(kind == "yes", AgentFile.clean_text(t)))
	_own.focus_exited.connect(func() -> void:
		if _keep_sticker():
			show_tab.call_deferred(kind))
	_own.text_submitted.connect(func(_t: String) -> void: _own.release_focus())
	_sample.say(kind == "yes", _own.text)
	_show_title()


func _pick_sticker(i: int) -> void:
	_keep_sticker()
	_file[_tab + "_pick"] = i
	_send_file()
	show_tab(_tab)
	_sample.slap()
	Sfx.play_ui(get_tree(), "sticker", -6.0)


## Was there anything to keep?
func _keep_sticker() -> bool:
	if _section != STICKERS or _own == null or not is_instance_valid(_own):
		return false
	var i := int(_file[_tab + "_pick"])
	var before: String = _file[_tab][i]
	_file[_tab][i] = _own.text
	_file = AgentFile.clean(_file)
	if _file[_tab][i] == before:
		return _own.text != before
	_send_file()
	return true


func _send_file() -> void:
	(get_tree().current_scene.get_node("Director") as Director).request_file.rpc_id(1, _file)


func _send_intro() -> void:
	(get_tree().current_scene.get_node("Director") as Director).request_intro.rpc_id(1, _intro)


func _color() -> Color:
	return RevealSequence.BURSTS[Net.color_index(multiplayer.get_unique_id()) % RevealSequence.BURSTS.size()]


## What the mirror shows: you turning on the spot, or (in the intro section) your entrance over your backdrop.
func _mirror() -> void:
	var intro := _section == INTRO
	_glass.visible = _section != STICKERS
	_sample.visible = _section == STICKERS
	_behind.material = null
	_behind.color = Color(0.94, 0.79, 0.52)
	if _section == DESK:
		_dress_desk()
	_glass.texture = (_desk_stage if _section == DESK else _stage).get_texture()
	_stage.transparent_bg = intro
	for c: Node in _stage.get_children():
		if c is WorldEnvironment:
			(c as WorldEnvironment).environment.background_color = Color(0, 0, 0, 0) if intro else Color(0.74, 0.77, 0.80)
	_wind.visible = intro and int(_intro["in"]) == ComicIntro.WIND
	if _section >= EMOTES:
		return  # their cards have just set the mirror up
	if intro:
		ComicIntro.paint(_behind, int(_intro["back"]), _color(), Vector2(0.5, 0.5), _behind.size.x / _behind.size.y)
		_preview.rotation.y = 0.2
		ComicIntro.enter(_preview, int(_intro["in"]), 0)
		_again_ms = Time.get_ticks_msec() + int(REPLAY_S * 1000)
		return
	_again_ms = 0
	var ap := CharacterLook.animator(_preview)
	if ap and ap.has_animation("Idle"):  # P6-05: the mirror shows you breathing
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		ap.play("Idle")


## The whole thing, as everyone else will see it.
func play_intro() -> void:
	if _show:
		return
	_keep_words()
	var panel := ComicIntro.banner(_intro, _title, Roles.TAGLINES[Roles.LEAD][0])
	var me := multiplayer.get_unique_id()
	panel.merge({"peer": me, "number": Net.color_index(me) + 1, "name": Net.display_name(me), "rank": Roles.RANKS[0], "pose": randi() % 3, "cosmetics": _current,
		"role": "whatever is left", "in": _intro["in"], "back": _intro["back"], "sound": _intro["sound"]})
	_show = RevealSequence.new()
	add_child(_show)
	_show.mouse_filter = Control.MOUSE_FILTER_STOP
	await _show.play([panel], 2.8, false)
	if _show:
		_show.queue_free()
		_show = null
	_mirror_if_open()


func _mirror_if_open() -> void:
	if visible and _preview:
		_mirror()


# --- the title (P21-03) ----------------------------------------------------------------------------------

func _build_title_strip() -> void:
	var strip := Panel.new()
	strip.add_theme_stylebox_override("panel", Look.slab(Look.CARD, 3, 10, 0, 0, 4))
	strip.position = Vector2(784, 514)
	strip.size = Vector2(344, 68)
	_desk.add_child(strip)
	_title_arrows = []
	for step: int in [-1, 1]:
		var b := PaperKit.tab("◀" if step < 0 else "▶", _turn_title.bind(step), _desk, Look.GOLD, 22)
		b.position = Vector2(790 if step < 0 else 1078, 524)
		b.size = Vector2(44, 48)
		b.disabled = (_me().get("titles", []) as Array).is_empty()
		_title_arrows.append(b)
	_title_label = PaperKit.write("", 23, _desk)
	_title_label.position = Vector2(838, 518)
	_title_label.custom_minimum_size = Vector2(236, 60)
	_title_label.size = Vector2(236, 60)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.add_theme_constant_override("line_spacing", -5)
	_show_title()


func _show_title() -> void:
	for b: Button in _title_arrows:
		b.visible = _section < EMOTES
	if _section == EMOTES:
		_title_label.text = Emotes.LIST[int(_file["emotes"][_slot()])][1] + "."
	elif _section == STICKERS:
		_title_label.text = "Slapped on the folder when you vote %s." % ("yes" if _tab == "yes" else "no")
	elif _section == DESK:
		var kind := int(_file["desk"][_slot()])
		_title_label.text = (DeskToy.LIST[kind][1] if kind >= 0 else "Nothing. Very tidy") + "."
	elif (_me().get("titles", []) as Array).is_empty():
		_title_label.text = "No title yet. Solve something. Or don't."
	else:
		_title_label.text = Titles.title_name(_title) if _title != "" else "No title, just my role"


func _turn_title(step: int) -> void:
	var mine: Array = [""] + (_me().get("titles", []) as Array)
	_title = str(mine[posmod(mine.find(_title) + step, mine.size())])
	_show_title()
	_send()


func _process(delta: float) -> void:
	if not visible or _preview == null:
		return
	if _section < INTRO:
		_preview.rotation.y += delta * 0.6
	elif _section == EMOTES:
		if Time.get_ticks_msec() > _again_ms:
			_play_emote(false)
	elif _section != INTRO:
		pass
	elif _show == null and Time.get_ticks_msec() > _again_ms:
		_mirror()


func _pick(cat: String, i: int) -> void:
	if cat == "body":
		_current = Closet.with_body(_current, i)
	else:
		_current[cat] = i
	CharacterLook.apply(_preview, _current)
	_send()


func _send() -> void:
	var d := get_tree().current_scene.get_node("Director") as Director
	d.request_cosmetics.rpc_id(1, _current, _title)


func close() -> void:
	if not visible:
		return
	_keep_words()
	visible = false
	Net.local_profile["intro"] = _intro
	Net.local_profile["file"] = _file
	Net.local_profile["cosmetics"] = Closet.clean(_current)
	Net.local_profile["title"] = _title
	PlayerIdentity.save_profile(Net.local_profile)
	for c: Node in get_children():
		c.queue_free()
	_preview = null
	_show = null
	_own = null
	_desk_stage = null
	closed.emit()
