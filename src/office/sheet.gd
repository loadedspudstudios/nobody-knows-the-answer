class_name Sheet
extends Prop
## P3-07/P3-08: a printed sheet of paper. Its content is public (printing is how private evidence
## becomes shared). Every peer renders the page to a texture locally from the replicated data.

const SIZE: Vector2 = Vector2(0.21, 0.297)
const TEX_SIZE: Vector2i = Vector2i(420, 594)

var data: Dictionary = {}
var _face: MeshInstance3D


## P20-06: the sideways printer turns the paper round.
static func page_px(d: Dictionary) -> Vector2i:
	return Vector2i(TEX_SIZE.y, TEX_SIZE.x) if d.get("wide", false) else TEX_SIZE


static func make_sheet(d: Dictionary) -> Sheet:
	var paper := Vector2(SIZE.y, SIZE.x) if d.get("wide", false) else SIZE
	var shape := BoxShape3D.new()
	shape.size = Vector3(paper.x, 0.02, paper.y)  # thicker than it looks so it can't tunnel
	var visual := Node3D.new()
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(paper.x, 0.003, paper.y)
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.97, 0.93)
	mat.roughness = 0.95
	mesh.material_override = mat
	visual.add_child(mesh)
	# P29-05: the page itself lies on top of the paper, whole and the right way up (a box face only fits a slice of it).
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = paper
	q.orientation = PlaneMesh.FACE_Y
	face.mesh = q
	face.position.y = 0.0022
	face.visible = false  # until the page is rendered
	var ink := mat.duplicate() as StandardMaterial3D
	ink.albedo_color = Color.WHITE
	face.material_override = ink
	mesh.add_child(face)
	var s := Sheet.new()
	# Prop.make builds collision, visual and the transform synchronizer; copy its children over.
	var base := Prop.make(str(d["name"]), "", shape, visual, 0.05)
	for c: Node in base.get_children():
		base.remove_child(c)
		s.add_child(c)
	base.free()
	s.name = str(d["name"])
	s.mass = 0.05
	s.data = d
	s.display_name = "sheet: %s" % str(d["title"]).left(32)
	s._face = face
	s.position = d["pos"]
	s.rest_height = 0.012
	s.linear_damp = 1.5
	s.angular_damp = 3.0
	return s


static func find_last(tree: SceneTree) -> Sheet:
	var nodes := tree.get_nodes_in_group("sheets")
	return nodes[nodes.size() - 1] as Sheet if not nodes.is_empty() else null


func _ready() -> void:
	super._ready()
	add_to_group("sheets")
	# P5-09: printed evidence is never replicated to office ghosts (late joiners). The filter runs when a
	# peer connects, so a mid-case joiner never even receives the spawn.
	var sync := get_node_or_null("Sync") as MultiplayerSynchronizer
	if sync and multiplayer.is_server():
		sync.add_visibility_filter(func(peer: int) -> bool:
			var d := _director()
			return d == null or not _ghost_now(d, peer))
	if multiplayer.is_server() and data.has("vel"):
		linear_velocity = data["vel"]
	if DisplayServer.get_name() != "headless":
		_render.call_deferred()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	# P19-05: paper is so thin that a hard landing can leave it pressed into the carpet, where nobody would find it.
	if multiplayer.is_server() and holder_id == 0 and not freeze and global_position.y < 0.004 and global_position.y > -0.3 and linear_velocity.y > -1.0:
		global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y), Vector3(global_position.x, 0.012, global_position.z))
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO


func _render() -> void:
	var tex := await SheetRenderer.render(self, data)
	if tex and is_instance_valid(_face):
		(_face.material_override as StandardMaterial3D).albedo_texture = tex
		_face.visible = true


func get_prompt(player: Player) -> String:
	if holder_id != 0 or player.is_holding():
		return ""
	var d := _director()
	if d and d.is_ghost(player.peer_id):
		return ""  # ghosts can't touch evidence
	return "[E] Pick up %s" % display_name


static func _ghost_now(d: Director, peer: int) -> bool:
	## A peer still connecting mid-case is not in Net.players yet; treat it as a ghost too.
	return d.is_ghost(peer) or (not Net.players.has(peer) and Session.state != Session.State.LOBBY and Session.state != Session.State.VOTE)


## Called when ghosts return to the lobby (or for tests) so visibility is re-checked.
static func refresh_visibility(tree: SceneTree) -> void:
	for n: Node in tree.get_nodes_in_group("sheets"):
		var sync := n.get_node_or_null("Sync") as MultiplayerSynchronizer
		if sync:
			sync.update_visibility()
