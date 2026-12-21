class_name CctvConsoleFixture
extends StaticBody3D
## P12: the console desk under the CCTV monitor wall. During a case that opens the room, the Intel uses it to
## review the feeds (Cctv.host_open). Everyone else gets a joke.

const LINES: PackedStringArray = [
	"A sticky note on the jog wheel: 'DO NOT FAST-FORWARD THE PIGEON. WE TRIED. IT DOESN'T END.'",
	"The red button is labelled 'ENHANCE'. Under it, in smaller letters: 'does nothing'.",
	"The swivel chair has spun so many times it now only faces left.",
]
var _i: int = 0


func _office() -> Node:
	return get_tree().get_first_node_in_group("office")


func _cctv() -> Cctv:
	var o := _office()
	return o.get_node_or_null("Cctv") as Cctv if o else null


func get_prompt(_player: Player) -> String:
	var o := _office()
	var d: Director = o.get("director") as Director if o else null
	if Session.state == Session.State.INVESTIGATION and d:
		if not (Roles.INTEL in d.my_roles()) or d.is_ghost(multiplayer.get_unique_id()):
			var a := Assist.of(self)
			var help := a.prompt("cctv", global_position, multiplayer.get_unique_id()) if a else ""
			return help if help != "" else "CCTV console (the Intel reviews the tapes)"
		var c := _cctv()
		return "[E] Review the match" if c and c.scrub_done else "[E] Review the CCTV feeds"
	return "[E] Inspect CCTV console"


func host_interact(player: Player) -> void:
	var c := _cctv()
	if Session.state == Session.State.INVESTIGATION and c and c.host_available():
		var a := Assist.of(self)
		if a and a.host_offer(player.peer_id, "cctv", global_position):  # P14-04: read out timestamps
			return
		c.host_open(player.peer_id)
		return
	if Session.state == Session.State.INVESTIGATION:
		return
	_joke.rpc(LINES[_i % LINES.size()])
	_i += 1


@rpc("authority", "call_local", "reliable")
func _joke(text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.004
	label.outline_size = 12
	label.modulate = Color(1, 1, 0.9)
	label.position = Vector3(0, 1.6, 0)
	add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "position:y", 2.1, 2.5)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 2.5).set_delay(1.0)
	tw.tween_callback(label.queue_free)
