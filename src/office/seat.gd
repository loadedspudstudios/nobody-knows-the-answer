class_name Seat
extends StaticBody3D
## P1-09: a chair. One occupant at a time; the host decides.

@export var occupant_id: int = 0
var display_name: String = "chair"
var seat_point: Marker3D


func _ready() -> void:
	add_to_group("seats")
	seat_point = get_node("SeatPoint") as Marker3D


func get_prompt(player: Player) -> String:
	if occupant_id == player.peer_id:
		return "[E] Stand up"
	if occupant_id != 0 or player.is_holding():
		return ""
	return "[E] Sit on %s" % display_name


func host_interact(player: Player) -> void:
	if occupant_id == 0:
		occupant_id = player.peer_id
		player.client_set_seat.rpc_id(player.peer_id, get_path())
	elif occupant_id == player.peer_id:
		occupant_id = 0
		player.client_set_seat.rpc_id(player.peer_id, NodePath())
	_sync_occupant.rpc(occupant_id)


func host_vacate(peer_id: int) -> void:
	if occupant_id == peer_id:
		occupant_id = 0
		_sync_occupant.rpc(0)


@rpc("authority", "reliable")
func _sync_occupant(id: int) -> void:
	occupant_id = id
