class_name PickCard
extends Button
## P29-14: one of the three things you can pick on a Desk: a picture of it, its name in big letters and at most a few
## words more. Words in brackets at the end of a label become the small line: "The Dart (fast and straight)".

## Label -> picture. A PROP_ name is a model; the rest are drawn below. No entry = words only, set large.
const ART: Dictionary = {
	"Thimble": "thimble", "Mug": "PROP_Mug", "Bucket": "bucket",
	"Espresso": "espresso", "Decaf": "decaf", "Yesterday's": "yesterday",
	"Oat foam": "foam", "Hot sauce": "sauce", "A single tear": "tear",
	"The Dart": "PROP_PlaneDart", "The Glider": "PROP_PlaneGlider", "The Brick": "PROP_PlaneBrick",
	"Thumbs up": "thumb", "You there!": "point", "Hands in the air": "hands",
	"Good cop": "nice", "Friendly": "nice", "Professional": "calm", "Aggressive": "angry", "Bad cop": "angry", "Say nothing": "silent",
	"CRIMES": "PROP_EvidenceBag", "RECEIPTS": "receipts", "LUNCH": "lunch",
}

var art: Art


static func make(parent: Node, r: Rect2, label: String, cb: Callable, number: int = 0) -> PickCard:
	var b := PickCard.new()
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta(&"label", label)
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.art = Art.new()
	b.art.number = number
	var cut := label.rfind(" (")
	if cut > 0 and label.ends_with(")"):
		b.art.big = label.left(cut)
		b.art.fact = label.substr(cut + 2).trim_suffix(")")
	else:
		b.art.big = label
	b.art.what = ART.get(b.art.big, "")
	b.art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(b.art)
	b.art.size = r.size
	parent.add_child(b)
	if cb.is_valid():
		b.pressed.connect(cb)
	for sig: Signal in [b.mouse_entered, b.mouse_exited, b.button_down, b.button_up]:
		sig.connect(b._feel)
	if b.art.what.begins_with("PROP_"):
		b.art.take_picture()
	return b


## Shows this suspect's booking photo instead of a plain card.
func show_face(face: Dictionary, sub: String = "") -> PickCard:
	art.mug = face
	art.what = "face"
	art.fact = sub
	art.queue_redraw()
	return self


## P28-02: a drawn sign instead of a model.
func show_icon(tex: Texture2D) -> PickCard:
	art.what = "icon"
	art.prop = tex
	art.queue_redraw()
	return self


func choose(on: bool) -> void:
	art.chosen = on
	art.queue_redraw()


func _feel() -> void:
	art.lit = is_hovered() and not disabled
	art.position.y = 3.0 if button_pressed or is_pressed() else (-4.0 if art.lit else 0.0)
	art.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW and art:
		art.modulate = Color(1, 1, 1, 0.45) if disabled and art.lock == "" else Color.WHITE


class Art:
	extends BoardPiece
	var what: String = ""
	var number: int = 0
	var lit: bool = false
	var chosen: bool = false
	var swatch: Color = Color.TRANSPARENT
	var indent: float = 0.0  # room kept free on the left, for a picture laid on the card
	var lock: String = ""  # P21-04: what it takes to open this one

	func take_picture() -> void:
		if DisplayServer.get_name() == "headless":
			return
		if not is_inside_tree():
			await ready
		await BoardPiece._cut_out(self, what)
		var cut: Texture2D = BoardPiece._cutouts.get(what)
		if cut:  # trimmed, so a small thing fills the frame as well as a big one
			var crop := AtlasTexture.new()
			crop.atlas = cut
			crop.region = cut.get_image().get_used_rect()
			prop = crop
		if is_inside_tree():
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(3, 3), size - Vector2(12, 14))
		Look.slab(Look.CARD if what != "face" else Color(0.70, 0.79, 0.82), 4, 14, 0, 0, 7).draw(get_canvas_item(), r)
		if what == "face":
			for i: int in int(r.size.y / 34.0):
				draw_line(Vector2(r.position.x + 4, 22.0 + i * 34), Vector2(r.end.x - 4, 22.0 + i * 34), Color(1, 1, 1, 0.45), 4.0 if i % 2 == 0 else 2.0)
			var k := (r.size.y - 84.0) / 330.0
			draw_set_transform(Vector2(r.get_center().x, 0) - Vector2(206, 0) * k + Vector2(0, 8), 0.0, Vector2(k, k))
			_face(Vector2(206, 150))
			draw_set_transform(Vector2.ZERO)
			var plate := Rect2(r.position + Vector2(0, r.size.y - 76), Vector2(r.size.x, 76))
			draw_style_box(RetroScreen.box(INK, INK, 0, 12), plate)
			_words(big.to_upper(), Fonts.bold(), plate.grow_individual(-12, -6, -12, -30 if fact != "" else -6), 34, Color.WHITE, 1)
			_words(fact, Fonts.hand(), Rect2(plate.position + Vector2(10, 44), Vector2(plate.size.x - 20, 28)), 22, Color(1.0, 0.84, 0.35), 1)
		elif what != "":
			var tight := size.y < 170.0  # P28-02: nine on a page
			var foot := 92.0 if fact != "" else (44.0 if tight else 62.0)
			var rim := 9.0 if tight else 14.0
			var pic := Rect2(r.position + Vector2(rim, rim), r.size - Vector2(rim * 2, foot + rim + (2.0 if tight else 8.0)))
			Look.gradient(get_canvas_item(), pic, 9, Color(0.90, 0.92, 0.93), Color(0.68, 0.73, 0.78))
			if what.begins_with("PROP_") or what == "icon":
				_picture(pic.grow(-5 if tight else -14))
			else:
				_thing(pic)
			draw_style_box(RetroScreen.box(Color.TRANSPARENT, INK, 3, 9), pic)
			_words(big, Fonts.bold(), Rect2(r.position + Vector2(10, r.size.y - foot), Vector2(r.size.x - 20, minf(foot, 54))), 34 if tight else 44, INK, 1)
			_words(fact, Fonts.hand(), Rect2(r.position + Vector2(10, r.size.y - 40), Vector2(r.size.x - 20, 32)), 25, PaperKit.STAMP_RED, 1)
		else:
			var room := r.grow_individual(-20 - indent, -12, -20, -12)
			if swatch.a > 0.0:
				draw_circle(Vector2(r.position.x + 34, r.get_center().y), 22, INK)
				draw_circle(Vector2(r.position.x + 34, r.get_center().y), 18, swatch)
				room = room.grow_individual(-44, 0, 8, 0)
			if number > 0:
				room = room.grow_individual(-22, 0, -4, 0)
			if lock != "":
				_words(big, Fonts.hand(), room.grow_individual(-40, 0, 0, -room.size.y * 0.46), 36, Color(INK, 0.55), 1)
				_padlock(Vector2(r.position.x + 34, r.position.y + r.size.y * 0.3))
				var strip := Rect2(r.position + Vector2(8, r.size.y * 0.54), Vector2(r.size.x - 16, r.size.y * 0.40))
				draw_style_box(RetroScreen.box(Color(INK, 0.86), INK, 0, 9), strip)
				_words(lock, Fonts.hand(), strip.grow_individual(-10, -4, -10, -4), 25, Look.GOLD.lightened(0.25), 2)
			elif fact != "":
				_words(big, Fonts.hand(), room.grow_individual(0, 0, 0, -room.size.y * 0.40), 42, INK, 1)
				_words(fact, Fonts.hand(), room.grow_individual(0, -room.size.y * 0.58, 0, 0), 26, PaperKit.STAMP_RED, 2)
			else:
				_words(big, Fonts.hand(), room, 40, INK, 5)
		if number > 0:
			draw_circle(Vector2(25, 26), 21, INK)
			draw_circle(Vector2(25, 26), 17.5, Look.GOLD)
			_words(str(number), Fonts.bold(), Rect2(8, 8, 34, 36), 28, INK, 1)
		if lit or chosen:  # gold is your choice, pale blue is what you're pointing at
			draw_style_box(RetroScreen.box(Color.TRANSPARENT, Look.LIT if lit else Look.GOLD, 6, 18), r.grow(4))

	func _padlock(at: Vector2) -> void:
		draw_arc(at + Vector2(0, -6), 9, PI, TAU, 16, INK, 5, true)
		draw_style_box(RetroScreen.box(Look.GOLD, INK, 3, 5), Rect2(at + Vector2(-15, -7), Vector2(30, 24)))
		draw_circle(at + Vector2(0, 4), 3.5, INK)

	## Things with no model, drawn flat in a 200 x 150 space.
	func _thing(area: Rect2) -> void:
		var k := minf(area.size.x / 200.0, area.size.y / 150.0)
		draw_set_transform(area.get_center() - Vector2(100, 75) * k, 0.0, Vector2(k, k))
		var c := Palette.COLORS
		var solid := func(pts: Array, col: Color) -> void:
			draw_colored_polygon(PackedVector2Array(pts), col)
			_outline(PackedVector2Array(pts), 5.0)
		var oval := func(at: Vector2, rx: float, ry: float, col: Color) -> void:
			var o := BoardPiece._oval(at, rx, ry)
			draw_colored_polygon(o, col)
			_outline(o, 5.0)
		match what:
			"thimble":
				solid.call([Vector2(80, 112), Vector2(86, 66), Vector2(94, 58), Vector2(106, 58), Vector2(114, 66), Vector2(120, 112)], Color(0.80, 0.83, 0.87))
				for i: int in 9:
					draw_circle(Vector2(90 + (i % 3) * 10, 72 + (i / 3) * 10), 2.4, INK)
				solid.call([Vector2(74, 108), Vector2(126, 108), Vector2(126, 118), Vector2(74, 118)], Color(0.70, 0.74, 0.79))
			"bucket":
				draw_arc(Vector2(100, 58), 54, PI, TAU, 30, INK, 6, true)
				solid.call([Vector2(42, 58), Vector2(158, 58), Vector2(142, 138), Vector2(58, 138)], c["blue"])
				oval.call(Vector2(100, 58), 58, 13, Color(0.35, 0.22, 0.14))
			"espresso", "decaf", "yesterday":
				var cup: Color = {"espresso": Color.WHITE, "decaf": c["mint"], "yesterday": Color(0.86, 0.82, 0.70)}[what]
				var brew: Color = {"espresso": Color(0.20, 0.11, 0.07), "decaf": Color(0.80, 0.66, 0.48), "yesterday": Color(0.40, 0.42, 0.22)}[what]
				var s := 0.72 if what == "espresso" else 1.0
				var mid := Vector2(96, 88)
				draw_arc(mid + Vector2(48, 4) * s, 17 * s, -PI / 2, PI / 2, 16, INK, 14, true)
				draw_arc(mid + Vector2(48, 4) * s, 17 * s, -PI / 2, PI / 2, 16, cup, 5, true)
				solid.call([mid + Vector2(-50, -32) * s, mid + Vector2(50, -32) * s, mid + Vector2(40, 44) * s, mid + Vector2(-40, 44) * s], cup)
				oval.call(mid + Vector2(0, -32) * s, 50 * s, 12 * s, brew)
				if what == "espresso":  # it is very awake
					for i: int in 3:
						draw_polyline(PackedVector2Array([Vector2(68 + i * 28, 50), Vector2(62 + i * 28, 36), Vector2(74 + i * 28, 30), Vector2(68 + i * 28, 14)]), c["red"], 6, true)
				elif what == "decaf":
					_words("Zzz", Fonts.hand(), Rect2(108, 2, 70, 48), 44, INK, 1)
				else:
					for x: float in [58.0, 134.0]:
						draw_circle(Vector2(x, 24), 5, INK)
						draw_line(Vector2(x - 11, 16), Vector2(x, 24), INK, 3)
						draw_line(Vector2(x + 11, 16), Vector2(x, 24), INK, 3)
			"foam":
				for p: Vector3 in [Vector3(62, 90, 28), Vector3(138, 90, 28), Vector3(100, 74, 40), Vector3(100, 100, 32)]:
					oval.call(Vector2(p.x, p.y), p.z, p.z, Color.WHITE)
				draw_circle(Vector2(88, 80), 4, INK)
				draw_circle(Vector2(114, 80), 4, INK)
				draw_arc(Vector2(101, 86), 9, 0.3, PI - 0.3, 10, INK, 4, true)
			"sauce":
				solid.call([Vector2(74, 142), Vector2(74, 72), Vector2(90, 48), Vector2(90, 30), Vector2(110, 30), Vector2(110, 48), Vector2(126, 72), Vector2(126, 142)], c["red"])
				solid.call([Vector2(86, 30), Vector2(91, 8), Vector2(109, 8), Vector2(114, 30)], c["plant"])
				solid.call([Vector2(74, 84), Vector2(126, 84), Vector2(126, 124), Vector2(74, 124)], CARD)
				solid.call([Vector2(100, 88), Vector2(113, 106), Vector2(107, 119), Vector2(93, 119), Vector2(87, 106)], c["mustard"])
			"tear":
				var drop := BoardPiece._oval(Vector2(100, 92), 34, 36, -0.35, PI + 0.35)
				drop.append(Vector2(100, 22))
				draw_colored_polygon(drop, Color(0.47, 0.71, 0.95))
				_outline(drop, 5.0)
				draw_arc(Vector2(100, 92), 21, PI * 0.6, PI * 0.95, 10, Color.WHITE, 6, true)
			"thumb", "point", "hands":
				var skin := SKIN[0]
				var fist := func(at: Vector2) -> void:
					solid.call([at + Vector2(-24, -18), at + Vector2(24, -18), at + Vector2(26, 22), at + Vector2(-22, 24)], skin)
					for i: int in 3:
						draw_line(at + Vector2(-4, -8 + i * 10), at + Vector2(24, -8 + i * 10), INK, 3)
				if what == "thumb":
					solid.call([Vector2(84, 66), Vector2(92, 18), Vector2(110, 18), Vector2(112, 66)], skin)
					fist.call(Vector2(104, 82))
					solid.call([Vector2(58, 60), Vector2(80, 60), Vector2(80, 112), Vector2(58, 112)], c["navy"])
				elif what == "point":
					solid.call([Vector2(110, 62), Vector2(176, 62), Vector2(176, 80), Vector2(110, 80)], skin)
					fist.call(Vector2(96, 78))
					solid.call([Vector2(44, 58), Vector2(72, 58), Vector2(72, 106), Vector2(44, 106)], c["navy"])
				else:
					for x: float in [52.0, 148.0]:
						solid.call([Vector2(x - 13, 142), Vector2(x - 13, 88), Vector2(x + 13, 88), Vector2(x + 13, 142)], c["navy"])
						for i: int in 4:
							solid.call([Vector2(x - 24 + i * 12, 60), Vector2(x - 24 + i * 12, 22 + absf(i - 1.5) * 7), Vector2(x - 13 + i * 12, 22 + absf(i - 1.5) * 7), Vector2(x - 13 + i * 12, 60)], skin)
						solid.call([Vector2(x - 24, 54), Vector2(x + 24, 54), Vector2(x + 18, 90), Vector2(x - 18, 90)], skin)
			"nice", "angry", "silent", "calm":
				var at := Vector2(100, 76)
				oval.call(at, 60, 60, {"nice": c["mustard"], "angry": c["coral"], "silent": c["steel"], "calm": c["mint"]}[what])
				for s: float in [-1.0, 1.0]:
					if what == "silent":
						draw_line(at + Vector2(12 * s, -12), at + Vector2(32 * s, -12), INK, 7, true)
					else:
						draw_circle(at + Vector2(22 * s, -10), 7, INK)
				match what:
					"nice":
						draw_arc(at + Vector2(0, 6), 28, 0.2, PI - 0.2, 20, INK, 7, true)
					"angry":
						for s: float in [-1.0, 1.0]:
							draw_line(at + Vector2(10 * s, -22), at + Vector2(38 * s, -36), INK, 8, true)
						draw_arc(at + Vector2(0, 42), 24, PI + 0.3, TAU - 0.3, 20, INK, 7, true)
					"calm":
						draw_line(at + Vector2(-24, 22), at + Vector2(24, 22), INK, 7, true)
						for s: float in [-1.0, 1.0]:  # glasses
							draw_arc(at + Vector2(22 * s, -10), 17, 0, TAU, 24, INK, 5, true)
						draw_line(at + Vector2(-5, -10), at + Vector2(5, -10), INK, 5)
					"silent":
						draw_line(at + Vector2(-26, 24), at + Vector2(26, 24), INK, 7, true)
						for i: int in 5:
							draw_line(at + Vector2(-22 + i * 11, 15), at + Vector2(-22 + i * 11, 33), INK, 4)
			"receipts":
				for i: int in 3:
					var x := 50.0 + i * 36
					solid.call([Vector2(x, 12 + i * 6), Vector2(x + 34, 12 + i * 6), Vector2(x + 34, 132), Vector2(x + 25, 124), Vector2(x + 17, 132), Vector2(x + 8, 124), Vector2(x, 132)], Color.WHITE)
					for l: int in 4:
						draw_line(Vector2(x + 6, 34 + i * 6 + l * 18), Vector2(x + 28, 34 + i * 6 + l * 18), Color(INK, 0.6), 4)
			"lunch":
				solid.call([Vector2(34, 74), Vector2(166, 74), Vector2(160, 98), Vector2(40, 98)], c["plant"])
				solid.call([Vector2(40, 96), Vector2(160, 96), Vector2(152, 122), Vector2(48, 122)], Color(0.88, 0.66, 0.38))
				solid.call([Vector2(44, 60), Vector2(156, 60), Vector2(164, 76), Vector2(36, 76)], c["coral"])
				solid.call([Vector2(40, 60), Vector2(54, 34), Vector2(100, 24), Vector2(146, 34), Vector2(160, 60)], Color(0.88, 0.66, 0.38))
		draw_set_transform(Vector2.ZERO)
