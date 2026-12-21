class_name BreakProp
extends Prop
## Phase 18: a toy from the Break Room (paper ball, paper plane, dart, snack). Pooled, never spawned: every peer
## builds the same nodes, and spares wait "parked" (hidden) in their box, on their rack or in the machine.
## The host hears about throws and first touches, which is all the activities need to keep score.
## Sent only when something changes, so a room full of toys at rest costs no bandwidth.

signal thrown(toy: BreakProp, peer: int)
signal landed(toy: BreakProp, on: Node)

@export var parked: bool = true:
	set(v):
		parked = v
		visible = not v
## Which look to show (paper planes: 0 dart, 1 glider, 2 brick; everything else: 0).
@export var design: int = 0:
	set(v):
		design = v
		for i: int in looks.size():
			looks[i].visible = i == design

var looks: Array[Node3D] = []
var sway: float = 0.0  # how much holding this shakes your aim (darts)
var thrower: int = 0  # who threw it, until the throw has been scored
var touched: bool = false  # it has hit something since it was thrown
var aim: Vector3 = Vector3.FORWARD  # where the thrower was looking
var from: Vector3 = Vector3.ZERO  # the thrower's feet at the moment of the throw
var out_since_ms: int = 0
var strength: float = 1.0  # throw strength multiplier
var _mine: bool = false


static func build(prop_name: String, label: String, shape: Shape3D, models: Array[Node3D], mass_kg: float) -> BreakProp:
	var p := BreakProp.new()
	var visual := Node3D.new()
	for m: Node3D in models:
		visual.add_child(m)
		p.looks.append(m)
	Prop.fill(p, prop_name, label, shape, visual, mass_kg)
	var sync := p.get_node("Sync") as MultiplayerSynchronizer
	var cfg := sync.replication_config
	for path: String in [".:parked", ".:design"]:
		cfg.add_property(NodePath(path))
	for path: NodePath in cfg.get_properties():
		cfg.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	sync.delta_interval = 0.03
	p.design = 0
	p.parked = true
	return p


func _ready() -> void:
	super._ready()
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	if multiplayer.is_server():
		contact_monitor = true
		max_contacts_reported = 4
		body_entered.connect(_on_touch)


func _on_touch(on: Node) -> void:
	if thrower != 0 and not touched:
		touched = true
		landed.emit(self, on)


## Host: back in the box.
func host_park() -> void:
	holder_id = 0
	thrower = 0
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	parked = true


## Host: put it in someone's hand. False when their hands are full.
func host_give(player: Player) -> bool:
	if player.is_holding():
		return false
	thrower = 0
	parked = false
	out_since_ms = Time.get_ticks_msec()
	freeze = true
	holder_id = player.peer_id
	global_transform = player.hold_point.global_transform
	return true


## Host: drop it into the world (the vending machine's tray).
func host_drop_at(at: Vector3, push: Vector3) -> void:
	host_park()
	global_position = at
	out_since_ms = Time.get_ticks_msec()
	parked = false
	freeze = false
	linear_velocity = push


func host_interact(player: Player) -> void:
	thrower = 0
	super.host_interact(player)


func host_place(point: Vector3, normal: Vector3, yaw: float) -> void:
	thrower = 0
	super.host_place(point, normal, yaw)


func host_release(throw_dir: Vector3, force: float) -> void:
	var who := holder_id
	var real := force >= Player.THROW_STRENGTH
	super.host_release(throw_dir, force * (strength if real else 1.0))
	touched = false
	thrower = who if real else 0
	if thrower != 0:
		aim = (throw_dir - Vector3.UP * 0.15).normalized()  # Player.request_release lifts every throw a little
		var p := Player.find(get_tree(), who)
		from = p.global_position if p else global_position
		thrown.emit(self, who)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if parked:
		collision_layer = 0
	var me := multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if holder_id != 0 and not multiplayer.is_server():
		var holder := Player.find(get_tree(), holder_id)  # follow the hand here: smoother than 30 updates a second
		if holder:
			global_transform = holder.hold_point.global_transform
	if sway > 0.0 and (holder_id == me) != _mine:
		_mine = holder_id == me
		var p := Player.find(get_tree(), me)
		if p:
			p.aim_sway = sway if _mine else 0.0


## The host's pick from a pool: a parked one, else the one that has been lying around the longest.
static func next_from(pool: Array[BreakProp]) -> BreakProp:
	var best: BreakProp = null
	for p: BreakProp in pool:
		if p.parked:
			return p
		if p.holder_id == 0 and (best == null or p.out_since_ms < best.out_since_ms):
			best = p
	return best
