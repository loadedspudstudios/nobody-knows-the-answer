class_name MiniView
extends VBoxContainer
## Phase 33: the evidence half of a mini game, on the computer's white page. It draws what the host sent and sends back
## what was picked. There are no rules here and no hints: those are in the Lead's manual.

const WIDE: float = 776.0
const TELL: String = "Tell the Lead what you see. They have the manual."
const ASK_THEM: Dictionary = {  # the Lead's own games
	"judge": "Somebody knows this judge. Look in your manual [T] for who to ask.",
	"timeline": "Your team has the times. Your manual [T] has the rest.",
	"lie": "Your team can read them out. Your manual [T] has the rest.",
}

## What this player has already brushed off or turned down, so a page that is drawn again looks the way they left it.
static var _kept: Dictionary = {}

var id: String = ""
var on_desk: bool = false  # P33-23: on the thing itself (GadgetUI), which has its own title
var _v: Dictionary = {}
var _canvas: Table
var _go: Button
var _note: Label
var _locked: bool = false


static func make(dig_id: String) -> MiniView:
	var m := MiniView.new()
	m.id = dig_id
	m.add_theme_constant_override("separation", 8)
	return m


## How much room the table of this mini game takes.
static func tall(kind: String) -> float:
	return Telly.TALL if kind == "tapes" else 380.0


func _games() -> MiniGames:
	return MiniGames.of(self)


func _ready() -> void:
	_games().games_changed.connect(func(which: String) -> void:
		if is_inside_tree() and (which == id or which == ""):
			var old := _v
			_build()
			if not _v.is_empty() and not old.is_empty() and str(_v["last"]) != "" and _v["done"]:
				Sfx.play_ui(get_tree(), "ding"))
	_build()


func _left() -> float:
	return maxf(0.0, (int(_v.get("lock_until_ms", 0)) - Time.get_ticks_msec()) / 1000.0)


func _process(_delta: float) -> void:
	if _go == null:
		return
	var left := _left()
	if left > 0.0:
		_note.text = "%s  %ds" % [_v["last"], ceili(left)]
		_note.add_theme_color_override("font_color", Look.GOLD if on_desk else Color(0.62, 0.20, 0.16))
	elif _locked or on_desk:
		_note.text = _canvas.todo() if _canvas.todo() != "" else str(ASK_THEM.get(str(_v["kind"]), TELL))
		_note.add_theme_color_override("font_color", _quiet())
	_locked = left > 0.0
	_go.disabled = _locked or _canvas.pick < 0
	_canvas.shut = _locked


func _quiet() -> Color:
	return Color(0.98, 0.93, 0.83) if on_desk else RetroScreen.MUTED


func _build() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_go = null
	_v = _games().mine(id)
	if _v.is_empty():
		return
	if _v["done"]:
		if not on_desk:
			UiKit.label(str(_v["title"]), 28, UiKit.INK, self)
		var out := RetroScreen.terminal(self)
		RetroScreen.print_line(out, str(_v["last"]), 40, Color(0.75, 1.0, 0.8))
		for r: String in ((get_tree().current_scene.get_node("Investigation") as Investigation).dig_state.get(id, {}) as Dictionary).get("replies", {}).values():
			RetroScreen.print_line(out, r, 26)
		if on_desk and id.contains("/"):  # what a job turned up; the report itself waits at the computer
			for l: String in str(Casework.of(self).mine(id.get_slice("/", 0)).get("last", "")).split("\n", false):
				RetroScreen.print_line(out, l, 26)
		return
	var top := UiKit.hbox(self, 12)  # the button is up here so the table fits without scrolling
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	top.add_child(words)
	if not on_desk:
		UiKit.label(str(_v["title"]), 26, UiKit.INK, words)
	_note = UiKit.label(ASK_THEM.get(str(_v["kind"]), TELL), 26 if on_desk else 20, _quiet(), words)
	match str(_v["kind"]):
		"lift":
			_canvas = Dirty.new()
		"fake":
			_canvas = Tray.new()
		"faces":
			_canvas = Faces.new()
		"match":
			_canvas = Match.new()
		"mix":
			_canvas = Mix.new()
		"test":
			_canvas = Rig.new()
		"ripped":
			_canvas = Ripped.new()
		"money":
			_canvas = Ledger.new()
		"camera":
			_canvas = Wall.new()
		"record":
			_canvas = Drawer.new()
		"wave":
			_canvas = Scope.new()
		"message":
			_canvas = Ransom.new()
		"witness":
			_canvas = Call.new()
		"tapes":
			_canvas = Telly.new()
		"fits":
			_canvas = Photos.new()
		"route":
			_canvas = Streets.new()
		"judge":
			_canvas = Court.new()
		"timeline":
			_canvas = Night.new()
		"lie":
			_canvas = Sworn.new()
	var key := "%s/%d" % [id, _v["try"]]
	if not _kept.has(key):
		_kept[key] = {}
	_canvas.kept = _kept[key]
	_canvas.seen = _v["seen"]
	_canvas.level = int(_v["level"])
	_canvas.again = int(_v["try"]) > 0
	add_child(_canvas)
	_canvas.lay_out()
	_go = RetroScreen.button(_canvas.verb(), _send, top, true)
	_go.visible = _canvas.verb() != ""  # the machine has buttons of its own
	_canvas.let_go.connect(_send)
	_go.custom_minimum_size = Vector2(230, 46)
	if on_desk:  # no computer here to dress it
		Look.paint(_go, Look.GREEN)
		_go.add_theme_font_override("font", Fonts.bold())
		_go.add_theme_font_size_override("font_size", 25)
	_go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_locked = true


func _send() -> void:
	if _canvas.pick >= 0 and _left() <= 0.0:
		Sfx.play_ui(get_tree(), "click")
		_games().request_answer.rpc_id(1, id, int(_v["try"]), _canvas.pick)


## Forget everything (a new case).
static func forget() -> void:
	_kept = {}


# --- the tables ----------------------------------------------------------------------

class Table:
	extends Control
	signal let_go  # answer without the button at the top
	var shut: bool = false  # after a wrong answer
	var again: bool = false  # not the first try
	var seen: Dictionary = {}
	var kept: Dictionary = {}
	var level: int = 0
	var pick: int = -1
	var spots: Array[Rect2] = []
	var _over: int = -1

	func verb() -> String:
		return ""

	## What to do before there is anything to tell the Lead.
	func todo() -> String:
		return ""

	func _init() -> void:
		clip_contents = true

	func lay_out() -> void:
		pass

	func usable(_i: int) -> bool:
		return true

	func press(i: int) -> void:
		pick = -1 if pick == i else i
		Sfx.play_ui(get_tree(), "click", -6.0)

	func _at(p: Vector2) -> int:
		for i: int in spots.size():
			if spots[i].has_point(p):
				return i
		return -1

	func _gui_input(ev: InputEvent) -> void:
		var m := ev as InputEventMouse
		if m == null:
			return
		var i := _at(m.position)
		if i != _over:
			_over = i
			queue_redraw()
		var b := ev as InputEventMouseButton
		if b and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and i >= 0 and usable(i):
			press(i)
			queue_redraw()

	func _ring(i: int) -> void:
		if i == pick or (i == _over and usable(i)):
			var sb := RetroScreen.box(Color.TRANSPARENT, Look.GOLD if i == pick else Look.LIT, 6 if i == pick else 4, 12)
			sb.draw(get_canvas_item(), spots[i].grow(5))


## F1: hold the button and brush the muck off, then point at a mark.
class Dirty:
	extends Table
	const BRUSH: float = 44.0
	var _blobs: Array = []  # [place, radius, seed, passes left]

	func verb() -> String:
		return "Lift this one"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(seen["grime"])
		var n := (seen["marks"] as Array).size()
		var rows := 1 if n <= 3 else 2
		var first := n if rows == 1 else ceili(n / 2.0)
		for i: int in n:
			var in_row := first if i < first else n - first
			var tall := 230.0 if rows == 1 else 166.0
			var c := Vector2((i if i < first else i - first) + 0.5, 0.0) * Vector2(WIDE / in_row, 0)
			c.y = 378.0 * (0.5 if rows == 1 else (0.27 if i < first else 0.75)) + rng.randf_range(-8, 8)
			c.x += rng.randf_range(-14, 14)
			spots.append(Rect2(c - Vector2(tall * 0.40, tall * 0.5), Vector2(tall * 0.8, tall)))
		if kept.has("blobs"):
			_blobs = kept["blobs"]
			pick = int(kept.get("pick", -1))
			return
		for y: int in 7:
			for x: int in 13:
				_blobs.append([Vector2(26 + x * 59.0 + rng.randf_range(-16, 16), 24 + y * 55.0 + rng.randf_range(-14, 14)), rng.randf_range(38, 50), rng.randi() % 1000, 1 + mini(level, 2)])
		kept["blobs"] = _blobs

	## Clean enough to see what it is.
	func usable(i: int) -> bool:
		var c := spots[i].get_center()
		return not _blobs.any(func(b: Array) -> bool: return b[3] > 0 and (b[0] as Vector2).distance_to(c) < spots[i].size.y * 0.30)

	func press(i: int) -> void:
		super(i)
		kept["pick"] = pick

	func _gui_input(ev: InputEvent) -> void:
		super(ev)
		var m := ev as InputEventMouseMotion
		if m == null:
			return
		if m.button_mask & MOUSE_BUTTON_MASK_LEFT:
			brush(m.position)
		queue_redraw()

	func brush(at: Vector2) -> void:
		var now := Time.get_ticks_msec()
		for b: Array in _blobs:
			var p: Vector2 = b[0]
			if b[3] <= 0 or p.distance_to(at) > BRUSH or p.x < 34 or p.x > WIDE - 34:  # some of it always stays at the edges
				continue
			if b.size() < 5 or now - int(b[4]) > 140:
				b[3] = int(b[3]) - 1
				if b.size() < 5:
					b.append(now)
				b[4] = now

	func clean() -> void:
		for y: int in 9:
			for x: int in 16:
				for i: int in 3:
					for b: Array in _blobs:
						if b.size() == 5:
							b[4] = -1000
					brush(Vector2(x * 50, y * 50))
		queue_redraw()

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, size)
		Look.slab(Color(0.80, 0.82, 0.84), 3, 10, 0, 0, 3).draw(get_canvas_item(), all)
		for i: int in 9:  # brushed metal
			draw_line(Vector2(8, 28 + i * 42), Vector2(size.x - 8, 18 + i * 42), Color(1, 1, 1, 0.35), 3.0)
		for i: int in spots.size():
			MiniArt.mark(self, spots[i].get_center(), spots[i].size.y, seen["marks"][i], [26.0, 24.0, 17.0][level])
			_ring(i)
		for b: Array in _blobs:
			if int(b[3]) > 0:
				MiniArt.spill(self, b[0], b[1], str(seen["page"]), b[2], [1.0, 0.72, 0.5][maxi(0, 1 + mini(level, 2) - int(b[3]))])
		draw_style_box(RetroScreen.box(Color.TRANSPARENT, Look.INK, 3, 10), all)
		if _over < 0 or not usable(_over):
			var at := get_local_mouse_position()
			if all.has_point(at):
				draw_line(at + Vector2(10, -12), at + Vector2(46, -58), Look.WOOD, 12.0, true)
				draw_colored_polygon(PackedVector2Array([at + Vector2(-16, 4), at + Vector2(12, 12), at + Vector2(18, -10), at + Vector2(2, -20)]), Look.FRAME)


## I1: a tray of things that look the same.
class Tray:
	extends Table

	func verb() -> String:
		return "This is the fake"

	func lay_out() -> void:
		var n := (seen["items"] as Array).size()
		var across := 2 if n == 4 else (3 if n == 6 else 5)
		var big := Vector2((WIDE - 24 - (across - 1) * 12) / across, 171)
		custom_minimum_size = Vector2(WIDE, 378)
		for i: int in n:
			spots.append(Rect2(Vector2(12 + (i % across) * (big.x + 12), 12 + (i / across) * (big.y + 12)), big))
		pick = int(kept.get("pick", -1))

	func press(i: int) -> void:
		super(i)
		kept["pick"] = pick

	func _draw() -> void:
		Look.slab(MiniArt.WOOD, 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		for i: int in spots.size():
			MiniArt.item(self, spots[i], str(seen["page"]), seen["items"][i])
			_ring(i)


## D6: sixteen faces. Turn them down until one is left.
class Faces:
	extends Table
	var _down: Array = []

	func verb() -> String:
		return "That's the one"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 380)
		for i: int in FacesGame.COUNT:
			spots.append(Rect2(Vector2(8 + (i % 4) * 191.0, 5 + (i / 4) * 87.0), Vector2(186, 83)))
		_down = kept.get_or_add("down", [])
		_count()

	func press(i: int) -> void:
		if i in _down:
			_down.erase(i)
		else:
			_down.append(i)
		Sfx.play_ui(get_tree(), "paper", -10.0)
		_count()

	func _count() -> void:
		var up := range(FacesGame.COUNT).filter(func(i: int) -> bool: return not i in _down)
		pick = up[0] if up.size() == 1 else -1

	func _draw() -> void:
		Look.slab(Color(0.30, 0.42, 0.62), 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		for i: int in spots.size():
			var r := spots[i]
			if i in _down:
				Look.slab(Color(0.22, 0.31, 0.47), 2, 6, 0, 0, 0).draw(get_canvas_item(), r)
				draw_string(Fonts.bold(), r.position + Vector2(0, 57), "?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 44, Color(1, 1, 1, 0.22))
			else:
				Look.slab(Look.PAPER, 3, 6, 0, 0, 3).draw(get_canvas_item(), r)
				MiniArt.face(self, r.grow(-4), seen["faces"][i])
				if i == int(seen["victim"]):
					draw_style_box(RetroScreen.box(Look.RED, Look.INK, 2, 4), Rect2(r.position + Vector2(4, 4), Vector2(70, 22)))
					draw_string(Fonts.bold(), r.position + Vector2(4, 21), "VICTIM", HORIZONTAL_ALIGNMENT_CENTER, 70, 16, Color.WHITE)
			_ring(i)
		draw_string(Fonts.hand(), Vector2(12, size.y - 7), "%s: %s" % ["The victim", seen["name"]], HORIZONTAL_ALIGNMENT_LEFT, 420, 20, Color.WHITE)
		draw_string(Fonts.scrawl(), Vector2(size.x - 250, size.y - 6), "drawn by %s" % seen["page"], HORIZONTAL_ALIGNMENT_RIGHT, 238, 24, Color.WHITE)


## F2: a sample from the scene, and the things it may have come from.
class Match:
	extends Table

	func verb() -> String:
		return "This one"

	## PatternView's numbers for what the host sent.
	func _look(l: Array) -> Array:
		return [l[0], l[1], 1, l[2]] if seen["page"] == "print" else l

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var test := str(seen["page"])
		var s := PatternView.make(test, _look(seen["sample"]), Vector2(246, 246), level > 0)
		s.position = Vector2(28, 66)
		add_child(s)
		if seen["turned"]:  # somebody put it on the glass the wrong way round
			s.pivot_offset = s.size / 2
			s.rotation = PI
		var n := (seen["refs"] as Array).size()
		var side := 142.0 if n == 3 else 190.0
		for i: int in n:
			var r := Rect2(Vector2(318 + i * (side + 10), 66 + (246 - side) / 2), Vector2(side, side))
			spots.append(r)
			var v := PatternView.make(test, _look(seen["refs"][i]), r.size)
			v.position = r.position
			add_child(v)
		pick = int(kept.get("pick", -1))

	func press(i: int) -> void:
		super(i)
		kept["pick"] = pick

	func _draw() -> void:
		Look.slab(Color(0.80, 0.84, 0.86), 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		MiniArt.ground(self, Rect2(8, 8, 286, 362), str(seen["ground"]))
		var tag := Rect2(20, 16, 262, 38)
		draw_style_box(RetroScreen.box(Look.PAPER, Look.INK, 3, 5), tag)
		draw_string(Fonts.bold(), tag.position + Vector2(0, 27), "FOUND ON: %s" % seen["ground"], HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 22, Look.INK)
		draw_string(Fonts.bold(), Vector2(318, 40), MatchGame.NAMES[seen["page"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Look.INK)
		for i: int in spots.size():
			_ring(i)


## F4: pour the bottles into the flask, one after the other. The last one is only poured by the button.
class Mix:
	extends Table
	var _order: Array = []

	func verb() -> String:
		return "Shake it"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var n := (seen["bottles"] as Array).size()
		var wide := 96.0 if n == 5 else 116.0
		var from := (510.0 - n * wide - (n - 1) * 5.0) / 2.0
		for i: int in n:
			spots.append(Rect2(Vector2(from + i * (wide + 5.0), 96), Vector2(wide - 8, 196)))
		_order = kept.get_or_add("order", [])
		_count()

	func press(i: int) -> void:
		if i in _order:
			_order.resize(_order.find(i))  # tip it back out, down to that one
		else:
			_order.append(i)
		Sfx.play_ui(get_tree(), "click", -6.0, 0.8 + _order.size() * 0.1)
		_count()

	func _count() -> void:
		pick = MixGame.number_of(_order) if _order.size() == spots.size() else -1

	func _draw() -> void:
		Look.slab(Color(0.55, 0.66, 0.68), 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(8, 292, 500, 16), MiniArt.WOOD)
		draw_line(Vector2(8, 292), Vector2(508, 292), Look.INK, 4.0)
		for i: int in spots.size():
			var at := _order.find(i)
			MiniArt.bottle(self, spots[i], str(seen["bottles"][i]), seen["tint"][i], at >= 0)
			if at >= 0:
				draw_circle(spots[i].get_center() + Vector2(0, 142), 19, Look.GOLD)
				draw_arc(spots[i].get_center() + Vector2(0, 142), 19, 0, TAU, 28, Look.INK, 3.0, true)
				draw_string(Fonts.bold(), spots[i].get_center() + Vector2(-20, 151), str(at + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 24, Look.INK)
			if i == _over:
				RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 12).draw(get_canvas_item(), spots[i].grow(5))
		var mix := Color(0.75, 0.80, 0.70)
		for i: int in _order:
			mix = mix.lerp(Color.from_hsv(seen["tint"][i], 0.45, 0.85), 0.5)
		MiniArt.flask(self, Rect2(548, 70, 190, 262), str(seen["page"]), _order.size() / float(spots.size()), mix)
		draw_string(Fonts.bold(), Vector2(530, 44), str(seen["page"]), HORIZONTAL_ALIGNMENT_CENTER, 226, 26, Color.WHITE)
		draw_string(Fonts.bold(), Vector2(20, 44), "CLICK A BOTTLE TO POUR IT", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)


## F5: a dish with something odd in it, and a machine. Hold a button down and let go at the right number.
class Rig:
	extends Table
	const TURN_S: float = 5.0  # how long the dish stays the way it is, in Brutal
	var _down: int = -1
	var _since: int = 0
	var _t: float = 0.0
	var _shown: int = 0

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		for i: int in 3:
			spots.append(Rect2(Vector2(414 + i * 114.0, 236), Vector2(100, 100)))

	func lamp() -> int:
		return int(_t / TURN_S) % 2 if seen["changes"] else 1

	func held() -> int:
		return mini(int((Time.get_ticks_msec() - _since) / 1000.0), TestGame.TICKS - 1) if seen["holds"] else 0

	func _process(delta: float) -> void:
		_t += delta
		if _down >= 0 and held() != _shown:
			_shown = held()
			Sfx.play_ui(get_tree(), "click", -8.0, 1.0 + _shown * 0.08)
		queue_redraw()

	func press(i: int) -> void:
		_down = i
		_shown = 0
		_since = Time.get_ticks_msec()
		Sfx.play_ui(get_tree(), "click", -6.0)

	func usable(_i: int) -> bool:
		return not shut

	func _gui_input(ev: InputEvent) -> void:
		super(ev)
		var b := ev as InputEventMouseButton
		if b and not b.pressed and b.button_index == MOUSE_BUTTON_LEFT and _down >= 0:
			pick = TestGame.number_of(str(seen["buttons"][_down]), held())
			_down = -1
			let_go.emit()

	func _draw() -> void:
		Look.slab(Color(0.80, 0.84, 0.86), 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		var d: Dictionary = seen["dish"][lamp()]
		MiniArt.dish(self, Vector2(196, 208), 150, int(d["color"]), int(d["skin"]), _t)
		var tag := Rect2(56, 316, 280, 42)
		draw_style_box(RetroScreen.box(Look.PAPER, Look.INK, 3, 5), tag)
		draw_string(Fonts.bold(), tag.position + Vector2(0, 29), "SMELLS OF: %s" % TestGame.SMELLS[int(d["smell"])], HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 23, Look.INK)
		# the machine
		Look.slab(Color(0.46, 0.55, 0.62), 4, 16, 0, 0, 4).draw(get_canvas_item(), Rect2(396, 20, 364, 338))
		draw_string(Fonts.bold(), Vector2(396, 60), str(seen["page"]), HORIZONTAL_ALIGNMENT_CENTER, 364, 30, Color.WHITE)
		var screen := Rect2(424, 80, 214, 130)
		draw_style_box(RetroScreen.box(Color(0.10, 0.16, 0.12), Look.INK, 4, 8), screen)
		var glow := Color(0.70, 1.0, 0.75)
		if _down >= 0 and seen["holds"]:
			draw_string(Fonts.bold(), screen.position + Vector2(0, 100), str(_shown), HORIZONTAL_ALIGNMENT_CENTER, screen.size.x, 100, glow)
		else:
			var words: Array = ["COOLING", "DOWN"] if shut else (["HOLD A", "BUTTON"] if seen["holds"] else ["PRESS A", "BUTTON"])
			for i: int in 2:
				draw_string(Fonts.bold(), screen.position + Vector2(0, 56 + i * 40), words[i], HORIZONTAL_ALIGNMENT_CENTER, screen.size.x, 34, glow)
		var on := lamp() == 1
		var at := Vector2(698, 130)
		if seen["changes"]:
			if on:
				draw_circle(at, 44, Color(1.0, 0.90, 0.45, 0.35))
			draw_circle(at, 30, Look.INK)
			draw_circle(at, 26, Color(1.0, 0.86, 0.35) if on else Color(0.30, 0.33, 0.36))
			draw_string(Fonts.bold(), at + Vector2(-50, 66), "LAMP %s" % ("ON" if on else "OFF"), HORIZONTAL_ALIGNMENT_CENTER, 100, 20, Color.WHITE)
		for i: int in 3:
			var r := spots[i]
			if i == _down:
				r.position.y += 7
			Look.slab(Look.RED if not shut else Color(0.55, 0.50, 0.50), 4, 14, 0, 0, 2 if i == _down else 7).draw(get_canvas_item(), r)
			draw_string(Fonts.bold(), r.position + Vector2(0, 60), str(seen["buttons"][i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, Color.WHITE)
			if i == _over and _down < 0 and not shut:
				RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 14).draw(get_canvas_item(), r.grow(5))


## F6: pieces on the table. Click them in reading order, turn the ones that lie upside down.
class Ripped:
	extends Table
	var _order: Array = []
	var _turned: Array = []

	func verb() -> String:
		return "Tape it"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var n := (seen["pieces"] as Array).size()
		var across := mini(n, 8) if n > 8 else 4
		var rows := ceili(n / float(across))
		var big := Vector2((WIDE - 20.0) / across - 10.0, 156.0 if rows == 2 else 250.0)
		for i: int in n:
			spots.append(Rect2(Vector2(15 + (i % across) * (big.x + 10.0), (46.0 if rows == 2 else 72.0) + (i / across) * (big.y + 10.0)), big))
		_order = kept.get_or_add("order", [])
		_turned = kept.get_or_add("turned", (seen["pieces"] as Array).map(func(p: Dictionary) -> bool: return p["turned"]))
		_count()

	func press(i: int) -> void:
		if i in _order:
			_order.resize(_order.find(i))  # peel it off again, down to that one
		elif _order.size() < int(seen["need"]):
			_order.append(i)
		Sfx.play_ui(get_tree(), "paper", -6.0)
		_count()

	func turn(i: int) -> void:
		_turned[i] = not _turned[i]
		Sfx.play_ui(get_tree(), "paper", -10.0, 1.2)
		queue_redraw()

	func _gui_input(ev: InputEvent) -> void:
		super(ev)
		var b := ev as InputEventMouseButton
		if b and b.pressed and b.button_index == MOUSE_BUTTON_RIGHT and _at(b.position) >= 0:
			turn(_at(b.position))

	func _count() -> void:
		pick = RippedGame.number_of(_order, spots.size()) if _order.size() == int(seen["need"]) else -1

	func _draw() -> void:
		Look.slab(MiniArt.WOOD, 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		var n := (seen["pieces"] as Array).size()
		var words := "%s: CLICK THE PIECES IN ORDER. RIGHT-CLICK TURNS ONE." % seen["page"]
		draw_string(Fonts.bold(), Vector2(18, 32), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
		draw_string(Fonts.bold(), Vector2(size.x - 118, 32), "%d of %d" % [_order.size(), seen["need"]], HORIZONTAL_ALIGNMENT_RIGHT, 100, 21, Look.GOLD)
		for i: int in n:
			var c := spots[i].get_center()
			draw_set_transform(c, PI if _turned[i] else 0.0)
			MiniArt.ripped(self, Rect2(-spots[i].size / 2, spots[i].size), str(seen["page"]), seen["pieces"][i])
			draw_set_transform(Vector2.ZERO)
			var at := _order.find(i)
			if at >= 0:
				c.y += spots[i].size.y * 0.33
				draw_circle(c, 18, Look.GOLD)
				draw_arc(c, 18, 0, TAU, 28, Look.INK, 3.0, true)
				draw_string(Fonts.bold(), c + Vector2(-20, 8), str(at + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Look.INK)
			if i == _over:
				RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 10).draw(get_canvas_item(), spots[i].grow(3))


## I2: one statement after the other. Picking a payment turns to the next one.
class Ledger:
	extends Table
	var _picks: Array = []
	var _stop: int = 0
	var _rows: int = 0

	func verb() -> String:
		return "Follow it"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		_rows = (seen["stops"][0] as Array).size()
		var stops := (seen["stops"] as Array).size()
		_picks = kept.get_or_add("picks", range(stops).map(func(_i: int) -> int: return -1))
		_stop = int(kept.get("stop", 0))
		var tall := 272.0 / _rows
		for i: int in _rows:
			spots.append(Rect2(26, 92 + i * tall, WIDE - 52, tall - 5))
		for i: int in stops if stops > 1 else 0:
			spots.append(Rect2(WIDE - 24 - (stops - i) * 62, 14, 54, 38))
		_count()

	func press(i: int) -> void:
		if i >= _rows:
			_stop = i - _rows
		else:
			_picks[_stop] = i
			if _stop + 1 < _picks.size() and _picks[_stop + 1] < 0:
				_stop += 1
		kept["stop"] = _stop
		Sfx.play_ui(get_tree(), "paper", -8.0)
		_count()

	func _count() -> void:
		pick = -1 if -1 in _picks else MoneyGame.number_of(_picks, _rows)

	func _draw() -> void:
		Look.slab(Look.PAPER, 3, 10, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		draw_string(Fonts.bold(), Vector2(26, 44), "%s: statement %d of %d" % [seen["page"], _stop + 1, _picks.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Look.INK)
		for i: int in range(_rows, spots.size()):
			var on := i - _rows == _stop
			Look.slab(Look.GOLD if on else Look.CARD, 3, 6, 0, 0, 2).draw(get_canvas_item(), spots[i])
			draw_string(Fonts.bold(), spots[i].position + Vector2(0, 28), "%d%s" % [i - _rows + 1, "" if _picks[i - _rows] < 0 else " ✓"], HORIZONTAL_ALIGNMENT_CENTER, spots[i].size.x, 22, Look.INK)
		var cols: Array = [[44.0, "DAY"], [170.0, "PAID TO"], [350.0, "FOR"], [560.0, "AMOUNT"]]
		for c: Array in cols:
			draw_string(Fonts.bold(), Vector2(c[0], 82), c[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, RetroScreen.MUTED)
		for i: int in _rows:
			var r := spots[i]
			var p: Dictionary = seen["stops"][_stop][i]
			draw_style_box(RetroScreen.box(Color(0.99, 0.86, 0.55) if _picks[_stop] == i else (Color(1, 1, 1, 0.55) if i % 2 == 0 else Color(0.90, 0.86, 0.78, 0.6)), Look.INK, 2, 5), r)
			var y := r.get_center().y + 9
			for c: Array in [[44.0, p["day"]], [170.0, p["code"]], [350.0, p["for"]], [560.0, p["amount"]]]:
				draw_string(Fonts.bold(), Vector2(c[0], y), str(c[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Look.INK)
			if i == _over:
				RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 6).draw(get_canvas_item(), r.grow(3))


## I3: three screens and a few moments. Only the last moment can be answered.
class Wall:
	extends Table
	const WIDTH: float = 246.0
	var _t: float = 0.0
	var _now: int = 0
	var _people: int = 0

	func verb() -> String:
		return "That's them"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var crowd := (seen["moments"][0][0] as Array).size()
		_people = crowd * 3
		_now = int(kept.get("now", 0))
		pick = int(kept.get("pick", -1))
		for i: int in _people:
			var w := (WIDTH - 12.0) / crowd
			spots.append(Rect2(10 + (i / crowd) * (WIDTH + 9.0) + 6 + (i % crowd) * w, 78, w, 200))
		var n := (seen["moments"] as Array).size()
		for i: int in n:
			spots.append(Rect2(WIDE / 2 - n * 95 + i * 190 + 5, 318, 180, 46))

	func usable(i: int) -> bool:
		return i >= _people or _now == (seen["moments"] as Array).size() - 1

	func press(i: int) -> void:
		if i >= _people:
			_now = i - _people
			kept["now"] = _now
			Sfx.play_ui(get_tree(), "click", -6.0)
		else:
			super(i)
			kept["pick"] = pick

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		Look.slab(Color(0.30, 0.34, 0.42), 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		draw_string(Fonts.bold(), Vector2(16, 32), str(seen["page"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		var last := (seen["moments"] as Array).size() - 1
		draw_string(Fonts.bold(), Vector2(size.x - 416, 32), "WHERE DID THEY END UP? CLICK THEM." if _now == last else "WATCH WHICH WAY THEY WALK OFF.", HORIZONTAL_ALIGNMENT_RIGHT, 400, 20, Look.GOLD)
		var crowd := _people / 3
		for cam: int in 3:
			var r := Rect2(10 + cam * (WIDTH + 9.0), 44, WIDTH, 260)
			draw_style_box(RetroScreen.box(Color(0.62, 0.68, 0.70), Look.INK, 4, 10), r)
			draw_rect(Rect2(r.position + Vector2(5, 196), Vector2(WIDTH - 10, 58)), Color(0.48, 0.53, 0.56))
			draw_style_box(RetroScreen.box(Color(0.40, 0.46, 0.50), Look.INK, 3, 4), Rect2(r.position + Vector2(100, 60), Vector2(46, 136)))
			draw_string(Fonts.bold(), r.position + Vector2(12, 28), "CAM %d" % (cam + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
		for i: int in _people:
			var who: Dictionary = seen["moments"][_now][i / crowd][i % crowd]
			var way := 1.0 if int(who["right"]) == 1 else -1.0
			var at := Vector2(spots[i].get_center().x + way * (fmod(_t * 9.0 + i * 5.0, 16.0) - 8.0), 262)
			MiniArt.walker(self, at, 160, int(who["top"]), int(who["hat"]), way > 0, _t + i)
			var tip := Vector2(spots[i].get_center().x + way * 20, 284)
			draw_line(tip - Vector2(way * 36, 0), tip, Color.WHITE, 5.0, true)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(way * 12, 0), tip + Vector2(0, -9), tip + Vector2(0, 9)]), Color.WHITE)
			if _now == last:
				_ring(i)
		if seen["fuzzy"]:
			var rng := RandomNumberGenerator.new()
			rng.seed = int(_t * 12.0)
			for i: int in 150:
				draw_rect(Rect2(rng.randf_range(16, size.x - 40), rng.randf_range(50, 296), rng.randf_range(6, 26), 3), Color(1, 1, 1, rng.randf_range(0.1, 0.5)))
		for i: int in last + 1:
			var b := spots[_people + i]
			Look.slab(Look.GOLD if i == _now else Look.CARD, 3, 8, 0, 0, 3).draw(get_canvas_item(), b)
			draw_string(Fonts.bold(), b.position + Vector2(0, 32), "PICTURE %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 24, Look.INK)
			if _over == _people + i:
				RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 8).draw(get_canvas_item(), b.grow(3))


## I5: a request slip, and a drawer of files that only have codes.
class Drawer:
	extends Table

	func verb() -> String:
		return "Open this file"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var n := (seen["files"] as Array).size()
		var across := 2 if n == 4 else 3
		var rows := n / across
		var big := Vector2(512.0 / across - 10.0, 350.0 / rows - 10.0)
		for i: int in n:
			spots.append(Rect2(Vector2(254 + (i % across) * (big.x + 10.0), 18 + (i / across) * (big.y + 10.0)), big))
		pick = int(kept.get("pick", -1))

	func press(i: int) -> void:
		super(i)
		kept["pick"] = pick

	func _draw() -> void:
		Look.slab(MiniArt.WOOD, 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		var slip := Rect2(14, 18, 224, 340)
		draw_style_box(RetroScreen.box(Look.PAPER, Look.INK, 3, 4), slip)
		draw_string(Fonts.bold(), Vector2(14, 52), str(seen["page"]), HORIZONTAL_ALIGNMENT_CENTER, 224, 24, Look.RED)
		var lines: Array = [["FIND", seen["name"]], ["FROM", RecordGame.TOWNS[int(seen["town"])]], ["BORN IN", RecordGame.DECADES[int(seen["born"])]], ["JOB", RecordGame.WORK[int(seen["work"])]]]
		for i: int in lines.size():
			draw_string(Fonts.bold(), Vector2(32, 92 + i * 68), lines[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, RetroScreen.MUTED)
			draw_string(Fonts.hand(), Vector2(32, 122 + i * 68), str(lines[i][1]), HORIZONTAL_ALIGNMENT_LEFT, 196, 30, Look.INK)
		for i: int in spots.size():
			var f: Dictionary = seen["files"][i]
			MiniArt.record(self, spots[i], RecordGame.LETTERS[level][int(f["letter"])], f, RecordGame.STICKERS[level][int(f["sticker"])] if level > 0 else "")
			_ring(i)


## I4: an oscilloscope that would rather be left alone. Click a dial to turn it up, right-click to turn it down. After a
## wrong setting it is off, and has to be switched on again.
class Scope:
	extends Table
	var _t: float = 0.0
	var _line: int = 0
	var _dials: Array = []

	func verb() -> String:
		return "Trace the call"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		_dials = kept.get_or_add("dials", [0, 0, 0])
		_line = int(kept.get("line", 0))
		for i: int in 3:
			spots.append(Rect2(474 + i * 98.0, 66, 90, 116))
		spots.append(Rect2(474, 296, 120, 62))  # the switch
		for i: int in (seen["lines"] as Array).size():
			spots.append(Rect2(30 + i * 142, 308, 132, 46))
		_count()

	func on() -> bool:
		return kept.get("on", not again) and not shut

	func usable(i: int) -> bool:
		return not shut if i == 3 else on() and (i > 3 or i == 0 or bool(seen["dials"]))

	func _turn(i: int, by: int) -> void:
		_dials[i] = posmod(int(_dials[i]) + by, 10)
		Sfx.play_ui(get_tree(), "click", -8.0, 0.8 + _dials[i] * 0.06)
		_count()
		queue_redraw()

	func press(i: int) -> void:
		if i < 3:
			_turn(i, 1)
			return
		if i == 3:
			kept["on"] = not on()
			_dials.fill(0)
		else:
			_line = i - 4
			kept["line"] = _line
		Sfx.play_ui(get_tree(), "click", -5.0, 0.7)
		_count()

	func _gui_input(ev: InputEvent) -> void:
		super(ev)
		var b := ev as InputEventMouseButton
		if b and b.pressed and b.button_index == MOUSE_BUTTON_RIGHT:
			var i := _at(b.position)
			if i >= 0 and i < 3 and usable(i):
				_turn(i, -1)

	func _count() -> void:
		pick = WaveGame.number_of(_dials) if on() and _dials != [0, 0, 0] else -1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		Look.slab(Color(0.56, 0.60, 0.52), 4, 16, 0, 0, 4).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		draw_string(Fonts.bold(), Vector2(30, 42), str(seen["page"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
		var screen := Rect2(26, 58, 424, 236)
		draw_style_box(RetroScreen.box(Color(0.08, 0.14, 0.10) if on() else Color(0.10, 0.10, 0.11), Look.INK, 5, 18), screen)
		if on():
			for i: int in 7:
				draw_line(Vector2(screen.position.x + 8, screen.position.y + 32 + i * 29), Vector2(screen.end.x - 8, screen.position.y + 32 + i * 29), Color(0.4, 0.8, 0.5, 0.16), 2.0)
				draw_line(Vector2(screen.position.x + 38 + i * 58, screen.position.y + 8), Vector2(screen.position.x + 38 + i * 58, screen.end.y - 8), Color(0.4, 0.8, 0.5, 0.16), 2.0)
			var drift := sin(_t * 0.8) * 10.0 * level
			var waves: Array = seen["lines"][_line]
			for i: int in waves.size():  # two of them get half the screen each, and cross now and then
				var r := screen.grow(-12)
				if waves.size() == 2:
					r = Rect2(r.position + Vector2(0, i * r.size.y * 0.42), Vector2(r.size.x, r.size.y * 0.58))
				else:
					r.position.y += drift
				MiniArt.wave(self, r, waves[i], _t, 4.0)
		else:
			var words: Array = ["OVERHEATED", "Wait for the smoke to clear"] if shut else ["OFF", "Somebody should switch it on"]
			draw_string(Fonts.bold(), screen.position + Vector2(0, 112), words[0], HORIZONTAL_ALIGNMENT_CENTER, screen.size.x, 44, Look.ORANGE if shut else Color(0.6, 0.6, 0.6))
			draw_string(Fonts.bold(), screen.position + Vector2(0, 156), words[1], HORIZONTAL_ALIGNMENT_CENTER, screen.size.x, 22, Color(0.75, 0.75, 0.75))
			for i: int in 6 if shut else 0:
				var up := fmod(_t * 0.4 + i * 0.29, 1.0)
				draw_circle(Vector2(screen.position.x + 80 + i * 55 + sin(_t + i) * 9, screen.end.y - 14 - up * 200), 12 + up * 22, Color(0.7, 0.7, 0.72, 0.4 * (1.0 - up)))
		for i: int in 3:
			var r := spots[i]
			var c := Vector2(r.get_center().x, r.position.y + 48)
			var used: bool = i == 0 or seen["dials"]
			draw_circle(c, 42, Look.INK)
			draw_circle(c, 37, Look.CARD if used else Color(0.62, 0.62, 0.60))
			draw_string(Fonts.bold(), c + Vector2(-40, 14), str(_dials[i]) if used else "✗", HORIZONTAL_ALIGNMENT_CENTER, 80, 42, Look.INK)
			var a := lerpf(-2.4, 2.4, int(_dials[i]) / 9.0) - PI / 2
			draw_line(c + Vector2.from_angle(a) * 28, c + Vector2.from_angle(a) * 40, Look.RED, 6.0, true)
			draw_string(Fonts.bold(), Vector2(r.position.x - 5, r.end.y - 2), WaveGame.DIALS[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 10, 20, Color.WHITE)
		# the note from IT
		var note := Rect2(474, 196, 284, 88)
		Look.slab(Color(0.99, 0.90, 0.45), 2, 3, 0, 0, 3).draw(get_canvas_item(), note)
		draw_string(Fonts.hand(), note.position + Vector2(12, 32), "Don't call me. Just turn it", HORIZONTAL_ALIGNMENT_LEFT, 266, 22, Look.INK)
		draw_string(Fonts.hand(), note.position + Vector2(12, 58), "off and back on again.  IT", HORIZONTAL_ALIGNMENT_LEFT, 266, 22, Look.INK)
		Look.slab(Look.GREEN if on() else Look.RED, 4, 12, 0, 0, 5).draw(get_canvas_item(), spots[3])
		draw_string(Fonts.bold(), spots[3].position + Vector2(0, 40), "ON" if on() else "OFF", HORIZONTAL_ALIGNMENT_CENTER, spots[3].size.x, 28, Color.WHITE)
		draw_string(Fonts.bold(), Vector2(606, 322), "Click: up", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
		draw_string(Fonts.bold(), Vector2(606, 346), "Right-click: down", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
		for i: int in (seen["lines"] as Array).size():
			var r := spots[4 + i]
			Look.slab(Look.GOLD if i == _line else Look.CARD, 3, 8, 0, 0, 3).draw(get_canvas_item(), r)
			draw_string(Fonts.bold(), r.position + Vector2(0, 32), "LINE %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Look.INK)
		if _over >= 0 and usable(_over):
			RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 10).draw(get_canvas_item(), spots[_over].grow(3))


## I6: a note glued together from cuttings, and a tray of words. Click the words in the order of the note.
class Ransom:
	extends Table
	var _order: Array = []

	func verb() -> String:
		return "That's what it says"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		for i: int in (seen["tray"] as Array).size():
			spots.append(Rect2(Vector2(14 + (i % 6) * 126.0, 266 + (i / 6) * 54.0), Vector2(118, 46)))
		_order = kept.get_or_add("order", [])
		_count()

	func press(i: int) -> void:
		if i in _order:
			_order.resize(_order.find(i))
		elif _order.size() < (seen["note"] as Array).size():
			_order.append(i)
		Sfx.play_ui(get_tree(), "paper", -6.0)
		_count()

	func _count() -> void:
		pick = MessageGame.number_of(_order, spots.size()) if _order.size() == (seen["note"] as Array).size() else -1

	func _draw() -> void:
		Look.slab(MiniArt.WOOD, 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		draw_style_box(RetroScreen.box(Look.PAPER, Look.INK, 3, 4), Rect2(14, 12, WIDE - 28, 240))
		draw_string(Fonts.bold(), Vector2(28, 38), "Cut from: %s" % seen["page"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Look.RED)
		var note: Array = seen["note"]
		var side: float = [92.0, 56.0, 56.0][level]
		var wide := side * 4 + 8.0
		for w: int in note.size():
			var line := 0 if w < 3 else 1
			var on_line := mini(3, note.size()) if line == 0 else note.size() - 3
			var x := WIDE / 2 - (on_line * wide + (on_line - 1) * 12) / 2 + (w % 3) * (wide + 12)
			var y := 118.0 if note.size() <= 3 else 82.0 + line * 100.0
			for i: int in 4:
				var c: Array = note[w][i]
				MiniArt.cutting(self, Vector2(x + (i + 0.5) * (side + 2), y + sin(w * 3.0 + i * 2.1) * 4.0), side - 5, MixGame.SYMBOLS[int(c[0])], int(c[1]), sin(w * 5.0 + i * 7.3) * 0.12)
			var said := str(seen["tray"][_order[w]]) if w < _order.size() else "?"
			draw_string(Fonts.bold(), Vector2(x, y + side / 2 + 30), said, HORIZONTAL_ALIGNMENT_CENTER, wide, 26, Look.BLUE if w < _order.size() else RetroScreen.MUTED)
		for i: int in spots.size():
			Look.slab(Look.GOLD if i in _order else Look.CARD, 3, 5, 0, 0, 3).draw(get_canvas_item(), spots[i])
			draw_string(Fonts.bold(), spots[i].position + Vector2(0, 33), str(seen["tray"][i]), HORIZONTAL_ALIGNMENT_CENTER, spots[i].size.x, 26, Look.INK)
			if i == _over:
				RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 8).draw(get_canvas_item(), spots[i].grow(3))


## D1: somebody on the phone. Every time they say something, pick a tone and a question, and they go on.
class Call:
	extends Table
	const ROW: float = 112.0
	var _picks: Array = []  # [tone, question], -1 = not yet

	func verb() -> String:
		return "Ask it like that"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		_picks = kept.get_or_add("picks", (seen["lines"] as Array).map(func(_r: Dictionary) -> Array: return [-1, -1]))
		for i: int in _picks.size():
			for k: int in 6:
				spots.append(Rect2(424 + (k % 3) * 114.0, _top(i) + 6 + (k / 3) * 48.0, 108, 42))
		_count()

	func _top(i: int) -> float:
		return 36.0 + i * ROW + (90.0 if _picks.size() == 1 else 0.0)

	## They only go on once you have said something back.
	func _heard(i: int) -> bool:
		return i == 0 or not -1 in (_picks[i - 1] as Array)

	func usable(i: int) -> bool:
		return not shut and _heard(i / 6)

	func press(i: int) -> void:
		_picks[i / 6][(i % 6) / 3] = i % 3
		Sfx.play_ui(get_tree(), "click", -6.0)
		_count()

	func _count() -> void:
		pick = WitnessGame.number_of(_picks) if _picks.all(func(p: Array) -> bool: return not -1 in p) else -1

	func _draw() -> void:
		Look.slab(MiniArt.WOOD, 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		draw_string(Fonts.bold(), Vector2(18, 28), "They picked up and said: %s" % seen["page"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		for i: int in _picks.size():
			var y := _top(i)
			if not _heard(i):
				Look.slab(Color(1, 1, 1, 0.16), 0, 16, 0, 0, 0).draw(get_canvas_item(), Rect2(16, y + 4, 392, 96))
				continue
			var r: Dictionary = seen["lines"][i]
			Look.slab(Color.WHITE, 3, 16, 0, 0, 3).draw(get_canvas_item(), Rect2(16, y + 4, 392, 96))
			draw_colored_polygon(PackedVector2Array([Vector2(404, y + 38), Vector2(421, y + 50), Vector2(404, y + 62)]), Color.WHITE)
			MiniArt.sound(self, Vector2(50, y + 52), 26.0, int(r["sound"]))
			draw_string(Fonts.bold(), Vector2(86, y + 26), "(%s)" % WitnessGame.SOUNDS[int(r["sound"])].to_lower(), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Look.RED)
			var talk := "\u201c%s\u201d" % WitnessGame.words(r)
			var pt := 25
			while Fonts.hand().get_multiline_string_size(talk, HORIZONTAL_ALIGNMENT_LEFT, 312, pt).y > 68:
				pt -= 1
			draw_multiline_string(Fonts.hand(), Vector2(86, y + 28 + pt), talk, HORIZONTAL_ALIGNMENT_LEFT, 312, pt, -1, Look.INK)
			for k: int in 6:
				var at := spots[i * 6 + k]
				Look.slab(Look.GOLD if _picks[i][k / 3] == k % 3 else Look.CARD, 3, 8, 0, 0, 3).draw(get_canvas_item(), at)
				draw_string(Fonts.bold(), at.position + Vector2(0, 29), WitnessGame.TONES[k] if k < 3 else WitnessGame.ASKS[k - 3] + "?", HORIZONTAL_ALIGNMENT_CENTER, at.size.x, 21, Look.INK)
		if _over >= 0 and usable(_over):
			RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 9).draw(get_canvas_item(), spots[_over].grow(3))


## D2: an old TV, a VCR and some tapes. Grab a tape, push it into the VCR, sit through the noise, point at what has changed.
class Telly:
	extends Table
	const TALL: float = 500.0
	const SCREEN: Rect2 = Rect2(32, 26, 480, 297)
	const VCR: Rect2 = Rect2(36, 384, 548, 100)
	const SLOT: Rect2 = Rect2(150, 402, 250, 40)
	const TAPE: Vector2 = Vector2(150, 92)
	const NOISE_S: float = 1.0
	const SLIDE_S: float = 0.55
	const TORCH: float = 78.0
	var _tape: int = -1  # in the VCR
	var _held: int = -1
	var _from: Vector2 = Vector2.ZERO  # where it was picked up
	var _slide: float = 0.0  # going in
	var _picks: Array = []
	var _noise: float = 0.0
	var _mouse: Vector2 = SCREEN.get_center()
	var _pic: Control  # what is on the screen
	var _hand: Control  # whatever is in front of everything else

	func verb() -> String:
		return "That has changed"

	func todo() -> String:
		return "Put a tape in the VCR." if _tape < 0 else ""

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, TALL)
		_picks = kept.get_or_add("picks", (seen["tapes"] as Array).map(func(_t: Dictionary) -> int: return -1))
		_pic = _layer(SCREEN, _draw_pic)
		_pic.clip_contents = true
		_hand = _layer(Rect2(Vector2.ZERO, custom_minimum_size), _draw_hand)
		_load(int(kept.get("tape", -1)))
		_count()

	func _layer(r: Rect2, how: Callable) -> Control:
		var c := Control.new()
		c.position = r.position
		c.size = r.size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.draw.connect(how)
		add_child(c)
		return c

	## The tape and where its things are.
	func _load(i: int) -> void:
		_tape = i
		kept["tape"] = i
		spots.clear()
		for k: int in _picks.size():
			spots.append(Rect2(Vector2(612, 34 + k * 116.0), TAPE))
		if i < 0:
			return
		var t: Dictionary = seen["tapes"][i]
		for x: Array in t["things"]:
			var at: Rect2 = MiniArt.PLACES[t["page"]][x[0]]
			spots.append(Rect2(SCREEN.position + at.position * SCREEN.size, at.size * SCREEN.size))

	func _put_in(i: int) -> void:
		_held = -1
		_load(i)
		_slide = SLIDE_S
		_noise = NOISE_S
		Sfx.play_ui(get_tree(), "thunk", -4.0)

	func usable(i: int) -> bool:
		return not shut and (i != _tape if i < _picks.size() else _held < 0 and _slide <= 0.0 and _noise <= 0.0)

	func press(i: int) -> void:
		if i < _picks.size():
			if i != _tape:
				_put_in(i)
		else:
			_picks[_tape] = i - _picks.size()
			Sfx.play_ui(get_tree(), "click", -6.0)
		_count()

	func _count() -> void:
		pick = -1 if -1 in _picks else TapeGame.number_of(_picks)

	## Press on a tape and drag it over, or click it and then click the VCR.
	func _gui_input(ev: InputEvent) -> void:
		var m := ev as InputEventMouse
		if m == null:
			return
		_mouse = m.position
		_over = _at(_mouse) if _held < 0 else -1
		var b := ev as InputEventMouseButton
		if b == null or b.button_index != MOUSE_BUTTON_LEFT or shut:
			return
		if _held >= 0:
			if VCR.grow(14).has_point(_mouse):
				_put_in(_held)
			elif b.pressed or _mouse.distance_to(_from) > 12.0:
				_held = -1  # back where it was
				Sfx.play_ui(get_tree(), "thunk", -12.0)
		elif b.pressed and _over >= 0 and usable(_over):
			if _over < _picks.size():
				_held = _over
				_from = _mouse
				_over = -1
				Sfx.play_ui(get_tree(), "paper", -6.0)
			else:
				press(_over)

	func _process(delta: float) -> void:
		if shut:
			_held = -1
		if _slide > 0.0:
			_slide = maxf(0.0, _slide - delta)
			if _slide == 0.0:
				Sfx.play_ui(get_tree(), "glitch", -8.0)
		else:
			_noise = maxf(0.0, _noise - delta)
		for c: Control in [self, _pic, _hand]:
			c.queue_redraw()

	func _draw_pic() -> void:
		var all := Rect2(Vector2.ZERO, _pic.size)
		if _tape < 0 or _slide > 0.0:
			_pic.draw_rect(all, Color(0.10, 0.13, 0.16))
			_pic.draw_colored_polygon(PackedVector2Array([Vector2(40, 0), Vector2(150, 0), Vector2(70, all.size.y), Vector2(-40, all.size.y)]), Color(1, 1, 1, 0.05))
			return
		if _noise > 0.0:
			_pic.draw_rect(all, Color(0.25, 0.25, 0.27))
			for i: int in 420:
				_pic.draw_rect(Rect2(Vector2(randf() * all.size.x, randf() * all.size.y), Vector2(randf_range(4, 26), 4)), Color(1, 1, 1, randf_range(0.2, 0.9)))
			return
		var n := _picks.size()
		var t: Dictionary = seen["tapes"][_tape]
		var here := func(i: int) -> Rect2: return Rect2(spots[i].position - SCREEN.position, spots[i].size)
		MiniArt.room(_pic, all, str(t["page"]))
		for i: int in (t["things"] as Array).size():
			MiniArt.thing(_pic, here.call(n + i), str(t["things"][i][0]), int(t["things"][i][1]))
		if level == MiniGame.BRUTAL:  # filmed at night, by torchlight
			_pic.draw_arc((_mouse - SCREEN.position).clamp(Vector2.ZERO, all.size), TORCH + 400.0, 0, TAU, 72, Color(0.02, 0.02, 0.06, 0.93), 800.0)
		if int(_picks[_tape]) >= 0:
			RetroScreen.box(Color.TRANSPARENT, Look.GOLD, 6, 12).draw(_pic.get_canvas_item(), (here.call(n + int(_picks[_tape])) as Rect2).grow(4))
		if _over >= n:
			RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 12).draw(_pic.get_canvas_item(), (here.call(_over) as Rect2).grow(4))

	func _draw_tape(on: CanvasItem, r: Rect2, i: int, lit: bool = false) -> void:
		var ci := on.get_canvas_item()
		Look.slab(Color(0.15, 0.14, 0.17), 3, 7, 0, 0, 4).draw(ci, r)
		var reels := Rect2(r.position + Vector2(20, 50), Vector2(r.size.x - 40, 30))
		RetroScreen.box(Color(0.32, 0.31, 0.35), Look.INK, 2, 6).draw(ci, reels)
		for s: int in 2:
			var c := reels.position + Vector2(20 + s * (reels.size.x - 40), 15)
			on.draw_circle(c, 11, Color(0.90, 0.88, 0.84))
			on.draw_circle(c, 5, Look.INK)
		RetroScreen.box(Look.CARD, Look.INK, 2, 3).draw(ci, Rect2(r.position + Vector2(9, 9), Vector2(r.size.x - 18, 34)))
		on.draw_string(Fonts.hand(), r.position + Vector2(9, 34), str(seen["tapes"][i]["page"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 18, 23, Look.INK)
		if int(_picks[i]) >= 0:
			on.draw_circle(r.position + Vector2(r.size.x - 6, 6), 13, Look.INK)
			on.draw_circle(r.position + Vector2(r.size.x - 6, 6), 11, Look.GREEN)
			on.draw_polyline(PackedVector2Array([r.position + Vector2(r.size.x - 12, 6), r.position + Vector2(r.size.x - 8, 11), r.position + Vector2(r.size.x + 1, 1)]), Color.WHITE, 3.0, true)
		if lit:
			RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 9).draw(ci, r.grow(4))

	## The tape in your hand, or on its way in.
	func _draw_hand() -> void:
		if _held >= 0:
			_draw_tape(_hand, Rect2(_mouse - TAPE / 2, TAPE), _held, true)
		elif _slide > 0.0:
			var left := _slide / SLIDE_S
			var wide := SLOT.size.x - 24
			_hand.draw_rect(Rect2(SLOT.position + Vector2(12, 5), Vector2(wide, SLOT.size.y - 10)), Color(0.05, 0.05, 0.06))
			var lip := Rect2(SLOT.position + Vector2(12, 5 + 26 * (1.0 - left)), Vector2(wide, maxf(1.0, (SLOT.size.y - 10 + 44 * left) - 26 * (1.0 - left))))
			Look.slab(Color(0.15, 0.14, 0.17), 3, 4, 0, 0, 0).draw(_hand.get_canvas_item(), lip)
			if lip.size.y > 34:
				_hand.draw_rect(lip.grow(-8), Look.CARD)
				_hand.draw_string(Fonts.hand(), lip.position + Vector2(0, lip.size.y / 2 + 8), str(seen["tapes"][_tape]["page"]), HORIZONTAL_ALIGNMENT_CENTER, wide, 23, Look.INK)

	func _draw() -> void:
		var ci := get_canvas_item()
		# the set: wood outside, a cream front, two knobs and a speaker
		Look.slab(Color(0.80, 0.47, 0.20), 4, 20, 0, 0, 5).draw(ci, Rect2(4, 0, 588, 350))
		Look.slab(Look.CARD, 3, 14, 0, 0, 0).draw(ci, Rect2(16, 12, 564, 326))
		RetroScreen.box(Color(0.10, 0.13, 0.16), Look.INK, 8, 20).draw(ci, SCREEN.grow(7))
		for i: int in 2:
			draw_circle(Vector2(549, 60 + i * 62), 23, Look.INK)
			draw_circle(Vector2(549, 60 + i * 62), 18, Color(0.32, 0.31, 0.35))
			draw_line(Vector2(549, 60 + i * 62), Vector2(549, 60 + i * 62) + Vector2.from_angle(-0.7 - i * 1.4) * 16, Look.CARD, 4.0, true)
		for i: int in 6:
			draw_line(Vector2(530, 200 + i * 18), Vector2(568, 200 + i * 18), Look.INK, 5.0, true)
		# the shelf and the VCR
		Look.slab(Look.STEEL, 3, 5, 0, 0, 3).draw(ci, Rect2(4, 480, 588, 18))
		Look.slab(Color(0.22, 0.21, 0.25), 4, 9, 0, 0, 4).draw(ci, VCR)
		Look.slab(Color(0.05, 0.05, 0.06), 3, 5, 0, 0, 0, Color(0.42, 0.42, 0.47)).draw(ci, SLOT)
		if _tape >= 0 and _slide <= 0.0:  # the edge of the tape that is in there
			draw_rect(Rect2(SLOT.position + Vector2(12, 27), Vector2(SLOT.size.x - 24, 7)), Color(0.26, 0.25, 0.29))
		if _held >= 0:
			RetroScreen.box(Color.TRANSPARENT, Look.LIT, 4, 8).draw(ci, SLOT.grow(5))
		draw_circle(Vector2(434, 422), 8, Look.GREEN if _tape >= 0 and _slide <= 0.0 else Look.RED)
		RetroScreen.box(Color(0.04, 0.10, 0.08), Look.INK, 2, 4).draw(ci, Rect2(456, 402, 106, 40))
		draw_string(Fonts.bold(), Vector2(456, 432), "PLAY" if _tape >= 0 and _slide <= 0.0 else "12:00", HORIZONTAL_ALIGNMENT_CENTER, 106, 27, Color(0.4, 1.0, 0.6))
		for i: int in 5:
			Look.slab(Color(0.42, 0.42, 0.47), 2, 3, 0, 0, 1).draw(ci, Rect2(152 + i * 50, 456, 40, 15))
		# the tapes
		for i: int in _picks.size():
			if i == _tape or i == _held:
				RetroScreen.box(Color(0, 0, 0, 0.16), Color(0, 0, 0, 0.25), 2, 7).draw(ci, spots[i])
			else:
				_draw_tape(self, spots[i], i, i == _over)


## D3: photos of things on a table.
class Photos:
	extends Table

	func verb() -> String:
		return "It was this one"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var n := (seen["photos"] as Array).size()
		var per := mini(n, 3)
		var one: Vector2 = Vector2(340, 300) if n == 2 else Vector2(242, 240) if n == 3 else Vector2(242, 176)
		for i: int in n:
			var gap := (WIDE - per * one.x) / (per + 1)
			var y := (378.0 - one.y) / 2 if n <= 3 else 8.0 + (i / 3) * (one.y + 10)
			spots.append(Rect2(Vector2(gap + (i % per) * (one.x + gap), y), one))

	func _draw() -> void:
		Look.slab(MiniArt.WOOD, 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		for i: int in spots.size():
			var r := spots[i]
			Look.slab(Color.WHITE, 3, 4, 0, 0, 4).draw(get_canvas_item(), r)
			var pic := Rect2(r.position + Vector2(10, 10), r.size - Vector2(20, 34))
			draw_rect(pic, Color(0.79, 0.88, 0.90))
			draw_rect(Rect2(pic.position + Vector2(0, pic.size.y * 0.80), pic.size * Vector2(1, 0.20)), Color(0.60, 0.60, 0.62))
			MiniArt.fit(self, pic.grow(-6), str(seen["page"]), seen["photos"][i])
			draw_string(Fonts.hand(), Vector2(r.position.x, r.end.y - 5), "No. %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 19, Look.INK)
			_ring(i)


## D4: a map without times. Click the streets of the way they went.
class Streets:
	extends Table
	var _all: Array = []
	var _on: Array = []
	var _at_corner: Array[Vector2] = []

	func verb() -> String:
		return "They went this way"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var lv := int(seen["size"])
		var g: Vector2i = RouteGame.GRID[lv]
		_all = RouteGame.edges(lv)
		_on = kept.get_or_add("on", [])
		for i: int in g.x * g.y:
			_at_corner.append(Vector2(92 + (i % g.x) * (592.0 / (g.x - 1)), 82 + (i / g.x) * (236.0 / (g.y - 1))))
		for e: Array in _all:
			var a := _at_corner[e[0]]
			var b := _at_corner[e[1]]
			spots.append(Rect2(a, b - a).grow(20).grow_individual(-34 if a.y == b.y else 0, -34 if a.x == b.x else 0, -34 if a.y == b.y else 0, -34 if a.x == b.x else 0))
		_count()

	func press(i: int) -> void:
		if i in _on:
			_on.erase(i)
		else:
			_on.append(i)
		Sfx.play_ui(get_tree(), "paper", -8.0)
		_count()

	## Only a line without gaps or side streets can be sent.
	func _count() -> void:
		pick = -1
		var at := int(seen["from"])
		var left := _on.duplicate()
		var mask := 0
		while at != int(seen["to"]):
			var next := left.filter(func(i: int) -> bool: return at in (_all[i] as Array))
			if next.size() != 1:
				return
			left.erase(next[0])
			mask |= 1 << int(next[0])
			at = _all[next[0]][1] if _all[next[0]][0] == at else _all[next[0]][0]
		if left.is_empty():
			pick = mask

	func _draw() -> void:
		Look.slab(Color(0.70, 0.84, 0.60), 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		var g: Vector2i = RouteGame.GRID[int(seen["size"])]
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for y: int in g.y - 1:  # houses between the streets
			for x: int in g.x - 1:
				var a := _at_corner[y * g.x + x]
				var b := _at_corner[(y + 1) * g.x + x + 1]
				var n := int((b.x - a.x - 90) / 62)
				for i: int in n:
					var h := Rect2(a.x + 52 + i * 62.0, b.y - 74 if b.y - a.y > 120 else b.y - 66, 40, 34)
					draw_rect(h, [Color(0.93, 0.80, 0.62), Color(0.86, 0.62, 0.52), Color(0.80, 0.80, 0.88)][rng.randi_range(0, 2)])
					draw_rect(h, Look.INK, false, 2.0)
					draw_colored_polygon(PackedVector2Array([h.position + Vector2(-5, 0), h.position + Vector2(45, 0), h.position + Vector2(20, -20)]), Color(0.55, 0.28, 0.24))
		for i: int in _all.size():
			draw_line(_at_corner[_all[i][0]], _at_corner[_all[i][1]], Look.INK, 40.0)
		for i: int in _all.size():
			draw_line(_at_corner[_all[i][0]], _at_corner[_all[i][1]], Look.GOLD if i in _on else Color(0.93, 0.92, 0.88), 33.0)
		for c: Vector2 in _at_corner:
			draw_circle(c, 20, Look.INK)
			draw_circle(c, 17, Color(0.93, 0.92, 0.88))
		for i: int in _all.size():
			var a := _at_corner[_all[i][0]]
			var b := _at_corner[_all[i][1]]
			if i == _over and usable(i):
				draw_line(a.lerp(b, 0.12), b.lerp(a, 0.12), Color(Look.LIT, 0.55), 33.0)
			draw_set_transform((a + b) / 2, 0.0 if a.y == b.y else -PI / 2)
			var pt := 21
			var room := a.distance_to(b) - 42.0
			while Fonts.bold().get_string_size(str(seen["names"][i]), HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > room and pt > 11:
				pt -= 1
			draw_string(Fonts.bold(), Vector2(-room / 2, pt * 0.36), str(seen["names"][i]), HORIZONTAL_ALIGNMENT_CENTER, room, pt, Look.INK)
			draw_set_transform(Vector2.ZERO)
		for i: int in _at_corner.size():
			var tag := "HOME" if i == int(seen["from"]) else "THE SCENE" if i == int(seen["to"]) else str(seen["stops"][i])
			if tag == "":
				continue
			var wide := Fonts.bold().get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18
			var r := Rect2(clampf(_at_corner[i].x - wide / 2, 6, WIDE - wide - 6), _at_corner[i].y - 16, wide, 30)
			Look.slab(Look.GREEN if i == int(seen["from"]) else Look.RED if i == int(seen["to"]) else Look.BLUE, 3, 6, 0, 0, 2).draw(get_canvas_item(), r)
			draw_string(Fonts.bold(), r.position + Vector2(0, 22), tag, HORIZONTAL_ALIGNMENT_CENTER, wide, 19, Color.WHITE)
		draw_string(Fonts.bold(), Vector2(14, 368), "They went %s." % str(seen["page"]).to_lower(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Look.INK)


## L4: the judge, and a letter with a choice of three on every line.
class Court:
	extends Table

	func verb() -> String:
		return "Hand it over"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var n := int(seen["lines"])
		if not kept.has("says"):
			var none: Array = []
			none.resize(n)
			none.fill(-1)
			kept["says"] = none
		for i: int in n:
			for k: int in 3:
				spots.append(Rect2(Vector2(268 + k * 164.0, 189 - n * 52 + i * 104.0 + 32), Vector2(156, 58)))
		_count()

	func press(i: int) -> void:
		kept["says"][i / 3] = i % 3
		Sfx.play_ui(get_tree(), "click", -6.0)
		_count()

	func _count() -> void:
		pick = -1 if -1 in (kept["says"] as Array) else JudgeGame.number_of(kept["says"])

	func _draw() -> void:
		Look.slab(MiniArt.WOOD, 3, 12, 0, 0, 3).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		MiniArt.judge(self, Rect2(14, 20, 226, 344), str(seen["page"]))
		Look.slab(Look.CARD, 3, 4, 0, 0, 4).draw(get_canvas_item(), Rect2(252, 14, 512, 350))
		for i: int in spots.size():
			var r := spots[i]
			if i % 3 == 0:
				draw_string(Fonts.hand(), r.position + Vector2(2, -8), "Line %d" % (i / 3 + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, PaperKit.PENCIL)
			var on: bool = kept["says"][i / 3] == i % 3
			Look.slab(Look.GOLD if on else Look.LIT if i == _over and not shut else Color.WHITE, 3, 8, 0, 0, 2).draw(get_canvas_item(), r)
			var words: String = JudgeGame.LINES[i / 3][i % 3]
			var pt := 21
			while Fonts.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > r.size.x - 14 and pt > 12:
				pt -= 1
			draw_string(Fonts.bold(), r.position + Vector2(0, r.size.y / 2 + pt * 0.36), words, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, pt, Look.INK)


## L5: what happened last night, one card each. Click them in order.
class Night:
	extends Table
	var _order: Array = []

	func verb() -> String:
		return "That's the order"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var n := (seen["what"] as Array).size()
		var across := 4 if n > 5 else n
		var big := Vector2(144.0 if n > 3 else 180.0, 146.0 if n > 5 else 230.0)
		var gap := 10.0
		var from := 176.0 + (WIDE - 176.0 - across * (big.x + gap) + gap) / 2 if n <= 3 else 14.0 + (WIDE - 28.0 - across * (big.x + gap) + gap) / 2
		if n > 5:
			from = 160.0
		for i: int in n:
			spots.append(Rect2(Vector2(from + (i % across) * (big.x + gap), (54.0 if n > 5 else 100.0) + (i / across) * (big.y + gap)), big))
		_order = kept.get_or_add("order", [])
		_count()

	func press(i: int) -> void:
		if i in _order:
			_order.resize(_order.find(i))
		else:
			_order.append(i)
		Sfx.play_ui(get_tree(), "paper", -6.0)
		_count()

	func _count() -> void:
		pick = TimelineGame.number_of(_order) if _order.size() == spots.size() else -1

	func _draw() -> void:
		var ci := get_canvas_item()
		Look.slab(MiniArt.WOOD, 3, 12, 0, 0, 3).draw(ci, Rect2(Vector2.ZERO, size))
		draw_string(Fonts.bold(), Vector2(18, 36), "WHAT CAME FIRST? CLICK THEM IN ORDER.", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
		draw_string(Fonts.bold(), Vector2(size.x - 118, 36), "%d of %d" % [_order.size(), spots.size()], HORIZONTAL_ALIGNMENT_RIGHT, 100, 21, Look.GOLD)
		MiniArt.clock(self, Rect2(16, 120, 134, 170) if spots.size() != 5 else Rect2(size.x - 190, 6, 60, 84), str(seen["page"]))
		for i: int in spots.size():
			var r := spots[i]
			Look.slab(Look.LIT if i == _over and not shut else Look.CARD, 3, 8, 0, 0, 3).draw(ci, r)
			MiniArt.happened(self, Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, r.size.y - 54)), int(seen["what"][i]))
			var words: String = TimelineGame.WHAT[int(seen["what"][i])]
			var pt := 19
			while Fonts.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > r.size.x - 10 and pt > 11:
				pt -= 1
			draw_string(Fonts.bold(), Vector2(r.position.x, r.end.y - 17), words, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, pt, Look.INK)
			var at := _order.find(i)
			if at >= 0:
				var c := r.position + Vector2(20, 20)
				draw_circle(c, 18, Look.GOLD)
				draw_arc(c, 18, 0, TAU, 28, Look.INK, 3.0, true)
				draw_string(Fonts.bold(), c + Vector2(-20, 8), str(at + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Look.INK)


## L6: the statements as the Lead gets them: names, lines, and not one word. Mark the two that can't both be true.
class Sworn:
	extends Table
	var _picks: Array = []

	func verb() -> String:
		return "That's a lie!"

	func lay_out() -> void:
		custom_minimum_size = Vector2(WIDE, 378)
		var n := (seen["sheets"] as Array).size()
		var wide := minf(230.0, (WIDE - 28.0) / n - 10.0)
		var from := (WIDE - n * (wide + 10.0) + 10.0) / 2
		var tall := minf(66.0, 232.0 / int(seen["lines"]) - 8.0)
		for i: int in n:
			for k: int in int(seen["lines"]):
				spots.append(Rect2(from + i * (wide + 10.0) + 12.0, 112.0 + k * (tall + 8.0), wide - 24.0, tall))
		_picks = kept.get_or_add("picks", [])
		_count()

	func press(i: int) -> void:
		if i in _picks:
			_picks.erase(i)
		else:
			_picks.append(i)
			if _picks.size() > 2:
				_picks.pop_front()
		Sfx.play_ui(get_tree(), "click", -6.0)
		_count()

	func _count() -> void:
		pick = LieGame.number_of(_picks[0], _picks[1], seen) if _picks.size() == 2 else -1

	func _draw() -> void:
		var ci := get_canvas_item()
		var lines := int(seen["lines"])
		Look.slab(MiniArt.WOOD, 3, 12, 0, 0, 3).draw(ci, Rect2(Vector2.ZERO, size))
		draw_string(Fonts.bold(), Vector2(18, 36), "THEY ALL SPEAK %s. WHICH TWO CAN'T BOTH BE TRUE?" % seen["page"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
		for i: int in (seen["sheets"] as Array).size():
			var top := spots[i * lines]
			var page := Rect2(top.position.x - 12, 56, top.size.x + 24, spots[i * lines + lines - 1].end.y - 56 + 14)
			Look.slab(Look.PAPER, 3, 4, 0, 0, 4).draw(ci, page)
			draw_string(Fonts.bold(), page.position + Vector2(0, 38), str(seen["sheets"][i]), HORIZONTAL_ALIGNMENT_CENTER, page.size.x, 27, Look.INK)
			for k: int in lines:
				var at := i * lines + k
				var r := spots[at]
				var on := at in _picks
				Look.slab(Look.GOLD if on else Look.LIT if at == _over and not shut else Color.WHITE, 3, 8, 0, 0, 2).draw(ci, r)
				draw_string(Fonts.bold(), Vector2(r.position.x + 12, r.get_center().y + 9), str(k + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Look.INK)
				var w := PackedVector2Array()  # what somebody wrote, too far away to read
				for x: int in range(38, int(r.size.x) - 16, 4):
					w.append(Vector2(r.position.x + x, r.get_center().y + sin(x * 0.55 + at * 2.0) * 5.0 * absf(sin(x * 0.13 + at))))
				draw_polyline(w, Color(Look.INK, 0.55), 2.5, true)
