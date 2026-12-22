class_name TeamPhoto
## P21-01: the team photo. Nobody sends a picture: a record keeps what everyone wore and how they stood, and each machine
## takes the photo again from that. `people` = [{"name", "look": cosmetics, "pose": 0..2}].

const SIZE: Vector2i = Vector2i(880, 440)

static var _album: Dictionary = {}  # what it shows -> Texture2D


## A little studio with everyone in it. The caller adds it to the tree and frees it. Children "P0", "P1"... are the people.
static func studio(people: Array, size: Vector2i = SIZE) -> SubViewport:
	var vp := UiKit.stage(size, Color(0.80, 0.70, 0.55))
	vp.name = "Studio"
	var n := maxi(1, people.size())
	var wide := maxf(3.0, n * 0.95 + 1.2)
	for b: Array in [[Vector3(14, 3, 0.1), Vector3(0, 2.4, -0.75), "cream"], [Vector3(14, 0.9, 0.12), Vector3(0, 0.45, -0.75), "wainscot"],
			[Vector3(14, 0.06, 0.16), Vector3(0, 0.93, -0.75), "darkwood"], [Vector3(14, 0.1, 6), Vector3(0, -0.05, 1), "carpet"]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = b[0]
		m.mesh = box
		m.position = b[1]
		m.material_override = Palette.mat(b[2])
		vp.add_child(m)
	for i: int in people.size():
		var v := CharacterLook.instantiate()
		v.name = "P%d" % i
		CharacterLook.apply(v, people[i].get("look", {}))
		v.position = Vector3((i - (n - 1) / 2.0) * 0.95, 0, 0.12 if i % 2 == 0 else -0.1)
		v.rotation.y = -0.16 * (i - (n - 1) / 2.0)
		vp.add_child(v)
		pose(vp, i, int(people[i].get("pose", 0)))
	var cam := Camera3D.new()
	cam.fov = 30
	var aspect := float(size.x) / size.y
	var tall := maxf(2.35, wide / aspect)
	cam.position = Vector3(0, tall * 0.44, tall / 2.0 / tan(deg_to_rad(15)))
	vp.add_child(cam)
	return vp


static func pose(vp: SubViewport, who: int, which: int) -> void:
	var v := vp.get_node_or_null("P%d" % who) as Node3D
	if v:
		UiKit.pose(v, which)


## A finished photo, or null when there is nobody in it or nothing to draw with.
static func take(at: Node, people: Array, size: Vector2i = SIZE) -> Texture2D:
	if people.is_empty() or DisplayServer.get_name() == "headless":
		return null
	var key := "%s %s" % [size, JSON.stringify(people.map(func(p: Dictionary) -> Array: return [p.get("look"), p.get("pose")]))]
	if not _album.has(key):
		var vp := studio(people, size)
		at.add_child(vp)
		for i: int in 3:
			await RenderingServer.frame_post_draw
		if not is_instance_valid(vp):
			return null
		var img := vp.get_texture().get_image()
		vp.queue_free()
		if _album.size() > 40:
			_album.clear()
		_album[key] = ImageTexture.create_from_image(img)
	return _album[key]
