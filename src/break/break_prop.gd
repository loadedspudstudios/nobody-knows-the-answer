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
		if parked and not v:
			_fresh = true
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
var _moving: bool = false  # host: on its way, so its resting place is still to be sent
var _sent_ms: int = 0
var _fresh: bool = true  # just came out of its box: show it where it is now, don't glide there


static func build(prop_name: String, label: String, shape: Shape3D, models: Array[Node3D], mass_kg: float) -> BreakProp:
	return dress(BreakProp.new(), prop_name, label, shape, models, mass_kg)


## The same for a subclass's own new node.
static func dress(p: BreakProp, prop_name: String, label: String, shape: Shape3D, models: Array[Node3D], mass_kg: float) -> BreakProp:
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
	if sway > 0.0 and (holder_id == me) != _mine:
		_mine = holder_id == me
		var p := Player.find(get_tree(), me)
		if p:
			p.aim_sway = sway if _mine else 0.0


## P16-09: the reliable sync says when a toy is thrown and where it ends up. In between, its flight is sent the quick way:
## one lost packet must not hold up the ones behind it, or the toy hangs in the air.
func _publish() -> void:
	var now := Time.get_ticks_msec()
	if _turn != _sent_turn:
		net_state = _state()
		_moving = true
	elif _has_moved():
		if parked:
			net_state = _state()
		elif now - _sent_ms >= int(NetSmooth.SEND_S * 1000):
			_c_fly.rpc(_state())
			_moving = true
		else:
			return
	elif _moving and now - _sent_ms > 100:
		net_state = _state()
		_moving = false
	else:
		return
	_sent_ms = now


@rpc("authority", "call_remote", "unreliable_ordered")
func _c_fly(state: PackedInt32Array) -> void:
	_take(state)


func _show(delta: float) -> void:
	if parked or _fresh:
		_guess = Guess.NONE
		_seen.cut()
	super._show(delta)
	if _fresh and not parked and not _seen.is_empty():
		_fresh = false
		_no_ease()
		super._show(0.0)


func guess_release(direction: Vector3, force: float) -> void:
	if sway > 0.0 and force >= Player.THROW_STRENGTH:
		return  # a dart leaves the hand as a different model (DartsGame._c_dart)
	super.guess_release(direction, force * (strength if force >= Player.THROW_STRENGTH else 1.0))


func _guess_steer(v: Vector3, delta: float) -> Vector3:
	if looks.size() == 1:
		return super._guess_steer(v, delta)
	var f: Dictionary = PlanesGame.FLIGHT[design]  # paper planes glide, nose first
	v = (v + Vector3.DOWN * 9.8 * float(f["gravity"]) * delta) * maxf(0.0, 1.0 - 0.1 * delta) * exp(-float(f["drag"]) * delta)
	if v.length() > 0.3 and absf(v.normalized().y) < 0.98:
		_guess_at.basis = Basis.looking_at(v, Vector3.UP, true)
	return v


## The host's pick from a pool: a parked one, else the one that has been lying around the longest.
static func next_from(pool: Array[BreakProp]) -> BreakProp:
	var best: BreakProp = null
	for p: BreakProp in pool:
		if p.parked:
			return p
		if p.holder_id == 0 and (best == null or p.out_since_ms < best.out_since_ms):
			best = p
	return best
