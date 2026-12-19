class_name WardrobeUI
extends Control
## P2-02/P2-03: customization. Five categories, three options each (Rule of Three), live preview.
## Each change is a host request; the host validates it (lobby only, values 0-2) and updates the roster.

signal closed

const PROFILE_PATH: String = "user://profile.json"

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
	var panel := UiKit.panel()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-470, -270)
	panel.custom_minimum_size = Vector2(940, 540)
	add_child(panel)
	var row := UiKit.hbox(panel, 24)
	var left := UiKit.vbox(row, 10)
	left.custom_minimum_size = Vector2(560, 0)
	UiKit.label("WARDROBE", 34, UiKit.INK, left)
	UiKit.label("Dress for the job you want. The job you have is 'detective'.", 16, UiKit.INK, left)
	for cat: String in CharacterLook.CATEGORIES:
		UiKit.label(cat.capitalize(), 18, UiKit.INK, left)
		var opts := UiKit.hbox(left, 6)
		var group := ButtonGroup.new()
		var labels: Array = CharacterLook.LABELS[cat]
		for i: int in labels.size():
			var b := Button.new()
			b.text = labels[i]
			b.toggle_mode = true
			b.button_group = group
			b.button_pressed = int(_current.get(cat, 0)) == i
			b.custom_minimum_size = Vector2(180, 36)
			b.pressed.connect(_pick.bind(cat, i))
			opts.add_child(b)
	UiKit.button("Done", close, left)
	_stage = UiKit.stage(Vector2i(320, 460), Color(0.85, 0.92, 0.9))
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
	var tex := TextureRect.new()
	tex.texture = _stage.get_texture()
	tex.custom_minimum_size = Vector2(320, 460)
	row.add_child(tex)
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
	var f := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(Net.local_profile))
	for c: Node in get_children():
		c.queue_free()
	_preview = null
	closed.emit()
