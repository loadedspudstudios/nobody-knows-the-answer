class_name BoardDressing
extends Node3D
## P6-13: dressing around the Investigation Board, from art/reference_art/Nobody Knows_ CorkboardConcept.png.
## Pure set dressing: nothing here is pickable or replicated, and it only ever shows public data (the case
## number and title from the public briefing). Everything on the cork sits between the cork face and the pin
## layer, so pinned sheets, notes and string always draw on top of it.
##   - tilted paper header cards get a red tack each
##   - a "CASE #___" sticky in the top-right corner that follows the current case
##   - a pinned city map with a red X, a "MOTIVE?" sticky, a "WHO? HOW? WHY?" theory card, stray tacks
##   - a marker tray along the bottom of the frame (markers, eraser, tack tin)
##   - a credenza at the board's west end: folder stack, red LED desk clock (case timer), mug, magnifier, pen cup

const CORK_Z: float = InvestigationBoard.DEPTH / 2  # cork front face, in board space
const DECOR_Z: float = CORK_Z + 0.0015  # pins start at CORK_Z + 0.004
const TACK_COLORS: Array[String] = ["red", "blue", "mustard", "mint", "coral"]

var _case_label: Label3D
var _clock_label: Label3D
var _clock_end_ms: int = 0


## `board` is the InvestigationBoard (already in the tree); `credenza_at` is the floor spot in office space.
static func build(board: Node3D, director: Director, credenza_at: Vector3, credenza_yaw: float) -> BoardDressing:
	var d := BoardDressing.new()
	d.name = "BoardDressing"
	board.add_child(d)
	d._dress_cork(board)
	d._marker_tray()
	d._credenza(board, credenza_at, credenza_yaw)
	if director:
		director.briefing_started.connect(func(b: Dictionary, _s: float, _w: float) -> void:
			d.set_case(str(b.get("number", "")), str(b.get("title", ""))))
		director.returned_to_lobby.connect(func() -> void: d.set_case("", ""))
		director.investigation_started.connect(func(seconds: float) -> void:
			d._clock_end_ms = Time.get_ticks_msec() + int(seconds * 1000))
		director.results_shown.connect(func(_r: Dictionary) -> void: d._clock_end_ms = 0)
	d.set_case("", "")
	return d


func set_case(number: String, title: String) -> void:
	if number.is_empty():
		_case_label.text = "CASE #???\npick a folder"
	else:
		_case_label.text = "CASE #%s\n%s" % [number, _short(title, 18)]


func _process(_delta: float) -> void:
	if _clock_end_ms > 0 and Session.state == Session.State.INVESTIGATION:
		var left := maxi(0, (_clock_end_ms - Time.get_ticks_msec()) / 1000)
		_clock_label.text = "%02d:%02d" % [left / 60, left % 60]
	else:
		_clock_label.text = "12:00"


# --- on the cork -------------------------------------------------------------

func _dress_cork(board: Node3D) -> void:
	# Header cards (built by the office as "Header0..2"): a red tack each, like the concept.
	for i: int in 3:
		var h := board.get_node_or_null("Header%d" % i) as Node3D
		if h:
			var t := _tack("red")
			t.position = h.position + Vector3(0, 0.08, 0.012)
			add_child(t)
	var hw := InvestigationBoard.W / 2
	var hh := InvestigationBoard.H / 2
	# Case-number sticky, top-right corner (the Timeline zone's top, above the ruler's reach).
	var case_note := _sticky(Vector2(0.52, 0.36), "mustard", Vector2(hw - 0.36, hh - 0.27), -0.05)
	_case_label = _text(case_note, "", 38, Color(0.15, 0.12, 0.1))
	# City map with a red X, top-left corner.
	var map := Toon.model("PROP_CityMap", 0.0)
	map.rotation.z = 0.04  # the glb already faces +Z, origin on its bottom edge
	map.scale.z = 0.25  # paper-thin, so pinned sheets always sit in front of it
	map.position = Vector3(-hw + 0.38, hh - 0.47, CORK_Z + 0.001)
	add_child(map)
	_pin(Vector3(-hw + 0.38, hh - 0.08, 0), "blue")
	# A question sticky between the PEOPLE and EVIDENCE headers, the win rule between EVIDENCE and TIMELINE.
	var motive := _sticky(Vector2(0.4, 0.3), "mustard", Vector2(-1.67, hh - 0.22), 0.08)
	_text(motive, "MOTIVE?", 44, Color(0.15, 0.12, 0.1))
	var theory := _sticky(Vector2(0.72, 0.32), "offwhite", Vector2(1.67, hh - 0.22), -0.03)
	_text(theory, "THEORY:\nWHO? HOW? WHY?", 38, Palette.COLORS["red"])
	# Stray tacks around the edges, as if old cases were pinned and pulled.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 12:
		var along := rng.randf_range(-hw + 0.15, hw - 0.15)
		var y := (hh - 0.06) if i % 2 == 0 else (-hh + 0.06)
		if i % 4 == 3:
			y = rng.randf_range(-0.6, 0.4)
			along = (-hw + 0.06) if i % 8 == 3 else (hw - 0.06)
		_pin(Vector3(along, y, 0), TACK_COLORS[i % TACK_COLORS.size()])


func _sticky(size: Vector2, color: String, at: Vector2, tilt: float) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(at.x, at.y, DECOR_Z)
	root.rotation.z = tilt
	add_child(root)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.002)
	m.mesh = bm
	m.material_override = Palette.mat(color)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	var t := _tack("red")
	t.position = Vector3(0, size.y / 2 - 0.035, 0.002)
	root.add_child(t)
	return root


func _text(parent: Node3D, text: String, size: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Fonts.hand()  # P29-09
	l.font_size = int(size * 1.15)
	l.pixel_size = 0.0022
	l.modulate = color
	l.outline_size = 0
	l.position = Vector3(0, -0.02, 0.0025)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _pin(at: Vector3, color: String) -> void:
	var t := _tack(color)
	t.position = Vector3(at.x, at.y, DECOR_Z + 0.002)
	add_child(t)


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


static func _short(s: String, n: int) -> String:
	return s if s.length() <= n else s.substr(0, n - 1) + "…"
