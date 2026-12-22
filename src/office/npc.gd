class_name OfficeNpc
extends StaticBody3D
## P19-04: one of the office characters. This is only the body: the look, the walk, the speech bubble and the interact
## prompt. OfficeStaff (host) decides where they go and what they say, and sends it to every peer.
## Their collider is on its own layer: the interact ray hits it, but they never block a doorway or push a player.

const WALK_SPEED: float = 1.5  # the Walk clip's natural pace is faster; they stroll

var id: String = ""
var title: String = ""
var carrying: bool = false
var target_pos: Vector3 = Vector3.ZERO  # where the host has them now
var target_yaw: float = 0.0
var speed: float = 0.0
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _bones: Dictionary = {}
var _rest: Dictionary = {}
var _bubble: Label3D
var _last: Vector3 = Vector3.ZERO
var _seen: NetSmooth = NetSmooth.new(true, OfficeStaff.SEND_MS)  # P16-09: clients play the walk back from here


static func make(who: String, info: Dictionary) -> OfficeNpc:
	var n := OfficeNpc.new()
	n.id = who
	n.name = "Npc_" + who
	n.title = info["title"]
	n.carrying = info.get("carrying", false)
	n.collision_layer = 8
	n.collision_mask = 0
	var col := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.3
	sh.height = 1.75
	col.shape = sh
	col.position.y = 0.875
	n.add_child(col)
	var visual := CharacterLook.instantiate()
	visual.name = "Visual"
	visual.rotation.y = PI
	n.add_child(visual)
	var extras: Array[String] = []
	extras.assign(info.get("extras", []))
	CharacterLook.apply_npc(visual, info["outfit"], info["skin"], info["hair"], extras, int(info.get("body", 0)))
	n._anim = CharacterLook.animator(visual)
	var b := CharacterLook.bones(visual)
	n._skeleton = b["skeleton"]
	n._bones = b["index"]
	n._rest = b["rest"]
	if info.has("prop"):
		var p := Toon.model(info["prop"])
		p.position = info["prop_at"]
		p.rotation.y = info.get("prop_yaw", PI)
		n.add_child(p)
	var tag := Label3D.new()
	tag.text = "%s\n%s" % [info["person"], info["title"]]
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0, 2.02, 0)
	tag.font_size = 34
	tag.pixel_size = 0.0036
	tag.outline_size = 10
	tag.modulate = Color(0.85, 0.95, 1.0)
	n.add_child(tag)
	n.position = info["home"]
	n.rotation.y = info["yaw"]
	n.target_pos = info["home"]
	n.target_yaw = info["yaw"]
	return n


func _staff() -> OfficeStaff:
	return get_parent().get_node_or_null("OfficeStaff") as OfficeStaff


func get_prompt(player: Player) -> String:
	var s := _staff()
	return s.prompt(id, player.peer_id) if s else ""


func host_interact(player: Player) -> void:
	var s := _staff()
	if s:
		s.host_talk(id, player)


func say(text: String, clip: String) -> void:
	if _bubble and is_instance_valid(_bubble):
		_bubble.queue_free()
	Barks.speak(self, id, text, clip)
	_bubble = Label3D.new()
	_bubble.text = text
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 32
	_bubble.pixel_size = 0.0036
	_bubble.modulate = UiKit.INK
	_bubble.outline_modulate = UiKit.PAPER
	_bubble.outline_size = 22
	_bubble.width = 900  # wide and short, so it stays on screen at talking distance
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bubble.position = Vector3(0, 2.25, 0)
	add_child(_bubble)
	get_tree().create_timer(clampf(2.5 + text.length() * 0.06, 3.5, 8.0)).timeout.connect(_bubble.queue_free)


func bubble_text() -> String:
	return _bubble.text if _bubble and is_instance_valid(_bubble) else ""


## Client: news from the host.
func hear(state: PackedInt32Array) -> void:
	_seen.push(state)
	target_pos = _seen.newest()[NetSmooth.POS]
	target_yaw = (_seen.newest()[NetSmooth.ROT] as Quaternion).get_euler().y


func _process(delta: float) -> void:
	# Never further behind than half a second; a long jump (joining, a reset) is taken at once.
	var gap := position.distance_to(target_pos)
	if _seen.is_empty():
		position = target_pos if gap > 3.0 else position.lerp(target_pos, 1.0 - exp(-12.0 * delta))
	else:
		position = _seen.sample()[NetSmooth.POS]
	rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-10.0 * delta))
	speed = lerpf(speed, (position - _last).length() / maxf(delta, 0.001), 0.25)
	_last = position
	if _anim == null or not _anim.has_animation("Walk") or DisplayServer.get_name() == "headless":
		return
	var clip := "Walk" if speed > 0.25 else "Idle"
	if _anim.current_animation != clip:
		_anim.play(clip, 0.25)
	_anim.speed_scale = clampf(speed / 2.4, 0.55, 1.6) if clip == "Walk" else 1.0
	_anim.advance(delta)
	if carrying and _skeleton:
		for bone: String in Player.CARRY_POSE:
			if _bones.has(bone):
				_skeleton.set_bone_pose_rotation(_bones[bone], (_rest[bone] as Quaternion) * Quaternion(Vector3.RIGHT, Player.CARRY_POSE[bone]))
