class_name SideRoom
extends Node3D
## Phase 9 groundwork: a 7.5 x 6 m room (P18-11: 45 m2, was 6 x 5 m) behind one of the office's side doors (docs/03_Development_Phases.md).
## Same scene as the office, so walking in needs no loading screen.
##
## Local frame: origin on the office wall's centre line at the doorway, +X points away from the office,
## Z runs along the wall. The office builds the wall itself (with the doorway gap); this node builds the
## floor, ceiling and the other three walls, the swinging door, lights and the shared room kit (art list B13).
##
## P9-03 look: moodier than the office, like the reference rooms: lavender-grey walls over a slate wainscot,
## checker vinyl floor, one warm hero lamp, a ceiling panel, a dome camera watching the door.
## P9-04 privacy hook: host_viewers() names the only peers a room screen may ever send data to (the holders
## of the room's role, never ghosts). Phases 10 to 13 route every room screen through it.
## P9-06 perf: the dressing is hidden while the door is shut and the local player isn't inside.

const DEPTH: float = 7.5  # away from the office
const WIDTH: float = 6.0  # along the office wall
const WALL_T: float = 0.2
const H: float = 3.0
const WAINSCOT: float = 1.0
const DOOR_W: float = 1.0
const DOOR_H: float = 2.1
const HALF_WALL: float = WALL_T / 2

var id: String = ""
var title: String = ""
var role: String = ""
var door: SideDoor
var dressing: Node3D  # everything P9-06 may hide
var _inside_local: bool = false
var _at_glass_local: bool = false
## This room's own size (the Break Room is bigger): interior depth along +X, and the two side walls' inner faces in Z.
var depth: float = DEPTH
var z0: float = -WIDTH / 2
var z1: float = WIDTH / 2

static var _floor_mat: StandardMaterial3D


static func create(room_id: String, room_title: String, room_role: String, locked_lines: PackedStringArray) -> SideRoom:
	var r := SideRoom.new()
	r._setup(room_id, room_title, room_role, locked_lines)
	return r


func _setup(room_id: String, room_title: String, room_role: String, locked_lines: PackedStringArray) -> void:
	id = room_id
	title = room_title
	role = room_role
	name = "Room_" + room_id
	_locked_lines = locked_lines
	if id == "archive":
		z0 += WALL_T  # P13: it shares the CCTV room's wall, 0.2 m further in


var _locked_lines: PackedStringArray = []


func _ready() -> void:
	add_to_group("side_rooms")
	_build_shell()
	_build_door()
	dressing = Node3D.new()
	dressing.name = "Dressing"
	add_child(dressing)
	_build_lights()
	_build_kit()
	_build_feature()
	_update_visibility()
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		Net.player_added.connect(func(peer: int) -> void: door.host_sync(peer))
		Session.state_changed.connect(_on_state)


# --- rules (host) -------------------------------------------------------------

func host_may_open(player: Player) -> bool:
	if contains_point(player.global_position):
		return true  # never locked in
	match Session.state:
		Session.State.LOBBY, Session.State.VOTE:
			return true
		Session.State.BRIEFING, Session.State.INVESTIGATION:
			return id in _case_rooms()
	return false


## P9-04: the only peers a room screen may send case data to. Never ghosts, never other roles.
func host_viewers() -> Array:
	var out: Array = []
	var d := _director()
	if d == null:
		return out
	if id == "archive":  # P13-01 (Josh): until role 5 exists, any role can use the Archive. Still never ghosts.
		for peer: int in d.roles:
			if not (d.roles[peer] as Array).is_empty() and not d.is_ghost(peer) and Net.players.has(peer):
				out.append(peer)
		return out
	if role.is_empty():
		return out
	for peer: int in d.roles:
		if role in (d.roles[peer] as Array) and not d.is_ghost(peer) and Net.players.has(peer):
			out.append(peer)
	return out


func _case_rooms() -> Array:
	var d := _director()
	return d.host_case_rooms() if d else []


func _on_state(s: Session.State, _old: Session.State) -> void:
	# A case that doesn't use this room shuts its door when the briefing starts (anyone inside can still leave).
	if s == Session.State.BRIEFING and not (id in _case_rooms()):
		door.host_set_open(false)


func _director() -> Director:
	var office := get_tree().get_first_node_in_group("office")
	return office.get("director") as Director if office else null


# --- queries --------------------------------------------------------------------

func contains_point(world: Vector3) -> bool:
	var p := to_local(world)
	return p.x > HALF_WALL and p.x < HALF_WALL + depth and p.z > z0 and p.z < z1 and p.y > -0.5 and p.y < H


func global_bounds() -> AABB:
	var a := global_transform * AABB(Vector3(HALF_WALL, -0.5, z0), Vector3(depth, H + 0.5, z1 - z0))
	return a


func door_changed() -> void:
	_update_visibility()


func _process(_delta: float) -> void:
	var me := Player.find(get_tree(), multiplayer.get_unique_id()) if multiplayer.has_multiplayer_peer() else null
	var inside := me != null and contains_point(me.global_position)
	var glass := me != null and id == "interrogation" and Interrogation.at_glass(me.global_position)
	if glass != _at_glass_local:
		_at_glass_local = glass  # P10-04: watching through the one-way window shows the room even with the door shut
		_update_visibility()
	if id == "cctv":
		_tick_wall(_delta)
	if inside != _inside_local:
		_inside_local = inside
		_update_visibility()
		Audio.set_muffled(get_tree().get_nodes_in_group("side_rooms").any(func(r: Node) -> bool: return (r as SideRoom)._inside_local and (r as SideRoom).id != "break"))


func _update_visibility() -> void:
	if dressing:
		dressing.visible = door.open or _inside_local or _at_glass_local or door._tween != null and door._tween.is_running()


# --- construction --------------------------------------------------------------

func _build_shell() -> void:
	var cx := HALF_WALL + depth / 2
	# P13: the Archive shares the CCTV room's wall, so its floor and far wall stop at that wall instead of
	# overlapping the CCTV room's own (coplanar faces z-fight).
	var zlo := z0 - WALL_T if id != "archive" else z0
	var zhi := z1 + WALL_T
	_solid("Floor", Vector3(depth, 1.0, zhi - zlo), Vector3(cx, -0.5, (zlo + zhi) / 2), _floor())
	_solid("Ceiling", Vector3(depth, 0.1, z1 - z0), Vector3(cx, H + 0.05, (z0 + z1) / 2), Palette.mat("ceiling"), false)
	# Far wall and the two side walls, two-tone like the references.
	var far_x := HALF_WALL + depth + HALF_WALL
	_two_tone("FarWall", Vector3(WALL_T, 0, zhi - zlo), Vector3(far_x, 0, (zlo + zhi) / 2))
	for s: float in [-1.0, 1.0]:
		if s < 0.0 and id == "archive":
			continue  # P13: the CCTV room's +Z wall is this room's -Z wall (the doors are one room width apart)
		_two_tone("SideWall%d" % int(s), Vector3(depth + WALL_T, 0, WALL_T), Vector3(HALF_WALL + (depth + WALL_T) / 2, 0, z0 - HALF_WALL if s < 0.0 else z1 + HALF_WALL))
	# Baseboards inside the room.
	var bb := Node3D.new()
	bb.name = "Baseboards"
	add_child(bb)
	for b: Array in [[Vector3(0.03, 0.1, z1 - z0), Vector3(HALF_WALL + depth - 0.015, 0.05, (z0 + z1) / 2)],
			[Vector3(depth, 0.1, 0.03), Vector3(cx, 0.05, z0 + 0.015)], [Vector3(depth, 0.1, 0.03), Vector3(cx, 0.05, z1 - 0.015)]]:
		bb.add_child(_mesh(b[0], b[1], Palette.mat("darkwood")))
	for n: Node in find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _two_tone(n: String, size: Vector3, at: Vector3) -> void:
	_solid(n, Vector3(size.x, H - WAINSCOT, size.z), at + Vector3(0, WAINSCOT + (H - WAINSCOT) / 2, 0), Palette.mat("roomwall"))
	_solid(n + "Low", Vector3(size.x, WAINSCOT, size.z), at + Vector3(0, WAINSCOT / 2, 0), Palette.mat("wainscot"))


func _floor() -> StandardMaterial3D:
	return floor_material()


static func floor_material() -> StandardMaterial3D:
	## Checker vinyl tiles (0.5 m), slate and grey, from the reference rooms.
	if _floor_mat == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
		var a := Color(0.47, 0.47, 0.51)
		var b := Color(0.37, 0.37, 0.42)
		img.set_pixel(0, 0, a)
		img.set_pixel(1, 1, a)
		img.set_pixel(1, 0, b)
		img.set_pixel(0, 1, b)
		_floor_mat = StandardMaterial3D.new()
		_floor_mat.albedo_texture = ImageTexture.create_from_image(img)
		_floor_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_floor_mat.uv1_triplanar = true
		_floor_mat.uv1_world_triplanar = true
		_floor_mat.uv1_scale = Vector3.ONE  # one 2 x 2 repeat per metre = 0.5 m tiles
		_floor_mat.roughness = 0.85
		Toon.toonify(_floor_mat)
	return _floor_mat


func _build_door() -> void:
	door = SideDoor.new()
	door.name = "Door"
	door.display_name = "%s door" % title.to_lower()
	door.verb = "Try the"
	door.lines = _locked_lines
	add_child(door)
	var frame := Toon.model("PROP_DoorFrame", 0.008)
	frame.rotation.y = -PI / 2  # the glb faces +Z after import; turn it to face the office (-X)
	door.add_child(frame)
	# The hinge sits on the jamb at -Z, the leaf spans the opening toward +Z and swings into the room (+X).
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	hinge.position = Vector3(0, 0, -(DOOR_W / 2 - 0.02))
	door.add_child(hinge)
	var leaf := Toon.model("PROP_DoorLeaf", 0.008)
	leaf.rotation.y = -PI / 2
	hinge.add_child(leaf)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.06, DOOR_H, DOOR_W - 0.04)
	col.shape = sh
	col.position = Vector3(0, DOOR_H / 2, (DOOR_W - 0.04) / 2)
	hinge.add_child(col)
	door.setup(self, hinge)
	# Room sign on the office side, above the door.
	var sign := Label3D.new()
	sign.text = title + (" ROOM B" if id == "interrogation" else "")
	sign.font_size = 40 if id != "interrogation" else 34
	sign.pixel_size = 0.005
	sign.modulate = Palette.COLORS["charcoal"]
	sign.outline_size = 0
	sign.position = Vector3(-HALF_WALL - 0.012, DOOR_H + 0.22, 0)
	sign.rotation.y = -PI / 2
	door.add_child(sign)


func _build_lights() -> void:
	var cx := HALF_WALL + depth / 2
	var panel := _mesh(Vector3(1.2, 0.03, 0.6), Vector3(cx, H - 0.012, 0), null)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_color = Color(1.0, 0.97, 0.9)
	pm.emission_enabled = true
	pm.emission = Color(1.0, 0.95, 0.85)
	pm.emission_energy_multiplier = 1.4
	panel.material_override = pm
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dressing.add_child(panel)
	var key := OmniLight3D.new()  # warm hero lamp
	key.name = "HeroLamp"
	key.light_color = Color(1.0, 0.82, 0.58)
	key.light_energy = 0.9
	key.omni_range = 5.5
	key.position = Vector3(cx + 0.6, 2.1, 0.4)
	dressing.add_child(key)
	var fill := OmniLight3D.new()  # cool bounce so corners go lavender, not black
	fill.light_color = Color(0.72, 0.76, 1.0)
	fill.light_energy = 0.35
	fill.omni_range = 7.5
	fill.position = Vector3(cx, 2.6, 0)
	dressing.add_child(fill)


func _build_kit() -> void:
	## B13 shared kit, in the same spots in every room so each room phase only adds its feature set.
	var far := HALF_WALL + depth
	# Two steel shelves on the far wall with archive boxes.
	for s: float in [-1.0, 1.0]:
		var shelf := _static_prop("PROP_SteelShelf", Vector3(far - 0.25, 0, s * 1.85), -PI / 2, Vector3(0.45, 1.9, 1.0))
		for level: int in 3:
			for k: int in 2:
				if (level + k + int(s)) % 3 == 0:
					continue  # gaps, so the shelves look used
				var box := Toon.model("PROP_ArchiveBox", 0.008)
				box.position = Vector3(-0.24 + k * 0.48, 0.1 + level * 0.44, 0)
				box.rotation.y = randf_range(-0.08, 0.08)
				shelf.add_child(box)
	# Dome camera in the corner above the door, watching the room.
	var cam := Toon.model("PROP_DomeCamera", 0.008)
	cam.position = Vector3(HALF_WALL + 0.35, H - 0.14, z1 - 0.35)
	cam.rotation.y = -PI * 0.75
	dressing.add_child(cam)
	# Crest poster on the -Z side wall.
	var poster := Toon.model("PROP_CrestPoster", 0.006)
	poster.position = Vector3(HALF_WALL + 2.0, 1.15, z0 + 0.03)
	dressing.add_child(poster)
	var slogan := Label3D.new()
	slogan.text = "NOBODY KNOWS\n%s" % title
	slogan.font_size = 28
	slogan.pixel_size = 0.0025
	slogan.modulate = Palette.COLORS["charcoal"]
	slogan.outline_size = 0
	slogan.position = Vector3(0, 0.22, 0.04)
	poster.add_child(slogan)
	# Plant in the far corner, mug and evidence tent for the reference look.
	var plant := Toon.model("PROP_PlantFloor")
	plant.position = Vector3(far - 0.35, 0, z0 + 0.35)
	dressing.add_child(plant)
	# Big room name on the far wall.
	var name_l := Label3D.new()
	name_l.text = title
	name_l.font_size = 120
	name_l.pixel_size = 0.004
	name_l.modulate = Palette.COLORS["charcoal"]
	name_l.outline_size = 0
	name_l.position = Vector3(far - 0.012, 2.5, 0)
	name_l.rotation.y = -PI / 2
	dressing.add_child(name_l)


func _build_feature() -> void:
	## Each room's own centrepiece is its Phase 10 to 13 job. Until then: the one table the reference rooms
	## all have, plus a "pardon our dust" sawhorse so nobody thinks the room is finished.
	if id == "interrogation":
		_build_interrogation()
		return
	if id == "forensics":
		_build_forensics()
		return
	if id == "cctv":
		_build_cctv()
		return
	if id == "archive":
		_build_archive()
		return
	var cx := HALF_WALL + depth / 2
	var table := _static_prop("PROP_MetalTable", Vector3(cx + 0.4, 0, -0.2), PI / 2, Vector3(0.8, 0.76, 1.4))
	var folder := Toon.model("PROP_CaseFolder", 0.006)
	folder.position = Vector3(0.2, 0.76, 0.1)
	folder.rotation.y = 0.3
	table.add_child(folder)
	var mug := Toon.model("PROP_Mug", 0.006)
	mug.position = Vector3(-0.35, 0.76, -0.15)
	table.add_child(mug)
	var tent := Toon.model("PROP_EvidenceTent", 0.006)
	tent.position = Vector3(0.45, 0.76, -0.25)
	table.add_child(tent)
	var num := Label3D.new()
	num.text = "1"
	num.font_size = 48
	num.pixel_size = 0.002
	num.modulate = Palette.COLORS["black"]
	num.outline_size = 0
	num.position = Vector3(0, 0.05, 0.03)
	num.rotation.x = -0.38
	tent.add_child(num)
	var saw := _static_prop("PROP_Sawhorse", Vector3(cx + 1.3, 0, 1.5), -PI / 2 + 0.35, Vector3(0.5, 0.9, 1.2))  # faces the door
	var dust := Label3D.new()
	dust.text = "PARDON OUR DUST\nRoom opens in a future update"
	dust.font_size = 28
	dust.pixel_size = 0.0025
	dust.modulate = Palette.COLORS["charcoal"]
	dust.outline_size = 0
	dust.position = Vector3(0, 1.08, 0.0)
	saw.add_child(dust)


# --- Phase 10: Interrogation Room B ---------------------------------------------------

## Table centre, in the room's frame. The interview runs along X: the suspect faces the one-way window's wall,
## the Lead sits with their back to it. Offset toward the window (local +Z) so the glass sees both faces.
const IV_TABLE: Vector3 = Vector3(3.6, 0, 0.7)
var on_air_label: Label3D
var _on_air_light: OmniLight3D
var stand_in: SuspectStandIn


func _build_interrogation() -> void:
	## P10-01 room set (art list B01): brushed-metal table, two padded chairs, dome pendant lamp, camcorder on a
	## tripod, height chart, handcuffs, tape recorder, photo prints; the ON AIR box and one-way window outside.
	var t := IV_TABLE
	var table := InterviewTable.new()
	table.name = "InterviewTable"
	table.position = t
	table.rotation.y = PI / 2
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.4, 0.76, 0.8)
	col.shape = sh
	col.position.y = 0.38
	table.add_child(col)
	table.add_child(Toon.model("PROP_MetalTable"))
	dressing.add_child(table)
	# On the table (table frame: long axis X, the Lead's side is +Z after the yaw... kept simple in room space).
	_on_table("PROP_TapeRecorder", Vector3(-0.15, 0, -0.35), 0.4)
	_on_table("PROP_Handcuffs", Vector3(0.1, 0, 0.35), -0.3)
	_on_table("PROP_CaseFolder", Vector3(-0.2, 0, 0.1), PI / 2 + 0.15)
	_on_table("PROP_Mug", Vector3(-0.25, 0, 0.5), 0.0)
	for i: int in 3:  # photo prints fanned out in front of the suspect
		var photo := _mesh(Vector3(0.13, 0.004, 0.09), Vector3(t.x + 0.15 + i * 0.03, 0.765 + i * 0.002, t.z - 0.2 + i * 0.13), Palette.mat("white"))
		photo.rotation.y = -0.3 + i * 0.25
		var pic := _mesh(Vector3(0.11, 0.002, 0.065), Vector3(0, 0.003, 0), Palette.mat(["sky", "slate", "khaki"][i]))
		photo.add_child(pic)
		photo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dressing.add_child(photo)
	# Chairs: the suspect's on the far side facing -X (toward the mirror wall), the Lead's facing +X.
	var suspect_chair := _static_prop("PROP_PaddedChair", t + Vector3(0.75, 0, 0), -PI / 2, Vector3(0.5, 0.9, 0.5))
	_static_prop("PROP_PaddedChair", t + Vector3(-0.78, 0, 0), PI / 2, Vector3(0.5, 0.9, 0.5))
	stand_in = SuspectStandIn.new()
	stand_in.name = "Suspect"
	stand_in.position = Vector3(0, 0.05, 0.05)
	suspect_chair.add_child(stand_in)
	var lamp := Toon.model("PROP_PendantLamp", 0.006)
	lamp.position = Vector3(t.x, H - 0.9, t.z)
	dressing.add_child(lamp)
	var pool := SpotLight3D.new()  # the hard pool of light from the lamp onto the table
	pool.light_color = Color(1.0, 0.86, 0.62)
	pool.light_energy = 2.2
	pool.spot_range = 3.0
	pool.spot_angle = 38.0
	pool.shadow_enabled = true
	pool.position = Vector3(t.x, H - 0.85, t.z)
	pool.rotation.x = -PI / 2
	dressing.add_child(pool)
	# Camcorder in the corner by the door, aimed at the suspect.
	var cam := _static_prop("PROP_CamcorderTripod", Vector3(1.8, 0, -1.7), 0.0, Vector3(0.5, 1.5, 0.5))
	var aim := t + Vector3(0.75, 0, 0) - cam.position
	cam.rotation.y = atan2(aim.x, aim.z)
	var rec := Label3D.new()
	rec.text = "● REC"
	rec.font_size = 24
	rec.pixel_size = 0.0018
	rec.modulate = Color(1, 0.2, 0.15)
	rec.outline_size = 0
	rec.shaded = false
	rec.position = Vector3(0, 1.5, -0.14)  # on the back of the camera, facing whoever stands behind it
	rec.rotation.y = PI
	cam.add_child(rec)
	# Mugshot height chart on the far wall, behind the suspect.
	var chart := Toon.model("PROP_HeightChart", 0.006)
	chart.position = Vector3(HALF_WALL + depth - 0.02, 0, 0.55)
	chart.rotation.y = -PI / 2
	dressing.add_child(chart)
	for i: int in 7:
		var mark := Label3D.new()
		mark.text = "%d'" % (i + 1) if i < 6 else "7'"
		mark.font_size = 28
		mark.pixel_size = 0.002
		mark.modulate = Palette.COLORS["black"]
		mark.outline_size = 0
		mark.position = Vector3(0.2, 0.3 * (i + 1) - 0.05, 0.02)
		chart.add_child(mark)
	# Office side: the room sign gets its full name, and an ON AIR box that lights during an interview.
	var box := Toon.model("PROP_OnAirBox", 0.006)
	box.position = Vector3(-HALF_WALL - 0.05, 2.35, -1.2)
	box.rotation.y = -PI / 2
	add_child(box)
	on_air_label = Label3D.new()
	on_air_label.text = "ON AIR"
	on_air_label.font_size = 48
	on_air_label.pixel_size = 0.0028
	on_air_label.outline_size = 0
	on_air_label.shaded = false
	on_air_label.position = Vector3(0, 0.1, 0.075)  # just proud of the red face
	box.add_child(on_air_label)
	_on_air_light = OmniLight3D.new()
	_on_air_light.light_color = Color(1, 0.2, 0.15)
	_on_air_light.light_energy = 0.8
	_on_air_light.omni_range = 1.6
	_on_air_light.position = Vector3(0, 0.1, 0.3)
	box.add_child(_on_air_light)
	_set_on_air(false)
	var iv := _iv()
	if iv:
		iv.public_changed.connect(func() -> void: _set_on_air(iv.on_air))


func _on_table(prop: String, offset: Vector3, yaw: float) -> void:
	var m := Toon.model(prop, 0.006)
	m.position = IV_TABLE + offset + Vector3(0, 0.76, 0)
	m.rotation.y = yaw
	dressing.add_child(m)


func _set_on_air(on: bool) -> void:
	if on_air_label == null:
		return
	on_air_label.modulate = Color(1.0, 0.96, 0.88) if on else Color(0.3, 0.06, 0.06)
	_on_air_light.visible = on


func _iv() -> Interrogation:
	var office := get_tree().get_first_node_in_group("office")
	return office.get_node_or_null("Interrogation") as Interrogation if office else null


# --- Phase 11: Forensics Lab -------------------------------------------------------------

const LAB_COUNTER_X: float = 4.6
const LAB_BENCH: Vector3 = Vector3(3.6, 0, 0.0)
var monitor_label: Label3D


func _build_forensics() -> void:
	## P11-01 room set (art list B02): lab bench island with microscope, test tubes, bottles, laptop and tool tray;
	## a counter under the fingerprint wall monitor with the DNA analyser; stool, lab coat, biohazard bin, skull.
	var b := LAB_BENCH
	var bench := LabBenchFixture.new()
	bench.name = "LabBench"
	bench.position = b
	bench.rotation.y = PI / 2  # long axis along the room's Z
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.0, 0.92, 0.9)
	col.shape = sh
	col.position.y = 0.46
	bench.add_child(col)
	bench.add_child(Toon.model("PROP_LabBench"))
	dressing.add_child(bench)
	var top := 0.92
	for it: Array in [["PROP_Microscope", Vector3(-0.1, 0, -0.6), PI / 2], ["PROP_TestTubeRack", Vector3(0.2, 0, -0.15), PI / 2],
			["PROP_SampleBottle", Vector3(0.25, 0, 0.15), 0.0], ["PROP_SampleBottle", Vector3(0.18, 0, 0.25), 0.0],
			["PROP_Laptop", Vector3(-0.1, 0, 0.45), -PI / 2 + 0.25], ["PROP_ToolTray", Vector3(-0.2, 0, -0.1), PI / 2 + 0.1],
			["PROP_Mug", Vector3(0.28, 0, 0.7), 0.0], ["PROP_CaseFolder", Vector3(-0.25, 0, 0.85), PI / 2 - 0.2]]:
		var m := Toon.model(it[0], 0.006)
		m.position = b + it[1] + Vector3(0, top, 0)
		m.rotation.y = it[2]
		dressing.add_child(m)
	_static_prop("PROP_LabStool", b + Vector3(-0.85, 0, -0.3), 0.0, Vector3(0.45, 0.62, 0.45))
	# Counter along the +Z wall, under the monitor.
	var counter_z := WIDTH / 2 - 0.46
	var counter := _static_prop("PROP_LabBench", Vector3(LAB_COUNTER_X, 0, counter_z), PI, Vector3(0.9, 0.92, 2.0))
	counter.rotation.y = 0.0  # glb long axis already runs along X (the wall)
	for it: Array in [["PROP_DNAAnalyser", Vector3(0.55, 0, 0.05), PI], ["PROP_Microscope", Vector3(-0.15, 0, 0.0), PI],
			["PROP_TestTubeRack", Vector3(-0.6, 0, 0.1), PI], ["PROP_SampleBottle", Vector3(0.1, 0, 0.2), 0.0]]:
		var m := Toon.model(it[0], 0.006)
		m.position = Vector3(LAB_COUNTER_X, 0.92, counter_z) + it[1]
		m.rotation.y = it[2]
		dressing.add_child(m)
	var glow := OmniLight3D.new()  # the analyser's blue slot
	glow.light_color = Color(0.35, 0.6, 1.0)
	glow.light_energy = 0.6
	glow.omni_range = 1.4
	glow.position = Vector3(LAB_COUNTER_X + 0.55, 1.15, counter_z - 0.35)
	dressing.add_child(glow)
	# Fingerprint wall monitor (P11-05): the readout is per client.
	var mon := Toon.model("PROP_WallMonitor", 0.006)
	mon.position = Vector3(LAB_COUNTER_X - 0.3, 1.45, WIDTH / 2 - 0.04)
	mon.rotation.y = PI
	dressing.add_child(mon)
	monitor_label = Label3D.new()
	monitor_label.font_size = 44
	monitor_label.pixel_size = 0.0022
	monitor_label.outline_size = 0
	monitor_label.shaded = false
	monitor_label.font_size = 36
	monitor_label.position = mon.position + Vector3(0.0, 0.38, -0.07)  # on the screen, facing the room
	monitor_label.rotation.y = PI
	dressing.add_child(monitor_label)
	# Lab coat by the door, biohazard bin in the corner, a joke skull on the shelf, the motto under the name.
	var coat := Toon.model("PROP_LabCoatHook", 0.008)
	coat.position = Vector3(1.0, 0.55, -WIDTH / 2 + 0.06)
	dressing.add_child(coat)
	var bin := _static_prop("PROP_BiohazardBin", Vector3(6.2, 0, -WIDTH / 2 + 0.3), -PI / 2, Vector3(0.36, 0.62, 0.36))
	var bh := Label3D.new()
	bh.text = "☣\nBIOHAZARD"
	bh.font_size = 30
	bh.pixel_size = 0.0022
	bh.modulate = Palette.COLORS["black"]
	bh.outline_size = 0
	bh.position = Vector3(0, 0.32, 0.16)
	bin.add_child(bh)
	var skull := Toon.model("PROP_Skull", 0.006)
	skull.position = Vector3(HALF_WALL + depth - 0.28, 1.9, -1.7)
	skull.rotation.y = -PI / 2 + 0.4
	dressing.add_child(skull)
	var motto := Label3D.new()
	motto.text = "ANALYZE. IDENTIFY. CONNECT."
	motto.font_size = 48
	motto.pixel_size = 0.004
	motto.modulate = Palette.COLORS["charcoal"]
	motto.outline_size = 0
	motto.position = Vector3(HALF_WALL + depth - 0.012, 2.12, 0)
	motto.rotation.y = -PI / 2
	dressing.add_child(motto)
	var lab := _lab()
	if lab:
		lab.view_changed.connect(func(_v: Dictionary) -> void: _refresh_monitor())
		lab.progress_changed.connect(_refresh_monitor)
	_refresh_monitor()


func _lab() -> ForensicsLab:
	var office := get_tree().get_first_node_in_group("office")
	return office.get_node_or_null("ForensicsLab") as ForensicsLab if office else null


func _refresh_monitor() -> void:
	## P11-05: the Forensic's own screen shows the match; everyone else sees ANALYZING... (or STANDBY).
	if monitor_label == null:
		return
	var lab := _lab()
	var v: Dictionary = lab.view if lab else {}
	if v.get("step", "") == "done":
		monitor_label.text = "FINGERPRINT ANALYSIS\nMatch: %.1f%%\n%s\nStatus: Pending print" % [float(v["match"]), v["readout"]]
		monitor_label.modulate = Color(0.55, 1.0, 0.65)
	elif not v.is_empty():
		monitor_label.text = "FINGERPRINT ANALYSIS\nStep %d of 3\nWorking..." % (int(v["index"]) + 1)
		monitor_label.modulate = Color(0.75, 0.88, 1.0)
	elif lab and lab.progress > 0:
		monitor_label.text = "FINGERPRINT ANALYSIS\n\nANALYZING..."
		monitor_label.modulate = Color(0.75, 0.88, 1.0)
	else:
		monitor_label.text = "FINGERPRINT ANALYSIS\n\nSTANDBY"
		monitor_label.modulate = Color(0.55, 0.65, 0.85)


# --- Phase 12: CCTV Room ----------------------------------------------------------------

## The +Z wall's inner face. The Archive next door is only one room width (6 m) from the CCTV door, so the two rooms share this wall
## (P13: the Archive builds no -Z wall of its own).
const CCTV_WALL_Z: float = WIDTH / 2
const CCTV_DESK: Vector3 = Vector3(4.0, 0, CCTV_WALL_Z - 0.42)
const CCTV_LOCKER: Vector3 = Vector3(5.2, 0, -WIDTH / 2 + 0.3)
const WALL_PLAY_SPEED: float = 1.0  # tape minutes per second on the wall while nobody scrubs
var wall_feeds: Array[CctvFeed] = []
var _wall_vps: Array[SubViewport] = []
var _wall_auto: float = 0.0


func _build_cctv() -> void:
	## P12-01 room set (art list B03): 2x2 monitor wall over a console desk (keyboard, jog panel, speakers, lamp,
	## mug, swivel chair), "REVIEW. ANALYZE. FIND THE TRUTH." poster, an evidence locker with a keypad door, and an
	## evidence table with a paper bag, a bagged prop gun, a camera, tape and a numbered tent.
	var d := CCTV_DESK
	var desk := CctvConsoleFixture.new()
	desk.name = "CctvConsole"
	desk.position = d
	desk.rotation.y = PI  # the chair side faces into the room
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.2, 0.76, 0.8)
	col.shape = sh
	col.position.y = 0.38
	desk.add_child(col)
	desk.add_child(Toon.model("PROP_ConsoleDesk"))
	dressing.add_child(desk)
	for it: Array in [["PROP_Keyboard", Vector3(0.05, 0, -0.12), PI], ["PROP_JogPanel", Vector3(-0.55, 0, -0.02), PI + 0.15],
			["PROP_Speaker", Vector3(0.62, 0, 0.18), PI - 0.2], ["PROP_Speaker", Vector3(-0.95, 0, 0.18), PI + 0.2],
			["PROP_Mug", Vector3(0.85, 0, -0.2), 0.0], ["PROP_DeskLamp", Vector3(0.92, 0, 0.12), PI + 0.5],
			["PROP_CaseFolder", Vector3(-0.2, 0, 0.18), 0.2]]:
		var m := Toon.model(it[0], 0.006)
		m.position = d + it[1] + Vector3(0, 0.76, 0)
		m.rotation.y = it[2]
		dressing.add_child(m)
	var chair := Toon.model("PROP_OfficeChair", 0.006)
	chair.position = d + Vector3(-0.1, 0, -0.85)
	chair.rotation.y = PI - 0.25
	dressing.add_child(chair)
	var bin := Toon.model("PROP_WasteBin", 0.006)
	bin.position = d + Vector3(-1.4, 0, 0.0)
	dressing.add_child(bin)
	# The 2x2 monitor wall (P12-02): 3 feeds + the gag channel, each a little 2D SubViewport.
	var wall := Toon.model("PROP_MonitorWall", 0.008)
	wall.position = Vector3(d.x, 1.18, CCTV_WALL_Z - 0.06)
	wall.rotation.y = PI
	dressing.add_child(wall)
	var spots: Array[Vector2] = [Vector2(-0.465, 0.85), Vector2(0.465, 0.85), Vector2(-0.465, 0.3), Vector2(0.465, 0.3)]
	for i: int in 4:
		var vp := SubViewport.new()
		vp.size = Vector2i(448, 252)
		vp.disable_3d = true
		vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var feed := CctvFeed.new()
		feed.size = Vector2(448, 252)  # fixed, like its viewport (no anchors: SubViewports aren't Controls)
		feed.mode = "gag" if i == 3 else "standby"
		vp.add_child(feed)
		dressing.add_child(vp)
		var quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.86, 0.48)
		quad.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = vp.get_texture()
		quad.material_override = mat
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		quad.position = Vector3(spots[i].x, spots[i].y, 0.075)  # glb fronts sit ~0.05 m proud of the origin
		wall.add_child(quad)
		_wall_vps.append(vp)
		wall_feeds.append(feed)
	var glow := OmniLight3D.new()  # the screens are the brightest thing in the room
	glow.light_color = Color(0.55, 0.68, 1.0)
	glow.light_energy = 0.7
	glow.omni_range = 3.2
	glow.position = Vector3(d.x, 1.7, CCTV_WALL_Z - 0.9)
	dressing.add_child(glow)
	var head := Label3D.new()
	head.text = "CCTV REVIEW"
	head.font_size = 64
	head.pixel_size = 0.004
	head.modulate = Palette.COLORS["charcoal"]
	head.outline_size = 0
	head.position = Vector3(d.x, 2.62, CCTV_WALL_Z - 0.012)
	head.rotation.y = PI
	dressing.add_child(head)
	# Poster on the far wall, between the shelves.
	var far := HALF_WALL + depth
	var poster := _mesh(Vector3(0.02, 1.15, 0.8), Vector3(far - 0.015, 1.3, 0.0), Palette.mat("black"))
	poster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dressing.add_child(poster)
	var words := Label3D.new()
	words.text = "REVIEW\nANALYZE\nFIND THE\nTRUTH"
	words.font_size = 48
	words.pixel_size = 0.0026
	words.modulate = Palette.COLORS["gold"]
	words.outline_size = 0
	words.position = Vector3(far - 0.03, 1.52, 0.0)
	words.rotation.y = -PI / 2
	dressing.add_child(words)
	var lens := Toon.model("PROP_Magnifier", 0.006)
	lens.position = Vector3(far - 0.06, 0.92, 0.0)
	lens.rotation = Vector3(0, -PI / 2, PI / 2)
	dressing.add_child(lens)
	# Evidence locker (P12-04) against the -Z wall; the right door swings and carries the keypad.
	var locker := EvidenceLockerFixture.new()
	locker.name = "EvidenceLocker"
	locker.position = CCTV_LOCKER
	var lcol := CollisionShape3D.new()
	var lsh := BoxShape3D.new()
	lsh.size = Vector3(1.5, 2.05, 0.55)
	lcol.shape = lsh
	lcol.position.y = 1.025
	locker.add_child(lcol)
	locker.add_child(Toon.model("PROP_EvidenceLocker"))
	var hinge := Node3D.new()
	hinge.name = "DoorHinge"
	hinge.position = Vector3(0.26, 0.1, 0.26)
	hinge.add_child(Toon.model("PROP_LockerDoor"))
	locker.add_child(hinge)
	locker.hinge = hinge
	var led := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.042, 0.014, 0.006)
	led.mesh = lm
	led.position = Vector3(0.28, 0.98, 0.05)
	hinge.add_child(led)
	locker.led = led
	var inside := Toon.model("PROP_EvidenceBag", 0.006)
	inside.position = Vector3(0.5, 0.97, 0.0)
	locker.add_child(inside)
	var sign := Label3D.new()
	sign.text = "EVIDENCE LOCKER"
	sign.font_size = 56
	sign.pixel_size = 0.0028
	sign.modulate = Palette.COLORS["charcoal"]
	sign.outline_size = 0
	sign.position = Vector3(0, 1.84, 0.31)
	locker.add_child(sign)
	dressing.add_child(locker)
	# Evidence table in the middle of the room.
	var t := Vector3(4.0, 0, -0.45)
	_static_prop("PROP_MetalTable", t, 0.0, Vector3(1.4, 0.76, 0.8))
	for it: Array in [["PROP_EvidenceBag", Vector3(-0.4, 0, 0.1), 0.2], ["PROP_BaggedGun", Vector3(-0.05, 0, 0.15), -0.3],
			["PROP_EvidenceTent", Vector3(0.18, 0, 0.0), 0.3], ["PROP_PhotoCamera", Vector3(0.35, 0, -0.2), 2.4],
			["PROP_CaseFolder", Vector3(0.4, 0, 0.18), -0.15], ["PROP_TapeRoll", Vector3(0.05, 0, -0.22), 0.0]]:
		var m := Toon.model(it[0], 0.006)
		m.position = t + it[1] + Vector3(0, 0.76, 0)
		m.rotation.y = it[2]
		dressing.add_child(m)
	var cc := _cctv()
	if cc:
		cc.view_changed.connect(func(_v: Dictionary) -> void: _refresh_wall())
		cc.public_changed.connect(_refresh_wall)
	Session.state_changed.connect(func(_n: Session.State, _o: Session.State) -> void: _refresh_wall())
	_refresh_wall()


func _cctv() -> Cctv:
	var office := get_tree().get_first_node_in_group("office")
	return office.get_node_or_null("Cctv") as Cctv if office else null


func _refresh_wall() -> void:
	## P12-02 + P9-04: only the Intel's client ever has footage to show. Everyone else sees INTEL EYES ONLY.
	var cc := _cctv()
	var v: Dictionary = cc.view if cc else {}
	var d := _director()
	var intel := d != null and Roles.INTEL in d.my_roles() and not d.is_ghost(multiplayer.get_unique_id())
	for i: int in 3:
		var f := wall_feeds[i]
		if not v.is_empty():
			var w0 := float(Cctv.minutes(v["window"][0]))
			f.show_feed(v["feeds"][i], v["cast"], cc.local_time if cc.local_time >= w0 else w0)
		elif Session.state == Session.State.INVESTIGATION:
			f.mode = "denied"
			f.denied_text = "REVIEW AT THE CONSOLE" if intel else ("REVIEW COMPLETE" if cc and cc.scrub_done else "INTEL EYES ONLY")
		else:
			f.mode = "standby"
		f.queue_redraw()


func _tick_wall(delta: float) -> void:
	var on := dressing.visible
	for vp: SubViewport in _wall_vps:
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	var cc := _cctv()
	if not on or cc == null or cc.view.is_empty():
		return
	var ui := get_tree().get_first_node_in_group("office").get_node_or_null("CctvUI") as CctvUI
	var w0 := float(Cctv.minutes(cc.view["window"][0]))
	var w1 := float(Cctv.minutes(cc.view["window"][1]))
	if ui == null or not ui.is_open():
		# Nobody is scrubbing: the wall loops the tape so the room feels live.
		var t := cc.local_time + delta * WALL_PLAY_SPEED
		cc.local_time = w0 if t > w1 or t < w0 else t
	for i: int in 3:
		wall_feeds[i].set_time(cc.local_time)


# --- Phase 13: Records Archive ------------------------------------------------------------

## P13-02 layout (local frame): 4 carriages of mobile shelving run away from the door (along +X) against the shared
## -Z wall. Carriage 0 is fixed; the other 3 roll on rails, so exactly one of the 3 aisles between them is open
## (Archive.open_aisle). A jammed aisle stays half open for 3 s with someone squeezed inside.
const STACK_X0: float = 3.6  # the aisle mouths (crank wheels) face the door
const STACK_LEN: float = 2.6
const CAR_D: float = 0.5
const AISLE_W: float = 1.2
const JAM_W: float = 0.5
const STACK_Z0: float = -WIDTH / 2 + WALL_T + 0.05
const LADDER_X: float = 4.8
const SHELF_BOARDS: Array[float] = [0.1, 0.58, 1.06, 1.54, 2.02]  # PROP_MobileShelf board heights
const ARCHIVE_DESK: Vector3 = Vector3(2.2, 0, 2.1)
const MOBILE_SHELF_OFFSET: float = 0.105  # the glb's origin is its bounding-box centre, crank wheel included
var carriages: Array[ArchiveStackFixture] = []
var ladder: RollingLadderFixture
var ladder_top: Marker3D
var _found_label: Label3D
var _shown_aisle: int = -2
var _shown_jam: int = -2


static func carriage_centers(aisle: int, jam: int) -> Array[float]:
	var out: Array[float] = []
	var z := STACK_Z0
	for i: int in 4:
		if i > 0:
			z += AISLE_W if i - 1 == aisle else (JAM_W if i - 1 == jam else 0.0)
		out.append(z + CAR_D / 2)
		z += CAR_D
	return out


static func aisle_center(aisle: int, jam: int) -> float:
	var cs := carriage_centers(aisle, jam)
	return (cs[aisle] + cs[aisle + 1]) / 2


func _archive() -> Archive:
	var office := get_tree().get_first_node_in_group("office")
	return office.get_node_or_null("Archive") as Archive if office else null


## Is this world point inside aisle `aisle` as the stacks stand right now?
func in_aisle(world: Vector3, aisle: int) -> bool:
	var a := _archive()
	if a == null:
		return false
	var cs := carriage_centers(a.open_aisle, a.jam_aisle)
	var lo := cs[aisle] + CAR_D / 2
	var hi := cs[aisle + 1] - CAR_D / 2
	var p := to_local(world)
	return hi - lo > 0.3 and p.x > STACK_X0 - 0.05 and p.x < STACK_X0 + STACK_LEN and p.z > lo - 0.05 and p.z < hi + 0.05


## Where a squeezed player (or someone climbing down) lands: just outside the aisle's mouth.
func aisle_mouth(aisle: int) -> Vector3:
	return to_global(Vector3(STACK_X0 - 0.6, 0.05, aisle_center(aisle, -1)))


func _build_archive() -> void:
	## P13-02 room set (art list B04): mobile shelving loaded with archive boxes and labelled aisles (Financial
	## Records, Personnel Records, Witness Statements, plus a fixed Case Files bay), a rolling library ladder, filing
	## cabinets, a box cart, a reading desk with an arm lamp, wire file basket, pen cup, mug and case folder, and the
	## "RECORD ARCHIVES / Preserve. Protect. Solve." crest poster.
	var heads: Array[String] = ["FINANCIAL", "PERSONNEL", "WITNESS", "CASE FILES"]
	for i: int in 4:
		var c := ArchiveStackFixture.new()
		c.name = "Stack%d" % i
		c.index = i
		c.position = Vector3(STACK_X0 + STACK_LEN / 2, 0, carriage_centers(1, -1)[i])
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(STACK_LEN, 2.45, CAR_D)
		col.shape = sh
		col.position.y = 1.225
		c.add_child(col)
		var m := Toon.model("PROP_MobileShelf", 0.006)
		m.rotation.y = PI  # crank wheel toward the door
		m.position.x = -MOBILE_SHELF_OFFSET  # the glb's origin sits 0.105 m off the shelf body (crank wheel)
		c.add_child(m)
		var tag := Label3D.new()  # end-panel tag, facing the door: which aisle is on its right
		tag.text = heads[i] + ("" if i == 3 else "\n→")
		tag.font_size = 40
		tag.pixel_size = 0.0028
		tag.modulate = Palette.COLORS["charcoal"]
		tag.outline_size = 0
		tag.position = Vector3(-STACK_LEN / 2 - 0.045, 1.82, 0)
		tag.rotation.y = -PI / 2
		c.add_child(tag)
		# Inside the aisles: a header along the top and the filing dates on the shelf lips.
		for side: float in [-1.0, 1.0]:
			var aisle := i if side > 0.0 else i - 1
			if aisle < 0 or aisle > 2:
				continue
			var head := Label3D.new()
			head.text = Archive.AISLE_NAMES[aisle]
			head.font_size = 64
			head.pixel_size = 0.0035
			head.modulate = Palette.COLORS["charcoal"]
			head.outline_size = 0
			head.position = Vector3(-0.2, 2.56, side * (CAR_D / 2 + 0.002))  # 1 cm proud of the plate
			head.rotation.y = 0.0 if side > 0.0 else PI
			c.add_child(head)
			var plate := _mesh(Vector3(1.6, 0.17, 0.01), Vector3(-0.2, 2.56, side * (CAR_D / 2 - 0.014)), Palette.mat("offwhite"))
			plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.add_child(plate)
			for k: int in 3:
				var lip := Label3D.new()
				lip.text = Archive.SHELVES[k]
				lip.font_size = 36
				lip.pixel_size = 0.0022
				lip.modulate = Palette.COLORS["black"]
				lip.outline_size = 0
				lip.position = Vector3(-0.9, SHELF_BOARDS[[0, 2, 4][k]] + 0.0, side * (CAR_D / 2 + 0.014))
				lip.rotation.y = 0.0 if side > 0.0 else PI
				c.add_child(lip)
		dressing.add_child(c)
		carriages.append(c)
	# Floor rails the carriages roll on.
	for x: float in [STACK_X0 + 0.3, STACK_X0 + STACK_LEN - 0.3]:
		var rail := _mesh(Vector3(0.06, 0.012, 3.4), Vector3(x, 0.006, STACK_Z0 + 1.7), Palette.mat("steel"))
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dressing.add_child(rail)
	# P13-04: the rolling ladder, climbed from the aisle mouth side; its rider stands on the platform.
	ladder = RollingLadderFixture.new()
	ladder.name = "RollingLadder"
	ladder.position = Vector3(LADDER_X, 0, aisle_center(1, -1))
	ladder.rotation.y = -PI / 2  # the glb's climbing side (+Z) faces the door (-X)
	var lcol := CollisionShape3D.new()
	var lsh := BoxShape3D.new()
	lsh.size = Vector3(0.6, 1.96, 0.82)
	lcol.shape = lsh
	lcol.position.y = 0.98
	ladder.add_child(lcol)
	ladder.add_child(Toon.model("PROP_RollingLadder", 0.006))
	ladder_top = Marker3D.new()
	ladder_top.name = "Top"
	ladder_top.position = Vector3(0, 0.93, 0.0)  # the 4th tread: eyes level with the top shelf
	ladder.add_child(ladder_top)
	dressing.add_child(ladder)
	# Reading desk with the arm lamp, near the door like the reference.
	var d := ARCHIVE_DESK
	_static_prop("PROP_MetalTable", d, 0.0, Vector3(1.4, 0.76, 0.8))
	for it: Array in [["PROP_DeskLamp", Vector3(0.5, 0, -0.18), 0.6], ["PROP_WireBasket", Vector3(0.1, 0, -0.12), 0.05],
			["PROP_PenCup", Vector3(0.45, 0, 0.2), 0.0], ["PROP_Mug", Vector3(-0.3, 0, -0.2), 0.4],
			["PROP_CaseFolder", Vector3(-0.15, 0, 0.12), -0.25], ["PROP_FolderStack", Vector3(-0.55, 0, 0.15), 0.1]]:
		var m2 := Toon.model(it[0], 0.006)
		m2.position = d + it[1] + Vector3(0, 0.76, 0)
		m2.rotation.y = it[2]
		dressing.add_child(m2)
	var chair := Toon.model("PROP_OfficeChair", 0.006)
	chair.position = d + Vector3(0.1, 0, -0.75)
	chair.rotation.y = PI + 0.3
	dressing.add_child(chair)
	var lamp := OmniLight3D.new()  # the warm arm lamp is the hero light here
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 0.9
	lamp.omni_range = 2.6
	lamp.position = d + Vector3(0.35, 1.25, -0.2)
	dressing.add_child(lamp)
	_found_label = Label3D.new()
	_found_label.text = "FILE FOUND"
	_found_label.font_size = 48
	_found_label.pixel_size = 0.0025
	_found_label.modulate = Palette.COLORS["red"]
	_found_label.outline_size = 0
	_found_label.position = d + Vector3(-0.15, 0.775, 0.12)
	_found_label.rotation = Vector3(-PI / 2, 0.3, 0)
	_found_label.visible = false
	dressing.add_child(_found_label)
	# Filing cabinets along the +Z wall, a box cart by the shared wall.
	for k: int in 3:
		_static_prop("PROP_FilingCabinet", Vector3(4.6 + k * 0.56, 0, WIDTH / 2 - 0.32), PI, Vector3(0.5, 1.3, 0.6))
	var plant := Toon.model("PROP_PlantSucculent", 0.006)
	plant.position = Vector3(5.72, 1.3, WIDTH / 2 - 0.32)
	dressing.add_child(plant)
	_static_prop("PROP_BoxCart", Vector3(1.6, 0, STACK_Z0 + 0.5), 0.25, Vector3(0.9, 1.0, 0.5))
	# "RECORD ARCHIVES" crest poster on the +Z wall by the door.
	var crest := Toon.model("PROP_CrestPoster", 0.006)
	crest.position = Vector3(1.0, 1.25, WIDTH / 2 - 0.03)
	crest.rotation.y = PI
	dressing.add_child(crest)
	var motto := Label3D.new()
	motto.text = "RECORD ARCHIVES\nPreserve. Protect. Solve."
	motto.font_size = 28
	motto.pixel_size = 0.0025
	motto.modulate = Palette.COLORS["charcoal"]
	motto.outline_size = 0
	motto.position = Vector3(0, -0.02, 0.04)
	crest.add_child(motto)
	# A strip light over the stacks.
	var strip := OmniLight3D.new()
	strip.light_color = Color(0.95, 0.92, 1.0)
	strip.light_energy = 0.45
	strip.omni_range = 3.4
	strip.position = Vector3(STACK_X0 + STACK_LEN / 2, 2.85, STACK_Z0 + 1.6)
	dressing.add_child(strip)
	var a := _archive()
	if a:
		a.public_changed.connect(_refresh_archive)
		a.box_opened.connect(func(gag: bool) -> void:
			if dressing.visible:
				Sfx.play_at(ladder, "twang" if gag else "paper", -4.0))
	_refresh_archive()


func _refresh_archive() -> void:
	var a := _archive()
	if a == null or carriages.is_empty():
		return
	_found_label.visible = a.file_found and Session.state == Session.State.INVESTIGATION
	if a.open_aisle == _shown_aisle and a.jam_aisle == _shown_jam:
		return
	var first := _shown_aisle == -2
	_shown_aisle = a.open_aisle
	_shown_jam = a.jam_aisle
	var cs := carriage_centers(a.open_aisle, a.jam_aisle)
	var lz := aisle_center(a.open_aisle, a.jam_aisle)
	if first:
		for i: int in 4:
			carriages[i].position.z = cs[i]
		ladder.position.z = lz
		return
	var tw := create_tween().set_parallel(true)
	for i: int in 4:
		tw.tween_property(carriages[i], "position:z", cs[i], Archive.CRANK_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ladder, "position:z", lz, Archive.CRANK_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if dressing.visible:
		Sfx.play_at(carriages[1], "jam", -6.0, 18.0, 0.7)


# --- helpers --------------------------------------------------------------------

func _static_prop(prop: String, at: Vector3, yaw: float, size: Vector3) -> Node3D:
	## Floor-standing prop with a box collider (glb faces +Z after import; yaw turns it).
	var body := StaticBody3D.new()
	body.position = at
	body.rotation.y = yaw
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(size.z, size.y, size.x)
	col.shape = sh
	col.position.y = size.y / 2
	body.add_child(col)
	body.add_child(Toon.model(prop))
	dressing.add_child(body)
	return body


func _solid(n: String, size: Vector3, at: Vector3, mat: Material, collide: bool = true) -> void:
	var m := _mesh(size, Vector3.ZERO, mat)
	if not collide:
		m.name = n
		m.position = at
		add_child(m)
		return
	var body := StaticBody3D.new()
	body.name = n
	body.position = at
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)
	body.add_child(m)
	add_child(body)


func _mesh(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.position = at
	if mat:
		m.material_override = mat
	return m
