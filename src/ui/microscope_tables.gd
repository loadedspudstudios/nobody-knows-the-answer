class_name MicroscopeTables
extends RefCounted
## P33-24: what you see when you sit down at the microscope (Josh: "placing the evidence under the microscope to rotate and
## look through all the prints", and "an open case of microscope glass").
##   Lift the print      the thing itself on the stage: turn it, and the marks on it come past in the lens one by one
##   Match the pattern   a comparison microscope: the sample on the left, and on the right whichever glass slide you put in

const TALL: float = 500.0
const BENCH: Color = Color(0.80, 0.84, 0.86)
const RIM: Color = Color(0.20, 0.21, 0.24)


## The round view down the tube: whatever `look` draws, with the corners gone. Draw round `size / 2`.
class Lens:
	extends Control
	var look: Callable
	var bench: Color = BENCH
	var _top: Control

	static func make(parent: Control, c: Vector2, r: float, what: Callable) -> Lens:
		var l := Lens.new()
		l.look = what
		l.position = c - Vector2(r, r)
		l.size = Vector2(r, r) * 2.0
		l.clip_contents = true
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(l)
		l._top = Control.new()
		l._top.size = l.size
		l._top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l._top.draw.connect(l._rim)
		l.add_child(l._top)
		return l

	## Keep the rim in front of anything that was put in the lens.
	func put(c: Control) -> void:
		add_child(c)
		move_child(_top, -1)

	func again() -> void:
		queue_redraw()
		_top.queue_redraw()

	func _draw() -> void:
		look.call(self)

	func _rim() -> void:
		var c := size / 2
		var r := c.x
		_top.draw_arc(c, r + r * 0.25, 0, TAU, 72, bench, r * 0.5 + 2.0)
		_top.draw_arc(c, r - 8, 0, TAU, 72, Look.INK, 16.0, true)
		_top.draw_arc(c, r - 9, 0, TAU, 72, RIM.lightened(0.18), 8.0, true)
		_top.draw_arc(c, r - 26, PI * 1.08, PI * 1.38, 20, Color(1, 1, 1, 0.55), 7.0, true)


## F1: put the thing on the stage, turn it, brush the muck off what you see, and lift the right mark.
class Lift:
	extends MiniView.Table
	const EYE: Vector2 = Vector2(214, 254)
	const R: float = 206.0
	const STAGE: Rect2 = Rect2(446, 14, 316, 270)
	const BAG: Rect2 = Rect2(500, 342, 208, 146)
	const LEFT: Rect2 = Rect2(446, 300, 92, 62)
	const RIGHT: Rect2 = Rect2(670, 300, 92, 62)
	const STEP: float = 330.0  # from one mark to the next, in the lens
	const BIG: float = 262.0
	const BRUSH: float = 44.0
	var _blobs: Array = []  # one list per mark: [place, radius, seed, passes left, when it was last brushed]
	var _on: bool = false
	var _held: bool = false
	var _from: Vector2 = Vector2.ZERO
	var _spin: float = 0.0  # which mark is in the middle; halfway in between while it turns
	var _to: float = 0.0
	var _drag: bool = false
	var _mouse: Vector2 = Vector2(-99, -99)
	var _lens: Lens
	var _thing: EvidenceView
	var _hand: Control

	func verb() -> String:
		return "Lift this one"

	func todo() -> String:
		if not _on:
			return "Put the evidence under the microscope."
		return "" if range(_count()).any(func(i: int) -> bool: return usable(i)) else "Brush it clean. Turn it to find the other marks."

	func _count() -> int:
		return (seen["marks"] as Array).size()

	func lay_out() -> void:
		custom_minimum_size = Vector2(MiniView.WIDE, TALL)
		if kept.has("blobs"):
			_blobs = kept["blobs"]
			_on = kept.get("on", false)
			_to = kept.get("at", 0.0)
			_spin = _to
		else:
			var rng := RandomNumberGenerator.new()
			rng.seed = int(seen["grime"])
			for i: int in _count():
				var here: Array = []
				for y: int in 8:
					for x: int in 6:
						here.append([Vector2(-138 + x * 55.0 + rng.randf_range(-16, 16), -186 + y * 53.0 + rng.randf_range(-13, 13)), rng.randf_range(38, 50), rng.randi() % 1000, 1 + mini(level, 2), -1000])
				_blobs.append(here)
			kept["blobs"] = _blobs
		_lens = Lens.make(self, EYE, R, _look)
		_thing = EvidenceView.make(model if EvidenceView.has_model(model) else "PROP_EvPrintCard", STAGE.size, false)
		_thing.mat = false
		_thing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for c: Node in _thing.find_children("*", "Control", true, false):
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_thing)
		_hand = Control.new()
		_hand.size = custom_minimum_size
		_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hand.draw.connect(_draw_hand)
		add_child(_hand)
		_put()

	## Where the thing is now: in its bag, in your hand or on the stage.
	func _put() -> void:
		var at := STAGE if _on else (Rect2(_mouse - BAG.size / 2, BAG.size) if _held else BAG)
		_thing.position = at.position
		_thing.custom_minimum_size = at.size
		_thing.size = at.size

	func load_it() -> void:
		_on = true
		_held = false
		kept["on"] = true
		Sfx.play_ui(get_tree(), "thunk", -6.0)
		_put()

	## The mark in the middle of the lens.
	func middle() -> int:
		return posmod(roundi(_spin), _count())

	func turn(by: float) -> void:
		_to = roundf(_to + by)
		kept["at"] = _to

	## Clean enough to see what it is.
	func usable(i: int) -> bool:
		return not (_blobs[i] as Array).any(func(b: Array) -> bool: return b[3] > 0 and (b[0] as Vector2).length() < BIG * 0.30)

	func _process(delta: float) -> void:
		if not _drag:
			_spin = lerpf(_spin, _to, 1.0 - exp(-delta * 11.0))
			if absf(_spin - _to) < 0.004:
				_spin = _to
		if shut:
			_held = false
			_drag = false
		pick = middle() if _on and absf(_spin - roundf(_spin)) < 0.12 and usable(middle()) else -1
		if _on:
			_thing.turn_by(Vector2(wrapf(EvidenceView.START.x - _spin * TAU / _count() - float(_thing.get("_turn").x), -PI, PI), 0))
		_put()
		_lens.again()
		_hand.queue_redraw()
		queue_redraw()

	func _gui_input(ev: InputEvent) -> void:
		var m := ev as InputEventMouse
		if m == null:
			return
		var was := _mouse
		_mouse = m.position
		var b := ev as InputEventMouseButton
		if not _on:
			if b and b.button_index == MOUSE_BUTTON_LEFT and not shut:
				if _held:
					if STAGE.grow(16).has_point(_mouse) or _mouse.distance_to(EYE) < R:
						load_it()
					elif b.pressed or _mouse.distance_to(_from) > 12.0:
						_held = false
						Sfx.play_ui(get_tree(), "thunk", -12.0)
				elif b.pressed and BAG.has_point(_mouse):
					_held = true
					_from = _mouse
					Sfx.play_ui(get_tree(), "paper", -6.0)
			return
		if b:
			if b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				turn(1.0 if b.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0)
				accept_event()
			elif b.button_index == MOUSE_BUTTON_LEFT:
				if b.pressed and (LEFT.has_point(_mouse) or RIGHT.has_point(_mouse)):
					turn(-1.0 if LEFT.has_point(_mouse) else 1.0)
					Sfx.play_ui(get_tree(), "click", -8.0)
				elif b.pressed and STAGE.has_point(_mouse):
					_drag = true
				elif not b.pressed and _drag:
					_drag = false
					_to = _spin
					turn(0.0)
				elif b.pressed and _mouse.distance_to(EYE) < R:
					brush(_mouse - EYE)
			return
		if m.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if _drag:
				_spin -= (_mouse.x - was.x) / 150.0
			elif _mouse.distance_to(EYE) < R:
				brush(_mouse - EYE)

	## `at` is from the middle of the lens.
	func brush(at: Vector2) -> void:
		var i := middle()
		var now := Time.get_ticks_msec()
		var local := at + Vector2((_spin - roundf(_spin)) * STEP, 0)
		for b: Array in _blobs[i]:
			var p: Vector2 = b[0]
			if b[3] <= 0 or p.distance_to(local) > BRUSH or absf(p.y) > 142.0:  # some of it always stays at the edges
				continue
			if now - int(b[4]) > 140:
				b[3] = int(b[3]) - 1
				b[4] = now

	func clean() -> void:
		for here: Array in _blobs:
			for b: Array in here:
				if absf((b[0] as Vector2).y) <= 142.0:
					b[3] = 0

	## Down the tube.
	func _look(on: Lens) -> void:
		var c := on.size / 2
		on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.93, 0.91, 0.87) if _on else Color(0.99, 0.98, 0.90))
		if not _on:
			return
		var n := _count()
		for i: int in n:
			var off := wrapf(i - _spin, -n / 2.0, n / 2.0) * STEP
			if absf(off) > STEP * 1.1:
				continue
			var at := c + Vector2(off, 0)
			for s: int in 6:  # brushed metal, going round with it
				on.draw_line(at + Vector2(-STEP / 2, -170 + s * 66), at + Vector2(STEP / 2, -176 + s * 66), Color(1, 1, 1, 0.4), 3.0)
			MiniArt.mark(on, at, BIG, seen["marks"][i], [26.0, 24.0, 17.0][level])
			for b: Array in _blobs[i]:
				if int(b[3]) > 0:
					MiniArt.spill(on, at + (b[0] as Vector2), b[1], str(seen["page"]), b[2], [1.0, 0.72, 0.5][maxi(0, 1 + mini(level, 2) - int(b[3]))])

	func _arrow(r: Rect2, way: float) -> void:
		Look.slab(Look.GOLD if not r.has_point(_mouse) else Look.GOLD.lightened(0.25), 3, 10, 0, 0, 4).draw(get_canvas_item(), r)
		var c := r.get_center()
		draw_colored_polygon(PackedVector2Array([c + Vector2(20 * way, 0), c + Vector2(-12 * way, -17), c + Vector2(-12 * way, 17)]), Look.INK)

	func _draw() -> void:
		var ci := get_canvas_item()
		RetroScreen.box(BENCH, Look.INK, 3, 12).draw(ci, Rect2(Vector2.ZERO, size))
		draw_circle(EYE + Vector2(5, 7), R, Color(0, 0, 0, 0.18))
		# the stage: an arm coming over from the tube, a dark plate with two clips
		draw_line(EYE + Vector2(R - 12, 0), Vector2(STAGE.position.x + 20, EYE.y), RIM, 34.0)
		Look.slab(RIM.lightened(0.12), 4, 16, 0, 0, 5).draw(ci, STAGE)
		Look.slab(Color(0.97, 0.97, 0.90) if _on else Color(0.72, 0.76, 0.78), 3, 12, 0, 0, 0).draw(ci, STAGE.grow(-16))
		if _held:
			RetroScreen.box(Color.TRANSPARENT, Look.LIT, 5, 16).draw(ci, STAGE.grow(6))
		for x: float in [STAGE.position.x + 14, STAGE.end.x - 58]:
			Look.slab(Look.STEEL, 3, 5, 0, 0, 2).draw(ci, Rect2(x, STAGE.end.y - 32, 44, 15))
		if not _on:
			# still in the bag it came in
			Look.slab(Color(0.93, 0.96, 0.98), 3, 10, 0, 0, 4).draw(ci, BAG.grow(6))
			Look.slab(Look.RED, 3, 5, 0, 0, 0).draw(ci, Rect2(BAG.position + Vector2(-6, -24), Vector2(BAG.size.x + 12, 30)))
			draw_string(Fonts.bold(), BAG.position + Vector2(0, -2), title.get_slice(": ", 1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, BAG.size.x, 19, Color.WHITE)
			if BAG.has_point(_mouse) and not _held:
				RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 12).draw(ci, BAG.grow(12))
			return
		_arrow(LEFT, -1.0)
		_arrow(RIGHT, 1.0)
		draw_string(Fonts.bold(), Vector2(LEFT.end.x, 340), "TURN IT", HORIZONTAL_ALIGNMENT_CENTER, RIGHT.position.x - LEFT.end.x, 25, Look.INK)
		# one dot for every mark on it: which one this is, and which ones are clean
		var n := _count()
		for i: int in n:
			var at := Vector2(604 + (i - (n - 1) / 2.0) * 40.0, 400)
			draw_circle(at, 15 if i == middle() else 11, Look.INK)
			draw_circle(at, 11 if i == middle() else 8, Look.GOLD if i == middle() else (Look.GREEN if usable(i) else Color(0.62, 0.56, 0.50)))
		draw_string(Fonts.hand(), Vector2(446, 456), "Brush the dirt off in the lens.", HORIZONTAL_ALIGNMENT_CENTER, 316, 25, Look.INK)

	func _draw_hand() -> void:
		if _on and _mouse.distance_to(EYE) < R and not usable(middle()):
			_hand.draw_line(_mouse + Vector2(10, -12), _mouse + Vector2(46, -58), Look.WOOD, 12.0, true)
			_hand.draw_colored_polygon(PackedVector2Array([_mouse + Vector2(-16, 4), _mouse + Vector2(12, 12), _mouse + Vector2(18, -10), _mouse + Vector2(2, -20)]), Look.FRAME)


## F2: the sample in one eye, the slide you took out of the case in the other.
class Match:
	extends MiniView.Table
	const R: float = 154.0
	const EYES: Array[Vector2] = [Vector2(166, 164), Vector2(610, 164)]
	const CASE: Rect2 = Rect2(14, 334, 748, 158)
	const GLASS: Vector2 = Vector2(218, 104)
	var _held: int = -1
	var _from: Vector2 = Vector2.ZERO
	var _mouse: Vector2 = Vector2(-99, -99)
	var _lenses: Array[Lens] = []
	var _in: PatternView
	var _small: Array[PatternView] = []
	var _hand: Control

	func verb() -> String:
		return "This one"

	func todo() -> String:
		return "Take a slide out of the case and put it under the lens." if pick < 0 else ""

	## PatternView's numbers for what the host sent.
	func _numbers(l: Array) -> Array:
		return [l[0], l[1], 1, l[2]] if seen["page"] == "print" else l

	func _view(l: Array, side: float, scene: bool) -> PatternView:
		var v := PatternView.make(str(seen["page"]), _numbers(l), Vector2(side, side), scene)
		v.framed = str(seen["page"]) == "fabric"
		return v

	func lay_out() -> void:
		custom_minimum_size = Vector2(MiniView.WIDE, TALL)
		for c: Vector2 in EYES:
			_lenses.append(Lens.make(self, c, R, func(on: Lens) -> void: on.draw_rect(Rect2(Vector2.ZERO, on.size), PatternView.PAPER if on == _lenses[0] or pick >= 0 else Color(0.99, 0.98, 0.90))))
		var side := R * 1.56
		var s := _view(seen["sample"], side, level > 0)
		s.position = Vector2(R - side / 2, R - side / 2)
		if seen["turned"]:  # somebody put it on the glass the wrong way round
			s.pivot_offset = s.size / 2
			s.rotation = PI
		_lenses[0].put(s)
		var n := (seen["refs"] as Array).size()
		for i: int in n:
			spots.append(Rect2(Vector2(CASE.get_center().x - (n * (GLASS.x + 16) - 16) / 2 + i * (GLASS.x + 16), CASE.position.y + 34), GLASS))
			var v := _view(seen["refs"][i], GLASS.y - 16, false)
			add_child(v)
			_small.append(v)
		_hand = Control.new()
		_hand.size = custom_minimum_size
		_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_hand)
		pick = int(kept.get("pick", -1))
		_show()

	func _show() -> void:
		if _in:
			_in.queue_free()
			_in = null
		if pick >= 0:
			var side := R * 1.56
			_in = _view(seen["refs"][pick], side, false)
			_in.position = Vector2(R - side / 2, R - side / 2)
			_lenses[1].put(_in)
		for l: Lens in _lenses:
			l.again()
		_place()

	func _place() -> void:
		for i: int in _small.size():
			_small[i].visible = i != pick
			_small[i].position = (spots[i].position if i != _held else _mouse - GLASS / 2) + Vector2(GLASS.x / 2 - _small[i].size.x / 2, 8)
			_small[i].z_index = 1 if i == _held else 0

	func press(i: int) -> void:
		pick = i
		kept["pick"] = pick
		_held = -1
		Sfx.play_ui(get_tree(), "thunk", -8.0, 1.3)
		_show()

	func usable(i: int) -> bool:
		return i != pick and not shut

	## Press on a slide and drag it over, or click it and then click the lens.
	func _gui_input(ev: InputEvent) -> void:
		var m := ev as InputEventMouse
		if m == null:
			return
		_mouse = m.position
		_over = _at(_mouse) if _held < 0 else -1
		var b := ev as InputEventMouseButton
		if b and b.button_index == MOUSE_BUTTON_LEFT and not shut:
			if _held >= 0:
				if _mouse.distance_to(EYES[1]) < R + 20:
					press(_held)
				elif b.pressed or _mouse.distance_to(_from) > 12.0:
					_held = -1
					Sfx.play_ui(get_tree(), "thunk", -12.0, 1.3)
			elif b.pressed and _over >= 0 and usable(_over):
				_held = _over
				_from = _mouse
				_over = -1
				Sfx.play_ui(get_tree(), "click", -8.0, 1.4)
			elif b.pressed and pick >= 0 and _mouse.distance_to(EYES[1]) < R:  # and back in the case with it
				pick = -1
				kept["pick"] = -1
				_show()
		if shut:
			_held = -1
		_place()
		queue_redraw()

	func _glass(r: Rect2, lit: bool) -> void:
		var ci := get_canvas_item()
		Look.slab(Color(0.88, 0.95, 0.98), 3, 5, 0, 0, 3).draw(ci, r)
		RetroScreen.box(Color.WHITE, Look.INK, 2, 3).draw(ci, Rect2(r.position + Vector2(7, 8), Vector2(34, r.size.y - 16)))
		draw_line(r.position + Vector2(r.size.x - 34, 14), r.position + Vector2(r.size.x - 16, 34), Color.WHITE, 5.0, true)
		if lit:
			RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 8).draw(ci, r.grow(5))

	func _draw() -> void:
		var ci := get_canvas_item()
		RetroScreen.box(BENCH, Look.INK, 3, 12).draw(ci, Rect2(Vector2.ZERO, size))
		for c: Vector2 in EYES:
			draw_circle(c + Vector2(4, 6), R, Color(0, 0, 0, 0.18))
		if _held >= 0:
			draw_arc(EYES[1], R + 5, 0, TAU, 60, Look.LIT, 8.0, true)
		draw_line(EYES[0] + Vector2(R - 8, 0), EYES[1] - Vector2(R - 8, 0), RIM, 26.0)
		# what it is, and what it was found on
		draw_string(Fonts.bold(), Vector2(316, 58), "FOUND ON", HORIZONTAL_ALIGNMENT_CENTER, 144, 22, Look.INK)
		var patch := Rect2(330, 70, 116, 58)
		MiniArt.ground(self, patch, str(seen["ground"]))
		draw_style_box(RetroScreen.box(Look.PAPER, Look.INK, 3, 5), Rect2(322, 200, 132, 38))
		draw_string(Fonts.bold(), Vector2(322, 228), str(seen["ground"]), HORIZONTAL_ALIGNMENT_CENTER, 132, 24, Look.INK)
		# the case, open
		Look.slab(MiniArt.WOOD.darkened(0.12), 4, 12, 0, 0, 5).draw(ci, CASE)
		Look.slab(Color(0.25, 0.42, 0.36), 3, 8, 0, 0, 0).draw(ci, CASE.grow(-9))
		draw_string(Fonts.bold(), CASE.position + Vector2(24, 29), "SLIDES: %s" % MatchGame.NAMES[seen["page"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 1, 1, 0.92))
		for i: int in spots.size():
			RetroScreen.box(Color(0, 0, 0, 0.20), Color(0, 0, 0, 0.35), 2, 5).draw(ci, spots[i])
			if i != pick and i != _held:
				_glass(spots[i], i == _over)
		if _held >= 0:
			_glass(Rect2(_mouse - GLASS / 2, GLASS), true)
		if pick < 0:
			_lenses[1].again()
