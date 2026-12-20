class_name EvidenceLockerFixture
extends StaticBody3D
## P12-04: the CCTV Room's evidence locker. The Intel punches a 3-digit code into the keypad on its right door
## (Cctv.host_open_keypad). The code is printed on another role's evidence, so somebody has to read it out.
## When the host accepts the code the door swings open for everyone; a wrong code buzzes and flashes the LED red.

const LINES: PackedStringArray = [
	"The locker hums. It's not supposed to hum.",
	"A label inside the vent: 'If you can read this, stop reading the locker.'",
	"You try 1-2-3. Nothing. Then you remember the keypad is off outside of a case. Then you try 1-2-3 again.",
]
const OPEN_YAW: float = -1.75

var hinge: Node3D
var led: MeshInstance3D
var _i: int = 0
var _led_mat: StandardMaterial3D


func _office() -> Node:
	return get_tree().get_first_node_in_group("office")


func _cctv() -> Cctv:
	var o := _office()
	return o.get_node_or_null("Cctv") as Cctv if o else null


func _ready() -> void:
	_led_mat = StandardMaterial3D.new()
	_led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if led:
		led.material_override = _led_mat
	_set_led(Color(0.3, 1.0, 0.45))
	var c := _cctv()
	if c:
		c.public_changed.connect(_sync)
		c.buzzed.connect(_buzz)
	_sync()


func get_prompt(_player: Player) -> String:
	var o := _office()
	var d: Director = o.get("director") as Director if o else null
	var c := _cctv()
	if Session.state == Session.State.INVESTIGATION and d:
		if c and c.locker_open:
			return "Evidence locker (open)"
		if not (Roles.INTEL in d.my_roles()) or d.is_ghost(multiplayer.get_unique_id()):
			return "Evidence locker (the Intel has the keypad)"
		return "[E] Punch in the locker code"
	return "[E] Inspect evidence locker"


func host_interact(player: Player) -> void:
	var c := _cctv()
	if Session.state == Session.State.INVESTIGATION and c and c.host_available():
		c.host_open_keypad(player.peer_id)
		return
	if Session.state == Session.State.INVESTIGATION:
		return
	_joke.rpc(LINES[_i % LINES.size()])
	_i += 1


func _sync() -> void:
	var c := _cctv()
	var open := c != null and c.locker_open
	if hinge == null:
		return
	var want := OPEN_YAW if open else 0.0
	if absf(hinge.rotation.y - want) < 0.01:
		return
	var tw := create_tween()
	tw.tween_property(hinge, "rotation:y", want, 0.9 if open else 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if open:
		Sfx.play_at(self, "door_open", 0.0, 12.0, 1.3)
		Sfx.play_at(self, "ding", -4.0, 12.0)


func _buzz() -> void:
	_set_led(Color(1.0, 0.2, 0.15))
	Sfx.play_at(self, "failed", -6.0, 10.0, 1.4)
	get_tree().create_timer(1.2).timeout.connect(func() -> void: _set_led(Color(0.3, 1.0, 0.45)))


func _set_led(col: Color) -> void:
	if _led_mat:
		_led_mat.albedo_color = col


@rpc("authority", "call_local", "reliable")
func _joke(text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.004
	label.outline_size = 12
	label.modulate = Color(1, 1, 0.9)
	label.position = Vector3(0, 2.3, 0)
	add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "position:y", 2.8, 2.5)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 2.5).set_delay(1.0)
	tw.tween_callback(label.queue_free)
