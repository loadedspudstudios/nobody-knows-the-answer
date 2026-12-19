extends Node3D
## P1-04: greybox office at final dimensions (14 m x 10 m), built in code so it is easy to iterate.
## The office is the lobby and the investigation HQ; it is never unloaded during a session.

const W: float = 20.0  # x extent (widened 2026-12-18 so four people can move around freely)
const D: float = 14.0  # z extent
const H: float = 3.0
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const SPAWN_POINTS: Array[Vector3] = [Vector3(-1.5, 0, 3.5), Vector3(1.5, 0, 3.5), Vector3(-1.5, 0, 4.5), Vector3(1.5, 0, 4.5)]

@onready var players_root: Node3D = $Players
@onready var spawner: MultiplayerSpawner = $PlayerSpawner
@onready var hud: CanvasLayer = $HUD
@onready var director: Director = $Director

var _folders: Array[CaseFolder] = []
var _desks: Array[RoleDesk] = []
var _wall_labels: Array[Label3D] = []
var _rep_label: Label3D
var _wall_thumbs: Array[Sprite3D] = []
var _pending_thumb: Texture2D = null
var _thumb_cache: Dictionary = {}  # wall index -> Texture2D


func _ready() -> void:
	_build_environment()
	_build_room()
	_build_board_wall()
	_build_island()
	_build_desks()
	_build_fixtures()
	_build_phase5()
	_build_doors()
	_build_props()
	Prop.bounds = Vector2(W / 2 - 0.3, D / 2 - 0.3)
	spawner.spawn_function = _spawn_player
	($SheetSpawner as MultiplayerSpawner).spawn_function = func(d: Dictionary) -> Node: return Sheet.make_sheet(d)
	Net.player_added.connect(_on_player_added)
	Net.player_removed.connect(_on_player_removed)
	director.catalog_changed.connect(_refresh_folders)
	director.agency_changed.connect(_refresh_folders)
	director.agency_changed.connect(_refresh_wall)
	director.claims_changed.connect(_refresh_desks)
	director.roles_changed.connect(_refresh_desks)
	Net.roster_changed.connect(_refresh_desks)
	var err := Net.start()
	if err != OK:
		Net.leave("Network error: %s" % error_string(err))
		return
	director.setup()
	_refresh_wall()


func _refresh_folders() -> void:
	for f: CaseFolder in _folders:
		f.refresh()


func _refresh_desks() -> void:
	for d: RoleDesk in _desks:
		d.refresh()


func _refresh_wall() -> void:
	## P2-12: the Case Wall shows the most recent five cases as frames.
	var wall: Array = director.agency_public.get("wall", [])
	if _pending_thumb and Session.state == Session.State.LOBBY and not wall.is_empty():
		_thumb_cache[wall.size() - 1] = _pending_thumb
		DirAccess.make_dir_recursive_absolute("user://boards")
		_pending_thumb.get_image().save_png("user://boards/%d.png" % (wall.size() - 1))
		_pending_thumb = null
	var first := maxi(0, wall.size() - _wall_labels.size())
	var recent: Array = wall.slice(first)
	for i: int in _wall_labels.size():
		var l := _wall_labels[i]
		if i < recent.size():
			var h: Dictionary = recent[i]
			l.text = "#%s\n%s\n%s%s" % [h["number"], h["title"], "SOLVED" if h["solved"] else "UNSOLVED", "\n★ GOLD ★" if h.get("gold", false) else ""]
			l.modulate = Palette.COLORS["charcoal"]
			_wall_thumbs[i].texture = _thumb(first + i)
			if _wall_thumbs[i].texture:
				_wall_thumbs[i].pixel_size = 0.8 / float(_wall_thumbs[i].texture.get_width())
		else:
			_wall_thumbs[i].texture = null
			l.text = "(your\nnext case)"
			l.modulate = Color(0.4, 0.4, 0.4)
	_rep_label.text = "THE NOBODY AGENCY · REPUTATION: %d" % int(director.agency_public.get("reputation", 0))


func _thumb(index: int) -> Texture2D:
	if not _thumb_cache.has(index):
		var path := "user://boards/%d.png" % index
		_thumb_cache[index] = ImageTexture.create_from_image(Image.load_from_file(path)) if FileAccess.file_exists(path) else null
	return _thumb_cache[index]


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
	var node := players_root.get_node_or_null(str(peer_id))
	if node:
		node.queue_free()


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


func _label(parent: Node3D, text: String, pos: Vector3, size: int = 64, rot_y: float = 0.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = Palette.COLORS["charcoal"]
	l.outline_size = 0
	l.position = pos
	l.rotation.y = rot_y
	parent.add_child(l)


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.84, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.97, 0.92)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	for i: int in 6:
		var lamp := OmniLight3D.new()
		lamp.name = "Lamp%d" % i
		lamp.add_to_group("lamps")  # P5-09: ghosts can flicker these
		lamp.position = Vector3([-6.0, 0.0, 6.0][i % 3], 2.7, -3.0 if i < 3 else 3.0)
		lamp.omni_range = 7.0
		lamp.light_energy = 0.6
		lamp.light_color = Color(1, 0.95, 0.85)
		add_child(lamp)


func _build_room() -> void:
	var room := Node3D.new()
	room.name = "Room"
	add_child(room)
	# A thick floor slab so thin, fast things (paper!) can't tunnel through it.
	_box(room, "Floor", Vector3(W + 2, 1.0, D + 2), Vector3(0, -0.5, 0), "floor")
	_box(room, "Ceiling", Vector3(W, 0.1, D), Vector3(0, H + 0.05, 0), "offwhite", false)
	_box(room, "WallNorth", Vector3(W, H, 0.2), Vector3(0, H / 2, -D / 2), "wall")
	_box(room, "WallSouth", Vector3(W, H, 0.2), Vector3(0, H / 2, D / 2), "wall")
	_box(room, "WallWest", Vector3(0.2, H, D), Vector3(-W / 2, H / 2, 0), "wall")
	_box(room, "WallEast", Vector3(0.2, H, D), Vector3(W / 2, H / 2, 0), "wall")
	# Supervisor's glass office in the north-east corner (blinds always closed).
	_box(room, "SupGlassW", Vector3(0.08, H, 3.0), Vector3(W / 2 - 3.0, H / 2, -D / 2 + 1.5), "glass")
	_box(room, "SupGlassS", Vector3(3.0, H, 0.08), Vector3(W / 2 - 1.5, H / 2, -D / 2 + 3.0), "glass")
	_box(room, "SupBlinds", Vector3(2.9, H * 0.8, 0.02), Vector3(W / 2 - 1.5, H / 2, -D / 2 + 2.95), "beige", false)
	_label(room, "SUPERVISOR\n(do not disturb)", Vector3(W / 2 - 1.5, 2.3, -D / 2 + 3.06), 48)
	# Case Wall on the south wall.
	_label(room, "AGENCY CASE WALL", Vector3(0, 2.6, D / 2 - 0.12), 72, PI)
	for i: int in 5:
		var frame := _box(room, "Frame%d" % i, Vector3(0.9, 0.6, 0.04), Vector3(2.8 - i * 1.4, 1.8, D / 2 - 0.12), "wood", false)
		_box(frame, "Paper", Vector3(0.8, 0.5, 0.01), Vector3(0, 0, -0.025), "offwhite", false)
		var l := Label3D.new()
		l.font_size = 24
		l.pixel_size = 0.003
		l.outline_size = 0
		l.width = 220
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.rotation.y = PI
		l.position = Vector3(0, -0.07, -0.035)
		frame.add_child(l)
		_wall_labels.append(l)
		var thumb := Sprite3D.new()  # P4-10: board snapshot thumbnail
		thumb.rotation.y = PI
		thumb.position = Vector3(0, 0.17, -0.034)
		thumb.shaded = false
		frame.add_child(thumb)
		_wall_thumbs.append(thumb)
	_rep_label = Label3D.new()
	_rep_label.font_size = 48
	_rep_label.pixel_size = 0.005
	_rep_label.outline_size = 0
	_rep_label.modulate = Palette.COLORS["charcoal"]
	_rep_label.rotation.y = PI
	_rep_label.position = Vector3(0, 1.2, D / 2 - 0.12)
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
	board.snapshot_ready.connect(func(tex: Texture2D) -> void:
		if Session.state == Session.State.RESULTS:
			_pending_thumb = tex)
	var zones: Array[String] = ["PEOPLE", "EVIDENCE", "TIMELINE"]
	for i: int in 3:
		_label(board, zones[i], Vector3(-3.33 + i * 3.33, 0.95, 0.05), 56)
	_box(board, "TimeRuler", Vector3(3.0, 0.06, 0.02), Vector3(3.33, -0.95, 0.05), "offwhite", false)


func _build_island() -> void:
	var island := _box(self, "CentralIsland", Vector3(3.0, 0.95, 1.4), Vector3(0, 0.475, 0), "wood")
	var folder_scene := load("res://assets/models/props/PROP_CaseFolder.glb") as PackedScene
	for i: int in 6:
		var f := CaseFolder.make(i, folder_scene.instantiate() as Node3D)
		f.position = Vector3(-1.15 + (i % 3) * 1.15, 0.48, -0.3 + (i / 3) * 0.55)
		f.rotation.y = [0.12, -0.2, 0.05, -0.08, 0.18, -0.15][i]
		island.add_child(f)
		_folders.append(f)
	_label(island, "CASE FILES", Vector3(0, 0.3, 0.71), 48)


func _build_desks() -> void:
	var desks: Array[Dictionary] = [
		{"id": "LeadDesk", "label": "LEAD INVESTIGATOR", "pos": Vector3(-6.0, 0, 2.5), "color": "mustard", "role": Roles.LEAD},
		{"id": "ForensicBench", "label": "FORENSICS LAB", "pos": Vector3(6.0, 0, 2.5), "color": "mint", "role": Roles.FORENSIC},
		{"id": "IntelDesk", "label": "INTELLIGENCE", "pos": Vector3(-6.0, 0, -2.2), "color": "blue", "role": Roles.INTEL},
		{"id": "FieldDesk", "label": "FIELD OFFICE", "pos": Vector3(6.0, 0, -2.2), "color": "coral", "role": Roles.FIELD},
	]
	for d: Dictionary in desks:
		var root := Node3D.new()
		root.name = d["id"]
		root.position = d["pos"]
		add_child(root)
		_box(root, "Top", Vector3(1.6, 0.06, 0.8), Vector3(0, 0.75, 0), "wood")
		_box(root, "Base", Vector3(1.5, 0.7, 0.7), Vector3(0, 0.37, -0.05), d["color"])
		var monitor := RoleDesk.new()
		monitor.name = "Computer"
		monitor.role = d["role"]
		_desks.append(monitor)
		monitor.position = Vector3(0, 1.0, -0.15)
		_add_box_shape(monitor, Vector3(0.6, 0.4, 0.08), "charcoal")
		root.add_child(monitor)
		_label(root, d["label"], Vector3(0, 0.45, 0.42), 36)
		_add_chair(root, "Chair", Vector3(0, 0, 0.75), PI)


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


func _add_chair(parent: Node3D, n: String, pos: Vector3, rot_y: float) -> void:
	var chair := Seat.new()
	chair.name = n
	chair.display_name = "office chair"
	chair.position = pos
	chair.rotation.y = rot_y
	var seat_shape := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.5, 0.5, 0.5)
	seat_shape.shape = sh
	seat_shape.position.y = 0.25
	chair.add_child(seat_shape)
	for part: Array in [[Vector3(0.5, 0.08, 0.5), Vector3(0, 0.46, 0), "charcoal"], [Vector3(0.5, 0.55, 0.08), Vector3(0, 0.78, 0.22), "charcoal"], [Vector3(0.06, 0.42, 0.06), Vector3(0, 0.21, 0), "offwhite"]]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		m.mesh = bm
		m.position = part[1]
		m.material_override = Palette.mat(part[2])
		chair.add_child(m)
	var sp := Marker3D.new()
	sp.name = "SeatPoint"
	sp.position = Vector3(0, 0.05, 0.05)
	sp.rotation.y = PI  # sit facing away from the backrest
	chair.add_child(sp)
	parent.add_child(chair)


func _fixture(n: String, label: String, verb: String, lines: Array[String], pos: Vector3, size: Vector3, color: String, model: String = "") -> Fixture:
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
		vis.scale = Vector3.ONE * 1.6
		f.add_child(vis)
	add_child(f)
	return f


func _build_fixtures() -> void:
	_fixture("Printer", "printer", "Use", ["The printer prints a cover page: 'WHY ARE YOU LIKE THIS'", "PC LOAD LETTER", "{name} prints a picture of a cat."],
		Vector3(5.0, 0.5, -6.3), Vector3(0.8, 1.0, 0.7), "offwhite")
	_fixture("CoffeeMachine", "coffee machine", "Brew", ["{name} makes coffee. It is 40% coffee.", "The machine hisses menacingly.", "Decaf? In THIS economy?"],
		Vector3(-9.4, 0.6, 6.2), Vector3(0.6, 1.2, 0.5), "charcoal")
	_fixture("Telephone", "telephone", "Pick up", ["Dial tone. Then distant kazoo music.", "'Is your refrigerator running?' Click.", "{name} orders 14 pizzas. To the wrong office."],
		Vector3(-5.6, 0.78, 2.35), Vector3(0.3, 0.15, 0.3), "charcoal", "res://assets/models/props/PROP_DeskPhone.glb")
	var wardrobe := Wardrobe.new()
	wardrobe.name = "WardrobeMirror"
	wardrobe.position = Vector3(-9.6, 1.0, -6.0)
	_add_box_shape(wardrobe, Vector3(0.2, 2.0, 1.0), "mint")
	var glass := _mesh_box(Vector3(0.02, 1.5, 0.7), "glass", Vector3(0.11, 0.1, 0))
	wardrobe.add_child(glass)
	add_child(wardrobe)
	_label(wardrobe, "WARDROBE", Vector3(0.12, 1.05, 0), 40, PI / 2)
	_fixture("SupervisorDoor", "Supervisor's door", "Knock on", ["INTERCOM: 'Go away, I'm in a meeting.'", "INTERCOM: 'Is it lunch? No? Then go away.'", "INTERCOM: 'Paper doesn't grow on trees.'"],
		Vector3(W / 2 - 2.2, 1.0, -D / 2 + 3.05), Vector3(0.9, 2.0, 0.1), "wood")
	_fixture("WaterCooler", "water cooler", "Gossip at", ["{name} hears that Dave is 'a lot'.", "Glug. Glug. Gossip."],
		Vector3(9.4, 0.7, 6.2), Vector3(0.4, 1.4, 0.4), "blue")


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


func _build_doors() -> void:
	## Future rooms open off the side walls. For the slice they're locked doors with a sign.
	var doors: Array[Array] = [
		["DoorInterrogation", "INTERROGATION", -W / 2, -3.0, "Locked. The suspects are still practicing their alibis."],
		["DoorForensicsLab", "FORENSICS LAB", -W / 2, 3.0, "Locked. Someone microwaved fish in there."],
		["DoorCCTV", "CCTV ROOM", W / 2, -1.5, "Locked. All 40 screens are showing the same pigeon."],
		["DoorArchive", "RECORDS ARCHIVE", W / 2, 3.5, "Locked. The filing cabinets have unionized."],
	]
	for d: Array in doors:
		var f := Fixture.new()
		f.name = d[0]
		f.display_name = "%s door" % String(d[1]).to_lower()
		f.verb = "Try the"
		f.lines = PackedStringArray([d[4], "A sticky note: 'Opening in a future update.'"])
		var inward: float = -signf(d[2])  # +x on the west wall, -x on the east wall
		f.position = Vector3(d[2] + inward * 0.11, 1.05, d[3])
		_add_box_shape(f, Vector3(0.06, 2.1, 1.0), "wood")
		var knob := _mesh_sphere(0.04, "mustard", Vector3(inward * 0.05, -0.05, 0.38))
		f.add_child(knob)
		add_child(f)
		_label(f, d[1], Vector3(inward * 0.05, 1.25, 0), 40, PI / 2 * inward)


func _build_props() -> void:
	var root := Node3D.new()
	root.name = "Props"
	add_child(root)
	var mug_scene := load("res://assets/models/props/PROP_Mug.glb") as PackedScene
	var specs: Array[Array] = [
		["Mug1", "coffee mug", Vector3(-6.4, 0.82, 2.4), "mug"],
		["Mug2", "coffee mug", Vector3(6.3, 0.82, 2.3), "mug"],
		["Mug3", "coffee mug", Vector3(-9.4, 1.27, 6.1), "mug"],
		["Stapler", "stapler", Vector3(-6.4, 0.82, -2.1), "stapler"],
		["Duck", "rubber duck", Vector3(0.6, 1.0, 0.2), "duck"],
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
				var cs := CylinderShape3D.new()
				cs.radius = 0.05
				cs.height = 0.1
				shape = cs
				visual.position.y = -0.05
			"stapler":
				visual = _mesh_box(Vector3(0.06, 0.05, 0.18), "coral")
				var bs := BoxShape3D.new()
				bs.size = Vector3(0.06, 0.05, 0.18)
				shape = bs
				mass = 0.5
			"duck":
				visual = Node3D.new()
				visual.add_child(_mesh_sphere(0.09, "mustard", Vector3.ZERO))
				visual.add_child(_mesh_sphere(0.055, "mustard", Vector3(0, 0.09, -0.05)))
				visual.add_child(_mesh_box(Vector3(0.05, 0.02, 0.05), "coral", Vector3(0, 0.085, -0.11)))
				var ss := SphereShape3D.new()
				ss.radius = 0.1
				shape = ss
				mass = 0.15
			_:
				visual = _mesh_sphere(0.06, "offwhite", Vector3.ZERO)
				var ps := SphereShape3D.new()
				ps.radius = 0.06
				shape = ps
				mass = 0.05
		var p := Prop.make(s[0], s[1], shape, visual, mass)
		p.position = s[2]
		root.add_child(p)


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
