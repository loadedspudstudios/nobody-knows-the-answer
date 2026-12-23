class_name ExamTableFixture
extends StaticBody3D
## P25-01: the exam table in the Forensics Lab. While a sealed bag is waiting in its tray, the Forensics Specialist opens
## it here (Casework.host_open_exam). Everyone else can look at the bag, and gets told off for touching it.

const LINES: PackedStringArray = [
	"Taped to the UV lamp: 'NOT A TANNING BED. We checked.'",
	"The camera's last forty photos are all of the photographer's thumb.",
	"The turntable squeaks 'eee' going left and 'ooo' going right.",
]
var _i: int = 0
var _bag: Node3D


func _office() -> Node:
	return get_tree().get_first_node_in_group("office")


func _work() -> Casework:
	var o := _office()
	return o.get_node_or_null("Casework") as Casework if o else null


func _ready() -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.4, 0.9, 0.72)
	col.shape = sh
	col.position.y = 0.45
	add_child(col)
	add_child(Toon.model("PROP_ExamTable"))
	_bag = Toon.model("PROP_EvidenceBag", 0.006)
	_bag.position = Vector3(-0.5, 0.93, 0.1)
	_bag.visible = false
	add_child(_bag)
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void: _bag.visible = n == Session.State.INVESTIGATION)


func get_prompt(_player: Player) -> String:
	var o := _office()
	var d: Director = o.get("director") as Director if o else null
	if Session.state == Session.State.INVESTIGATION and d:
		if not (Roles.FORENSIC in d.my_roles()) or d.is_ghost(multiplayer.get_unique_id()):
			return "Exam table (for the Forensics Specialist)"
		var j := _work().my_exam()
		if j.is_empty():
			return "Exam table"
		if j["done"]:
			return "[E] Look at the match"
		return "[E] Open the sealed bag" if int(j["step"]) == 0 else "[E] Back to the exam"
	return "[E] Inspect exam table"


func host_interact(player: Player) -> void:
	if Session.state == Session.State.INVESTIGATION:
		_work().host_open_exam(player.peer_id)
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
	label.position = Vector3(0, 1.8, 0)
	add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "position:y", 2.3, 2.5)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 2.5).set_delay(1.0)
	tw.tween_callback(label.queue_free)
