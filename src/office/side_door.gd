class_name SideDoor
extends Fixture
## P9-01: a side-room door that really opens. Host-authoritative: the host decides whether it may open
## (lobby: always; during a case: only rooms the case lists in its JSON `rooms`; from inside: always, so
## nobody gets locked in), then tells every peer. The leaf and its collider swing together on a hinge,
## so an open door stays clickable and stops blocking the doorway.

const SWING: float = deg_to_rad(100.0)
const SWING_S: float = 0.45

var room: SideRoom
var open: bool = false
var _hinge: Node3D
var _tween: Tween


func setup(r: SideRoom, hinge: Node3D) -> void:
	room = r
	_hinge = hinge


func get_prompt(player: Player) -> String:
	if open:
		return "[E] Close the %s door" % room.title.to_lower()
	if room.host_may_open(player) or not multiplayer.is_server():
		return "[E] Open the %s door" % room.title.to_lower()
	return "[E] Try the %s door" % room.title.to_lower()


func host_interact(player: Player) -> void:
	var d := _director()
	if d and d.is_ghost(player.peer_id):
		return  # ghosts walk through walls anyway; doors would just confuse the living
	if open:
		host_set_open(false)
	elif room.host_may_open(player):
		host_set_open(true)
	else:
		super.host_interact(player)  # the locked-door jokes


func host_set_open(value: bool) -> void:
	if not multiplayer.is_server() or value == open:
		return
	_c_set_open.rpc(value)


## Late joiners get the current door state.
func host_sync(peer: int) -> void:
	if open:
		_c_set_open.rpc_id(peer, true)


@rpc("authority", "call_local", "reliable")
func _c_set_open(value: bool) -> void:
	if value == open:
		return
	open = value
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_hinge, "rotation:y", SWING if open else 0.0, SWING_S).set_trans(Tween.TRANS_BACK if open else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sfx.play_at(self, "door_open" if open else "door_close", -4.0, 14.0)
	room.door_changed()


func _director() -> Director:
	var office := get_tree().get_first_node_in_group("office")
	return office.get("director") as Director if office else null
