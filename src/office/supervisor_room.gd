class_name SupervisorRoom
extends Node3D
## P18-16: the Supervisor's glass office. Nobody ever sees him: the tall chair is always turned away.
## The blinds react to the office. The host picks one of three states and tells every peer:
##   SHUT  the normal state, and during a fire drill (he hides)
##   PEEK  a few slats bent apart: a knock, a jammed printer, or just checking on everyone now and then
##   OPEN  while the phone rings (until 3 s after) and in the last minute of a case
## Only for looks: nothing here reads or shows case data.
## Local frame: origin on the floor in the middle of the 3 x 3 m room; glass on the west (-X) and south (+Z) sides.

enum Blinds { SHUT, PEEK, OPEN }

const HALF: float = 1.5
const BLIND_Y0: float = 0.5
const BLIND_Y1: float = 2.4
const SLAT_GAP: float = 0.055
const SLAT_W: float = 0.062
const PEEK_Y: float = 1.5  # eye height
const PEEK_BAND: float = 0.17
const SHUT_TILT: float = 1.4  # radians from flat
const HOLD_S: float = 3.0
const KNOCK_S: float = 2.5
const LAST_CALL_S: float = 60.0
const PEEK_GAP: Vector2 = Vector2(35.0, 80.0)  # seconds between random peeks
const PEEK_LEN: Vector2 = Vector2(3.0, 6.0)

var blinds: Blinds = Blinds.SHUT
## Off in the autotest, so random peeks don't get in the way of its checks.
var random_peeks: bool = true

var _slats: Array[MultiMeshInstance3D] = []
var _pose: Array[float] = [0.0, 0.0]  # how far the peek band and the rest are open (0 shut, 1 open)
var _tween: Tween
var _chair: Node3D
var _lamp: OmniLight3D
var _clear_glass := StandardMaterial3D.new()
# host only
var _hold_until: int = 0
var _peek_until: int = 0
var _next_peek: int = 0
var _was_ringing: bool = false


func _ready() -> void:
	random_peeks = not OS.get_cmdline_user_args().has("--autotest")
	_build_shell()
	_build_blinds()
	_build_interior()
	_apply_pose()
	_plan_peek(Time.get_ticks_msec())
	Net.player_added.connect(func(peer: int) -> void:
		if blinds != Blinds.SHUT and multiplayer.is_server() and peer != 1:
			_c_blinds.rpc_id(peer, blinds))


# --- the blinds (host decides) --------------------------------------------------------------

func _process(_delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	var office := get_parent()
	var dist := office.get_node_or_null("Distractions") as Distractions
	var d := office.get_node_or_null("Director") as Director
	if dist == null or d == null:
		return
	var want := _want(dist, d, Time.get_ticks_msec())
	if want != blinds:
		_c_blinds.rpc(want)


func _want(dist: Distractions, d: Director, now: int) -> Blinds:
	if _was_ringing and not dist.phone_ringing:
		_hold_until = now + int(HOLD_S * 1000)
	_was_ringing = dist.phone_ringing
	if dist.drill_until_ms > now:
		return Blinds.SHUT
	if dist.phone_ringing or now < _hold_until:
		return Blinds.OPEN
	if Session.state == Session.State.INVESTIGATION and d.time_left() < LAST_CALL_S * d.lab_scale():
		return Blinds.OPEN
	if random_peeks and now >= _next_peek:
		_peek_until = now + int(randf_range(PEEK_LEN.x, PEEK_LEN.y) * 1000)
		_plan_peek(_peek_until)
	return Blinds.PEEK if dist.jammed or now < _peek_until else Blinds.SHUT


func _plan_peek(from_ms: int) -> void:
	_next_peek = from_ms + int(randf_range(PEEK_GAP.x, PEEK_GAP.y) * 1000)


## Host: someone knocked on his door.
func host_knock() -> void:
	_peek_until = maxi(_peek_until, Time.get_ticks_msec() + int(KNOCK_S * 1000))


## Host, P19-03: the blinds snap open and shut again. By the time you look, he's behind the chair.
func host_snap(seconds: float = 1.1) -> void:
	_hold_until = maxi(_hold_until, Time.get_ticks_msec() + int(seconds * 1000))


@rpc("authority", "call_local", "reliable")
func _c_blinds(state: Blinds) -> void:
	if state == blinds:
		return
	blinds = state
	var band := 0.0 if state == Blinds.SHUT else 1.0
	var rest := 1.0 if state == Blinds.OPEN else 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	var secs := 0.18 if state == Blinds.SHUT else 0.35
	_tween.tween_method(_set_pose.bind(0), _pose[0], band, secs).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_pose.bind(1), _pose[1], rest, secs).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# He shifts in his chair, but never enough to be seen.
	_tween.tween_property(_chair, "rotation:y", [0.0, 0.22, -0.3][state], 0.8).set_trans(Tween.TRANS_SINE)
	_lamp.visible = state != Blinds.SHUT
	Sfx.play_at(_slats[0], "blinds", -4.0 if state != Blinds.PEEK else -12.0, 16.0, 1.0 if state == Blinds.OPEN else 1.25)


func _set_pose(v: float, which: int) -> void:
	_pose[which] = v
	_apply_pose()


func _apply_pose() -> void:
	for s: MultiMeshInstance3D in _slats:
		for i: int in s.multimesh.instance_count:
			var y := BLIND_Y0 + (i + 0.5) * SLAT_GAP
			var off := y - PEEK_Y
			var in_band := absf(off) < PEEK_BAND
			var tilt := SHUT_TILT * (1.0 - _pose[0 if in_band else 1])
			# Two fingers' worth of gap: the band's slats bunch up and down while the rest stay shut.
			if in_band:
				y += signf(off) * (PEEK_BAND - absf(off)) * 0.7 * (_pose[0] - _pose[1])
			s.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, y, 0)))


# --- the room ---------------------------------------------------------------------------------

func _build_shell() -> void:
	# Clearer than the palette glass, so the room can be seen when the blinds open.
	_clear_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_clear_glass.albedo_color = Color(0.7, 0.88, 0.95, 0.1)
	_clear_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# West glass: full length. South glass: full length too, with the door (a Fixture in office.gd) in front of it.
	_glass("SupGlassW", Vector3(0.08, 3.0, 3.0), Vector3(-HALF, 1.5, 0))
	_glass("SupGlassS", Vector3(3.0, 3.0, 0.08), Vector3(0, 1.5, HALF))
	# A12: dark wood frame with a kick panel, posts, a rail above the blinds and a header.
	for side: int in 2:
		var root := Node3D.new()
		root.rotation.y = -PI / 2 if side == 0 else 0.0
		root.position = Vector3(-HALF, 0, 0) if side == 0 else Vector3(0, 0, HALF)
		add_child(root)
		# The kick panel and sill stop on both sides of the door.
		for span: Vector2 in ([Vector2(-1.42, 1.42)] if side == 0 else [Vector2(-1.42, -1.21), Vector2(-0.19, 1.42)]):
			var mid := (span.x + span.y) / 2
			_part(root, Vector3(span.y - span.x, 0.4, 0.12), "wainscot", Vector3(mid, 0.2, 0))
			_part(root, Vector3(span.y - span.x, 0.05, 0.15), "darkwood", Vector3(mid, 0.42, 0))
		_part(root, Vector3(3.04, 0.07, 0.14), "darkwood", Vector3(0, 2.5, 0))
		_part(root, Vector3(3.04, 0.1, 0.14), "darkwood", Vector3(0, 2.95, 0))
		if side == 0:  # P34-01: the answer goes up on the pane nearest the door
			var pane := Node3D.new()
			pane.name = "AnswerPane"
			pane.position.x = 0.73
			root.add_child(pane)
			AnswerSpot.hang(pane)
		for x: float in ([-1.46, 0.0, 1.46] if side == 0 else [-1.46, -0.17, 1.46]):
			_part(root, Vector3(0.08, 3.0, 0.14), "darkwood", Vector3(x, 1.5, 0))
	_part(self, Vector3(1.2, 0.34, 0.03), "darkwood", Vector3(0.645, 2.72, HALF + 0.08))
	_text(self, "SUPERVISOR", Vector3(0.645, 2.77, HALF + 0.098), 72, 0.0027, "gold")
	_text(self, "(do not disturb)", Vector3(0.645, 2.63, HALF + 0.098), 40, 0.0022, "cream")


func _build_blinds() -> void:
	# Centre, length and turn of each blind; they hang just inside the glass.
	for b: Array in [[Vector3(0.645, 0, HALF - 0.12), 1.5, 0.0],
			[Vector3(-HALF + 0.12, 0, 0.73), 1.36, -PI / 2], [Vector3(-HALF + 0.12, 0, -0.73), 1.36, -PI / 2]]:
		var root := Node3D.new()
		root.position = b[0]
		root.rotation.y = b[2]
		add_child(root)
		_part(root, Vector3(b[1], 0.06, 0.07), "offwhite", Vector3(0, BLIND_Y1 + 0.04, 0))
		_part(root, Vector3(b[1], 0.03, 0.05), "offwhite", Vector3(0, BLIND_Y0 - 0.02, 0))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var slat := BoxMesh.new()
		slat.size = Vector3(b[1], 0.005, SLAT_W)
		mm.mesh = slat
		mm.instance_count = int((BLIND_Y1 - BLIND_Y0) / SLAT_GAP)
		var mi := MultiMeshInstance3D.new()
		mi.name = "SupBlinds%d" % _slats.size()
		mi.multimesh = mm
		mi.material_override = Palette.mat("beige")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		_slats.append(mi)


func _build_interior() -> void:
	_part(self, Vector3(2.5, 0.012, 2.3), "navy", Vector3(0.1, 0.008, -0.15))  # rug
	_prop("PROP_ExecDesk", Vector3(0.3, 0, -0.05))
	_chair = _prop("PROP_BossChair", Vector3(0.3, 0, -0.85))
	_prop("PROP_BossIntercom", Vector3(-0.25, 0.784, 0.05), PI)
	var mug := _prop("PROP_BossMug", Vector3(0.82, 0.784, 0.18), 0.25)
	_text(mug, "WORLD'S\nOKAYEST\nBOSS", Vector3(-0.022, 0.09, 0.069), 32, 0.0008, "charcoal")
	_prop("PROP_DeskLamp", Vector3(0.95, 0.784, -0.2), PI + 0.6)
	_prop("PROP_FolderStack", Vector3(0.35, 0.784, 0.12), 0.2)
	for x: float in [-1.1, -0.55]:
		_prop("PROP_FilingCabinet", Vector3(x, 0, -1.08))
	_prop("PROP_PlantSad", Vector3(-1.1, 1.3, -1.08))
	_prop("PROP_CoatRack", Vector3(1.15, 0, -1.1))
	# Nameplate, and the award he keeps giving himself.
	_part(self, Vector3(0.44, 0.08, 0.03), "darkwood", Vector3(0.12, 0.83, 0.33))
	_text(self, "THE SUPERVISOR", Vector3(0.12, 0.83, 0.347), 32, 0.0015, "gold")
	for i: int in 3:
		var x := -0.05 + i * 0.52
		_part(self, Vector3(0.44, 0.56, 0.03), "gold", Vector3(x, 1.95, -HALF + 0.12))
		_part(self, Vector3(0.38, 0.5, 0.012), ["mint", "coral", "mustard"][i], Vector3(x, 1.95, -HALF + 0.138))
		_part(self, Vector3(0.2, 0.26, 0.012), "charcoal", Vector3(x, 2.01, -HALF + 0.146))  # a photo of the chair, from behind
		_text(self, "EMPLOYEE OF\nTHE MONTH", Vector3(x, 1.78, -HALF + 0.15), 28, 0.0014, "charcoal")
	_lamp = OmniLight3D.new()
	_lamp.name = "SupLight"
	_lamp.light_color = Color(1.0, 0.86, 0.62)
	_lamp.light_energy = 0.9
	_lamp.omni_range = 2.6
	_lamp.position = Vector3(0.3, 1.7, 0.1)
	_lamp.visible = false  # only on while there is something to see
	add_child(_lamp)


func _glass(n: String, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = n
	body.position = pos
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)
	var mesh := _part(body, size - Vector3(0.05, 0, 0.0) if size.x < 1.0 else size - Vector3(0, 0, 0.05), "glass", Vector3.ZERO)
	mesh.name = n
	mesh.material_override = _clear_glass
	add_child(body)


func _part(parent: Node3D, size: Vector3, color: String, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.position = pos
	m.material_override = Palette.mat(color)
	parent.add_child(m)
	m.name = "Sup%d" % m.get_index()  # office.gd: names starting "Sup" cast no shadow
	return m


func _prop(prop: String, pos: Vector3, rot_y: float = 0.0) -> Node3D:
	var m := Toon.model(prop)
	m.position = pos
	m.rotation.y = rot_y
	add_child(m)
	return m


func _text(parent: Node3D, text: String, pos: Vector3, size: int, pixel: float, color: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = pixel
	l.modulate = Palette.COLORS[color]
	l.outline_size = 0
	l.position = pos
	parent.add_child(l)
