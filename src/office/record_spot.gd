class_name RecordSpot
extends StaticBody3D
## P21-02: something with old cases in it: a frame on the Case Wall (`slot` 0 to 4) or an archive binder (`slot` -1).

var slot: int = -1


static func make(at: Vector3, box: Vector3, which: int) -> RecordSpot:
	var s := RecordSpot.new()
	s.slot = which
	s.position = at
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box
	col.shape = shape
	s.add_child(col)
	return s


func _agency() -> Dictionary:
	return (get_tree().current_scene.get_node("Director") as Director).agency_public


## The case in this frame (empty = nothing hangs here yet).
func shown() -> Dictionary:
	var wall: Array = _agency().get("wall", [])
	return wall[slot] if slot >= 0 and slot < wall.size() else {}


func get_prompt(_player: Player) -> String:
	if Session.state != Session.State.LOBBY:
		return "Old cases (read them between cases)"
	if slot < 0:
		var n := int(_agency().get("cases", 0))
		return "[E] Open the archive binder (%d case%s)" % [n, "" if n == 1 else "s"] if n > 0 else "Archive binder (empty, like the agency's record)"
	return "[E] Read case #%s" % shown()["number"] if not shown().is_empty() else "Room for your next case"


func host_interact(player: Player) -> void:
	if Session.state == Session.State.LOBBY:
		_open.rpc_id(player.peer_id)


@rpc("authority", "call_local", "reliable")
func _open() -> void:
	var ui := get_tree().current_scene.get_node_or_null("LobbyUI")
	if ui and (slot < 0 and int(_agency().get("cases", 0)) > 0 or not shown().is_empty()):
		ui.call("open_records", 0 if slot < 0 else int(shown()["id"]))
