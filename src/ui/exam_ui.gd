class_name ExamUI
extends CanvasLayer
## P25-01..03: the exam table in the Forensics Lab. A sealed bag comes off the tray; turn the thing under the UV lamp
## until a print glows; photograph it dead centre; let the lab's computer find whose it is. Then pack it.

const DESIGN: Vector2 = Vector2(1100, 680)
const MAT: Rect2 = Rect2(44, 96, 760, 540)
const SIDE: Rect2 = Rect2(828, 96, 230, 540)
const LAMP: float = 92.0
const FRAME: Vector2 = Vector2(210, 210)
const SWAY: float = 16.0  # nobody's hands are that steady

var _desk: Desk
var _panel: RetroScreen
var _id: String = ""
var _open: Dictionary = {}  # job id -> the seal has been cut
var _screen: String = ""  # what is on the table now, so a refresh doesn't put the thing down
var _mat: EvidenceView
var _over: Overlay
var _said: Label


func _ready() -> void:
	layer = 6
	_desk = Desk.make(self, DESIGN, Desk.Top.STEEL, 0.92)
	_desk.closed.connect(close)
	_panel = RetroScreen.new()
	_panel.visible = false
	add_child(_panel)
	UiKit.fit(_panel, RetroScreen.DESIGN)
	UiKit.backdrop(_panel)
	_panel.set_app("LabRat 98", "C:\\LABRAT\\PRINTS\\COMPARE.EXE")
	_panel.show_tabs(false)
	_panel.closed.connect(close)
	_work().exam_opened.connect(_on_open)
	_work().jobs_changed.connect(func(id: String) -> void:
		if is_open() and (id == _id or id == ""):
			_refresh())
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			_open = {}
			close())


func _work() -> Casework:
	return get_parent().get_node("Casework") as Casework


func is_open() -> bool:
	return _desk.visible or _panel.visible


func close() -> void:
	if not is_open():
		return
	_desk.visible = false
	_panel.visible = false
	_screen = ""
	_set_modal(false)


func _set_modal(on: bool) -> void:
	Activity.report(self, "room", on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = not on


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause_menu") and not _pack().is_open():
		close()
		get_viewport().set_input_as_handled()


func _pack() -> PackUI:
	return get_parent().get_node("PackUI") as PackUI


func _on_open(id: String) -> void:
	_id = id
	_screen = ""
	if not is_open():
		_set_modal(true)
	_refresh()


func _refresh() -> void:
	var v := _work().mine(_id)
	if v.is_empty():
		close()
		return
	var step := "done" if v["done"] else str((v["now"] as Dictionary)["type"])
	if step in ["compare", "done"]:
		_show_computer(step)
	elif not _open.get(_id, false):
		_show_bag(v)
	else:
		_show_table(v, step)


# --- the sealed bag -------------------------------------------------------------------------------

func _show_bag(v: Dictionary) -> void:
	_panel.visible = false
	_desk.visible = true
	_screen = "bag"
	_desk.lay_out("LAB TRAY", "One sealed bag")
	var bag := Bag.new()
	bag.words = str(v["title"])
	_desk.add_child(bag)
	bag.position = Vector2(350, 88)
	bag.size = Vector2(400, 470)
	bag.take(str(v["model"]))
	var b := PaperKit.tab("✂  Cut the seal", func() -> void: _cut(bag), _desk, Look.GOLD, 30)
	b.position = Vector2(425, 586)
	b.size = Vector2(250, 60)


func _cut(bag: Bag) -> void:
	if bag.cut:
		return
	bag.cut = true
	bag.queue_redraw()
	Sfx.play_ui(get_tree(), "paper")
	await get_tree().create_timer(0.35).timeout
	_open[_id] = true
	if _desk.visible and _screen == "bag":
		_refresh()


# --- the lamp and the camera -----------------------------------------------------------------------

func _show_table(v: Dictionary, step: String) -> void:
	var now: Dictionary = v["now"]
	if _screen != step:
		_screen = step
		_panel.visible = false
		_desk.visible = true
		_desk.lay_out("EXAM TABLE", "Drag to turn it. Scroll to zoom.")
		_mat = EvidenceView.make(str(v["model"]), MAT.size)
		_desk.add_child(_mat)
		_mat.position = MAT.position
		_mat.size = MAT.size
		_over = Overlay.new()
		_over.view = _mat
		_over.camera = step == "photo"
		_mat.add_child(_over)
		_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_over.picked.connect(func(i: int) -> void: _send(i))
		_over.shot.connect(_shoot)
		var pic := Toon3D.make("PROP_PhotoCamera" if step == "photo" else "PROP_Magnifier", Vector2(SIDE.size.x, 150))
		_desk.add_child(pic)
		pic.position = SIDE.position
		var how := "PHOTOGRAPH IT" if step == "photo" else "FIND THE PRINT"
		PaperKit.line(how, 30, _desk, SIDE.position + Vector2(6, 160), true, Look.INK)
		PaperKit.paragraph(str(now["prompt"]), 26, _desk, Rect2(SIDE.position + Vector2(6, 204), Vector2(SIDE.size.x - 6, 116)), false, 18)
		PaperKit.make(PaperKit.Bit.STICKY, _desk, SIDE.position + Vector2(0, 336), Vector2(SIDE.size.x, 196), 1.2, InvestigationBoard.STICKY)
		_said = PaperKit.paragraph("", 25, _desk, Rect2(SIDE.position + Vector2(14, 348), Vector2(SIDE.size.x - 28, 172)), false, 16)
	_over.spots = (now.get("options", []) as Array).map(func(o: Dictionary) -> Vector3: return _at(o["at"])) if step == "uv" else [_at(now["at"])]
	_over.used = now["used"]
	_said.text = str(v["last"]) if str(v["last"]) != "" else "Three spots glow. One is a fingerprint."


static func _at(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _send(payload: Variant) -> void:
	var v := _work().mine(_id)
	if v.is_empty() or v["done"] or Time.get_ticks_msec() < int(v["lock_until_ms"]):
		return
	_work().request_step.rpc_id(1, _id, int(v["step"]), payload)


func _shoot(off: float) -> void:
	Sfx.play_ui(get_tree(), "camera")
	_send(off)


# --- the print database ----------------------------------------------------------------------------

func _show_computer(step: String) -> void:
	if _screen == step:
		return
	var was_dark := not _panel.visible
	_screen = step
	_desk.visible = false
	_panel.visible = true
	if was_dark:
		_panel.power_on()
	_panel.clear_body()
	var page := RetroScreen.page(_panel.body)
	if step == "compare":
		page.add_child(CaseworkView.make(_id, 1100))
		return
	var v := _work().mine(_id)
	var item := CaseworkView.item_of(self, str(v["eid"]))
	var inv := get_parent().get_node("Investigation") as Investigation
	var name := ""
	var got: Dictionary = inv.compares.get(v["eid"], {})
	for i: int in got:
		if got[i]:
			name = str(inv.suspects[i]).to_upper()
	var out := RetroScreen.terminal(page)
	RetroScreen.print_line(out, "C:\\LABRAT> COMPARE.EXE /ALL", 24, RetroScreen.PHOSPHOR.darkened(0.3))
	RetroScreen.print_line(out, "MATCH: %s" % name, 62, Color(0.75, 1.0, 0.8))
	RetroScreen.print_line(out, "%d%%  ·  VERIFIED" % int(item.get("confidence", 0)), 46)
	RetroScreen.print_line(out, str(item.get("title", "")), 26, RetroScreen.PHOSPHOR.darkened(0.15))
	UiKit.label(str(item.get("body", "")), 24, UiKit.INK, page)
	var b := RetroScreen.button("Pack it (1 sheet)", func() -> void: _pack().open(item), page, true)
	b.custom_minimum_size = Vector2(240, 52)
	b.disabled = item.is_empty() or int(inv.paper.get(v["role"], 0)) <= 0


## P25-01: the dark. A violet lamp follows the mouse, and what it falls on glows. Or the camera's viewfinder.
class Overlay:
	extends Control
	signal picked(i: int)
	signal shot(off: float)
	var view: EvidenceView
	var camera: bool = false
	var spots: Array = []
	var used: Array = []
	var _mouse: Vector2 = Vector2(-999, -999)
	var _flash: float = 0.0
	var _down: Vector2 = Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE  # the thing underneath still turns
		view.gui_input.connect(_input_on_view)

	func _input_on_view(ev: InputEvent) -> void:
		if ev is InputEventMouse:
			_mouse = (ev as InputEventMouse).position
		var mb := ev as InputEventMouseButton
		if mb and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_down = mb.position
			elif mb.position.distance_to(_down) < 8.0:  # a click, not a turn
				_click()

	func _click() -> void:
		if camera:
			_flash = 1.0
			var at := view.spot_at(spots[0])
			shot.emit(at.distance_to(lens()) / (FRAME.y / 2.0) if view.facing_front(spots[0]) else 1.0)
			return
		for i: int in spots.size():
			if not (i in used) and view.facing_front(spots[i]) and view.spot_at(spots[i]).distance_to(_mouse) < 34.0:
				picked.emit(i)
				return

	## Where the camera really points: the mouse, and a bit of a wobble.
	func lens() -> Vector2:
		var t := Time.get_ticks_msec() / 1000.0
		return _mouse + Vector2(sin(t * 1.7), cos(t * 2.3)) * SWAY

	func _process(delta: float) -> void:
		_flash = maxf(0.0, _flash - delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		if camera:
			_viewfinder()
		else:
			_lamp()
		if _flash > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, _flash))

	func _lamp() -> void:
		var dark := Color(0.05, 0.03, 0.14, 0.80)
		if _mouse.x < 0:
			draw_rect(Rect2(Vector2.ZERO, size), dark)
			draw_string(Fonts.bold(), Vector2(0, size.y / 2), "Move the UV lamp over it", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color(0.75, 0.65, 1.0))
			return
		# The dark, with a round hole in it.
		var ring := PackedVector2Array()
		for i: int in 49:
			ring.append(_mouse + Vector2.from_angle(TAU * i / 48.0) * LAMP)
		for i: int in 48:
			var a := ring[i]
			var b := ring[i + 1]
			var far := (size.x + size.y) * 1.5
			draw_colored_polygon(PackedVector2Array([a, b, _mouse + (b - _mouse).normalized() * far, _mouse + (a - _mouse).normalized() * far]), dark)
		draw_circle(_mouse, LAMP, Color(0.42, 0.18, 0.95, 0.30))
		draw_arc(_mouse, LAMP, 0, TAU, 48, Color(0.75, 0.60, 1.0), 4.0, true)
		for i: int in spots.size():
			var at := view.spot_at(spots[i])
			var near := 1.0 - at.distance_to(_mouse) / LAMP
			if near <= 0.0 or not view.facing_front(spots[i]):
				continue
			var gone := i in used
			var glow := Color(0.55, 0.60, 0.65) if gone else Color(0.62, 1.0, 0.72)
			var a := clampf(0.35 + near, 0.0, 1.0) * (0.4 if gone else 1.0)
			draw_circle(at, 26, Color(glow, a * 0.30))
			for r: float in [6.0, 11.0, 16.0, 21.0]:
				draw_arc(at, r, 0.4 * i, 0.4 * i + TAU * 0.86, 20, Color(glow, a), 2.6, true)

	func _viewfinder() -> void:
		var at := view.spot_at(spots[0])
		if view.facing_front(spots[0]):
			for r: float in [5.0, 9.0, 13.0, 17.0]:
				draw_arc(at, r, 0.2, TAU * 0.86, 20, Color(0.10, 0.10, 0.16, 0.85), 2.2, true)
		if _mouse.x < 0:
			return
		var c := lens()
		var f := Rect2(c - FRAME / 2, FRAME)
		var ok: bool = view.facing_front(spots[0]) and at.distance_to(c) / (FRAME.y / 2.0) <= Casework.CLEAN_SHOT
		var col := Color(0.50, 1.0, 0.60) if ok else Color(1, 1, 1, 0.95)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p := f.get_center() + corner * FRAME / 2
			draw_line(p, p - Vector2(corner.x * 38, 0), Look.INK, 8.0)
			draw_line(p, p - Vector2(0, corner.y * 38), Look.INK, 8.0)
			draw_line(p, p - Vector2(corner.x * 38, 0), col, 4.0)
			draw_line(p, p - Vector2(0, corner.y * 38), col, 4.0)
		draw_line(c - Vector2(12, 0), c + Vector2(12, 0), col, 3.0)
		draw_line(c - Vector2(0, 12), c + Vector2(0, 12), col, 3.0)
		draw_string_outline(Fonts.terminal(), f.position + Vector2(8, FRAME.y + 26), "SHARP" if ok else "CENTRE IT", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 10, Look.INK)
		draw_string(Fonts.terminal(), f.position + Vector2(8, FRAME.y + 26), "SHARP" if ok else "CENTRE IT", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, col)


## A clear bag with a red seal across the top.
class Bag:
	extends Control
	var words: String = ""
	var cut: bool = false
	var _pic: Texture2D

	func take(model: String) -> void:
		if DisplayServer.get_name() == "headless":
			return
		if BoardPiece._cutouts.get(model) == null:
			await BoardPiece._cut_out(self, model)
		_pic = BoardPiece._cutouts.get(model)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Look.slab(Color(0.88, 0.93, 0.95), 5, 20, 0, 0, 8).draw(get_canvas_item(), r)
		if _pic:
			var k := minf(300.0 / _pic.get_width(), 230.0 / _pic.get_height())
			var s := _pic.get_size() * k
			draw_texture_rect(_pic, Rect2(Vector2(size.x / 2 - s.x / 2, 190 - s.y / 2 + 20), s), false)
		draw_colored_polygon(PackedVector2Array([Vector2(60, 90), Vector2(130, 90), Vector2(70, 320), Vector2(24, 320)]), Color(1, 1, 1, 0.35))
		var tape := Rect2(0, 26, size.x, 44)
		if cut:
			draw_rect(Rect2(0, 26, size.x / 2 - 14, 44), Look.RED)
			draw_rect(Rect2(size.x / 2 + 14, 32, size.x / 2 - 14, 44), Look.RED)
		else:
			draw_rect(tape, Look.RED)
			draw_string(Fonts.bold(), Vector2(0, 58), "SEALED  ·  EVIDENCE  ·  SEALED", HORIZONTAL_ALIGNMENT_CENTER, size.x, 25, Color.WHITE)
		var card := Rect2(34, 336, size.x - 68, 108)
		Look.slab(Look.CARD, 3, 8, 0, 0, 3).draw(get_canvas_item(), card)
		draw_multiline_string(Fonts.hand(), card.position + Vector2(14, 42), words, HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 28, 30, 2, Look.INK)


## A small picture of a tool.
class Toon3D:
	static func make(model: String, box: Vector2) -> TextureRect:
		var vp := UiKit.stage(Vector2i(box * 1.5), Color(0, 0, 0, 0))
		vp.msaa_3d = Viewport.MSAA_4X
		var m := Toon.model(model, 0.006)
		vp.add_child(m)
		var aabb := AABB()
		for n: Node in [m] + m.find_children("*", "MeshInstance3D", true, false):
			if n is MeshInstance3D:
				aabb = (n as MeshInstance3D).mesh.get_aabb()
		var cam := Camera3D.new()
		cam.fov = 26.0
		cam.near = 0.01
		vp.add_child(cam)
		var reach := maxf(aabb.size.length(), 0.05)
		cam.look_at_from_position(aabb.get_center() + Vector3(0.35, 0.45, 1.0).normalized() * reach * 2.1, aabb.get_center())
		var t := TextureRect.new()
		t.custom_minimum_size = box
		t.size = box
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_child(vp)
		t.texture = vp.get_texture()
		return t
