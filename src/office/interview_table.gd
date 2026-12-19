class_name InterviewTable
extends StaticBody3D
## P10-03: the interview table in Interrogation Room B. During a case that opens the room, the Lead uses it to
## call in a suspect (Interrogation.host_open). Everyone else gets a joke.

const LINES: PackedStringArray = [
	"The chair is still warm. Nobody admits to sitting in it.",
	"Someone carved 'I WAS FRAMED' into the table. Then crossed it out. Then carved 'MAYBE'.",
	"The tape recorder has one cassette: 'Smooth Jazz for Confessions, Vol. 2'.",
]
var _i: int = 0


func _iv() -> Interrogation:
	var office := get_tree().get_first_node_in_group("office")
	return office.get_node_or_null("Interrogation") as Interrogation if office else null


func _director() -> Director:
	var office := get_tree().get_first_node_in_group("office")
	return office.get("director") as Director if office else null


func get_prompt(_player: Player) -> String:
	var iv := _iv()
	var d := _director()
	if Session.state == Session.State.INVESTIGATION and d and iv:
		if not (Roles.LEAD in d.my_roles()) or d.is_ghost(multiplayer.get_unique_id()):
			return "Interview table (the Lead runs interviews)"
		if iv.lead_view.is_empty():
			return "[E] Call in a suspect"
		return "[E] Back to the interview" if iv.lead_view.get("phase", "") != "done" else "[E] Review the interview"
	return "[E] Inspect interview table"


func host_interact(player: Player) -> void:
	var iv := _iv()
	if Session.state == Session.State.INVESTIGATION and iv and iv.host_available():
		iv.host_open(player.peer_id)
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
	label.position = Vector3(0, 1.5, 0)
	add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "position:y", 2.0, 2.5)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 2.5).set_delay(1.0)
	tw.tween_callback(label.queue_free)
