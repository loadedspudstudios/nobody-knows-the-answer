class_name BoardDressing
extends Node3D
## P6-13: dressing around the Investigation Board, from art/reference_art/Nobody Knows_ CorkboardConcept.png.
## Pure set dressing: nothing here is pickable or replicated.
##   - P27-01: six paper header cards with a red tack each, and tape between the sections. P29-13: nothing else is on the cork, so whatever you see
##     there was pinned by somebody on the team
##   - a marker tray along the bottom of the frame (markers, eraser, tack tin)
##   - a credenza at the board's west end: folder stack, red LED desk clock (case timer), mug, magnifier, pen cup

const CORK_Z: float = InvestigationBoard.DEPTH / 2  # cork front face, in board space

var _clock_label: Label3D
var _director: Director
var _motive: Array[Node3D] = []


## `board` is the InvestigationBoard (already in the tree); `credenza_at` is the floor spot in office space.
static func build(board: Node3D, director: Director, credenza_at: Vector3, credenza_yaw: float) -> BoardDressing:
	var d := BoardDressing.new()
	d.name = "BoardDressing"
	board.add_child(d)
	d._dress_cork(board)
	d._marker_tray()
	d._credenza(board, credenza_at, credenza_yaw)
	d._director = director
	return d


func _process(_delta: float) -> void:
	if _director and Session.state == Session.State.INVESTIGATION:
		var left := int(_director.time_left())
		_clock_label.text = "%02d:%02d" % [left / 60, left % 60]
	else:
		_clock_label.text = "12:00"


# --- on the cork -------------------------------------------------------------

func _dress_cork(board: Node3D) -> void:
	## Three big cards along the top, three small ones along the fold. Pinned things may cover all of it.
	for name: String in InvestigationBoard.SECTIONS:
		var r: Rect2 = InvestigationBoard.SECTIONS[name]
		var big := r.end.y > 1.0
		var card := Vector2(1.5, 0.19) if big else Vector2(0.86, 0.12)
		var at := Vector3(r.get_center().x, 0.99 if big else r.end.y - 0.075, CORK_Z + 0.005)
		var h := _flat(card, at, Palette.COLORS["offwhite"], 0.01)
		h.name = "Header" + name.capitalize()
		var l := Label3D.new()
		l.text = name
		l.font = Fonts.typed()
		l.font_size = 38 if big else 25
		l.pixel_size = 0.005
		l.outline_size = 0
		l.modulate = Palette.COLORS["charcoal"]
		l.position = Vector3(0, 0, 0.0065)
		h.add_child(l)
		var t := _tack("red")
		t.position = Vector3(-card.x / 2 + 0.05, card.y / 2 - 0.035, 0.007)
		h.add_child(t)
	var x0 := -InvestigationBoard.W / 2
	var fold := InvestigationBoard.FOLD_Y
	for line: Array in [[-2.79, fold, -2.79, 1.1], [-2.79, -1.1, -2.79, fold], [1.67, -1.1, 1.67, 1.1], [x0, fold, 1.67, fold], [-3.9, -1.1, -3.9, fold]]:
		var a := Vector2(line[0], line[1])
		var b := Vector2(line[2], line[3])
		var tape := _flat((b - a).abs() + Vector2(0.018, 0.018), Vector3((a.x + b.x) / 2, (a.y + b.y) / 2, CORK_Z + 0.0003), Color(0.93, 0.87, 0.72), 0.0006)
		if line == [-2.79, -1.1, -2.79, fold]:
			_motive.append(tape)
	_motive.append(get_node("HeaderMotive"))
	(board as InvestigationBoard).slots_changed.connect(func() -> void:  # P33-19: three WHY slots take over the MOTIVE corner
		for n: Node3D in _motive:
			n.visible = InvestigationBoard.seats < 3)


func _flat(card: Vector2, at: Vector3, color: Color, thick: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(card.x, card.y, thick)
	m.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at
	add_child(m)
	return m


func _tack(color: String) -> Node3D:
	## A little dome tack: head plus a short collar, facing +Z (out of the cork).
	var root := Node3D.new()
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.016
	sm.height = 0.02
	sm.radial_segments = 8
	sm.rings = 4
	head.mesh = sm
	head.material_override = Palette.mat(color)
	head.position.z = 0.008
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(head)
	return root


# --- below and beside the board ----------------------------------------------

func _marker_tray() -> void:
	## A narrow tray along the bottom frame with markers, an eraser and a tin of tacks.
	var y := -InvestigationBoard.H / 2 - 0.15
	var tray := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.2, 0.03, 0.12)
	tray.mesh = bm
	tray.material_override = Palette.mat("darkwood")
	tray.position = Vector3(-1.0, y, CORK_Z + 0.05)
	tray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tray)
	Toon.outline(tray, 0.008)
	var stuff: Array[Array] = [  # [x, colour, size]
		[-2.3, "red", Vector3(0.13, 0.025, 0.025)], [-2.1, "black", Vector3(0.13, 0.025, 0.025)],
		[-1.9, "blue", Vector3(0.13, 0.025, 0.025)], [-0.9, "charcoal", Vector3(0.12, 0.04, 0.05)],
		[0.2, "steel", Vector3(0.08, 0.035, 0.08)],
	]
	for s: Array in stuff:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = s[2]
		m.mesh = b
		m.material_override = Palette.mat(s[1])
		m.position = Vector3(s[0], y + 0.015 + (s[2] as Vector3).y / 2, CORK_Z + 0.05)
		m.rotation.y = 0.15 if s[1] == "blue" else 0.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


func _credenza(board: Node3D, at: Vector3, yaw: float) -> void:
	## Lives in office space (not board space) so it stands on the floor.
	var root := Node3D.new()
	root.name = "Credenza"
	board.get_parent().add_child.call_deferred(root)
	root.position = at
	root.rotation.y = yaw
	var cab := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.46, 0.8, 0.5)
	col.shape = shape
	col.position.y = 0.4
	cab.add_child(col)
	cab.add_child(Toon.model("PROP_Credenza"))
	root.add_child(cab)
	var top := 0.8
	var folders := Toon.model("PROP_FolderStack", 0.008)
	folders.position = Vector3(-0.42, top, 0.0)
	folders.rotation.y = 0.08
	root.add_child(folders)
	var tags: Array[String] = ["CLOSED CASES", "ARCHIVE", "CASE FILES"]
	for i: int in 3:
		var l := Label3D.new()
		l.text = tags[i]
		l.font_size = 22
		l.pixel_size = 0.0025
		l.modulate = Palette.COLORS["charcoal"]
		l.outline_size = 0
		l.position = Vector3(0.0 if i != 1 else 0.015, 0.035 + i * 0.08, 0.178)
		folders.add_child(l)
	var clock := Toon.model("PROP_DeskClockLED", 0.008)
	clock.position = Vector3(0.42, top, 0.02)
	clock.rotation.y = -0.25
	root.add_child(clock)
	_clock_label = Label3D.new()
	_clock_label.font_size = 64
	_clock_label.pixel_size = 0.0018
	_clock_label.modulate = Color(1.0, 0.15, 0.1)
	_clock_label.outline_size = 0
	_clock_label.shaded = false
	_clock_label.position = Vector3(0, 0.08, 0.052)
	clock.add_child(_clock_label)
	var mug := Toon.model("PROP_Mug", 0.008)
	mug.position = Vector3(0.05, top, 0.08)
	mug.rotation.y = 2.4
	root.add_child(mug)
	var brand := Label3D.new()  # the "Nobody Knows" house mug from every reference image
	brand.text = "NOBODY\nKNOWS"
	brand.font_size = 18
	brand.pixel_size = 0.0018
	brand.modulate = Palette.COLORS["charcoal"]
	brand.outline_size = 0
	brand.position = Vector3(0, 0.05, 0.047)
	brand.rotation.y = 0.0
	var mug_front := Node3D.new()
	mug_front.rotation.y = -2.4  # keep the text facing the room whatever the mug's yaw
	mug.add_child(mug_front)
	mug_front.add_child(brand)
	var lens := Toon.model("PROP_Magnifier", 0.008)
	lens.position = Vector3(0.18, top, 0.12)
	lens.rotation.y = 0.6
	root.add_child(lens)
	var pens := Toon.model("PROP_PenCup", 0.008)
	pens.position = Vector3(0.62, top, -0.12)
	root.add_child(pens)
