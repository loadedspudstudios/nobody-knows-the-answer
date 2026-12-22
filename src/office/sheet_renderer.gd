class_name SheetRenderer
## P3-07: renders a sheet's content (title, excerpt, photo placeholder, timestamp, role) to a texture.

const COPY_SHADER: Shader = preload("res://assets/shaders/photocopy.gdshader")


static func render(host: Node, d: Dictionary) -> Texture2D:
	var model := str(d.get("model", ""))
	if EvidenceView.has_model(model):  # P29-05: develop the evidence photo before the page is laid out
		await EvidenceView.photo(host, model)
		if not is_instance_valid(host) or not host.is_inside_tree():
			return null
	var vp := SubViewport.new()
	vp.size = Sheet.page_px(d)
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
	var px := Sheet.page_px(d)
	var wide: bool = d.get("wide", false)
	var page := ColorRect.new()
	page.color = PaperKit.PAPER
	page.size = Vector2(px)
	page.custom_minimum_size = Vector2(px)
	var box := VBoxContainer.new()
	box.position = Vector2(28, 24)
	box.size = Vector2(px.x - 56, px.y - 48)
	box.add_theme_constant_override("separation", 10)
	page.add_child(box)
	# P29-02: typed on agency paper, with the picture taped on by hand.
	var kind := str(d.get("kind", ""))
	var width := px.x - 56.0
	box.add_theme_constant_override("separation", 7)
	var head := UiKit.hbox(box, 8)
	PaperKit.write(str(d.get("role", "")).to_upper(), 15, head, true, Color(0.40, 0.37, 0.34))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	PaperKit.write("THE NOBODY AGENCY", 15, head, true, Color(0.62, 0.57, 0.50))
	PaperKit.make(PaperKit.Bit.RULE, box, Vector2.ZERO, Vector2(width, 4))
	var title := PaperKit.write(str(d.get("title", "")), 31, box)
	title.custom_minimum_size.x = width
	title.add_theme_constant_override("line_spacing", -5)
	var pic := EvidenceView.cached(str(d.get("model", "")))
	if pic or kind in ["photo", "print", "mugshot", "map"]:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(250.0 if wide else width, 192)
		if wide:  # the picture goes beside the words
			var row := UiKit.hbox(box, 14)
			row.add_child(slot)
			box = VBoxContainer.new()
			row.add_child(box)
		else:
			box.add_child(slot)
		var mid := slot.custom_minimum_size.x / 2
		PaperKit.photo(slot, Vector2(mid - 122, 10), Vector2(244, 178), -1.6, pic, kind)
		PaperKit.tape(slot, Vector2(mid - 45, 0), 90, 3)
		if wide:
			width -= 264.0
	if kind == "selfie":
		box.add_child(_selfie(d))
	var words := str(d.get("text", ""))
	var hand := kind == "theory"
	var pt := 28 if hand else 20
	var room := 300.0 if pic or kind in ["photo", "print", "mugshot", "map"] else 440.0
	if wide:
		room = 235.0
	var font := Fonts.hand() if hand else Fonts.typed()
	while pt > 14 and font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, width, pt).y > room - 40.0:
		pt -= 1
	var body := PaperKit.write(words, pt, box, not hand)
	body.custom_minimum_size = Vector2(width, 0)
	if wide and kind != "theory":
		PaperKit.write("(the rest fell off the page)", 19, box, false, PaperKit.STAMP_RED).custom_minimum_size.x = width
	if str(d.get("stamp", "")) != "":
		var words_px := Fonts.typed().get_string_size(str(d["stamp"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 28.0
		PaperKit.stamp(page, Vector2(maxf(8.0, px.x - words_px - 24.0), px.y - 92.0), str(d["stamp"]), -5)
	if str(d.get("pby", "")) != "":  # P15-01: the footer says who printed it
		var foot := PaperKit.write("PRINTED BY %s" % str(d["pby"]).to_upper(), 14, page, true, Color(0.45, 0.42, 0.38))
		foot.autowrap_mode = TextServer.AUTOWRAP_OFF
		foot.position = Vector2(28, px.y - 32)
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
