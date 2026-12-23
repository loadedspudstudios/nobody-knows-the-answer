class_name GlassWindow
extends StaticBody3D
## P10-01/P10-04: the one-way window between the office and Interrogation Room B.
## Room side: a mirror. Office side: dark tinted glass you can watch the interview through.
## A teammate at the glass (Interrogation.at_glass) can tap it to warn whoever is asking; only they hear it.

const W: float = Interrogation.GLASS_W
const HGT: float = Interrogation.GLASS_Y1 - Interrogation.GLASS_Y0


func _ready() -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.2, HGT, W)
	col.shape = sh
	col.position.y = HGT / 2
	add_child(col)
	var frame := Toon.model("PROP_OneWayWindow", 0.008)
	frame.rotation.y = PI / 2  # the glb is 1.46 m wide along X; turn it to run along the wall (Z)
	frame.position.y = -0.05
	add_child(frame)
	# Office side: tinted, see-through.
	var tint := StandardMaterial3D.new()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color = Color(0.16, 0.2, 0.27, 0.32)
	tint.roughness = 0.1
	tint.metallic_specular = 0.9
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(_pane(tint, 0.03, PI / 2))
	# Room side: the mirror the suspect stares at.
	var mirror := StandardMaterial3D.new()
	mirror.albedo_color = Color(0.68, 0.74, 0.82)
	mirror.metallic = 0.15
	mirror.roughness = 0.12
	mirror.rim_enabled = true
	mirror.rim = 0.6
	mirror.rim_tint = 0.2
	add_child(_pane(mirror, -0.03, -PI / 2))
	# A highlight streak so the mirror reads as glass in the flat look.
	var streak := StandardMaterial3D.new()
	streak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.albedo_color = Color(0.92, 0.96, 1.0)
	var s := _pane(streak, -0.035, -PI / 2)
	(s.mesh as QuadMesh).size = Vector2(0.12, HGT * 0.9)
	s.position.z = -0.25
	s.rotation.z = 0.35
	add_child(s)


func _pane(mat: Material, x: float, yaw: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(W, HGT)
	m.mesh = q
	m.material_override = mat
	m.position = Vector3(x, HGT / 2, 0)
	m.rotation.y = yaw  # a QuadMesh faces +Z; +PI/2 faces the office (+X), -PI/2 faces the room
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _iv() -> Interrogation:
	return get_parent().get_node_or_null("Interrogation") as Interrogation


func get_prompt(_player: Player) -> String:
	var iv := _iv()
	if iv and not iv.observer_view.is_empty():
		return "[E] Tap the glass (warn the interviewer)"
	return "One-way mirror. You can see in. They can't see out."


func host_interact(player: Player) -> void:
	var iv := _iv()
	if iv:
		iv.host_tap(player.peer_id)
