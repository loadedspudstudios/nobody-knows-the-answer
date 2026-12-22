class_name Puddle
extends StaticBody3D
## P19-05: spilled coffee. You can walk into it (and you'll slide), but never bump into it: its collider is on its own
## layer, which players don't collide with and the interact ray still hits.

const RADIUS: float = 0.62
const SLIP_COOLDOWN_MS: int = 2500
const COLOR: Color = Color(0.27, 0.15, 0.07)

var id: int = 0
var mopped: float = 0.0
var _art: Node3D
var _ready_ms: int = 0


static func make(puddle_id: int) -> Puddle:
	var p := Puddle.new()
	p.id = puddle_id
	p.name = "Puddle%d" % puddle_id
	p.collision_layer = 8
	p.collision_mask = 0
	var col := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = RADIUS
	sh.height = 0.06
	col.shape = sh
	p.add_child(col)
	p._art = Node3D.new()
	p.add_child(p._art)
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOR
	m.roughness = 0.08
	m.metallic_specular = 0.8
	# One big blob and a few splashes, each a hair higher than the last so no faces lie in the same plane.
	var blobs: Array[Vector3] = [Vector3(0, 0, 0.44), Vector3(0.3, 0.16, 0.26), Vector3(-0.32, 0.12, 0.22), Vector3(-0.1, -0.36, 0.2), Vector3(0.52, -0.22, 0.09), Vector3(-0.5, -0.25, 0.07), Vector3(0.14, 0.5, 0.08)]
	for i: int in blobs.size():
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = blobs[i].z * 0.96
		c.bottom_radius = blobs[i].z
		c.height = 0.006 + 0.0025 * i
		c.radial_segments = 24
		c.rings = 1
		mi.mesh = c
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(blobs[i].x, c.height / 2 + 0.001, blobs[i].y)
		p._art.add_child(mi)
	return p


func _interruptions() -> Interruptions:
	return get_parent().get_node("Interruptions") as Interruptions


func set_mopped(v: float) -> void:
	mopped = v
	var s := clampf(1.0 - v * 0.85, 0.0, 1.0)
	_art.scale = Vector3(s, 1.0, s)


func get_prompt(player: Player) -> String:
	return "" if player.ghost else "[E] Mop it up (%d%%)" % int(mopped * 100)


func host_interact(player: Player) -> void:
	if not player.ghost:
		_interruptions().host_mop(id, player.peer_id)


func _physics_process(_delta: float) -> void:
	## Everyone checks only their own feet, so slipping feels the same at any ping.
	if mopped >= 0.8 or Time.get_ticks_msec() < _ready_ms or not multiplayer.has_multiplayer_peer():
		return
	var me := Player.find(get_tree(), multiplayer.get_unique_id())
	if me == null or me.ghost or me.anim_speed < 1.0:
		return
	var off := me.global_position - global_position
	if Vector2(off.x, off.z).length() > RADIUS * _art.scale.x or absf(off.y) > 0.5:
		return
	_ready_ms = Time.get_ticks_msec() + SLIP_COOLDOWN_MS
	me.slip(me.velocity)
	_interruptions().request_slipped.rpc_id(1, id)
