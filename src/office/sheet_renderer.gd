class_name SheetRenderer
## P3-07: renders a sheet's content (title, excerpt, photo placeholder, timestamp, role) to a texture.

const COPY_SHADER: Shader = preload("res://assets/shaders/photocopy.gdshader")


static func render(host: Node, d: Dictionary) -> Texture2D:
	var model := str(d.get("model", ""))
	if EvidenceView.has_model(model):  # P29-05: develop the evidence photo before the page is laid out
		await EvidenceView.photo(host, model)
		if not is_instance_valid(host) or not host.is_inside_tree():
			return null
	elif PageLook.has_picture(EvidenceType.of_sheet(d), ""):  # P24-02: a photo page always shows its photo
		await BoardPiece._cut_out(host, _prop(d))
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


static func _prop(d: Dictionary) -> String:
	return str((d.get("pin", {}) as Dictionary).get("prop", ""))


## The page layout as Controls; also used by the full-screen reader.
static func build_page(d: Dictionary) -> Control:
	var px := Sheet.page_px(d)
	var wide: bool = d.get("wide", false)
	var page := ColorRect.new()
	var type := EvidenceType.of_sheet(d)
	var edge := PageLook.inset(type)
	page.color = PageLook.paper(type)
	page.size = Vector2(px)
	page.custom_minimum_size = Vector2(px)
	var look := PageLook.new()
	look.type = type
	look.d = d
	look.size = Vector2(px)
	look.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(look)
	var box := VBoxContainer.new()
	box.position = Vector2(edge.x, edge.y)
	box.size = Vector2(px.x - edge.x - edge.z, px.y - edge.y - edge.w)
	box.add_theme_constant_override("separation", 10)
	page.add_child(box)
	# P29-02: typed on agency paper, with the picture taped on by hand.
	var kind := str(d.get("kind", ""))
	var width := px.x - edge.x - edge.z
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
	if pic == null:
		pic = BoardPiece._cutouts.get(_prop(d))
	if type == EvidenceType.PRINT:
		kind = "print"  # a print always looks like one, also when it came back from the lab
	var pictured := EvidenceView.has_model(str(d.get("model", ""))) or PageLook.has_picture(type, kind)
	var words := str(d.get("text", ""))
	var hand := kind in ["theory", EvidenceType.CLASH, EvidenceType.CHANCE] or type == EvidenceType.TIMELINE and kind == type
	var font := Fonts.hand() if hand else Fonts.typed()
	var room := px.y - (edge.y + 66.0) - (109.0 if d.has("label") else 70.0)
	room -= Fonts.bold().get_multiline_string_size(str(d.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, width, 31).y + 7.0
	var tall := 192.0
	if pictured and not wide and fit(words, font, width, room - tall - 7.0, 20) < 17:
		tall = 142.0  # P24: a lot to say, so a smaller picture
	if pictured:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(250.0 if wide else width, tall)
		if wide:  # the picture goes beside the words
			var row := UiKit.hbox(box, 14)
			row.add_child(slot)
			box = VBoxContainer.new()
			row.add_child(box)
		else:
			box.add_child(slot)
		var mid := slot.custom_minimum_size.x / 2
		if type == EvidenceType.STILL:
			var still := Still.new()
			still.pic = pic
			still.words = str(d.get("stamp", ""))
			still.size = Vector2(slot.custom_minimum_size.x, tall - 4.0)
			slot.add_child(still)
			var frame: Dictionary = (d.get("pin", {}) as Dictionary).get("frame", {})
			if not frame.is_empty():
				still.add_child(CctvFeed.framed(frame, Rect2(Vector2(7, 7), still.size - Vector2(14, 14))))
		elif type == EvidenceType.PHOTO:  # the whole width: this page IS the photo
			var scene := Scene.new()
			scene.pic = pic
			scene.ring = (d.get("pin", {}) as Dictionary).get("ring", false)
			scene.size = Vector2(slot.custom_minimum_size.x, tall - 4.0)
			slot.add_child(scene)
		else:
			PaperKit.photo(slot, Vector2(mid - (tall + 52.0) / 2, 10), Vector2(tall + 52.0, tall - 14.0), -1.6, pic, kind)
			PaperKit.tape(slot, Vector2(mid - 45, 0), 90, 3)
		if wide:
			width -= 264.0
	if kind == "selfie":
		box.add_child(_selfie(d))
	room = 235.0 - 40.0 if wide else room - (tall + 7.0 if pictured else 0.0)
	var body := PaperKit.write(words, fit(words, font, width, room, (28 if kind == "theory" else 40) if hand else 20), box, not hand)
	body.name = "Body"
	body.custom_minimum_size = Vector2(width, 0)
	if wide and kind != "theory":
		PaperKit.write("(the rest fell off the page)", 19, box, false, PaperKit.STAMP_RED).custom_minimum_size.x = width
	if str(d.get("stamp", "")) != "" and not (type == EvidenceType.STILL and pictured):
		var words_px := Fonts.typed().get_string_size(str(d["stamp"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 28.0
		PaperKit.stamp(page, Vector2(maxf(8.0, px.x - words_px - 24.0), px.y - 92.0), str(d["stamp"]), -5)
	if d.has("label"):  # P24-01
		var sticker := PageLook.LabelBit.new()
		sticker.d = d
		sticker.size = PageLook.LabelBit.SIZE
		sticker.position = Vector2(edge.x - 12.0, px.y - 100.0)
		sticker.rotation_degrees = -1.2
		page.add_child(sticker)
	elif str(d.get("pby", "")) != "":  # P15-01: the footer says who printed it
		var foot := PaperKit.write("PRINTED BY %s" % str(d["pby"]).to_upper(), 14, page, true, Color(0.45, 0.42, 0.38))
		foot.autowrap_mode = TextServer.AUTOWRAP_OFF
		foot.position = Vector2(28, px.y - 32)
	return page


## The biggest type that gets all the words into the room there is (a Label puts 3 px between its lines).
static func fit(words: String, font: Font, width: float, room: float, pt: int) -> int:
	while pt > 11:
		var h := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, width, pt).y
		if h + 3.0 * roundf(h / font.get_height(pt)) <= room:
			break
		pt -= 1
	return pt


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


## P24-02: a wide print with a white border, in the same light as the polaroid on the board.
class Scene:
	extends Control
	var pic: Texture2D
	var ring: bool = false  # P26-05

	func _draw() -> void:
		draw_style_box(RetroScreen.box(Color(0.99, 0.975, 0.94), Look.INK, 3, 4), Rect2(Vector2.ZERO, size))
		var r := Rect2(Vector2.ZERO, size).grow(-11)
		Look.gradient(get_canvas_item(), r, 0, Color(0.80, 0.68, 0.56), Color(0.52, 0.40, 0.36))
		Look.gradient(get_canvas_item(), Rect2(r.position + Vector2(0, r.size.y * 0.72), Vector2(r.size.x, r.size.y * 0.28)), 0, Color(0.50, 0.34, 0.26), Color(0.62, 0.42, 0.30))
		if pic:
			var s := pic.get_size() * minf(r.size.x / pic.get_width(), r.size.y / pic.get_height()) * 0.96
			draw_texture_rect(pic, Rect2(r.get_center() - s / 2, s), false)
		if ring:
			BoardPiece.red_ring(self, r.get_center(), Vector2(r.size.y * 0.62, r.size.y * 0.45), 6.0)


## P24-02: a frame off a security tape: grey, lined, and with the time burned into it.
class Still:
	extends Control
	var pic: Texture2D
	var words: String = ""

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(RetroScreen.box(Look.INK, Look.INK, 0, 6), r)
		paint(self, r.grow(-7), pic, words, 27)

	static func paint(on: CanvasItem, r: Rect2, picture: Texture2D, stamp: String, pt: int) -> void:
		Look.gradient(on.get_canvas_item(), r, 0, Color(0.60, 0.63, 0.62), Color(0.42, 0.45, 0.45))
		on.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.66), Vector2(r.size.x, r.size.y * 0.34)), Color(0.33, 0.36, 0.36))
		for i: int in 3:
			on.draw_rect(Rect2(r.position + Vector2(r.size.x * (0.06 + i * 0.34), r.size.y * 0.16), Vector2(r.size.x * 0.19, r.size.y * 0.50)), Color(0.36, 0.39, 0.40))
		if picture:
			var k := minf(r.size.x / picture.get_width(), r.size.y / picture.get_height()) * 0.96
			var s := picture.get_size() * k
			on.draw_texture_rect(picture, Rect2(r.get_center() - s / 2, s), false, Color(0.86, 0.92, 0.92))
		var y := r.position.y
		while y < r.end.y:
			on.draw_rect(Rect2(r.position.x, y, r.size.x, 2), Color(0, 0, 0, 0.16))
			y += 6.0
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var at := r.position + Vector2(10, 10) + c * (r.size - Vector2(20, 20))
			on.draw_line(at, at + Vector2(24 * (1 - 2 * c.x), 0), Color.WHITE, 3.0)
			on.draw_line(at, at + Vector2(0, 24 * (1 - 2 * c.y)), Color.WHITE, 3.0)
		var f := Fonts.terminal()
		on.draw_circle(r.position + Vector2(28, 30), 7, Look.RED)
		on.draw_string(f, r.position + Vector2(42, 30 + pt * 0.35), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, pt, Color.WHITE)
		if stamp != "":
			var w := f.get_string_size(stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, pt + 8).x
			var at := Vector2(r.end.x - w - 24, r.end.y - 20)
			on.draw_rect(Rect2(at + Vector2(-6, -(pt + 8) * 0.72), Vector2(w + 12, (pt + 8) * 0.9)), Color(0, 0, 0, 0.55))
			on.draw_string(f, at, stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, pt + 8, Color(0.98, 0.95, 0.55))
