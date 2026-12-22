class_name PhoneSlip
extends CanvasLayer
## P29-12: what you jot down when you pick up the office phone: a pink "While you were out" slip that slides in at
## the side, stays long enough to read and slides out again. Only the player who answered gets the call.

const DESIGN: Vector2 = Vector2(430, 500)
const PINK: Color = Color(0.965, 0.77, 0.76)
const INK: Color = Color(0.55, 0.16, 0.22)
const AWAY: float = 620.0

var _spot: Control
var _slip: Control
var _tween: Tween


func _ready() -> void:
	layer = 4
	_spot = Control.new()
	_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_spot)
	UiKit.fit(_spot, DESIGN, 0.58, Vector2(0.975, 0.82))
	var d := get_parent().get_node_or_null("Distractions") as Distractions
	if d:
		d.call_received.connect(show_call)
	Session.state_changed.connect(func(_n: Session.State, _o: Session.State) -> void: put_away())


func is_showing() -> bool:
	return _slip != null


func put_away() -> void:
	if _tween:
		_tween.kill()
	if _slip:
		_slip.queue_free()
	_slip = null


func show_call(text: String, tip: bool) -> void:
	put_away()
	_slip = Control.new()
	_slip.size = DESIGN
	_slip.pivot_offset = DESIGN / 2
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spot.add_child(_slip)
	_fill(text, tip)
	for n: Node in _slip.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	Sfx.play_ui(get_tree(), "paper", -4.0)
	_slip.position.x = AWAY
	_slip.rotation_degrees = 14.0
	_tween = create_tween()
	_tween.tween_property(_slip, "position:x", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_slip, "rotation_degrees", 2.5, 0.45)
	_tween.tween_interval(clampf(text.length() / 11.0, 7.0, 16.0))
	_tween.tween_property(_slip, "position:x", AWAY, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(put_away)


func _fill(text: String, tip: bool) -> void:
	PaperKit.make(PaperKit.Bit.SHEET, _slip, Vector2(7, 9), DESIGN, 1.6, PINK.darkened(0.10))
	PaperKit.make(PaperKit.Bit.SHEET, _slip, Vector2.ZERO, DESIGN, 0.0, PINK)
	PaperKit.tape(_slip, Vector2(165, -12), 100, -3)
	var form := Form.new()
	form.tip = tip
	form.size = DESIGN
	_slip.add_child(form)
	PaperKit.paragraph(text, 27, _slip, Rect2(34, 190, 362, 204), false, 16)
	if tip:
		PaperKit.stamp(_slip, Vector2(238, 426), "TIP-OFF", -7)


## The printed part of the slip.
class Form:
	extends Control
	var tip: bool = false

	func _draw() -> void:
		var typed := Fonts.typed()
		draw_style_box(RetroScreen.box(INK, INK, 0, 10), Rect2(24, 24, size.x - 48, 48))
		draw_string(Fonts.bold(), Vector2(24, 57), "WHILE YOU WERE OUT", HORIZONTAL_ALIGNMENT_CENTER, size.x - 48, 27, PINK)
		draw_string(typed, Vector2(34, 104), "FOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		draw_string(Fonts.hand(), Vector2(84, 105), Net.display_name(multiplayer.get_unique_id()) if multiplayer.has_multiplayer_peer() else "", HORIZONTAL_ALIGNMENT_LEFT, 200, 25, PaperKit.PENCIL)
		draw_line(Vector2(80, 111), Vector2(290, 111), INK, 1.4)
		draw_string(typed, Vector2(34, 142), "ONLY YOU HEARD THIS", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		_handset(Vector2(345, 116))
		draw_string(typed, Vector2(34, 180), "MESSAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		draw_line(Vector2(124, 175), Vector2(396, 175), INK, 1.4)
		draw_line(Vector2(34, 400), Vector2(396, 400), INK, 1.4)
		_box(Vector2(36, 420), "It's about the case", tip)
		_box(Vector2(36, 452), "Nonsense", not tip)

	func _box(at: Vector2, words: String, on: bool) -> void:
		draw_rect(Rect2(at, Vector2(18, 18)), INK, false, 2.0)
		if on:
			draw_polyline(PackedVector2Array([at + Vector2(2, 8), at + Vector2(8, 15), at + Vector2(23, -5)]), PaperKit.PENCIL, 3.4, true)
		draw_string(Fonts.hand(), at + Vector2(30, 17), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)

	func _handset(at: Vector2) -> void:
		var c := Palette.COLORS["coral"] as Color
		for pass_i: int in 2:
			var ink := INK if pass_i == 0 else c
			var g := 3.0 if pass_i == 0 else 0.0
			draw_arc(at + Vector2(0, 26), 36.0, PI * 1.18, PI * 1.82, 14, ink, 13.0 + g * 2, true)
			for sx: float in [-1.0, 1.0]:
				draw_circle(at + Vector2(32 * sx, 12), 13.0 + g, ink)
		for i: int in 3:  # still ringing
			draw_arc(at + Vector2(0, -14), 10.0 + i * 7.0, PI * 1.28, PI * 1.72, 8, Color(INK, 0.75 - i * 0.18), 2.4, true)
