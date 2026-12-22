class_name WardrobeUI
extends Control
## P2-02/P2-03: customization. Five categories, three options each (Rule of Three), live preview.
## Each change is a host request; the host validates it (lobby only, values 0-2) and updates the roster.

signal closed


var _current: Dictionary = {}
var _preview: Node3D
var _stage: SubViewport


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func open() -> void:
	for c: Node in get_children():
		c.queue_free()
	var me := multiplayer.get_unique_id()
	_current = (Net.players.get(me, {}).get("cosmetics", Net.local_profile["cosmetics"]) as Dictionary).duplicate()
	var desk := Desk.make(self, Vector2(1180, 690), Desk.Top.WOOD, 0.95)
	desk.visible = true
	desk.closed.connect(close)
	desk.lay_out("WARDROBE", "Dress for the job you want.")
	for r: int in CharacterLook.CATEGORIES.size():
		var cat := CharacterLook.CATEGORIES[r]
		var y := 98.0 + r * 112
		PaperKit.line(cat.capitalize(), 34, desk, Vector2(54, y + 24), false, desk.ink())
		var labels: Array = CharacterLook.LABELS[cat]
		var cards: Array[PickCard] = []
		for i: int in labels.size():
			var c := PickCard.make(desk, Rect2(202 + i * 186, y, 178, 102), labels[i], Callable())
			if cat in ["skin", "hair"]:
				c.art.swatch = (Palette.SKIN if cat == "skin" else Palette.HAIR)[i]
			c.choose(int(_current.get(cat, 0)) == i)
			c.pressed.connect(func() -> void:
				for k: int in cards.size():
					cards[k].choose(k == i)
				_pick(cat, i))
			cards.append(c)
	_stage = UiKit.stage(Vector2i(340, 500), Color(0.85, 0.92, 0.9))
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
	cam.position = Vector3(0, 1.0, 3.0)
	cam.fov = 40
	_stage.add_child(cam)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", RetroScreen.box(Color(0.85, 0.92, 0.9), Palette.COLORS["gold"], 12, 12))
	frame.position = Vector2(784, 94)
	frame.size = Vector2(344, 484)
	desk.add_child(frame)
	var tex := TextureRect.new()
	tex.texture = _stage.get_texture()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.position = Vector2(796, 106)
	tex.size = Vector2(320, 460)
	desk.add_child(tex)
	var done := PaperKit.tab("Done", close, desk, Palette.COLORS["plant"], 36)
	done.position = Vector2(784, 594)
	done.size = Vector2(344, 66)
	visible = true


func _process(delta: float) -> void:
	if visible and _preview:
		_preview.rotation.y += delta * 0.6


func _pick(cat: String, i: int) -> void:
	_current[cat] = i
	CharacterLook.apply(_preview, _current)
	var d := get_tree().current_scene.get_node("Director") as Director
	d.request_cosmetics.rpc_id(1, _current)


func close() -> void:
	if not visible:
		return
	visible = false
	Net.local_profile["cosmetics"] = Net._clean_cosmetics(_current)
	PlayerIdentity.save_profile(Net.local_profile)
	for c: Node in get_children():
		c.queue_free()
	_preview = null
	closed.emit()
