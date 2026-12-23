class_name CaseDrawer
extends StaticBody3D
## P18-13, P32-02: a pull-out drawer in the central island. One per difficulty tier (CaseTiers): A, B and C along the
## top, D, E and F under them; the case folders of that tier lie inside. The host opens and closes it for everyone.
## It only opens in the lobby and shuts by itself once a case starts. A drawer in front of another one hides it, so
## opening either shuts its partner.

const SLOTS: int = 6  # folders that fit in one drawer: a front row of 3, then a back row tucked under it
const COLUMNS: int = 3
const BAY_X: float = 0.95
const TOP_Y: float = 0.465  # the feet of the two rows, on the island's own scale
const BOTTOM_Y: float = 0.13
const HEIGHT: float = 0.325
const PULL: float = 0.62
const SLIDE_S: float = 0.4

var tier: int = 0
var open: bool = false
var partner: CaseDrawer  # the one above or below
var folders: Array[CaseFolder] = []
var _home_z: float = 0.0
var _tween: Tween


static func letter(t: int) -> String:
	return str(CaseTiers.of(t + 1)["letter"])


## Base centre of a closed drawer in the island's frame (whose origin is `half` above the floor); it slides out along +Z.
static func place(t: int, half: float) -> Vector3:
	return Vector3((t % COLUMNS - 1) * BAY_X, (TOP_Y if t < COLUMNS else BOTTOM_Y) - half, 0.3925)


static func make(t: int, at: Vector3) -> CaseDrawer:
	var d := CaseDrawer.new()
	var rules := CaseTiers.of(t + 1)
	d.tier = t
	d.name = "Drawer%s" % letter(t)
	d.position = at
	d._home_z = at.z
	d.add_child(Toon.model("PROP_CaseDrawer"))
	# The box stops at the folder shelf, so folders lying on it can be aimed at from above.
	d._solid(Vector3(0.8, 0.215, 0.6), Vector3(0, 0.1075, -0.02))
	d._solid(Vector3(0.86, HEIGHT, 0.04), Vector3(0, HEIGHT / 2, 0.29))
	d._text("CASES %s" % letter(t), Vector3(-0.12, 0.22, 0.340), 60, 0.0014)
	var note := Node3D.new()
	note.name = "Sticky"
	note.position = Vector3(0.265, 0.205, 0.318)
	note.rotation.z = [-0.1, 0.07, -0.05, 0.06, -0.08, 0.1][t % 6]
	d.add_child(note)
	var paper := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 0.18, 0.004)
	paper.mesh = bm
	paper.material_override = Palette.mat(str(rules["note"]))
	note.add_child(paper)
	var word := str(rules["name"]).replace("UNSOLV", "UN-\nSOLV")
	var longest := word.get_slice("\n", word.count("\n")).length()
	d._text(word, Vector3(0, 0, 0.004), 60, minf(0.001, 0.0046 / longest), note, "white" if rules["note"] == "red" else "charcoal")
	var scene := load("res://assets/models/props/PROP_CaseFolder.glb") as PackedScene
	for i: int in SLOTS:
		var f := CaseFolder.make(i, scene.instantiate() as Node3D)
		f.drawer = d
		f.position = Vector3(-0.25 + 0.25 * (i % 3), 0.255 if i < 3 else 0.231, 0.11 if i < 3 else -0.135)
		f.rotation.y = [0.03, -0.02, 0.02, -0.03, 0.03, -0.02][i]
		d.add_child(f)
		d.folders.append(f)
	return d


func _solid(size: Vector3, pos: Vector3) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = pos
	add_child(c)


func _text(text: String, pos: Vector3, size: int, pixel: float, parent: Node3D = self, ink: String = "charcoal") -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = pixel
	l.modulate = Palette.COLORS[ink]
	l.outline_size = 0
	l.position = pos
	parent.add_child(l)


func _ready() -> void:
	Net.player_added.connect(func(peer: int) -> void:
		if open and multiplayer.is_server() and peer != 1:
			_c_set_open.rpc_id(peer, true))
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if multiplayer.is_server() and open and n not in [Session.State.LOBBY, Session.State.VOTE]:
			host_set_open(false))
	refresh()


func get_prompt(_player: Player) -> String:
	if open:
		return "[E] Close the Cases %s drawer" % letter(tier)
	if Session.state != Session.State.LOBBY:
		return "Cases %s (one case at a time)" % letter(tier)
	return "[E] Open Cases %s (%s)" % [letter(tier), str(CaseTiers.of(tier + 1)["name"]).to_lower()]


func host_interact(player: Player) -> void:
	var d := get_tree().current_scene.get_node_or_null("Director") as Director
	if d and d.is_ghost(player.peer_id):
		return
	if open or Session.state == Session.State.LOBBY:
		host_set_open(not open)


func host_set_open(value: bool) -> void:
	if not multiplayer.is_server() or value == open:
		return
	if value and partner and partner.open:
		partner._c_set_open.rpc(false)
	_c_set_open.rpc(value)


func refresh() -> void:
	for f: CaseFolder in folders:
		f.refresh()


@rpc("authority", "call_local", "reliable")
func _c_set_open(value: bool) -> void:
	if value == open:
		return
	open = value
	refresh()  # folders can only be aimed at while the drawer is open
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position:z", _home_z + (PULL if open else 0.0), SLIDE_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sfx.play_at(self, "door_open" if open else "door_close", -8.0, 12.0, 1.3)
