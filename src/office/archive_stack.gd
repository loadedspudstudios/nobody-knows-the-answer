class_name ArchiveStackFixture
extends StaticBody3D
## P13: one carriage of the Records Archive's mobile shelving. Using any carriage opens the search screen during a
## case that opens the Archive (any role, P13-01); in the lobby it cranks the stacks to the next aisle, for fun.

var index: int = 0


func _archive() -> Archive:
	var o := get_tree().get_first_node_in_group("office")
	return o.get_node_or_null("Archive") as Archive if o else null


func get_prompt(_player: Player) -> String:
	var o := get_tree().get_first_node_in_group("office")
	var d: Director = o.get("director") as Director if o else null
	if Session.state == Session.State.INVESTIGATION:
		if d and (d.is_ghost(multiplayer.get_unique_id()) or d.my_roles().is_empty()):
			return "Records stacks (the living do the paperwork)"
		var a := _archive()
		return "[E] Check the file" if a and a.file_found else "[E] Search the stacks"
	return "[E] Crank the stacks"


func host_interact(player: Player) -> void:
	var a := _archive()
	if a:
		a.host_use_stacks(player.peer_id)
