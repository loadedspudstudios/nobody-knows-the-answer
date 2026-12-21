class_name SheetRenderer
## P3-07: renders a sheet's content (title, excerpt, photo placeholder, timestamp, role) to a texture.

const COPY_SHADER: Shader = preload("res://assets/shaders/photocopy.gdshader")


static func render(host: Node, d: Dictionary) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Sheet.TEX_SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.transparent_bg = false
	var root := build_page(d)
	vp.add_child(root)
	host.add_child(vp)
	if str(d.get("kind", "")) == "selfie":  # P18-03: the page holds a 3D stage of its own, drawn first
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i: int in 3:
			await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return null
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## The page layout as Controls; also used by the full-screen reader.
static func build_page(d: Dictionary) -> Control:
	var page := ColorRect.new()
	page.color = Color(0.98, 0.97, 0.93)
	page.size = Vector2(Sheet.TEX_SIZE)
	page.custom_minimum_size = Vector2(Sheet.TEX_SIZE)
	var box := VBoxContainer.new()
	box.position = Vector2(28, 24)
	box.size = Vector2(Sheet.TEX_SIZE.x - 56, Sheet.TEX_SIZE.y - 48)
	box.add_theme_constant_override("separation", 10)
	page.add_child(box)
	var kind := str(d.get("kind", ""))
	UiKit.label(str(d.get("role", "")).to_upper(), 14, Color(0.45, 0.45, 0.45), box)
	UiKit.label(str(d.get("title", "")), 26, UiKit.INK, box)
	if kind in ["photo", "print", "mugshot", "map"]:
		var photo := ColorRect.new()
		photo.color = Color(0.78, 0.82, 0.86) if kind != "mugshot" else Color(0.95, 0.85, 0.55)
		photo.custom_minimum_size = Vector2(0, 150)
		box.add_child(photo)
		var cap := UiKit.label({"photo": "[ PHOTO ]", "print": "[ LIFTED PRINT ]", "mugshot": "[ MUGSHOT ]", "map": "[ MAP ]"}[kind], 18, Color(0.3, 0.3, 0.35), photo)
		cap.autowrap_mode = TextServer.AUTOWRAP_OFF
		cap.position = Vector2(12, 60)
	if kind == "selfie":
		box.add_child(_selfie(d))
	var body := UiKit.label(str(d.get("text", "")), 19 if kind != "theory" else 26, UiKit.INK, box)
	body.custom_minimum_size = Vector2(Sheet.TEX_SIZE.x - 56, 0)
	if str(d.get("stamp", "")) != "":
		var stamp := UiKit.label(str(d["stamp"]), 22, Color(0.75, 0.2, 0.2), box)
		stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if str(d.get("pby", "")) != "":  # P15-01: the footer says who printed it
		var foot := UiKit.label("PRINTED BY %s" % str(d["pby"]).to_upper(), 14, Color(0.45, 0.45, 0.45), page)
		foot.position = Vector2(28, Sheet.TEX_SIZE.y - 34)
	return page


## P18-03: a black and white halftone copy of whoever sat on the photocopier.
static func _selfie(d: Dictionary) -> Control:
	var size := Vector2i(Sheet.TEX_SIZE.x - 56, 390)
	var vp := UiKit.stage(size, Color(0.93, 0.93, 0.93))
	var v := CharacterLook.instantiate()
	CharacterLook.apply(v, d.get("cos", {}))
	v.rotation.y = 0.15
	vp.add_child(v)
	UiKit.pose(v, int(d.get("pose", 0)))
	var cam := Camera3D.new()
	cam.fov = 34
	cam.position = Vector3(0, 1.2, 2.7)
	cam.rotation.x = -0.05
	vp.add_child(cam)
	var tex := TextureRect.new()
	tex.custom_minimum_size = Vector2(size)
	tex.add_child(vp)
	tex.texture = vp.get_texture()
	var mat := ShaderMaterial.new()
	mat.shader = COPY_SHADER
	tex.material = mat
	return tex
