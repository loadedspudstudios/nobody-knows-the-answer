class_name Critter
extends StaticBody3D
## The office cat or mouse: only the body. CatChase says where it is; this poses it (the cat's run is two models swapped
## back and forth, like an old cartoon) and passes [E] on. On the characters' layer: it never blocks or pushes anyone.

const POSES: Dictionary = {
	"cat": {"stand": "PROP_CatStand", "stretch": "PROP_CatStretch", "nap": "PROP_CatNap"},
	"mouse": {"stand": "PROP_Mouse"},
}
const STRIDE_M: float = 0.62  # one full gallop

var kind: String = ""
var _poses: Dictionary = {}
var _run_m: float = 0.0
var _last: Vector3 = Vector3.ZERO


static func make(which: String) -> Critter:
	var c := Critter.new()
	c.kind = which
	c.name = "Critter_" + which
	c.collision_layer = 8 if which == "cat" else 0
	c.collision_mask = 0
	if which == "cat":
		var col := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.34  # generous: it's fast
		col.shape = sh
		col.position.y = 0.2
		c.add_child(col)
	for p: String in POSES[which]:
		var m := Toon.model(POSES[which][p], 0.008)
		m.rotation.y = PI  # models face +Z, the office's people face -Z
		m.visible = p == "stand"
		c.add_child(m)
		c._poses[p] = m
	return c


func _chase() -> CatChase:
	return get_parent().get_node_or_null("CatChase") as CatChase


func get_prompt(player: Player) -> String:
	var c := _chase()
	return c.prompt(player.peer_id) if c and kind == "cat" else ""


func host_interact(player: Player) -> void:
	var c := _chase()
	if c and kind == "cat":
		c.host_touch(player)


func pose(which: String) -> void:
	for p: String in _poses:
		(_poses[p] as Node3D).visible = p == which


func pose_name() -> String:
	for p: String in _poses:
		if (_poses[p] as Node3D).visible:
			return p
	return ""


## Put it somewhere on its way. Its speed and slope come from the step it just made.
func move_to(at: Vector3, delta: float, hopping: bool) -> void:
	var step := at - _last
	_last = at
	position = at
	var flat := Vector2(step.x, step.z)
	var speed := flat.length() / maxf(delta, 0.001)
	if flat.length() > 0.0005:
		rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-14.0 * delta))
	rotation.x = lerpf(rotation.x, clampf(atan2(step.y, flat.length()), -0.7, 0.7) if hopping else 0.0, 1.0 - exp(-18.0 * delta))
	_run_m += minf(flat.length(), 0.5)
	var beat := fmod(_run_m / (STRIDE_M if kind == "cat" else 0.2), 1.0)
	var running := speed > 2.0
	var lift := 0.0
	if running and not hopping:
		lift = absf(sin(beat * TAU)) * (0.05 if kind == "cat" else 0.02)
	elif speed > 0.2 and not hopping:
		lift = absf(sin(beat * TAU * 2.0)) * 0.012
	var which := "stretch" if kind == "cat" and (hopping or (running and beat < 0.5)) else "stand"
	pose(which)
	(_poses[which] as Node3D).position.y = lift


func place(at: Vector3, yaw: float) -> void:
	_last = at
	position = at
	rotation = Vector3(0, yaw, 0)


## Lying in its spot, breathing.
func rest(at: Vector3, yaw: float) -> void:
	place(at, yaw)
	pose("nap")
	(_poses["nap"] as Node3D).scale.y = 1.0 + sin(Time.get_ticks_msec() * 0.0016) * 0.025
