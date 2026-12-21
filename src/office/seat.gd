class_name Seat
extends StaticBody3D
## P1-09: a chair. One occupant at a time; the host decides.

@export var occupant_id: int = 0
var display_name: String = "chair"
var seat_point: Marker3D


func _ready() -> void:
	add_to_group("seats")
	seat_point = get_node("SeatPoint") as Marker3D
	Net.player_added.connect(func(peer: int) -> void:  # P16-02: rejoiners and late joiners see who sits where
		if occupant_id != 0 and multiplayer.is_server() and peer != 1:
			_sync_occupant.rpc_id(peer, occupant_id))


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


## P5-07: spin the office chair (R while seated). Purely for fun; everyone sees it.
@rpc("any_peer", "call_local", "reliable")
func request_spin() -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if (1 if id == 0 else id) == occupant_id and occupant_id != 0:
		_c_spin.rpc(occupant_id)


@rpc("authority", "call_local", "reliable")
func _c_spin(who: int) -> void:
	var tw := create_tween()
	tw.tween_property(self, "rotation:y", rotation.y + TAU, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sfx.play_at(self, "whoosh", -6.0)
	if who == multiplayer.get_unique_id():
		var me := Player.find(get_tree(), who)
		if me:
			var spin := me.create_tween()
			spin.tween_property(me, "_yaw", me._yaw + TAU, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
