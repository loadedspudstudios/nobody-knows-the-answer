class_name LabBenchFixture
extends StaticBody3D
## P11: the lab bench in the Forensics Lab. During a case that opens the lab, the Forensic uses it to run the
## lab sequence (ForensicsLab.host_open). Everyone else gets a joke. A wrong reagent order foams over here.

const LINES: PackedStringArray = [
	"A sticky note on the microscope: 'DO NOT LOOK AT YOUR OWN EYELASH AGAIN. - Mgmt'",
	"The test tubes are labelled 'NOT JUICE', 'NOT JUICE', and 'JUICE (?)'.",
	"The skull on the shelf has a name tag: 'Gary. Intern. Still unpaid.'",
]
var _i: int = 0
var _foam: MeshInstance3D


func _office() -> Node:
	return get_tree().get_first_node_in_group("office")


func _lab() -> ForensicsLab:
	var o := _office()
	return o.get_node_or_null("ForensicsLab") as ForensicsLab if o else null


func _ready() -> void:
	var lab := _lab()
	if lab:
		lab.foamed.connect(_play_foam)


func get_prompt(_player: Player) -> String:
	var o := _office()
	var d: Director = o.get("director") as Director if o else null
	if Session.state == Session.State.INVESTIGATION and d:
		if not (Roles.FORENSIC in d.my_roles()) or d.is_ghost(multiplayer.get_unique_id()):
			var a := Assist.of(self)
			var help := a.prompt("lab", global_position, multiplayer.get_unique_id()) if a else ""
			return help if help != "" else "Lab bench (the Forensic runs the lab)"
		var lab := _lab()
		return "[E] Review the lab results" if lab and lab.progress >= 3 else "[E] Run the lab sequence"
	return "[E] Inspect lab bench"


func host_interact(player: Player) -> void:
	var lab := _lab()
	if Session.state == Session.State.INVESTIGATION and lab and lab.host_available():
		var a := Assist.of(self)
		if a and a.host_offer(player.peer_id, "lab", global_position):  # P14-04: hold the UV lamp
			return
		lab.host_open(player.peer_id)
		return
	if Session.state == Session.State.INVESTIGATION:
		return
	_joke.rpc(LINES[_i % LINES.size()])
	_i += 1


func _play_foam() -> void:
	## P11-04: comic foam-over on the bench, seen and heard by everyone in the lab.
	if _foam == null:
		_foam = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.25
		sm.height = 0.3
		_foam.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 1.0, 0.8)
		Toon.toonify(m)
		_foam.material_override = m
		_foam.position = Vector3(0.0, 0.95, 0.15)
		add_child(_foam)
	_foam.visible = true
	_foam.scale = Vector3.ONE * 0.1
	var tw := create_tween()
	tw.tween_property(_foam, "scale", Vector3(1.3, 0.9, 1.1), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.5)
	tw.tween_property(_foam, "scale", Vector3.ONE * 0.05, 1.2)
	tw.tween_callback(func() -> void: _foam.visible = false)
	Sfx.play_at(self, "whoosh", 2.0, 14.0, 0.6)
	Sfx.play_at(self, "rattle", 0.0, 14.0, 1.4)


@rpc("authority", "call_local", "reliable")
func _joke(text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.004
	label.outline_size = 12
	label.modulate = Color(1, 1, 0.9)
	label.position = Vector3(0, 1.6, 0)
	add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "position:y", 2.1, 2.5)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 2.5).set_delay(1.0)
	tw.tween_callback(label.queue_free)
