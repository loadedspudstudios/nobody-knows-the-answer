class_name OfficeGrowth
extends Node3D
## P21-06: what the agency's reputation has paid for. Each thing appears in the lobby after the case that earned it and
## stays for good. Everything here is built from Director.agency_public, so it is the same for everyone.

const UNLOCKS: Array[Dictionary] = [
	{"id": "shelf", "rep": 10, "name": "a trophy shelf"},
	{"id": "kitchenette", "rep": 20, "name": "a kitchenette"},
	{"id": "board", "rep": 35, "name": "a bigger board"},
]

## P21-06: gold badge cases that fit on the shelf.
const DEPTH: float = 14.0  # the office, front to back
const CUPS: int = 10
const BOARD_EXTRA: float = 1.8

signal grew(names: Array)

var _built: Dictionary = {}  # id -> true
var _cups: Array[Node3D] = []


## The unlocks between two reputations.
static func opened(rep0: int, rep1: int) -> Array:
	return UNLOCKS.filter(func(u: Dictionary) -> bool: return rep0 < int(u["rep"]) and rep1 >= int(u["rep"]))


## Builds whatever `pub` (Director.agency_public) has paid for and isn't here yet. Between cases only: nothing in the
## office moves while people are working.
func refresh(office: Node3D, pub: Dictionary) -> void:
	var fresh: Array = []
	var first := _built.is_empty() and not has_meta(&"looked")
	set_meta(&"looked", true)
	for u: Dictionary in UNLOCKS:
		if int(pub.get("reputation", 0)) >= int(u["rep"]) and not _built.has(u["id"]):
			_built[u["id"]] = true
			fresh.append(u["name"])
			match u["id"]:
				"shelf":
					_shelf()
				"kitchenette":
					_kitchenette(office)
				"board":
					_board(office.get_node("InvestigationBoard") as InvestigationBoard)
	if _built.has("shelf"):
		_fill_shelf(mini(CUPS, int(pub.get("golds", 0))))
	if not fresh.is_empty() and not first:
		grew.emit(fresh)


const SHELF_AT: Vector3 = Vector3(7.1, 1.12, DEPTH / 2 - 0.26)


func _shelf() -> void:
	var m := Toon.model("PROP_TrophyShelf")
	m.name = "TrophyShelf"
	m.position = SHELF_AT
	m.rotation.y = PI
	add_child(m)
	var plate := Label3D.new()
	plate.text = "THINGS WE GOT RIGHT"
	plate.font_size = 40
	plate.pixel_size = 0.0018
	plate.modulate = Palette.COLORS["gold"]
	plate.outline_size = 0
	plate.position = Vector3(0, -0.09, 0.13)
	m.add_child(plate)
	var back := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.78, 0.1, 0.02)
	back.mesh = box
	back.material_override = Palette.mat("darkwood")
	back.position = Vector3(0, -0.09, 0.115)
	m.add_child(back)


## One cup for every gold badge, left to right as you look at it.
func _fill_shelf(n: int) -> void:
	while _cups.size() < n:
		var i := _cups.size()
		var cup := Toon.model("PROP_TrophyCup")
		cup.position = SHELF_AT + Vector3(0.6 - (i % 5) * 0.3, 0.051 + 0.46 * (1 - i / 5), 0.02)
		cup.rotation.y = PI + (0.12 if i % 2 == 0 else -0.1)
		add_child(cup)
		_cups.append(cup)


func _kitchenette(office: Node3D) -> void:
	var f: Fixture = office.call("_fixture", "Kitchenette", "kitchenette", "Raid the", ["{name} finds a sandwich labelled EVIDENCE. {name} puts it back.", "The microwave says 0:00. It has always said 0:00.",
			"A note on the fridge: 'Whoever keeps eating my clues, stop.'"] as Array[String], Vector3(-8.25, 0.0, DEPTH / 2 - 0.41), Vector3(1.5, 1.72, 0.58), "mint",
		"res://assets/models/props/PROP_Kitchenette.glb", 1.0, PI)
	f.add_to_group("office_growth")


func _board(board: InvestigationBoard) -> void:
	InvestigationBoard.extra = BOARD_EXTRA
	var top := InvestigationBoard.H / 2
	var tall := top - InvestigationBoard.EXTRA_BOTTOM
	var mid := (top + InvestigationBoard.EXTRA_BOTTOM) / 2
	var edge := -InvestigationBoard.W / 2
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(BOARD_EXTRA, tall, InvestigationBoard.DEPTH)
	col.shape = shape
	col.position = Vector3(edge - BOARD_EXTRA / 2, mid, 0)
	board.add_child(col)
	var west := board.get_node("FrameWest") as Node3D
	west.free()
	for b: Array in [["cork", shape.size, col.position],
			["darkwood", Vector3(BOARD_EXTRA, 0.12, 0.1), Vector3(edge - BOARD_EXTRA / 2 - 0.12, top + 0.06, 0.02)],
			["darkwood", Vector3(BOARD_EXTRA + 0.12, 0.12, 0.1), Vector3(edge - BOARD_EXTRA / 2 - 0.06, InvestigationBoard.EXTRA_BOTTOM - 0.06, 0.02)],
			["darkwood", Vector3(0.12, tall, 0.1), Vector3(edge - BOARD_EXTRA - 0.06, mid, 0.02)],
			["darkwood", Vector3(0.12, InvestigationBoard.H - tall - 0.12, 0.1), Vector3(edge - 0.06, -top + (InvestigationBoard.H - tall - 0.12) / 2, 0.02)],
			["offwhite", Vector3(1.5, 0.19, 0.01), Vector3(edge - BOARD_EXTRA / 2, 0.99, 0.045)]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = b[1]
		m.mesh = box
		m.position = b[2]
		m.material_override = Palette.mat(b[0])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		board.add_child(m)
		if b[0] == "darkwood":
			Toon.outline(m, 0.01)
	var l := Label3D.new()
	l.text = "LOOSE ENDS"
	l.font = Fonts.typed()
	l.font_size = 38
	l.pixel_size = 0.005
	l.modulate = Palette.COLORS["charcoal"]
	l.outline_size = 0
	l.position = Vector3(edge - BOARD_EXTRA / 2, 0.955, 0.052)
	board.add_child(l)
