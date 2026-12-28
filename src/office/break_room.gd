class_name BreakRoom
extends SideRoom
## P18: the Break Room, behind the office's south wall. 14 x 10 m, home of every waiting-around activity.
## Open in the lobby, locked while a case is on (it is never one of a case's rooms).
##
## Local frame as in SideRoom: +X away from the office, Z along the wall, the door at z = 0.
##   x 0.9 to 2.2          paper-plane runway along the door wall
##   the middle            the chair-racing track with the lounge inside it
##   x 8.3 to 10           paper basketball lane, then the dartboard on the far wall
##   +Z wall               whiteboard, coffee bar, wardrobe mirror and coat rack, vending machine, photocopier, water cooler
##   -Z wall               the 3 filing cabinets

const ROOM_DEPTH: float = 10.0
const Z_LOW: float = -11.7
const Z_HIGH: float = 2.3
const FAR: float = HALF_WALL + ROOM_DEPTH
## Paper basketball: bins as (x, z), and the line you throw from (stand at a higher z).
const HOOP_BINS: Array[Vector2] = [Vector2(8.75, -2.4), Vector2(9.3, -3.6), Vector2(9.75, -4.8)]
const HOOP_LINE_Z: float = -0.6
const HOOP_LANE_X: float = 8.3
## Darts: the face of the board (centre height) and the line you throw from (stand at a lower x).
const DART_X: float = FAR - 0.05
const DART_Y: float = 1.65
const DART_Z: float = -10.2
const DART_LINE_X: float = DART_X - 2.4
## The race track: a stadium around TRACK_C, straights along Z.
const TRACK_C: Vector2 = Vector2(5.2, -5.2)
const TRACK_HALF: float = 2.2
const TRACK_IN: float = 1.6
const TRACK_OUT: float = 2.9
## The +Z wall, from the door outwards. The whiteboard is 2.9 m wide and hangs too low for the coffee bar to go under it.
const BOARD_X: float = 1.65
const COFFEE_X: float = 4.2
const WARDROBE_X: float = 5.7
const SNACKS_X: float = 7.5
const COPIER_X: float = 8.55
const COOLER_X: float = 9.35
const RUNWAY_Z: float = -0.9
const TAPE_Y: float = 0.006

static var _break_floor: StandardMaterial3D

var games: BreakGames
var scoreboard: Node3D
var _cells: Dictionary = {}  # game id ("tonight" too) -> Label3D
var _toys: Node3D


static func make() -> BreakRoom:
	var r := BreakRoom.new()
	r._setup("break", "BREAK ROOM", "", PackedStringArray([
		"Locked. Break's over, there's a case on.",
		"Locked. A sign says: 'No fun until it's solved.'",
		"Locked. You can hear the vending machine laughing."]))
	r.depth = ROOM_DEPTH
	r.z0 = Z_LOW
	r.z1 = Z_HIGH
	return r


func _ready() -> void:
	games = get_parent().get_node("BreakGames") as BreakGames
	games.room = self
	_toys = Node3D.new()
	_toys.name = "Toys"
	add_child(_toys)
	super._ready()
	games.scores_changed.connect(_refresh_board)
	_refresh_board()


func _floor() -> StandardMaterial3D:
	## Warm cream and mint diner tiles, so the room feels like the opposite of an interrogation.
	if _break_floor == null:
		_break_floor = StandardMaterial3D.new()
		Palette.surface(_break_floor, "tile", 1.0)
		Toon.toonify(_break_floor)
	return _break_floor


func _build_lights() -> void:
	for z: float in [-9.2, -5.2, -1.2]:
		for x: float in [2.8, 7.6]:
			dressing.add_child((get_tree().get_first_node_in_group("office")).call("pendant", Vector3(x, H - 0.55, z)))
	for spot: Array in [[Vector3(5.2, 2.2, -5.4), 1.0, 7.5, Color(1.0, 0.84, 0.62)], [Vector3(5.5, 2.4, 0.4), 0.7, 7.0, Color(1.0, 0.88, 0.7)],
			[Vector3(7.5, 2.4, -10.0), 0.7, 6.0, Color(1.0, 0.88, 0.7)], [Vector3(2.0, 2.4, -9.0), 0.4, 7.0, Color(1.0, 0.9, 0.8)]]:
		var o := OmniLight3D.new()
		o.position = spot[0]
		o.light_energy = spot[1]
		o.omni_range = spot[2]
		o.light_color = spot[3]
		dressing.add_child(o)


func _build_kit() -> void:
	_sign("BREAK ROOM", Vector3(FAR - 0.012, 2.45, -6.4), -PI / 2, 120, 0.004)
	_sign("What happens in the Break Room stays off the case file.", Vector3(FAR - 0.012, 2.12, -6.4), -PI / 2, 40, 0.0028)
	for p: Array in [["HANG IN THERE", "It's nearly Friday.\n(It is Monday.)", Vector3(0.112, 1.25, -5.0), PI / 2],
			["REMEMBER", "Clean up after yourself.\nYour evidence is here.", Vector3(0.112, 1.25, -8.4), PI / 2],
			["SPEED LIMIT", "None.\nWe checked.", Vector3(2.4, 1.25, Z_LOW + 0.03), 0.0]]:
		var poster := Toon.model("PROP_CrestPoster", 0.006)
		poster.position = p[2]
		poster.rotation.y = p[3]
		dressing.add_child(poster)
		var l := _sign("%s\n%s" % [p[0], p[1]], Vector3(0, 0.22, 0.04), 0.0, 24, 0.0025)
		l.reparent(poster, false)
	for at: Vector3 in [Vector3(0.5, 0, Z_LOW + 0.4), Vector3(FAR - 0.4, 0, -6.6), Vector3(0.45, 0, 1.9)]:
		var plant := Toon.model("PROP_PlantFloor")
		plant.position = at
		plant.rotation.y = at.z
		dressing.add_child(plant)


func _build_feature() -> void:
	_build_service_wall()
	_build_hoops()
	_build_track()
	_build_lounge()
	_build_planes()
	_build_darts()
	_build_filing()
	_build_wardrobe()


# --- helpers ------------------------------------------------------------------------------------

func _sign(text: String, at: Vector3, yaw: float, size: int, px: float, color: String = "charcoal") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = px
	l.modulate = Palette.COLORS[color]
	l.outline_size = 0
	l.position = at
	l.rotation.y = yaw
	dressing.add_child(l)
	return l


func _floor_text(text: String, at: Vector3, yaw: float, size: int = 64) -> void:
	var l := _sign(text, at + Vector3(0, TAPE_Y + 0.003, 0), yaw, size, 0.004, "offwhite")
	l.rotation = Vector3(-PI / 2, yaw, 0)


func _tape(size: Vector2, at: Vector3, color: String = "mustard") -> void:
	var m := _mesh(Vector3(size.x, TAPE_Y, size.y), at + Vector3(0, TAPE_Y / 2, 0), Palette.mat(color))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dressing.add_child(m)


## A model you can press E on. key and node name tell stations of one activity apart.
func _station(game_id: String, key: String, model: String, at: Vector3, yaw: float, size: Vector3) -> BreakStation:
	var s := BreakStation.new()
	s.name = "%s_%s" % [game_id.capitalize(), key]
	s.game = games.game(game_id)
	s.key = key
	s.display_name = key
	s.position = at
	s.rotation.y = yaw
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	col.position.y = size.y / 2
	s.add_child(col)
	s.add_child(Toon.model(model))
	dressing.add_child(s)
	if s.game.station == null:
		s.game.station = s
	return s


## Somewhere to sit that isn't an office chair. `exit` is where standing up puts you, in the seat's frame.
func _add_seat(parent: Node3D, n: String, label: String, at: Vector3, box: Vector3, feet_y: float, exit: Vector3) -> Seat:
	var s := Seat.new()
	s.name = n
	s.display_name = label
	s.position = at
	if box != Vector3.ZERO:
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = box
		col.shape = sh
		col.position.y = box.y / 2
		s.add_child(col)
	for m: Array in [["SeatPoint", Vector3(0, feet_y, 0)], ["ExitPoint", exit]]:
		var mk := Marker3D.new()
		mk.name = m[0]
		mk.position = m[1]
		s.add_child(mk)
	parent.add_child(s)
	return s


func _toy(n: String, label: String, shape: Shape3D, models: Array[Node3D], mass: float, at: Vector3, rest: float) -> BreakProp:
	var p := BreakProp.build(n, label, shape, models, mass)
	p.position = at
	p.rest_height = rest
	_toys.add_child(p)
	return p


func _toy_model(model: String, drop: float) -> Node3D:
	var v := Toon.model(model, 0.006)
	v.position.y = -drop
	return v


# --- the +Z wall ----------------------------------------------------------------------------------

func _build_service_wall() -> void:
	# The high scores whiteboard: 7 activities and tonight's explorers, in 2 rows of 4.
	scoreboard = Toon.model("PROP_ScoreBoard", 0.008)
	scoreboard.position = Vector3(BOARD_X, 0.92, Z_HIGH - 0.055)
	scoreboard.rotation.y = PI
	dressing.add_child(scoreboard)
	var ids: Array = BreakGames.GAMES.keys() + ["tonight"]
	for i: int in ids.size():
		var l := Label3D.new()
		l.font_size = 40
		l.pixel_size = 0.00185
		l.line_spacing = 4.0
		l.modulate = Palette.COLORS["navy"] if ids[i] != "tonight" else Palette.COLORS["red"]
		l.outline_size = 0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.width = 420
		l.position = Vector3(-1.36 + (i % 4) * 0.7, 1.6 - (i / 4) * 0.74, -0.008)
		scoreboard.add_child(l)
		_cells[ids[i]] = l
	_sign("HALL OF FAME (AND SHAME)", Vector3(BOARD_X, 2.76, Z_HIGH - 0.012), PI, 64, 0.0028)

	_station("coffee", "Bar", "PROP_CoffeeBar", Vector3(COFFEE_X, 0, Z_HIGH - 0.36), PI, Vector3(1.9, 1.0, 0.66))
	_sign("SUPERVISOR'S ORDERS", Vector3(COFFEE_X, 1.95, Z_HIGH - 0.012), PI, 56, 0.003)
	_station("snacks", "Machine", "PROP_VendingMachine", Vector3(SNACKS_X, 0, Z_HIGH - 0.44), PI, Vector3(1.0, 1.95, 0.76))
	var snack := games.game("snacks") as SnackGame
	var kinds: Array[Array] = [["PROP_SnackChips", "bag of crisps", Vector3(0.14, 0.2, 0.07)], ["PROP_SnackBar", "chocolate bar", Vector3(0.05, 0.03, 0.14)], ["PROP_SnackCan", "fizzy coffee", Vector3(0.07, 0.12, 0.07)]]
	for i: int in 9:
		var k: Array = kinds[i % 3]
		var sh := BoxShape3D.new()
		sh.size = k[2]
		snack.snacks.append(_toy("Snack%d" % i, k[1], sh, [_toy_model(k[0], (k[2] as Vector3).y / 2)] as Array[Node3D], 0.15, Vector3(SNACKS_X, 0.4, 1.4), (k[2] as Vector3).y / 2 + 0.005))

	var copier := games.game("copier") as CopierGame
	var pc := _station("copier", "Copier", "PROP_Photocopier", Vector3(COPIER_X, 0, Z_HIGH - 0.38), PI, Vector3(1.0, 0.92, 0.66))
	copier.seat = _add_seat(pc, "CopierSeat", "the photocopier", Vector3.ZERO, Vector3.ZERO, 0.48, Vector3(0, 0, 0.95))
	copier.glow = OmniLight3D.new()
	copier.glow.light_color = Color(0.6, 1.0, 0.85)
	copier.glow.light_energy = 2.5
	copier.glow.omni_range = 1.6
	copier.glow.position = Vector3(0, 1.0, 0.1)
	copier.glow.visible = false
	pc.add_child(copier.glow)
	_sign("PLEASE DO NOT SIT ON THE COPIER\n(everybody sits on the copier)", Vector3(COPIER_X + 0.35, 1.75, Z_HIGH - 0.012), PI, 36, 0.0028)

	var cooler := Fixture.new()
	cooler.name = "BreakCooler"
	cooler.display_name = "the water cooler"
	cooler.verb = "Gossip at"
	cooler.lines = PackedStringArray(["{name} heard the Supervisor lives in the vent.", "{name} says the butler did it. There is no butler.", "{name} drinks. The cooler goes GLUG in agreement.", "{name} heard the copier has seen things."])
	cooler.position = Vector3(COOLER_X, 0, Z_HIGH - 0.3)
	cooler.rotation.y = PI
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.36, 1.3, 0.36)
	col.shape = box
	col.position.y = 0.65
	cooler.add_child(col)
	cooler.add_child(Toon.model("PROP_WaterCooler"))
	dressing.add_child(cooler)


func _refresh_board() -> void:
	for g: String in BreakGames.GAMES:
		var def: Dictionary = BreakGames.GAMES[g]
		var lines: PackedStringArray = [def["title"]]
		for r: Dictionary in (games.scores.get(g, []) as Array).slice(0, BreakGames.SHOWN):
			lines.append("%s  %s" % [str(r["name"]).left(11), def["fmt"] % r["score"]])
		if lines.size() == 1:
			lines.append("(nobody yet)")
		(_cells[g] as Label3D).text = "\n".join(lines)
	var t: PackedStringArray = ["TRIED TONIGHT"]
	for tag: String in games.tonight.keys().slice(-4):
		t.append("%s  %d of %d" % [str(games.tonight[tag]["name"]).left(11), games.tonight[tag]["n"], BreakGames.GAMES.size()])
	(_cells["tonight"] as Label3D).text = "\n".join(t)


# --- paper basketball -------------------------------------------------------------------------------

func _build_hoops() -> void:
	var g := games.game("hoops") as HoopsGame
	_station("hoops", "Box", "PROP_RecycleBox", Vector3(9.72, 0, 1.1), -PI / 2, Vector3(0.56, 0.56, 0.46))
	_tape(Vector2(FAR - HOOP_LANE_X - 0.1, 0.06), Vector3((HOOP_LANE_X + FAR) / 2, 0, HOOP_LINE_Z))
	_floor_text("THROW FROM HERE", Vector3((HOOP_LANE_X + FAR) / 2, 0, HOOP_LINE_Z + 0.22), 0.0, 40)
	_sign("PAPER HOOPS", Vector3(FAR - 0.012, 2.2, -2.6), -PI / 2, 80, 0.004, "navy")
	for i: int in HOOP_BINS.size():
		var at := Vector3(HOOP_BINS[i].x, 0, HOOP_BINS[i].y)
		var bin := StaticBody3D.new()
		bin.name = "Hoop%d" % i
		bin.position = at
		for k: int in 10:  # open at the top, so a ball can really drop in
			var a := TAU * k / 10.0
			_part(bin, Vector3(0.155, 0.5, 0.02), Vector3(sin(a) * 0.232, 0.25, cos(a) * 0.232), a)
		_part(bin, Vector3(0.4, 0.04, 0.4), Vector3(0, 0.02, 0), 0.0)
		_part(bin, Vector3(0.52, 0.4, 0.03), Vector3(0, 0.92, -0.29), 0.0)
		bin.add_child(Toon.model("PROP_HoopBin"))
		dressing.add_child(bin)
		var l := _sign(str(i + 1), at + Vector3(0, 0.98, -0.268), 0.0, 40, 0.004, "charcoal")
		l.name = "HoopPoints%d" % i
	for i: int in 8:
		var sh := SphereShape3D.new()
		sh.radius = 0.06
		var b := _toy("HoopBall%d" % i, "crumpled misprint", sh, [_toy_model("PROP_PaperBall", 0.055)] as Array[Node3D], 0.05, Vector3(9.7, 0.6, 1.1), 0.06)
		b.strength = 0.75
		g.setup_ball(b)


func _part(body: Node3D, size: Vector3, at: Vector3, yaw: float) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	col.position = at
	col.rotation.y = yaw
	body.add_child(col)


# --- chair racing -------------------------------------------------------------------------------------

func _build_track() -> void:
	var g := games.game("race") as RaceGame
	for r: float in [TRACK_IN, TRACK_OUT]:
		dressing.add_child(_ring(r, 0.06, Palette.mat("offwhite")))
	# Checkered start line, and arrows so nobody goes the wrong way round.
	var left := TRACK_C.x - TRACK_OUT
	var n := 8
	var w := (TRACK_OUT - TRACK_IN) / n
	for i: int in n:
		for k: int in 2:
			_tape(Vector2(w, w), Vector3(left + w * (i + 0.5), 0, TRACK_C.y + w * (k - 0.5)), "black" if (i + k) % 2 else "offwhite")
	var mid := (TRACK_IN + TRACK_OUT) / 2
	_arrow(Vector3(TRACK_C.x - mid, 0, TRACK_C.y - 1.5), 0.0)
	_arrow(Vector3(TRACK_C.x, 0, TRACK_C.y - TRACK_HALF - mid), -PI / 2)
	_arrow(Vector3(TRACK_C.x + mid, 0, TRACK_C.y), PI)
	_arrow(Vector3(TRACK_C.x, 0, TRACK_C.y + TRACK_HALF + mid), PI / 2)
	var post := _station("race", "Start", "PROP_StartPost", Vector3(TRACK_C.x - TRACK_IN + 0.35, 0, TRACK_C.y), -PI / 2, Vector3(0.24, 1.5, 0.22))
	g.banner_label = Label3D.new()
	g.banner_label.text = RaceGame.idle_text()
	g.banner_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	g.banner_label.font_size = 40
	g.banner_label.pixel_size = 0.003
	g.banner_label.outline_size = 10
	g.banner_label.position.y = 1.78
	post.add_child(g.banner_label)
	for i: int in 4:
		var c := RaceChair.new()
		c.name = "RaceChair%d" % i
		c.display_name = "racing chair"
		c.race = g
		c.position = Vector3(TRACK_C.x - mid + (0.32 if i % 2 == 0 else -0.32), 0, TRACK_C.y + 0.75 + (i / 2) * 1.05)
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.52, 0.9, 0.52)
		col.shape = sh
		col.position.y = 0.45
		c.add_child(col)
		c.add_child(Toon.model("PROP_RaceChair"))
		var sp := Marker3D.new()
		sp.name = "SeatPoint"
		c.add_child(sp)
		add_child(c)  # not dressing: people ride them out of the door
		c.home = c.global_transform
		c.pit = global_transform * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0.42, 0, -3.4 - i * 0.75))
		g.chairs.append(c)
		_floor_text(str(i + 1), c.position + Vector3(0, 0, -0.42), 0.0, 40)


## A flat stadium-shaped strip of tape: `r` metres from the track's spine, `w` wide.
func _ring(r: float, w: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var pts: Array[Array] = []
	for k: int in 49:
		var a := TAU * k / 48.0
		var dir := Vector2(cos(a), sin(a))
		var ends: Array = [TRACK_HALF if dir.y >= 0.0 else -TRACK_HALF]
		if k == 24:
			ends = [TRACK_HALF, -TRACK_HALF]
		elif k == 48:
			ends = [-TRACK_HALF, TRACK_HALF]
		for e: float in ends:
			var c := TRACK_C + Vector2(0, e)
			pts.append([c + dir * (r - w / 2), c + dir * (r + w / 2)])
	for i: int in pts.size() - 1:
		var q: Array = [pts[i][0], pts[i][1], pts[i + 1][1], pts[i][0], pts[i + 1][1], pts[i + 1][0]]
		for p: Vector2 in q:
			st.add_vertex(Vector3(p.x, TAPE_Y, p.y))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _arrow(at: Vector3, yaw: float) -> void:
	_floor_text("▲", at, yaw, 160)


# --- the lounge inside the track ------------------------------------------------------------------------

func _build_lounge() -> void:
	var rug := _mesh(Vector3(2.5, 0.012, 3.6), Vector3(TRACK_C.x + 0.1, 0.006, -5.5), Palette.mat("navy"))
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dressing.add_child(rug)
	var inner := _mesh(Vector3(2.3, 0.004, 3.4), Vector3(TRACK_C.x + 0.1, 0.0135, -5.5), Palette.mat("slate"))
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dressing.add_child(inner)
	var couch := _static_prop("PROP_Couch", Vector3(TRACK_C.x + 0.1, 0, -7.0), 0.0, Vector3(0.24, 0.86, 2.1))
	(couch.get_child(0) as CollisionShape3D).position.z = -0.33  # only the back; each cushion is its own seat
	for i: int in 3:
		_add_seat(couch, "Couch%d" % i, "the couch", Vector3((i - 1) * 0.54, 0, 0.08), Vector3(0.52, 0.48, 0.6), 0.05, Vector3(0, 0, 0.75))
	for i: int in 2:
		var ac := _static_prop("PROP_Armchair", Vector3(TRACK_C.x + 0.1 + (0.75 if i == 0 else -0.75), 0, -4.2), PI + (0.35 if i == 0 else -0.35), Vector3(0.2, 0.85, 0.85))
		(ac.get_child(0) as CollisionShape3D).position.z = -0.3
		_add_seat(ac, "Armchair", "the armchair", Vector3(0, 0, 0.05), Vector3(0.62, 0.48, 0.55), 0.05, Vector3(0, 0, 0.7))
	_static_prop("PROP_SideTable", Vector3(TRACK_C.x + 0.1, 0, -5.45), 0.0, Vector3(0.5, 0.55, 0.5))
	for m: Array in [["PROP_Mug", Vector3(-0.1, 0.55, 0.08)], ["PROP_FolderStack", Vector3(0.1, 0.55, -0.06)]]:
		var v := Toon.model(m[0], 0.006)
		v.position = Vector3(TRACK_C.x + 0.1, 0, -5.45) + (m[1] as Vector3)
		dressing.add_child(v)


# --- paper planes ------------------------------------------------------------------------------------------

func _build_planes() -> void:
	var g := games.game("planes") as PlanesGame
	_station("planes", "Table", "PROP_SideTable", Vector3(0.42, 0, -1.55), PI / 2, Vector3(0.5, 0.6, 0.5))
	for i: int in 3:
		var v := Toon.model(["PROP_PlaneDart", "PROP_PlaneGlider", "PROP_PlaneBrick"][i], 0.006)
		v.position = Vector3(0.42, 0.56, -1.7 + i * 0.15)
		v.rotation.y = PI / 2 + 0.3 * (i - 1)
		v.scale = Vector3.ONE * 0.6
		dressing.add_child(v)
	_sign("RUNWAY 1", Vector3(0.112, 2.2, -2.3), PI / 2, 80, 0.004, "blue")
	g.last_label = _sign("LAST FLIGHT\n(cleared for takeoff)", Vector3(0.112, 1.6, -2.3), PI / 2, 44, 0.0035)
	_tape(Vector2(1.3, 0.06), Vector3(1.55, 0, RUNWAY_Z), "coral")
	for m: int in [2, 4, 6, 8, 10]:
		_tape(Vector2(1.3 if m == 10 else 0.5, 0.04), Vector3(1.55 if m == 10 else 1.15, 0, RUNWAY_Z - m), "coral")
		_floor_text("%d m" % m, Vector3(1.7, 0, RUNWAY_Z - m + 0.16), 0.0, 48)
	for i: int in 6:
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.14, 0.05, 0.24)
		var looks: Array[Node3D] = [_toy_model("PROP_PlaneDart", 0.02), _toy_model("PROP_PlaneGlider", 0.02), _toy_model("PROP_PlaneBrick", 0.02)]
		g.setup_plane(_toy("Plane%d" % i, "paper plane", sh, looks, 0.03, Vector3(0.45, 0.7, -1.55), 0.03))


# --- darts ----------------------------------------------------------------------------------------------------

func _build_darts() -> void:
	var g := games.game("darts") as DartsGame
	var back := _mesh(Vector3(0.012, 1.5, 1.5), Vector3(FAR - 0.006, DART_Y, DART_Z), Palette.mat("cork"))
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dressing.add_child(back)
	var board := _station("darts", "Board", "PROP_Dartboard", Vector3(FAR - 0.013, DART_Y - 0.5, DART_Z), -PI / 2, Vector3(1.0, 1.0, 0.05))
	for i: int in 20:
		var a := TAU * i / 20.0
		var num := Label3D.new()
		num.text = str(DartsGame.SECTORS[i])
		num.font_size = 32
		num.pixel_size = 0.0018
		num.outline_size = 0
		num.modulate = Palette.COLORS["offwhite"]
		num.position = Vector3(sin(a) * 0.46, 0.5 + cos(a) * 0.46, 0.05)
		board.add_child(num)
	g.table_label = _sign("", Vector3(FAR - 0.012, 1.75, DART_Z + 1.45), -PI / 2, 52, 0.0032)
	g._c_table(g._table_text())
	_tape(Vector2(0.06, 1.6), Vector3(DART_LINE_X, 0, DART_Z), "coral")
	_floor_text("DARTS", Vector3(DART_LINE_X - 0.25, 0, DART_Z), -PI / 2, 48)
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.05, 0.05, 0.2)
	g.setup_dart(_toy("Dart", "dart", sh, [_toy_model("PROP_Dart", 0.035)] as Array[Node3D], 0.05, Vector3(FAR - 0.4, 1.2, DART_Z), 0.03))


# --- filing -----------------------------------------------------------------------------------------------------

func _build_filing() -> void:
	for i: int in 3:
		var s := _station("filing", FilingGame.CABINETS[i].capitalize(), "PROP_SortCabinet", Vector3(4.45 + i * 0.76, 0, Z_LOW + 0.34), 0.0, Vector3(0.72, 1.12, 0.62))
		var l := Label3D.new()
		l.text = FilingGame.CABINETS[i]
		l.font_size = 40
		l.pixel_size = 0.0022
		l.outline_size = 0
		l.modulate = Palette.COLORS[["red", "navy", "plant"][i]]
		l.position = Vector3(0, 0.89, 0.34)
		s.add_child(l)
	_sign("FILING CHALLENGE", Vector3(5.2, 2.1, Z_LOW + 0.012), 0.0, 80, 0.004)
	_sign("45 seconds. 3 drawers. No talking to the sandwich.", Vector3(5.2, 1.8, Z_LOW + 0.012), 0.0, 40, 0.0028)


# --- the wardrobe (P31-12, P31-13) --------------------------------------------------------------------------------------

## Josh, 2026-12-22: "The Wardrobe should be in the break room."
## 2026-12-28: on the service wall, between the coffee bar and the vending machine.
func _build_wardrobe() -> void:
	var w := Wardrobe.new()
	w.name = "WardrobeMirror"
	w.position = Vector3(WARDROBE_X, 0, Z_HIGH - 0.3)
	w.rotation.y = PI
	_part(w, Vector3(1.0, 2.0, 0.3), Vector3(0, 1.0, 0), 0.0)
	w.add_child(Toon.model("PROP_StandingMirror"))
	dressing.add_child(w)
	var rack := Toon.model("PROP_CoatRack")
	rack.position = Vector3(WARDROBE_X + 0.9, 0, Z_HIGH - 0.35)
	dressing.add_child(rack)
	_sign("WARDROBE", Vector3(WARDROBE_X, 2.42, Z_HIGH - 0.012), PI, 64, 0.004)
