class_name AnswerSpot
extends StaticBody3D
## P34-01: one of the three places on the Supervisor's side window where the Lead tapes the answer: WHO, HOW or WHY.
## The writing faces in, for him. From the office you see the back of the paper, so only the Lead knows what it says.
## Host: Investigation.request_tape and request_final. The screen is AnswerUI.

const FIELDS: Array[String] = ["who", "how", "why"]
const ASK: Dictionary = {"who": "WHO did it?", "how": "HOW?", "why": "WHY?"}
const PAPER: Vector2 = Vector2(0.34, 0.44)

var field: String = ""
var _sheet: Node3D
var _hint: Label3D


## Hangs all three on a pane. `root` sits on the glass with +Z towards the office.
static func hang(root: Node3D) -> void:
	for i: int in 3:
		var s := AnswerSpot.new()
		s.field = FIELDS[i]
		s.name = "Answer" + FIELDS[i].capitalize()
		s.position = Vector3((i - 1) * 0.43, 1.5, 0.05)
		root.add_child(s)


func _ready() -> void:
	add_to_group("answer_spots")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 0.62, 0.05)
	col.shape = box
	col.position.y = 0.04
	add_child(col)
	_block(self, Vector3(0.2, 0.075, 0.008), "mustard", Vector3(0, PAPER.y / 2 + 0.07, 0))
	_words(self, field.to_upper(), Vector3(0, PAPER.y / 2 + 0.07, 0.006), 60, 0.0011)
	# the empty place: four corners of tape and a question
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var at := Vector3(x * PAPER.x / 2, y * PAPER.y / 2, 0)
			_block(self, Vector3(0.07, 0.014, 0.004), "darkwood", at - Vector3(x * 0.028, 0, 0))
			_block(self, Vector3(0.014, 0.07, 0.004), "darkwood", at - Vector3(0, y * 0.028, 0))
	_hint = _words(self, "?", Vector3(0, 0, 0.004), 200, 0.0011)
	_hint.modulate = Color(Look.INK, 0.6)
	_sheet = Node3D.new()
	add_child(_sheet)
	_block(_sheet, Vector3(PAPER.x, PAPER.y, 0.005), "white", Vector3.ZERO)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			_block(_sheet, Vector3(0.1, 0.032, 0.003), "mustard", Vector3(x * (PAPER.x / 2 - 0.01), y * (PAPER.y / 2 - 0.01), 0.004)).rotation.z = x * y * -PI / 4
	_words(_sheet, "(other side)", Vector3(0, 0, 0.004), 30, 0.0009).modulate = Color(Look.INK, 0.45)
	_sheet.rotation.z = {"who": 0.03, "how": -0.025, "why": 0.015}[field]
	_sheet.visible = false
	_inv().taped_changed.connect(_show)
	_show.call_deferred()


func _block(on: Node3D, size: Vector3, color: String, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = Palette.mat(color)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(m)
	return m


func _words(on: Node3D, text: String, at: Vector3, size: int, pixel: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Fonts.bold()
	l.font_size = size
	l.pixel_size = pixel
	l.outline_size = 0
	l.modulate = Look.INK
	l.position = at
	on.add_child(l)
	return l


func _inv() -> Investigation:
	return get_tree().get_first_node_in_group("office").get_node("Investigation") as Investigation


func _show() -> void:
	if not is_inside_tree():
		return
	var up := field in _inv().taped
	if up == _sheet.visible:
		return
	_sheet.visible = up
	_hint.visible = not up
	if up:
		Sfx.play_at(self, "sticker", -2.0, 14.0)
		_sheet.scale = Vector3.ONE * 1.25
		create_tween().tween_property(_sheet, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func get_prompt(player: Player) -> String:
	var inv := _inv()
	if Session.state != Session.State.INVESTIGATION or player.is_holding():
		return ""
	if inv.submitted:
		return "He has it now."
	if inv.accusation_options.is_empty():
		return "The %s. It faces in." % field.to_upper() if field in inv.taped else "%s The Lead tapes the answer here." % ASK[field]
	if field in inv.taped:
		return "[E] Change the %s" % field.to_upper()
	return "[E] %s%s" % [ASK[field], " This hands it all in" if inv.taped.size() == 2 else ""]


func host_interact(player: Player) -> void:
	if Session.state == Session.State.INVESTIGATION and _inv().is_lead(player.peer_id) and not _inv().submitted and not player.is_holding():
		_open.rpc_id(player.peer_id)


@rpc("authority", "call_local", "reliable")
func _open() -> void:
	(get_tree().get_first_node_in_group("office").get_node("AnswerUI") as AnswerUI).open(field)
