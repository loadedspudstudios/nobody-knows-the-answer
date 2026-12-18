class_name Prop
extends RigidBody3D
## P1-08: a throwable office prop. The host simulates physics; clients see synced transforms.
## Interaction contract (shared by all interactables): get_prompt(player) and host_interact(player).

@export var holder_id: int = 0
var display_name: String = "Thing"


static func make(prop_name: String, label: String, shape: Shape3D, visual: Node3D, mass_kg: float) -> Prop:
	var p := Prop.new()
	p.name = prop_name
	p.display_name = label
	p.mass = mass_kg
	var col := CollisionShape3D.new()
	col.shape = shape
	p.add_child(col)
	p.add_child(visual)
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var cfg := SceneReplicationConfig.new()
	for prop_path: String in [".:position", ".:rotation", ".:holder_id"]:
		cfg.add_property(NodePath(prop_path))
		cfg.property_set_replication_mode(NodePath(prop_path), SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	sync.replication_config = cfg
	p.add_child(sync)
	return p


func _ready() -> void:
	add_to_group("props")
	continuous_cd = true
	# Only the host simulates. Clients just display the synced transform.
	if not multiplayer.is_server():
		freeze = true
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC


func get_prompt(player: Player) -> String:
	if holder_id != 0 or player.is_holding():
		return ""
	return "[E] Pick up %s" % display_name


func host_interact(player: Player) -> void:
	if holder_id != 0 or _held_by(player.peer_id) != null:
		return
	holder_id = player.peer_id
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true


func host_release(throw_dir: Vector3, strength: float) -> void:
	holder_id = 0
	freeze = false
	linear_velocity = throw_dir.normalized() * strength
	angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)) * clampf(strength / 8.0, 0.0, 1.0)


func _physics_process(_delta: float) -> void:
	# Held props don't collide (so the holder doesn't bump into them), on every peer.
	collision_layer = 0 if holder_id != 0 else 1
	if not multiplayer.is_server() or holder_id == 0:
		return
	var holder := Player.find(get_tree(), holder_id)
	if holder == null:  # holder left the game
		host_release(Vector3.DOWN, 0.5)
		return
	global_transform = holder.hold_point.global_transform


func _held_by(peer_id: int) -> Prop:
	for n: Node in get_tree().get_nodes_in_group("props"):
		var p := n as Prop
		if p.holder_id == peer_id:
			return p
	return null
