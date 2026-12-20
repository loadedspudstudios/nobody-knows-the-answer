class_name RollingLadderFixture
extends StaticBody3D
## P13-04: the rolling library ladder. One rider; it always stands in the open aisle and rides along when the
## stacks are cranked. The top shelf is only reachable from up here.


func _archive() -> Archive:
	var o := get_tree().get_first_node_in_group("office")
	return o.get_node_or_null("Archive") as Archive if o else null


func get_prompt(player: Player) -> String:
	var a := _archive()
	if a == null:
		return ""
	if a.ladder_peer == player.peer_id:
		return "[E] Climb down"
	if a.ladder_peer != 0:
		return "Rolling ladder (occupied)"
	return "[E] Climb the rolling ladder"


func host_interact(player: Player) -> void:
	var a := _archive()
	if a:
		a.host_ladder(player.peer_id)
