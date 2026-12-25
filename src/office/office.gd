extends Node3D
## P1-04: greybox office at final dimensions (14 m x 10 m), built in code so it is easy to iterate.
## The office is the lobby and the investigation HQ; it is never unloaded during a session.

const W: float = 20.0  # x extent (widened 2026-12-18 so four people can move around freely)
const D: float = 14.0  # z extent
const H: float = 3.0
const WAINSCOT: float = 1.0  # P6-12 lower wall band height
const DOOR_W: float = 1.0
const DOOR_H: float = 2.1
## P18-11: door spacing follows the 6 m wide rooms (CCTV and the Archive share a wall, so exactly 6 m apart).
## P9-01 side rooms: [id, sign, role, wall side x (-1 west, +1 east), door z, locked-door jokes].
const SIDE_ROOMS: Array[Array] = [
	["interrogation", "INTERROGATION", Roles.FIELD, -1.0, -3.2, "Locked. The suspects are still practicing their alibis."],
	["forensics", "FORENSICS LAB", Roles.FORENSIC, -1.0, 3.2, "Locked. Someone microwaved fish in there."],
	["cctv", "CCTV ROOM", Roles.INTEL, 1.0, -2.2, "Locked. All 40 screens are showing the same pigeon."],
	["archive", "RECORDS ARCHIVE", "", 1.0, 3.8, "Locked. The filing cabinets have unionized."],
]
## P18: the Break Room is behind the south wall, next to the coffee machine.
const BREAK_DOOR_X: float = -6.7
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const SPAWN_POINTS: Array[Vector3] = [Vector3(-1.5, 0, 3.5), Vector3(1.5, 0, 3.5), Vector3(-1.5, 0, 4.5), Vector3(1.5, 0, 4.5)]

@onready var players_root: Node3D = $Players
@onready var spawner: MultiplayerSpawner = $PlayerSpawner
@onready var hud: CanvasLayer = $HUD
@onready var director: Director = $Director

## What lies on a department's desk besides the computer: [model, where, turn], and for what you can use (P33-23) which
## mini game it is and how big it is.
const DESK_THINGS: Dictionary = {
	Roles.LEAD: [["PROP_CaseManual", Vector3(0.95, 0.78, 0.18), 0.2, "manual", Vector3(0.32, 0.12, 0.41)],
		["PROP_DeskPhone", Vector3(0.55, 0.78, -0.2), -0.25, "judge", Vector3(0.28, 0.15, 0.26)], ["PROP_StatementPad", Vector3(-0.35, 0.78, 0.65), 0.12, "pad", Vector3(0.24, 0.06, 0.32)]],
	Roles.FORENSIC: [["PROP_Microscope", Vector3(0.63, 0.78, 0.17), -0.35, "microscope", Vector3(0.24, 0.49, 0.29)]],
	Roles.INTEL: [["PROP_Oscilloscope", Vector3(0.46, 0.78, -0.12), -0.3, "scope", Vector3(0.33, 0.30, 0.34)], ["PROP_CardTray", Vector3(0.55, 0.78, 0.23), -0.12, "cards", Vector3(0.32, 0.06, 0.24)]],
	Roles.FIELD: [["PROP_FieldClipboard", Vector3(0.42, 0.78, -0.1), -0.12, "clipboard", Vector3(0.26, 0.05, 0.34)], ["PROP_DeskPhone", Vector3(0.6, 0.78, 0.2), -0.2, "phone", Vector3(0.28, 0.15, 0.26)],
		["PROP_FaceBoard", Vector3(-0.42, 0.78, 0.1), 0.2, "faces", Vector3(0.40, 0.18, 0.31)]],
}

const MAP_SIZE: Vector3 = Vector3(1.03, 0.72, 0.08)

var _drawers: Array[CaseDrawer] = []
var _desks: Array[RoleDesk] = []
var _wall_labels: Array[Label3D] = []
var _wall_lines: Array[Label3D] = []  # P21-02: the worst mistake under each title
var _wall_plaques: Array[Label3D] = []  # P21-03: who was on it, and what they were called
var growth: OfficeGrowth
var _rep_label: Label3D
var _wall_thumbs: Array[Sprite3D] = []
var _wall_ribbons: Array[MeshInstance3D] = []
var _clock_label: Label3D


func _ready() -> void:
	add_to_group("office")
	tree_exiting.connect(Audio.stop_music)
	# Phase 10: the interview director and its screens (made in code, same name and order on every peer).
	var iv := Interrogation.new()
	iv.name = "Interrogation"
	add_child(iv)
	var iv_ui := InterviewUI.new()
	iv_ui.name = "InterviewUI"
	add_child(iv_ui)
	# Phase 11: the lab sequence and its screen.
	var lab := ForensicsLab.new()
	lab.name = "ForensicsLab"
	add_child(lab)
	var lab_ui := ForensicsUI.new()
	lab_ui.name = "ForensicsUI"
	add_child(lab_ui)
	# Phase 25: the exam table, the lab comparisons and the records searches.
	var work := Casework.new()
	work.name = "Casework"
	add_child(work)
	var minis := MiniGames.new()  # P33
	minis.name = "MiniGames"
	add_child(minis)
	var gadget_ui := GadgetUI.new()  # P33-23: the TV, the oscilloscope and the face board
	gadget_ui.name = "GadgetUI"
	add_child(gadget_ui)
	var answer_ui := AnswerUI.new()  # P34-01: the three papers on the Supervisor's window
	answer_ui.name = "AnswerUI"
	add_child(answer_ui)
	var exam := ExamUI.new()
	exam.name = "ExamUI"
	add_child(exam)
	# Phase 12: the CCTV review, the evidence locker and their screens.
	var cctv := Cctv.new()
	cctv.name = "Cctv"
	add_child(cctv)
	var cctv_ui := CctvUI.new()
	cctv_ui.name = "CctvUI"
	add_child(cctv_ui)
	# Phase 13: the Records Archive (any role) and its search screen.
	var archive := Archive.new()
	archive.name = "Archive"
	add_child(archive)
	var archive_ui := ArchiveUI.new()
	archive_ui.name = "ArchiveUI"
	add_child(archive_ui)
	# Phase 14: activity telemetry, follow-up leads + request slips, and assists (host logic, same names on every peer).
	var activity := Activity.new()
	activity.name = "Activity"
	add_child(activity)
	var leads := Leads.new()
	leads.name = "Leads"
	add_child(leads)
	var assist := Assist.new()
	assist.name = "Assist"
	add_child(assist)
	var leads_ui := LeadsUI.new()
	leads_ui.name = "LeadsUI"
	add_child(leads_ui)
	var slip := PhoneSlip.new()  # P29-12
	slip.name = "PhoneSlip"
	add_child(slip)
	var book := ManualUI.new()  # P33-03: the Lead's
	book.name = "ManualUI"
	add_child(book)
	var notebook := NotebookUI.new()  # P15-06
	notebook.name = "NotebookUI"
	add_child(notebook)
	var pack := PackUI.new()  # P24-03
	pack.name = "PackUI"
	add_child(pack)
	var tug := Tug.new()  # P24-07
	tug.name = "Tug"
	add_child(tug)
	var comms := Comms.new()  # P17-04/05/06
	comms.name = "Comms"
	add_child(comms)
	comms.flags_changed.connect(hud._refresh_roster)
	var comms_ui := CommsUI.new()
	comms_ui.name = "CommsUI"
	add_child(comms_ui)
	var emotes := Emotes.new()  # P28-03
	emotes.name = "Emotes"
	add_child(emotes)
	var desk_items := DeskItems.new()  # P28-09
	desk_items.name = "DeskItems"
	add_child(desk_items)
	var games := BreakGames.new()  # P18: the Break Room's activities (host logic, same names on every peer)
	games.name = "BreakGames"
	add_child(games)
	var break_ui := BreakUI.new()
	break_ui.name = "BreakUI"
	add_child(break_ui)
	# Phase 19: things that go wrong, the Supervisor's calls and forms, and the office characters.
	var trouble := Interruptions.new()
	trouble.name = "Interruptions"
	add_child(trouble)
	var calls := SupervisorCalls.new()
	calls.name = "SupervisorCalls"
	add_child(calls)
	var staff := OfficeStaff.new()
	staff.name = "OfficeStaff"
	add_child(staff)
	var chase := CatChase.new()  # P19-09
	chase.name = "CatChase"
	add_child(chase)
	var sup_ui := SupervisorUI.new()
	sup_ui.name = "SupervisorUI"
	add_child(sup_ui)
	_build_environment()
	_build_room()
	InvestigationBoard.extra = 0.0
	_build_board_wall()
	growth = OfficeGrowth.new()  # P21-06
	growth.name = "Growth"
	add_child(growth)
	_build_island()
	_build_desks()
	_build_fixtures()
	_build_phase5()
	_build_dressing()
	_build_doors()
	_build_props()
	desk_items.build(self)
	_build_phase19()
	staff.build()
	chase.build()
	_wall_shadows_off(self)  # P6-12
	PerfBudget.apply(self)  # P6-11
	Settings._apply_video()
	Prop.bounds = Vector2(W / 2 - 0.3, D / 2 - 0.3)
	spawner.spawn_function = _spawn_player
	($SheetSpawner as MultiplayerSpawner).spawn_function = func(d: Dictionary) -> Node: return Sheet.make_sheet(d)
	Net.player_added.connect(_on_player_added)
	Net.player_removed.connect(_on_player_removed)
	director.catalog_changed.connect(_refresh_folders)
	director.agency_changed.connect(_refresh_folders)
	director.agency_changed.connect(_refresh_wall)
	director.agency_changed.connect(_grow)
	growth.grew.connect(func(names: Array) -> void:
		await get_tree().create_timer(4.0).timeout
		director.toast.emit("New in the office: %s." % (names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + str(names[-1]))))
	director.claims_changed.connect(_refresh_desks)
	director.roles_changed.connect(_refresh_desks)
	leads.lamps_changed.connect(func() -> void:
		for d: RoleDesk in _desks:
			d.refresh_lamp())
	Net.roster_changed.connect(_refresh_desks)
	var err := Net.start()
	if err != OK:
		Net.leave("Network error: %s" % error_string(err))
		return
	director.setup()
	Audio.start_office()
	_refresh_wall()
	_grow()


func _refresh_folders() -> void:
	for d: CaseDrawer in _drawers:
		d.refresh()


func _refresh_desks() -> void:
	for d: RoleDesk in _desks:
		d.refresh()


func _refresh_wall() -> void:
	## P2-12, P21-01: the last five cases: the team photo, the title, the worst mistake and who was on it.
	var wall: Array = director.agency_public.get("wall", [])
	for i: int in _wall_labels.size():
		var h: Dictionary = wall[i] if i < wall.size() else {}
		var there := not h.is_empty()
		_wall_ribbons[i].visible = there
		_wall_labels[i].text = "#%s  %s%s" % [h["number"], h["title"], "  ★" if h["gold"] else ""] if there else "(your next case)"
		_wall_labels[i].modulate = Palette.COLORS["charcoal"] if there else Color(0.4, 0.4, 0.4)
		_wall_lines[i].text = ("SOLVED. " if h["solved"] else "FAILED. ") + str(h["mistake"]) if there else ""
		_wall_plaques[i].text = "\n".join((h["people"] as Array).slice(0, 4).map(func(p: Dictionary) -> String:
			return "%s, %s" % [p["name"], Titles.title_name(p["title"]) if str(p["title"]) != "" else Roles.display(p["roles"])])) if there else "RESERVED"
		_wall_thumbs[i].texture = null
		if there:
			_wall_ribbons[i].material_override = Palette.mat("plant" if h["solved"] else "red")
			_hang_photo(i, h)
	_rep_label.text = "THE NOBODY AGENCY · REPUTATION: %d" % int(director.agency_public.get("reputation", 0))


func _hang_photo(i: int, h: Dictionary) -> void:
	var tex := await TeamPhoto.take(self, h["people"])
	var now: Array = director.agency_public.get("wall", [])
	if tex and i < now.size() and int(now[i]["id"]) == int(h["id"]):  # another case may have come in meanwhile
		_wall_thumbs[i].texture = tex
		_wall_thumbs[i].pixel_size = 0.72 / tex.get_width()


## P21-06. During a case nothing changes; a player who joins or a host who resumes one gets the office as it was.
func _grow() -> void:
	if Session.state == Session.State.LOBBY or not growth.has_meta(&"looked"):
		growth.refresh(self, director.agency_public)


# --- players -----------------------------------------------------------------

func _spawn_player(peer_id: int) -> Node:
	var p := PLAYER_SCENE.instantiate() as Player
	p.name = str(peer_id)
	var idx := Net.color_index(peer_id)
	p.position = SPAWN_POINTS[idx % SPAWN_POINTS.size()]
	return p


func _on_player_added(peer_id: int) -> void:
	if multiplayer.is_server() and players_root.get_node_or_null(str(peer_id)) == null:
		spawner.spawn(peer_id)


func _on_player_removed(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	for s: Node in get_tree().get_nodes_in_group("seats"):
		(s as Seat).host_vacate(peer_id)
	_drop_at_desk(peer_id)
	var node := players_root.get_node_or_null(str(peer_id))
	if node:
		node.queue_free()


func _drop_at_desk(peer_id: int) -> void:
	## P16-02: whatever a dropped player was carrying. Evidence goes on their own desk so it's there when they return.
	for n: Node in get_tree().get_nodes_in_group("props"):
		var p := n as Prop
		if p.holder_id != peer_id:
			continue
		var held: Array = director.roles.get(peer_id, [])
		if p is Sheet and not held.is_empty():
			var desk := get_node(NodePath(Roles.DESKS[held[0]])) as Node3D
			p.host_place(desk.to_global(Vector3(0.35, 0.79, 0.05)), Vector3.UP, 0.2)
		else:
			p.host_release(Vector3.DOWN, 0.5)


@rpc("authority", "call_local", "reliable")
func show_ping(point: Vector3, color_index: int, who: String) -> void:
	var marker := Node3D.new()
	var arrow := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.18
	cone.bottom_radius = 0.0
	cone.height = 0.4
	arrow.mesh = cone
	var m := StandardMaterial3D.new()
	m.albedo_color = Palette.player_color(color_index)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	arrow.material_override = m
	arrow.position.y = 0.35
	marker.add_child(arrow)
	var label := Label3D.new()
	label.text = who
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = m.albedo_color
	label.pixel_size = 0.004
	label.font_size = 36
	label.outline_size = 10
	label.position.y = 0.75
	marker.add_child(label)
	add_child(marker)
	marker.global_position = point
	var tw := create_tween()
	tw.tween_property(arrow, "position:y", 0.55, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(arrow, "position:y", 0.35, 0.4).set_trans(Tween.TRANS_SINE)
	tw.set_loops(4)
	get_tree().create_timer(3.0).timeout.connect(marker.queue_free)


# --- greybox construction -----------------------------------------------------

func _box(parent: Node, n: String, size: Vector3, pos: Vector3, color: String, solid: bool = true) -> Node3D:
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = Palette.mat(color)
	if not solid:
		mesh.name = n
		mesh.position = pos
		parent.add_child(mesh)
		return mesh
	var body := StaticBody3D.new()
	body.name = n
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.add_child(mesh)
	parent.add_child(body)
	return body


func _label(parent: Node3D, text: String, pos: Vector3, size: int = 64, rot_y: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = Palette.COLORS["charcoal"]
	l.outline_size = 0
	l.position = pos
	l.rotation.y = rot_y
	parent.add_child(l)
	return l


func _build_environment() -> void:
	## P30 (docs/08_Art_Style.md): late-afternoon warmth like the style target. A low golden key light, warm fill so
	## shadows go brown instead of grey, soft contact shadows, and pendant lamps that glow a little.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.30, 0.24)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.91, 0.88)
	env.ambient_light_energy = 0.50
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.ssao_enabled = true  # Forward+ only; soft grounding under desks and in corners
	env.ssao_radius = 1.0
	env.ssao_intensity = 2.0
	env.ssao_light_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.02
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	we.add_to_group("quality_env")  # P17-07
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 38, 0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.86, 0.68)  # low golden sun
	sun.shadow_enabled = true
	sun.shadow_blur = 2.6  # soft edges
	sun.shadow_opacity = 0.7
	# P6-11: the room is 20 x 14 m, so 2 splits over 24 m keep shadows crisp at half the shadow passes.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 24.0
	sun.add_to_group("quality_sun")
	add_child(sun)
	for i: int in 6:
		var lamp := OmniLight3D.new()
		lamp.name = "Lamp%d" % i
		lamp.add_to_group("lamps")  # P5-09: ghosts can flicker these
		lamp.position = Vector3([-6.0, 0.0, 6.0][i % 3], 2.3, -3.0 if i < 3 else 3.0)
		lamp.omni_range = 6.0
		lamp.light_energy = 0.95
		lamp.light_color = Color(1.0, 0.84, 0.64)
		add_child(lamp)
		add_child(pendant(Vector3(lamp.position.x, H - 0.72, lamp.position.z)))
	for i: int in 5:  # P30: ceiling beams between the lamps
		var beam := _mesh_box(Vector3(0.22, 0.16, D), "darkwood", Vector3(-7.6 + i * 3.8, H - 0.08, 0))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)


## P30: a hanging dome lamp with a glowing mouth, its rim at `at`.
static func pendant(at: Vector3) -> Node3D:
	var root := Toon.model("PROP_PendantLamp")
	root.position = at
	var disc := MeshInstance3D.new()
	disc.name = "Glow"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.235
	cm.bottom_radius = 0.235
	cm.height = 0.004
	disc.mesh = cm
	disc.position.y = 0.045
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.88, 0.62)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.78, 0.45)
	m.emission_energy_multiplier = 1.5
	disc.material_override = m
	root.add_child(disc)
	for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


func _build_room() -> void:
	var room := Node3D.new()
	room.name = "Room"
	add_child(room)
	# A thick floor slab so thin, fast things (paper!) can't tunnel through it.
	_box(room, "Floor", Vector3(W + 0.2, 1.0, D + 0.2), Vector3(0, -0.5, 0), "carpet")  # P9-01: ends at the walls' outer face so side-room floors can meet it
	_box(room, "Ceiling", Vector3(W, 0.1, D), Vector3(0, H + 0.05, 0), "ceiling", false)
	# P6-12: two-tone walls like the reference rooms: darker wainscot below 1 m, cream above.
	var walls: Array[Array] = [["WallNorth", Vector3(W, 0, 0.2), Vector3(0, 0, -D / 2)],
			["WallSouth0", Vector3(BREAK_DOOR_X - DOOR_W / 2 + W / 2, 0, 0.2), Vector3((BREAK_DOOR_X - DOOR_W / 2 - W / 2) / 2, 0, D / 2)],
			["WallSouth1", Vector3(W / 2 - BREAK_DOOR_X - DOOR_W / 2, 0, 0.2), Vector3((W / 2 + BREAK_DOOR_X + DOOR_W / 2) / 2, 0, D / 2)]]
	_box(room, "WallSouthLintel", Vector3(DOOR_W, H - DOOR_H, 0.2), Vector3(BREAK_DOOR_X, DOOR_H + (H - DOOR_H) / 2, D / 2), "cream")  # P18: the Break Room door
	# P9-01: the west and east walls are built in pieces around the side-room doorways.
	for side: float in [-1.0, 1.0]:
		var gaps: Array[float] = []
		for r: Array in SIDE_ROOMS:
			if signf(r[3]) == side:
				gaps.append(r[4])
		gaps.sort()
		var from := -D / 2
		var wn := "WallWest" if side < 0 else "WallEast"
		for i: int in gaps.size() + 1:
			var to: float = (gaps[i] - DOOR_W / 2) if i < gaps.size() else D / 2
			walls.append(["%s%d" % [wn, i], Vector3(0.2, 0, to - from), Vector3(side * W / 2, 0, (from + to) / 2)])
			if i < gaps.size():
				_box(room, "%sLintel%d" % [wn, i], Vector3(0.2, H - DOOR_H, DOOR_W), Vector3(side * W / 2, DOOR_H + (H - DOOR_H) / 2, gaps[i]), "cream")
				from = gaps[i] + DOOR_W / 2
	# P10-01: the Interrogation Room's one-way window cuts the upper west wall (it starts right on the wainscot line).
	var gz0 := Interrogation.GLASS_Z - Interrogation.GLASS_W / 2
	var gz1 := Interrogation.GLASS_Z + Interrogation.GLASS_W / 2
	for w: Array in walls:
		var sz: Vector3 = w[1]
		var at: Vector3 = w[2]
		var z0 := at.z - sz.z / 2
		var z1 := at.z + sz.z / 2
		if is_equal_approx(at.x, Interrogation.GLASS_X) and z0 < gz0 and z1 > gz1:
			var gy1 := Interrogation.GLASS_Y1
			_box(room, String(w[0]) + "A", Vector3(sz.x, H - WAINSCOT, gz0 - z0), Vector3(at.x, WAINSCOT + (H - WAINSCOT) / 2, (z0 + gz0) / 2), "cream")
			_box(room, String(w[0]) + "B", Vector3(sz.x, H - WAINSCOT, z1 - gz1), Vector3(at.x, WAINSCOT + (H - WAINSCOT) / 2, (gz1 + z1) / 2), "cream")
			_box(room, String(w[0]) + "Head", Vector3(sz.x, H - gy1, gz1 - gz0), Vector3(at.x, gy1 + (H - gy1) / 2, Interrogation.GLASS_Z), "cream")
		else:
			_box(room, w[0], Vector3(sz.x, H - WAINSCOT, sz.z), at + Vector3(0, WAINSCOT + (H - WAINSCOT) / 2, 0), "cream")
		_box(room, String(w[0]) + "Low", Vector3(sz.x, WAINSCOT, sz.z), at + Vector3(0, WAINSCOT / 2, 0), "wainscot")
	# The room shell never blocks the key light: only furniture, props and people cast shadows.
	for n: Node in room.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Case Wall on the south wall.
	_label(room, "AGENCY CASE WALL", Vector3(0, 2.6, D / 2 - 0.12), 72, PI)
	for i: int in 5:
		var frame := _box(room, "Frame%d" % i, Vector3(0.9, 0.6, 0.04), Vector3(2.8 - i * 1.4, 1.8, D / 2 - 0.12), "wood", false)
		(frame as MeshInstance3D).mesh = null  # A10: the framed model replaces the greybox
		var fm := Toon.model("PROP_CaseFrame", 0.008)
		fm.position = Vector3(0, -0.31, 0.02)
		fm.rotation.y = PI
		frame.add_child(fm)
		var ribbon := _mesh_box(Vector3(0.3, 0.07, 0.01), "plant", Vector3(-0.36, 0.25, -0.045))
		ribbon.rotation.z = 0.7
		frame.add_child(ribbon)
		_wall_ribbons.append(ribbon)
		var l := Label3D.new()
		l.font = Fonts.bold()
		l.font_size = 40
		l.pixel_size = 0.0013
		l.outline_size = 0
		l.width = 560
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.line_spacing = -8
		l.rotation.y = PI
		l.position = Vector3(0, -0.105, -0.035)
		frame.add_child(l)
		_wall_labels.append(l)
		var line := Label3D.new()
		line.font = Fonts.hand()
		line.font_size = 34
		line.pixel_size = 0.0012
		line.outline_size = 0
		line.width = 600
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.line_spacing = -6
		line.modulate = Palette.COLORS["red"]
		line.rotation.y = PI
		line.position = Vector3(0, -0.185, -0.035)
		frame.add_child(line)
		_wall_lines.append(line)
		var brass := _mesh_box(Vector3(0.84, 0.17, 0.012), "gold", Vector3(0, -0.415, 0.012))
		frame.add_child(brass)
		var names := Label3D.new()
		names.font = Fonts.hand()
		names.font_size = 32
		names.pixel_size = 0.0011
		names.line_spacing = -8
		names.outline_size = 0
		names.modulate = Palette.COLORS["black"]
		names.rotation.y = PI
		names.position = Vector3(0, -0.415, 0.004)
		frame.add_child(names)
		_wall_plaques.append(names)
		var spot := RecordSpot.make(Vector3(0, -0.06, -0.02), Vector3(0.94, 0.88, 0.07), i)  # P21-02
		spot.name = "Read"
		frame.add_child(spot)
		var thumb := Sprite3D.new()  # P4-10: board snapshot thumbnail
		thumb.rotation.y = PI
		thumb.position = Vector3(0, 0.105, -0.034)
		thumb.shaded = false
		frame.add_child(thumb)
		_wall_thumbs.append(thumb)
	# P21-02: older cases are in the binder beside the wall.
	var stand := RecordSpot.make(Vector3(-3.95, 0, D / 2 - 0.42), Vector3(0.66, 1.1, 0.46), -1)
	stand.name = "ArchiveBinder"
	(stand.get_child(0) as Node3D).position.y = 0.55
	var binder := Toon.model("PROP_ArchiveBinder")
	stand.add_child(binder)
	stand.rotation.y = PI
	room.add_child(stand)
	_rep_label = Label3D.new()
	_rep_label.font_size = 48
	_rep_label.pixel_size = 0.005
	_rep_label.outline_size = 0
	_rep_label.modulate = Palette.COLORS["charcoal"]
	_rep_label.rotation.y = PI
	_rep_label.position = Vector3(0, 1.14, D / 2 - 0.12)
	room.add_child(_rep_label)


func _build_board_wall() -> void:
	## The Investigation Board covers the north wall (P4 adds pins, string and notes).
	var board := InvestigationBoard.new()
	board.name = "InvestigationBoard"
	board.position = Vector3(-2.0, 1.6, -D / 2 + 0.14)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(InvestigationBoard.W, InvestigationBoard.H, InvestigationBoard.DEPTH)
	col.shape = shape
	board.add_child(col)
	_box(board, "Cork", shape.size, Vector3.ZERO, "cork", false)
	add_child(board)
	board.snapshot_ready.connect(director.host_keep_board)  # P21-01: goes into the case record
	# A07: dark wood frame around the cork.
	var fw := InvestigationBoard.W
	var fh := InvestigationBoard.H
	for f: Array in [[Vector3(fw + 0.24, 0.12, 0.1), Vector3(0, fh / 2 + 0.06, 0.02)], [Vector3(fw + 0.24, 0.12, 0.1), Vector3(0, -fh / 2 - 0.06, 0.02)],
			[Vector3(0.12, fh, 0.1), Vector3(-fw / 2 - 0.06, 0, 0.02)], [Vector3(0.12, fh, 0.1), Vector3(fw / 2 + 0.06, 0, 0.02)]]:
		var fr := _box(board, "Frame", f[0], f[1], "darkwood", false)
		Toon.outline(fr as MeshInstance3D, 0.01)
		if (f[1] as Vector3).x < 0.0:
			fr.name = "FrameWest"  # P21-06: makes way for a bigger board
	_box(board, "TimeRuler", Vector3(3.0, 0.06, 0.02), Vector3(3.33, -0.95, 0.05), "offwhite", false)
	BoardDressing.build(board, director, Vector3(-8.3, 0.0, -D / 2 + 0.35), 0.0)  # P6-13


func _build_island() -> void:
	var island := _box(self, "CentralIsland", Vector3(3.0, 0.95, 1.4), Vector3(0, 0.475, 0), "wood")
	_swap_visual(island, "PROP_Island", Vector3(0, -0.475, 0))
	# P18-13, P32-02: six drawers, one per difficulty tier, with the folders inside: A to C on top, D to F below.
	for i: int in CaseTiers.count():
		var d := CaseDrawer.make(i, CaseDrawer.place(i, 0.475))
		island.add_child(d)
		_drawers.append(d)
		if i >= CaseDrawer.COLUMNS:
			d.partner = _drawers[i - CaseDrawer.COLUMNS]
			d.partner.partner = d
	_label(island, "CASE FILES", Vector3(0, 0.0, -0.676), 28, PI)
	# A03: the angled "OPEN CASES" sign and the label maker that caused all this.
	var sign := Node3D.new()
	sign.name = "OpenCasesSign"
	sign.position = Vector3(1.25, 0.6, 0.45)
	sign.rotation = Vector3(-0.35, -0.3, 0)
	sign.add_child(_mesh_box(Vector3(0.5, 0.22, 0.03), "darkwood", Vector3(0, 0, 0)))
	sign.add_child(_mesh_box(Vector3(0.04, 0.24, 0.04), "darkwood", Vector3(0, -0.12, -0.05)))
	var st := Label3D.new()
	st.text = "OPEN CASES ↓"
	st.font_size = 34
	st.pixel_size = 0.0022
	st.modulate = Palette.COLORS["gold"]
	st.outline_size = 0
	st.position = Vector3(0, 0, 0.017)
	sign.add_child(st)
	island.add_child(sign)
	var lm := Toon.model("PROP_LabelMaker")
	lm.position = Vector3(-1.3, 0.475, 0.5)
	lm.rotation.y = 0.5
	island.add_child(lm)


func _build_desks() -> void:
	# P18-12/P18-14: every role sits next to its own room. The Lead works at the island ("LeadDesk" is only the
	# things on top of it, at the same height as a desk top), and the fifth desk waits for a future role.
	var desks: Array[Dictionary] = [
		{"id": "LeadDesk", "label": "LEAD INVESTIGATOR", "pos": Vector3(0, 0.17, -0.1), "color": "mustard", "role": Roles.LEAD},
		{"id": "ForensicBench", "label": "FORENSICS LAB", "pos": Vector3(-6.0, 0, 2.5), "color": "mint", "role": Roles.FORENSIC},
		{"id": "IntelDesk", "label": "INTELLIGENCE", "pos": Vector3(6.0, 0, -2.2), "color": "blue", "role": Roles.INTEL},
		{"id": "FieldDesk", "label": "FIELD OFFICE", "pos": Vector3(-6.0, 0, -2.2), "color": "coral", "role": Roles.FIELD},
		{"id": "OpenDesk", "label": "YOUR NAME HERE", "pos": Vector3(6.0, 0, 2.5), "color": "khaki", "role": ""},
	]
	for d: Dictionary in desks:
		var root := Node3D.new()
		root.name = d["id"]
		root.position = d["pos"]
		add_child(root)
		if d["role"] != Roles.LEAD:
			var top := _box(root, "Top", Vector3(1.6, 0.06, 0.8), Vector3(0, 0.75, 0), "wood")
			var base := _box(root, "Base", Vector3(1.5, 0.7, 0.7), Vector3(0, 0.37, -0.05), d["color"])
			_swap_visual(top, "PROP_Desk", Vector3(0, -0.75, 0))
			_swap_visual(base, "", Vector3.ZERO)
			if d["role"] != "":  # P24-03: every department has its own label printer (the Lead's is on the island)
				var maker := Toon.model("PROP_LabelMaker")
				maker.position = Vector3(-0.42, 0.78, 0.06) if d["role"] != Roles.FIELD else Vector3(-0.4, 0.78, -0.25)  # behind the face board
				maker.rotation.y = 0.35
				root.add_child(maker)
			_add_chair(root, "Chair", Vector3(0, 0, 0.75), PI)
			root.add_child(_mesh_box(Vector3(1.6, 0.04, 0.012), d["color"], Vector3(0, 0.755, 0.405)))
		# Desk clutter (the strip above is the role colour accent from the concept art).
		var kb := Toon.model("PROP_Keyboard", 0.006)
		kb.position = Vector3(0, 0.78, 0.12)
		root.add_child(kb)
		var lamp := Toon.model("PROP_DeskLamp")
		lamp.position = Vector3(-0.6, 0.78, -0.15)
		lamp.rotation.y = PI - 0.5
		root.add_child(lamp)
		var glow := OmniLight3D.new()
		glow.name = "DeskLampLight"
		glow.light_color = Color(1.0, 0.85, 0.6)
		glow.light_energy = 0.7
		glow.omni_range = 1.6
		glow.position = Vector3(-0.45, 1.05, 0.0)
		root.add_child(glow)
		var plant := Toon.model("PROP_PlantSad" if d["role"] == Roles.FIELD else "PROP_PlantSucculent")
		plant.position = {Roles.FIELD: Vector3(0.66, 0.78, -0.24), Roles.FORENSIC: Vector3(0.73, 0.78, -0.32), Roles.INTEL: Vector3(0.7, 0.78, -0.3)}.get(d["role"], Vector3(0.66, 0.78, 0.26))
		root.add_child(plant)
		for m: Array in DESK_THINGS.get(d["role"], []):
			var thing: Node3D
			if m.size() > 3:
				thing = Gadget.make(m[3], m[0], m[4], m[2])
				if m[3] == "microscope":  # P33-24: with its slides
					var slides := Toon.model("PROP_SlideCase")
					slides.position = Vector3(-0.27, 0, 0.06)
					slides.rotation.y = 0.18
					thing.add_child(slides)
					(thing as Gadget).also(Vector3(0.26, 0.17, 0.2), slides.position + Vector3(0, 0, -0.02), 0.18)
			else:
				thing = Toon.model(m[0])
				thing.rotation.y = m[2]
			thing.position = m[1]
			root.add_child(thing)
		var monitor: StaticBody3D
		if d["role"] == "":
			monitor = StaticBody3D.new()  # P18-14: nobody's computer yet, so it's switched off
		else:
			var rd := RoleDesk.new()
			rd.role = d["role"]
			_desks.append(rd)
			monitor = rd
		monitor.name = "Computer"
		monitor.position = Vector3(0, 1.0, -0.15)
		var mcol := CollisionShape3D.new()
		var msh := BoxShape3D.new()
		msh.size = Vector3(0.56, 0.46, 0.36)
		mcol.shape = msh
		mcol.position.y = 0.01
		monitor.add_child(mcol)
		var mvis := Toon.model("PROP_CRTMonitor")  # P29-04: a deep old CRT, set back so its rear stays on the desk
		mvis.position = Vector3(0, -0.22, 0.0)
		monitor.add_child(mvis)
		monitor.add_child(_desktop_picture(Palette.COLORS[d["color"]] as Color, d["role"] != ""))
		root.add_child(monitor)
		# Name plate on the desk (the desk model is open at the front, so the role name sits on the top).
		var plate := _mesh_box(Vector3(0.42, 0.07, 0.03), "darkwood", Vector3(-0.3, 0.815, 0.3))
		plate.name = "RolePlate"  # P28-09: makes way for the nameplate of whoever claims the desk
		plate.rotation.x = -0.4
		root.add_child(plate)
		var pl := Label3D.new()
		pl.text = d["label"]
		pl.font_size = 24
		pl.pixel_size = 0.0014
		pl.modulate = Palette.COLORS["gold"]
		pl.outline_size = 0
		pl.position = Vector3(0, 0, 0.017)
		plate.add_child(pl)
	var cart := Gadget.make("tv", "PROP_TVCart", Vector3(0.62, 1.2, 0.48), 0.35)  # P33-17: Field's tapes, clear of where the cat jumps down
	cart.position = Vector3(-8.15, 0, -2.9)
	add_child(cart)
	var bench := Gadget.make("chem", "PROP_ChemBench", Vector3(1.6, 1.42, 0.62), PI / 2)  # P33-25: against the wall by the Forensics desk
	bench.position = Vector3(-W / 2 + 0.42, 0, 0.68)
	add_child(bench)
	# P33-26: Field's map of the city, and Intelligence's files by the CCTV room.
	var city := Gadget.make("map", "PROP_CityMap", MAP_SIZE, 0.0)
	(city.get_child(1) as Node3D).scale = Vector3.ONE * 1.7
	city.add_child(_mesh_box(Vector3(1.03, 0.76, 0.02), "darkwood", Vector3(0, 0.34, -0.024)))
	city.position = Vector3(-W / 2 + 0.135, 1.3, -0.85)
	city.rotation.y = PI / 2
	add_child(city)
	var files := Gadget.make("files", "PROP_FilingCabinet", Vector3(0.5, 1.3, 0.6), 0.0)
	files.position = Vector3(W / 2 - 0.42, 0, -1.15)
	files.rotation.y = -PI / 2
	add_child(files)
	_build_lunch_placard()


## P29-04: the idle picture on a station computer: a tiny desktop in the role's colour, or a dead screen.
func _desktop_picture(color: Color, on: bool) -> MeshInstance3D:
	var img := Image.create(56, 40, false, Image.FORMAT_RGB8)
	img.fill(color.lerp(Color(0.16, 0.30, 0.42), 0.35) if on else Color(0.05, 0.06, 0.07))
	if on:
		img.fill_rect(Rect2i(0, 36, 56, 4), RetroScreen.BLUE)
		img.fill_rect(Rect2i(0, 36, 11, 4), RetroScreen.GREEN)
		img.fill_rect(Rect2i(49, 37, 5, 2), Color(0.8, 0.88, 1.0))
		for i: int in 3:  # icons, then an open window with a few lines in it
			img.fill_rect(Rect2i(3, 3 + i * 9, 5, 5), [Color(0.98, 0.85, 0.45), Color(0.93, 0.93, 0.95), Color(0.62, 0.86, 0.96)][i])
		img.fill_rect(Rect2i(15, 6, 34, 25), RetroScreen.CREAM)
		img.fill_rect(Rect2i(15, 6, 34, 4), RetroScreen.BLUE)
		img.fill_rect(Rect2i(46, 7, 2, 2), Color(0.9, 0.3, 0.2))
		for i: int in 4:
			img.fill_rect(Rect2i(18, 13 + i * 4, [24, 17, 27, 12][i], 1), Color(0.45, 0.45, 0.5))
	var screen := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.4, 0.272)
	screen.mesh = quad
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = ImageTexture.create_from_image(img)
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sm.albedo_color = Color(0.92, 0.92, 0.92)
	screen.material_override = sm
	screen.position = Vector3(0, -0.22 + 0.272, 0.184)
	return screen


## P18-14: the fifth desk is kept free for a fifth player.
func _build_lunch_placard() -> void:
	var f := _fixture("LunchPlacard", "placard", "Read the", ["OUT FOR LUNCH. Back in 5 minutes. (Dated 1994.)", "On the back: 'Desk reserved for detective number five.'", "{name} considers the sandwich. {name} reconsiders."],
		Vector3(6.32, 0.78, 2.42), Vector3(0.46, 0.27, 0.24), "mustard", "res://assets/models/props/PROP_LunchPlacard.glb", 1.0)
	var l := Label3D.new()
	l.text = "OUT FOR\nLUNCH"
	l.font_size = 64
	l.pixel_size = 0.001
	l.modulate = Palette.COLORS["red"]
	l.outline_size = 0
	l.position = Vector3(-0.055, 0.15, 0.029)
	l.rotation.x = -atan2(0.082, 0.27)
	f.add_child(l)


func _add_box_shape(body: StaticBody3D, size: Vector3, color: String) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = Palette.mat(color)
	body.add_child(mesh)


func _add_chair(parent: Node3D, n: String, pos: Vector3, rot_y: float, model: String = "PROP_OfficeChair", up: float = 0.0) -> void:
	var chair := Seat.new()
	chair.name = n
	chair.display_name = "office chair" if model == "PROP_OfficeChair" else "stool"
	chair.position = pos
	chair.rotation.y = rot_y
	var seat_shape := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.5, 0.5 + up, 0.5)
	seat_shape.shape = sh
	seat_shape.position.y = sh.size.y / 2
	chair.add_child(seat_shape)
	chair.add_child(Toon.model(model))
	var sp := Marker3D.new()
	sp.name = "SeatPoint"
	sp.position = Vector3(0, 0.05 + up, 0.05)
	sp.rotation.y = PI  # sit facing away from the backrest
	chair.add_child(sp)
	parent.add_child(chair)


func _fixture(n: String, label: String, verb: String, lines: Array[String], pos: Vector3, size: Vector3, color: String, model: String = "", model_scale: float = 1.6, rot_y: float = 0.0) -> Fixture:
	var f := Fixture.new()
	f.name = n
	f.display_name = label
	f.verb = verb
	f.lines = PackedStringArray(lines)
	f.position = pos
	if model.is_empty():
		_add_box_shape(f, size, color)
	else:
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		col.shape = sh
		col.position.y = size.y / 2
		f.add_child(col)
		var vis := (load(model) as PackedScene).instantiate() as Node3D
		vis.scale = Vector3.ONE * model_scale
		Toon.apply(vis, 0.012)
		f.add_child(vis)
	f.rotation.y = rot_y
	add_child(f)
	return f


func _build_fixtures() -> void:
	_fixture("Printer", "printer", "Use", ["The printer prints a cover page: 'WHY ARE YOU LIKE THIS'", "PC LOAD LETTER", "{name} prints a picture of a cat."],
		Vector3(5.0, 0.0, -6.3), Vector3(0.8, 1.0, 0.7), "offwhite", "res://assets/models/props/PROP_Printer.glb", 1.0)
	_fixture("CoffeeMachine", "coffee machine", "Brew", ["{name} makes coffee. It is 40% coffee.", "The machine hisses menacingly.", "Decaf? In THIS economy?"],
		Vector3(-9.4, 0.0, 6.2), Vector3(0.6, 1.3, 0.5), "charcoal", "res://assets/models/props/PROP_CoffeeMachine.glb", 1.0, PI / 2)
	_fixture("Telephone", "telephone", "Pick up", ["Dial tone. Then distant kazoo music.", "'Is your refrigerator running?' Click.", "{name} orders 14 pizzas. To the wrong office."],
		Vector3(-5.5, 0.78, 2.3), Vector3(0.3, 0.15, 0.3), "charcoal", "res://assets/models/props/PROP_DeskPhone.glb")
	var plant := Toon.model("PROP_PlantFloor")  # P31-12: where the wardrobe stood before it moved to the Break Room
	plant.position = Vector3(-9.4, 0, -6.0)
	add_child(plant)
	var sup := SupervisorRoom.new()  # P18-16: his glass office in the north-east corner
	sup.name = "SupervisorRoom"
	sup.position = Vector3(W / 2 - 1.5, 0, -D / 2 + 1.5)
	add_child(sup)
	_fixture("SupervisorDoor", "Supervisor's door", "Knock on", ["INTERCOM: 'Go away, I'm in a meeting.'", "INTERCOM: 'Is it lunch? No? Then go away.'", "INTERCOM: 'Paper doesn't grow on trees.'"],
		Vector3(W / 2 - 2.2, 0.0, -D / 2 + 3.05), Vector3(1.0, 2.1, 0.1), "wood", "res://assets/models/props/PROP_Door.glb", 1.0)
	_fixture("WaterCooler", "water cooler", "Gossip at", ["{name} hears that Dave is 'a lot'.", "Glug. Glug. Gossip."],
		Vector3(9.4, 0.0, 6.2), Vector3(0.4, 1.45, 0.4), "blue", "res://assets/models/props/PROP_WaterCooler.glb", 1.0, -PI / 2)


func _build_phase5() -> void:
	## P5-04/P5-06: the fire-drill assembly point by the exit, and the Supervisor's intercom speaker.
	var ap := Distractions.ASSEMBLY_POINT
	var marker := MeshInstance3D.new()
	marker.name = "AssemblyPoint"
	var disc := CylinderMesh.new()
	disc.top_radius = Distractions.ASSEMBLY_RADIUS
	disc.bottom_radius = Distractions.ASSEMBLY_RADIUS
	disc.height = 0.01
	marker.mesh = disc
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.75, 0.3, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = m
	marker.position = ap + Vector3(0, 0.012, 0)
	add_child(marker)
	var tag := Label3D.new()
	tag.text = "FIRE ASSEMBLY POINT"
	tag.font_size = 72
	tag.pixel_size = 0.004
	tag.modulate = Color(1, 1, 1)
	tag.outline_size = 12
	tag.rotation_degrees = Vector3(-90, 0, 0)
	tag.position = ap + Vector3(0, 0.03, 0)
	add_child(tag)
	var exit_sign := _mesh_box(Vector3(0.6, 0.22, 0.04), "charcoal", Vector3(ap.x, 2.45, D / 2 - 0.05))
	exit_sign.name = "ExitSign"
	add_child(exit_sign)
	var exit_text := Label3D.new()
	exit_text.text = "EXIT"
	exit_text.add_to_group("glows")  # P19-05: still lit in a power cut
	exit_text.font_size = 96
	exit_text.pixel_size = 0.0025
	exit_text.modulate = Color(0.3, 1.0, 0.4)
	exit_text.position = Vector3(ap.x, 2.45, D / 2 - 0.08)
	exit_text.rotation_degrees = Vector3(0, 180, 0)
	add_child(exit_text)
	var speaker := _mesh_box(Vector3(0.45, 0.3, 0.12), "charcoal")
	var speaker_root := Node3D.new()
	speaker_root.name = "IntercomSpeaker"
	speaker_root.position = Vector3(0, H - 0.35, -D / 2 + 0.08)
	speaker_root.add_child(speaker)
	var grille := _mesh_box(Vector3(0.36, 0.2, 0.01), "offwhite", Vector3(0, 0, 0.065))
	speaker_root.add_child(grille)
	add_child(speaker_root)
	_label(speaker_root, "SUPERVISOR", Vector3(0, -0.25, 0.07), 28)


## P19: the front desk (Dolores, the form tray, the visitor's envelope), the intercom on the island and the out tray.
func _build_phase19() -> void:
	var desk := _fixture("FrontDesk", "front desk", "Ring at", [], Vector3(4.1, 0, 5.35), Vector3(1.7, 1.1, 0.72), "wood", "res://assets/models/props/PROP_FrontDesk.glb", 1.0, PI)
	var sign := Label3D.new()
	sign.text = "R E C E P T I O N"
	sign.font_size = 44
	sign.pixel_size = 0.0022
	sign.modulate = Palette.COLORS["cream"]
	sign.outline_size = 0
	sign.position = Vector3(0, 0.92, 0.316)  # on the coral band
	desk.add_child(sign)
	_fixture("FormTray", "form tray", "Rummage in", ["{name} finds a form requesting more forms.", "Form 12: 'Reason for filling in this form'. Blank since 1998.", "{name} finds a sandwich receipt. It has been approved."],
		Vector3(3.52, 1.101, 5.13), Vector3(0.36, 0.24, 0.26), "charcoal", "res://assets/models/props/PROP_WireBasket.glb", 1.0, PI)
	var call := _fixture("Intercom", "intercom", "Buzz the", ["INTERCOM: 'This is a recording. Beep.'", "INTERCOM: 'If you're lost, so am I.'", "INTERCOM: 'Stop pressing that.'"],
		Vector3(-1.12, 0.951, 0.02), Vector3(0.32, 0.36, 0.24), "charcoal", "res://assets/models/props/PROP_BossIntercom.glb", 1.0, 0.25)
	_tape(call, "BOSS LINE", Vector3(0, 0.02, 0.125), 0.0)
	# The out tray catches what the printer throws, until somebody runs into it (Interruptions).
	var top := Interruptions.TRAY
	var size := Interruptions.TRAY_SIZE
	var tray := _box(self, "OutTray", Vector3(size.x, 0.04, size.y), top - Vector3(0, 0.02, 0), "wood")
	for side: float in [-1.0, 1.0]:
		_box(tray, "RimX", Vector3(0.025, 0.09, size.y + 0.02), Vector3(side * (size.x / 2 + 0.0125), 0.03, 0), "charcoal")
		tray.add_child(_mesh_box(Vector3(0.05, top.y - 0.045, 0.05), "charcoal", Vector3(side * (size.x / 2 - 0.05), -(top.y - 0.045) / 2 - 0.021, 0.27)))
		tray.add_child(_mesh_box(Vector3(0.05, top.y - 0.045, 0.05), "charcoal", Vector3(side * (size.x / 2 - 0.05), -(top.y - 0.045) / 2 - 0.021, -0.27)))
	_box(tray, "RimZ", Vector3(size.x, 0.09, 0.025), Vector3(0, 0.03, size.y / 2 + 0.0125), "charcoal")
	_tape(tray, "OUT (DO NOT RUN)", Vector3(0, 0.035, size.y / 2 + 0.028), 0.0)
	var box := BoxShape3D.new()
	box.size = Vector3(0.46, 0.31, 0.36)
	var art := Toon.model("PROP_Parcel")
	art.position.y = -0.155
	var parcel := Prop.make("Parcel", "parcel", box, art, 1.2)
	parcel.position = Interruptions.PARCEL_HOME
	parcel.rest_height = 0.16
	get_node("Props").add_child(parcel)


func _build_dressing() -> void:
	## P6-06: set dressing from the concept art: logo wall, filing cabinets, plants, a waiting area,
	## motivational posters, the wall countdown clock, baseboards, and the label maker's handiwork.
	var dress := Node3D.new()
	dress.name = "Dressing"
	add_child(dress)
	# Baseboards.
	for b: Array in [[Vector3(W, 0.1, 0.03), Vector3(0, 0.05, -D / 2 + 0.115)],
			[Vector3(BREAK_DOOR_X - DOOR_W / 2 - 0.08 + W / 2, 0.1, 0.03), Vector3((BREAK_DOOR_X - DOOR_W / 2 - 0.08 - W / 2) / 2, 0.05, D / 2 - 0.115)],
			[Vector3(W / 2 - BREAK_DOOR_X - DOOR_W / 2 - 0.08, 0.1, 0.03), Vector3((W / 2 + BREAK_DOOR_X + DOOR_W / 2 + 0.08) / 2, 0.05, D / 2 - 0.115)]]:
		dress.add_child(_mesh_box(b[0], "darkwood", b[1]))
	for side: float in [-1.0, 1.0]:  # west and east, broken at the side-room doorways (P9-01)
		var cuts: Array[float] = []
		for r: Array in SIDE_ROOMS:
			if signf(r[3]) == side:
				cuts.append(r[4])
		cuts.sort()
		var from := -D / 2
		for i: int in cuts.size() + 1:
			var to: float = (cuts[i] - DOOR_W / 2 - 0.08) if i < cuts.size() else D / 2
			dress.add_child(_mesh_box(Vector3(0.03, 0.1, to - from), "darkwood", Vector3(side * (W / 2 - 0.115), 0.05, (from + to) / 2)))
			if i < cuts.size():
				from = cuts[i] + DOOR_W / 2 + 0.08
	# A02 logo wall on the east wall, between the CCTV and Archive doors.
	var logo := Node3D.new()
	logo.name = "LogoWall"
	logo.position = Vector3(W / 2 - 0.11, 0, 0.8)
	logo.rotation.y = -PI / 2
	dress.add_child(logo)
	logo.add_child(_mesh_box(Vector3(1.62, 2.06, 0.04), "darkwood", Vector3(0, 1.62, 0)))
	var poster := MeshInstance3D.new()  # P30: the NOBODY AGENCY poster from the style target
	var pq := QuadMesh.new()
	pq.size = Vector2(1.5, 1.934)
	poster.mesh = pq
	var pmat := StandardMaterial3D.new()
	pmat.albedo_texture = load("res://assets/textures/poster_nobody.png") as Texture2D
	Toon.toonify(pmat)
	poster.material_override = pmat
	poster.position = Vector3(0, 1.62, 0.022)
	logo.add_child(poster)
	for x: float in [-1.25, 1.25]:
		var crest := Toon.model("PROP_BadgeCrest")
		crest.position = Vector3(x, 1.55, 0.02)
		logo.add_child(crest)
	var motto := Label3D.new()
	motto.text = "Nobody knows the answer. Yet."
	motto.font_size = 48
	motto.pixel_size = 0.003
	motto.modulate = Palette.COLORS["darkwood"]
	motto.outline_size = 0
	motto.position = Vector3(0, 0.44, 0.03)
	logo.add_child(motto)
	# A14 filing cabinets between the board and the printer, A11 countdown clock above them.
	for x: float in [3.5, 4.05]:
		var fc := _box(dress, "FilingCabinet", Vector3(0.5, 1.3, 0.6), Vector3(x, 0.65, -D / 2 + 0.42), "steel")
		_swap_visual(fc, "PROP_FilingCabinet", Vector3(0, -0.65, 0))
	var clock := Toon.model("PROP_WallClockLED")
	clock.position = Vector3(3.8, 2.2, -D / 2 + 0.14)
	dress.add_child(clock)
	_clock_label = Label3D.new()
	_clock_label.text = "--:--"
	_clock_label.font_size = 120
	_clock_label.pixel_size = 0.0035
	_clock_label.modulate = Color(1.0, 0.15, 0.1)
	_clock_label.outline_size = 0
	_clock_label.shaded = false
	_clock_label.position = Vector3(3.8, 2.33, -D / 2 + 0.192)
	dress.add_child(_clock_label)
	# A16 plants.
	for spot: Vector3 in [Vector3(-9.4, 0, 2.06), Vector3(9.3, 0, 4.95), Vector3(9.5, 0, -0.5), Vector3(-9.5, 0, -2.1), Vector3(9.5, 0, 2.65)]:  # P10: the NW plant moved under "HANG IN THERE"
		var plant := _box(dress, "FloorPlant", Vector3(0.45, 1.2, 0.45), spot + Vector3(0, 0.6, 0), "plant")
		_swap_visual(plant, "PROP_PlantFloor", Vector3(0, -0.6, 0), randf() * TAU)
	# A15: the waiting area's armchairs moved into the Break Room (P18-09); its door is here now.
	# Motivational posters (comedic details).
	var posters: Array[Array] = [
		["TEAMWORK", "Because Nobody\ncan do it alone.", "blue", Vector3(-W / 2 + 0.11, 1.7, -2.1), PI / 2],
		["HANG IN THERE", "(the plant\ndid not)", "mint", Vector3(-W / 2 + 0.11, 1.7, 2.08), PI / 2],
		["EVIDENCE", "There is no 'I' in\nevidence. There are two.", "coral", Vector3(-5.0, 1.75, D / 2 - 0.11), PI],
		["SYNERGY", "We don't know\nwhat it means either.", "mustard", Vector3(5.0, 1.75, D / 2 - 0.11), PI],
	]
	for po: Array in posters:
		var root := Node3D.new()
		root.position = po[3]
		root.rotation.y = po[4]
		dress.add_child(root)
		root.add_child(_mesh_box(Vector3(0.8, 1.05, 0.02), "darkwood", Vector3.ZERO))
		root.add_child(_mesh_box(Vector3(0.7, 0.95, 0.01), po[2], Vector3(0, 0, 0.012)))
		for t: Array in [[po[0], 36, Vector3(0, -0.15, 0.02)], [po[1], 20, Vector3(0, -0.32, 0.02)]]:
			var l := Label3D.new()
			l.text = t[0]
			l.font_size = t[1]
			l.pixel_size = 0.0025
			l.modulate = Palette.COLORS["cream"] if t[1] == 36 else Palette.COLORS["charcoal"]
			l.outline_size = 0
			l.position = t[2]
			root.add_child(l)
		root.add_child(_mesh_box(Vector3(0.4, 0.34, 0.012), "cream", Vector3(0, 0.22, 0.014)))  # the "photo"
	# Label maker chaos: someone labelled everything.
	for tape: Array in [
		["PRINTER (HAUNTED?)", Vector3(5.0, 0.98, -5.94), 0.0],
		["WATER", Vector3(9.19, 1.0, 6.2), -PI / 2],
		["ISLAND (NOT A REAL ISLAND)", Vector3(-1.505, 0.78, 0.0), -PI / 2],
		["LAB (NOT A KITCHEN)", Vector3(-W / 2 + 0.115, 1.62, 0.68), PI / 2],
		["DOOR", Vector3(-W / 2 + 0.2, 1.1, 3.2), PI / 2],
		["WALL", Vector3(W / 2 - 0.11, 0.4, 2.2), -PI / 2],
		["FLOOR", Vector3(0.0, 0.006, 1.2), 0.0],
		["CLOCK", Vector3(3.8, 2.05, -D / 2 + 0.2), 0.0],
	]:
		_tape(dress, tape[0], tape[1], tape[2], tape[0] == "FLOOR")


func _tape(parent: Node3D, text: String, pos: Vector3, rot_y: float, on_floor: bool = false) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation = Vector3(-PI / 2 if on_floor else 0.0, rot_y, 0)
	parent.add_child(root)
	var l := Label3D.new()
	l.text = text
	l.font_size = 22
	l.pixel_size = 0.0018
	l.modulate = Palette.COLORS["black"]
	l.outline_size = 0
	l.position.z = 0.004
	root.add_child(l)
	var w := 0.018 * text.length() + 0.04
	root.add_child(_mesh_box(Vector3(w, 0.05, 0.004), "offwhite", Vector3.ZERO))


func _process(_delta: float) -> void:
	if _clock_label == null:
		return
	if Session.state == Session.State.INVESTIGATION:
		var left := int(director.time_left())
		_clock_label.text = "%02d:%02d" % [left / 60, left % 60]
	else:
		_clock_label.text = "--:--" if (Time.get_ticks_msec() / 600) % 2 == 0 else "  :  "


func _build_doors() -> void:
	## P9-01: the side doors open into real rooms (SideRoom). Lobby: anyone can look around; during a case
	## only the rooms the case lists open, and the rest keep their locked-door jokes.
	Prop.extra_areas.clear()
	for r: Array in SIDE_ROOMS:
		var side: float = r[3]
		var room := SideRoom.create(r[0], r[1], r[2], PackedStringArray([r[5], "A sticky note: 'This room opens during cases that need it.'"]))
		room.position = Vector3(side * W / 2, 0, r[4])
		room.rotation.y = 0.0 if side > 0 else PI
		add_child(room)
		Prop.extra_areas.append(room.global_bounds())
	var br := BreakRoom.make()  # P18: behind the south wall, so its frame is turned a quarter
	br.position = Vector3(BREAK_DOOR_X, 0, D / 2)
	br.rotation.y = -PI / 2
	add_child(br)
	Prop.extra_areas.append(br.global_bounds())
	_build_observation_window()


func _build_observation_window() -> void:
	## P10-01/P10-04: one-way window between the office and Interrogation Room B. From the room it's a mirror;
	## from the office it's dark tinted glass you can watch through, and tap (GlassWindow) to warn the interviewer.
	var gw := GlassWindow.new()
	gw.name = "ObservationWindow"
	gw.position = Vector3(Interrogation.GLASS_X, Interrogation.GLASS_Y0, Interrogation.GLASS_Z)
	add_child(gw)
	# P26-03: a tall stool, so the Lead can sit and watch
	_add_chair(self, "WatchStool", Vector3(Interrogation.GLASS_X + 0.75, 0, Interrogation.GLASS_Z + 0.35), -PI / 2, "PROP_WatchStool", 0.27)


func _build_props() -> void:
	var root := Node3D.new()
	root.name = "Props"
	add_child(root)
	var mug_scene := load("res://assets/models/props/PROP_Mug.glb") as PackedScene
	var specs: Array[Array] = [
		["Mug1", "coffee mug", Vector3(-6.4, 0.82, 2.4), "mug"],
		["Mug2", "coffee mug", Vector3(5.75, 0.82, 2.75), "mug"],
		["Mug3", "coffee mug", Vector3(5.55, 0.82, 2.7), "mug"],
		["Stapler", "stapler", Vector3(-6.4, 0.82, -2.1), "stapler"],
		["Duck", "rubber duck", Vector3(0.35, 1.0, 0.6), "duck"],
		["PaperBall1", "paper ball", Vector3(5.7, 0.82, -2.1), "paper"],
		["PaperBall2", "paper ball", Vector3(-0.8, 1.0, -0.2), "paper"],
	]
	for s: Array in specs:
		var visual: Node3D
		var shape: Shape3D
		var mass := 0.3
		match s[3]:
			"mug":
				visual = mug_scene.instantiate() as Node3D
				Toon.apply(visual, 0.006)
				var cs := CylinderShape3D.new()
				cs.radius = 0.05
				cs.height = 0.1
				shape = cs
				visual.position.y = -0.05
			"stapler":
				visual = Toon.model("PROP_Stapler", 0.006)
				visual.position.y = -0.025
				var bs := BoxShape3D.new()
				bs.size = Vector3(0.06, 0.05, 0.18)
				shape = bs
				mass = 0.5
			"duck":
				visual = Toon.model("PROP_RubberDuck", 0.008)
				visual.position.y = -0.1
				visual.rotation.y = PI
				var ss := SphereShape3D.new()
				ss.radius = 0.1
				shape = ss
				mass = 0.15
			_:
				visual = Toon.model("PROP_PaperBall", 0.006)
				visual.position.y = -0.055
				var ps := SphereShape3D.new()
				ps.radius = 0.06
				shape = ps
				mass = 0.05
		var p := Prop.make(s[0], s[1], shape, visual, mass)
		p.position = s[2]
		root.add_child(p)


## P6-02: keep a greybox body's collision, but replace its box mesh with a toon-shaded model ("" = hide it).
func _swap_visual(body: Node3D, prop: String, offset: Vector3, rot_y: float = 0.0) -> void:
	for c: Node in body.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	if prop.is_empty():
		return
	var vis := Toon.model(prop)
	vis.position = offset
	vis.rotation.y = rot_y
	body.add_child(vis)


## P6-12: the key light shines through the room shell, so wall-mounted things (posters, frames, clock, signs)
## and the supervisor's glass and blinds would throw stray shadow slabs across the carpet. Only things standing
## on the floor cast shadows.
func _wall_shadows_off(n: Node) -> void:
	if n is Player:
		return
	var mi := n as MeshInstance3D
	if mi and mi.mesh:
		var box := mi.global_transform * mi.get_aabb()
		var mat := mi.material_override as BaseMaterial3D
		if box.position.y > 1.1 or String(mi.name).begins_with("Sup") or (mat and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c: Node in n.get_children():
		_wall_shadows_off(c)


func _mesh_box(size: Vector3, color: String, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.position = pos
	m.material_override = Palette.mat(color)
	return m


func _mesh_sphere(r: float, color: String, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2
	sm.radial_segments = 10
	sm.rings = 6
	m.mesh = sm
	m.position = pos
	m.material_override = Palette.mat(color)
	return m
