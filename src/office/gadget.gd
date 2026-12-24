class_name Gadget
extends StaticBody3D
## P33-23: a thing on a desk with a mini game of its own: the oscilloscope, the TV with its tapes, the face board and the
## Lead's manual. Point at it, press [E], and it fills the screen (GadgetUI). The computer has nothing to do with it.

const WHAT: Dictionary = {  # mini game -> [whose, what it's called, what you do with it, when there is nothing to do]
	"wave": [Roles.INTEL, "The oscilloscope", "Trace the call", "Nobody's on the line."],
	"tapes": [Roles.FIELD, "The TV", "Watch the tapes", "There's nothing on."],
	"faces": [Roles.FIELD, "The face board", "Find the witness", "Nobody here you need."],
	"manual": [Roles.LEAD, "The manual", "Read the manual", "It's only good during a case."],
}

var kind: String = ""


static func make(which: String, prop: String, size: Vector3, turn: float) -> Gadget:
	var g := Gadget.new()
	g.kind = which
	g.name = prop.trim_prefix("PROP_")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position.y = size.y / 2
	col.rotation.y = turn
	g.add_child(col)
	var look := Toon.model(prop)
	look.rotation.y = turn
	g.add_child(look)
	g.add_to_group("gadgets")
	return g


## Is there something for this peer to do here? Only ever asked about the local player: it reads what the host sent them.
func waiting() -> bool:
	return kind != "manual" and MiniGames.of(self) != null and not MiniGames.of(self).on_thing(kind).get("done", true)


func _director() -> Director:
	return get_tree().current_scene.get_node_or_null("Director") as Director


func get_prompt(player: Player) -> String:
	var about: Array = WHAT[kind]
	var d := _director()
	if Session.state != Session.State.INVESTIGATION or d == null:
		return "%s. %s" % [about[1], about[3]]
	if not about[0] in d.roles.get(player.peer_id, []):
		var a := Assist.of(self)
		var help := a.prompt("station:" + str(about[0]), global_position, player.peer_id) if a and kind != "manual" else ""
		return help if help != "" else "%s (not your station)" % about[1]
	if kind == "manual" or not MiniGames.of(self).on_thing(kind).is_empty():
		return "[E] %s" % about[2]
	return "%s. %s" % [about[1], about[3]]


func host_interact(player: Player) -> void:
	var d := _director()
	if d == null or Session.state != Session.State.INVESTIGATION or d.is_ghost(player.peer_id):
		return
	if WHAT[kind][0] in d.roles.get(player.peer_id, []):
		if (d.get_parent().get_node("Investigation") as Investigation).stations_open(player.peer_id):
			_open.rpc_id(player.peer_id)
	elif kind != "manual" and Assist.of(self):
		Assist.of(self).host_offer(player.peer_id, "station:" + str(WHAT[kind][0]), global_position)


@rpc("authority", "call_local", "reliable")
func _open() -> void:
	var office := get_tree().current_scene
	if kind == "manual":
		(office.get_node("ManualUI") as ManualUI).open()
	else:
		(office.get_node("GadgetUI") as GadgetUI).open(kind)
