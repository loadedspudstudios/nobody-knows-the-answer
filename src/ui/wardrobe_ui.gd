class_name WardrobeUI
extends Control
## P2-02/P2-03: customization with a live preview. P21-04/05: eight kinds of clothes on tabs, up to six of each. A locked
## one shows what opens it. The strip under your reflection is the title you wear (P21-03).
## Each change is a host request; the host checks it (lobby only, unlocked, in range) and updates the roster.

signal closed

const GRID: Rect2 = Rect2(256, 98, 506, 480)
const TABS: Array[String] = ["hat", "outfit", "face", "neck", "pants", "shoes", "skin", "hair"]

var _current: Dictionary = {}
var _title: String = ""
var _tab: String = "hat"
var _preview: Node3D
var _stage: SubViewport
var _desk: Desk
var _grid: Control
var _tabs: Dictionary = {}
var _title_label: Label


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
	_desk = Desk.make(self, Vector2(1180, 690), Desk.Top.WOOD, 0.95)
	_desk.visible = true
	_desk.closed.connect(close)
	_desk.lay_out("WARDROBE", "Dress for the job you want.  Reputation: %d" % _rep())
	_tabs = {}
	for i: int in TABS.size():
		var cat := TABS[i]
		var b := PaperKit.tab(Closet.NAMES[cat], show_tab.bind(cat), _desk, Look.CARD, 30)
		b.position = Vector2(48, 98 + i * 60)
		b.size = Vector2(188, 52)
		_tabs[cat] = b
	_grid = Control.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk.add_child(_grid)
	_stage = UiKit.stage(Vector2i(340, 440), Color(0.74, 0.77, 0.80))
	add_child(_stage)
	_preview = CharacterLook.instantiate()
	_preview.rotation.y = 0.4
	_stage.add_child(_preview)
	CharacterLook.apply(_preview, _current)
	var ap := CharacterLook.animator(_preview)
	if ap and ap.has_animation("Idle"):  # P6-05: the mirror shows you breathing
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		ap.play("Idle")
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.95, 3.6)
	cam.fov = 33
	_stage.add_child(cam)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", Look.slab(Look.GOLD.darkened(0.06), 4, 16, 0, 0, 6))
	frame.position = Vector2(784, 94)
	frame.size = Vector2(344, 408)
	_desk.add_child(frame)
	var tex := TextureRect.new()
	tex.texture = _stage.get_texture()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.position = Vector2(796, 106)
	tex.size = Vector2(320, 384)
	_desk.add_child(tex)
	_build_title_strip()
	var done := PaperKit.tab("Done", close, _desk, Look.GREEN, 36)
	done.position = Vector2(784, 594)
	done.size = Vector2(344, 66)
	show_tab(_tab)
	visible = true


func show_tab(cat: String) -> void:
	_tab = cat
	for k: String in _tabs:
		Look.paint(_tabs[k], Look.GOLD if k == cat else Look.CARD)
	for c: Node in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var items: Array = Closet.ITEMS[cat]
	var w := (GRID.size.x - 18) / 2
	var h := (GRID.size.y - 28) / 3
	var cards: Array[PickCard] = []
	for i: int in items.size():
		var at := Rect2(GRID.position + Vector2((i % 2) * (w + 18), (i / 2) * (h + 14)), Vector2(w, h))
		var open_to_me := Closet.unlocked(cat, i, _rep(), _me().get("titles", []))
		var c := PickCard.make(_grid, at, str(items[i][0]), Callable())
		if cat in ["skin", "hair"]:
			c.art.swatch = (Palette.SKIN if cat == "skin" else Palette.HAIR)[i]
		if not open_to_me:
			c.art.lock = ("Needs " if Closet.rule(cat, i).has("rep") else "Title: ") + Closet.rule_text(cat, i)
			c.disabled = true
		c.choose(int(_current.get(cat, 0)) == i)
		c.pressed.connect(func() -> void:
			for k: int in cards.size():
				cards[k].choose(k == i)
			_pick(cat, i))
		cards.append(c)


func _build_title_strip() -> void:
	var strip := Panel.new()
	strip.add_theme_stylebox_override("panel", Look.slab(Look.CARD, 3, 10, 0, 0, 4))
	strip.position = Vector2(784, 514)
	strip.size = Vector2(344, 68)
	_desk.add_child(strip)
	for step: int in [-1, 1]:
		var b := PaperKit.tab("◀" if step < 0 else "▶", _turn_title.bind(step), _desk, Look.GOLD, 22)
		b.position = Vector2(790 if step < 0 else 1078, 524)
		b.size = Vector2(44, 48)
		b.disabled = (_me().get("titles", []) as Array).is_empty()
	_title_label = PaperKit.write("", 23, _desk)
	_title_label.position = Vector2(838, 518)
	_title_label.custom_minimum_size = Vector2(236, 60)
	_title_label.size = Vector2(236, 60)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.add_theme_constant_override("line_spacing", -5)
	_show_title()


func _show_title() -> void:
	if (_me().get("titles", []) as Array).is_empty():
		_title_label.text = "No title yet. Solve something. Or don't."
	else:
		_title_label.text = Titles.title_name(_title) if _title != "" else "No title, just my role"


func _turn_title(step: int) -> void:
	var mine: Array = [""] + (_me().get("titles", []) as Array)
	_title = str(mine[posmod(mine.find(_title) + step, mine.size())])
	_show_title()
	_send()


func _process(delta: float) -> void:
	if visible and _preview:
		_preview.rotation.y += delta * 0.6


func _pick(cat: String, i: int) -> void:
	_current[cat] = i
	CharacterLook.apply(_preview, _current)
	_send()


func _send() -> void:
	var d := get_tree().current_scene.get_node("Director") as Director
	d.request_cosmetics.rpc_id(1, _current, _title)


func close() -> void:
	if not visible:
		return
	visible = false
	Net.local_profile["cosmetics"] = Closet.clean(_current)
	Net.local_profile["title"] = _title
	PlayerIdentity.save_profile(Net.local_profile)
	for c: Node in get_children():
		c.queue_free()
	_preview = null
	closed.emit()
