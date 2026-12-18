class_name Wardrobe
extends StaticBody3D
## P2-03: the wardrobe mirror. Opens the customization screen (lobby only).


func get_prompt(_player: Player) -> String:
	if Session.state != Session.State.LOBBY:
		return "Wardrobe (no changing during work hours)"
	return "[E] Change outfit"


func host_interact(player: Player) -> void:
	if Session.state == Session.State.LOBBY:
		_open.rpc_id(player.peer_id)


@rpc("authority", "call_local", "reliable")
func _open() -> void:
	var ui := get_tree().current_scene.get_node_or_null("LobbyUI")
	if ui:
		ui.call("open_wardrobe")
