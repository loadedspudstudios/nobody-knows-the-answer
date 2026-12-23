class_name DeskToy
extends BreakProp
## P28-09/10: something off somebody's desk. Pooled like the Break Room toys (DeskItems hands them out), and it can turn
## into any of the nine. Anyone may pick it up, throw it or hide it. It is never evidence, so nothing in a case looks at it.

## [name, a few words for the card, model, collision box]. Saved as an index, so only add to the end.
const LIST: Array[Array] = [
	["Novelty mug", "It has a better moustache than you", "PROP_ToyMug", Vector3(0.14, 0.15, 0.115)],
	["Pet photo", "Best employee in the building", "PROP_ToyPhoto", Vector3(0.15, 0.165, 0.09)],
	["Bobblehead", "Agrees with everything you say", "PROP_ToyBobble", Vector3(0.10, 0.18, 0.10)],
	["Snow globe", "The forecast is paperwork", "PROP_ToyGlobe", Vector3(0.115, 0.145, 0.115)],
	["Desk cactus", "Low maintenance, high security", "PROP_ToyCactus", Vector3(0.12, 0.17, 0.085)],
	["Perfect attendance", "Awarded for being here", "PROP_ToyRosette", Vector3(0.12, 0.165, 0.075)],
	["Stress ball", "More stressed than you", "PROP_ToyStress", Vector3(0.10, 0.095, 0.10)],
	["Wind-up robot", "Your replacement, says the box", "PROP_ToyRobot", Vector3(0.11, 0.16, 0.09)],
	["Mini zen garden", "Rake until the case goes away", "PROP_ToyZen", Vector3(0.17, 0.055, 0.12)],
]
const NOBODY: int = 0

## Which of the nine it is now (-1 = not in use).
@export var kind: int = -1:
	set(v):
		if v != kind:
			kind = v
			_change()
## Whose it is.
@export var owner_id: int = NOBODY
var _stand_at: Transform3D = Transform3D.IDENTITY  # host: where it was put down to stand still
var spot: int = -1  # host: which of the owner's three spots it belongs on


static func spare(prop_name: String) -> DeskToy:
	var t := DeskToy.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * 0.1
	var look: Array[Node3D] = [Node3D.new()]
	BreakProp.dress(t, prop_name, "desk thing", box, look, 0.4)
	var cfg := (t.get_node("Sync") as MultiplayerSynchronizer).replication_config
	for path: String in [".:kind", ".:owner_id"]:
		cfg.add_property(NodePath(path))
		cfg.property_set_replication_mode(NodePath(path), SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	return t


func _change() -> void:
	for c: Node in looks[0].get_children():
		c.queue_free()
	if kind < 0 or kind >= LIST.size():
		return
	var it: Array = LIST[kind]
	var size: Vector3 = it[3]
	display_name = str(it[0]).to_lower()
	rest_height = size.y / 2 + 0.002
	for c: Node in get_children():
		if c is CollisionShape3D:
			((c as CollisionShape3D).shape as BoxShape3D).size = size
	var m := Toon.model(it[2])
	m.position.y = -size.y / 2
	looks[0].add_child(m)


func get_prompt(player: Player) -> String:
	var text := super.get_prompt(player)
	if text == "" or owner_id == NOBODY:
		return text
	return text + (" (yours)" if owner_id == player.peer_id else "\nProperty of %s" % Net.display_name(owner_id))


## Host: stand it still on the desk, whoever has it now.
func host_stand(at: Transform3D) -> void:
	host_park()
	_turn += 1  # a cut on every screen, not a glide across the office
	_stand_at = at
	global_transform = at
	parked = false


## The physics server hands a frozen body its old place back for a step after it is moved, so say it again until it sticks.
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if multiplayer.is_server() and freeze and holder_id == 0 and not parked and not global_transform.is_equal_approx(_stand_at):
		global_transform = _stand_at
