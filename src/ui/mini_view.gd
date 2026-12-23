class_name MiniView
extends VBoxContainer
## Phase 33: the evidence half of a mini game, on the computer's white page. It draws what the host sent and sends back
## what was picked. There are no rules here and no hints: those are in the Lead's manual.

const WIDE: float = 776.0
const TELL: String = "Tell the Lead what you see. They have the manual."

## What this player has already brushed off or turned down, so a page that is drawn again looks the way they left it.
static var _kept: Dictionary = {}

var id: String = ""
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
		_note.add_theme_color_override("font_color", Color(0.62, 0.20, 0.16))
	elif _locked:
		_note.text = TELL
		_note.add_theme_color_override("font_color", RetroScreen.MUTED)
	_locked = left > 0.0
	_go.disabled = _locked or _canvas.pick < 0


func _build() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_go = null
	_v = _games().mine(id)
	if _v.is_empty():
		return
	if _v["done"]:
		UiKit.label(str(_v["title"]), 28, UiKit.INK, self)
		var out := RetroScreen.terminal(self)
		RetroScreen.print_line(out, str(_v["last"]), 40, Color(0.75, 1.0, 0.8))
		for r: String in ((get_tree().current_scene.get_node("Investigation") as Investigation).dig_state.get(id, {}) as Dictionary).get("replies", {}).values():
			RetroScreen.print_line(out, r, 26)
		return
	var top := UiKit.hbox(self, 12)  # the button is up here so the table fits without scrolling
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	top.add_child(words)
	UiKit.label(str(_v["title"]), 26, UiKit.INK, words)
	_note = UiKit.label(TELL, 20, RetroScreen.MUTED, words)
	match str(_v["kind"]):
		"lift":
			_canvas = Dirty.new()
		"fake":
			_canvas = Tray.new()
		"faces":
			_canvas = Faces.new()
	var key := "%s/%d" % [id, _v["try"]]
	if not _kept.has(key):
		_kept[key] = {}
	_canvas.kept = _kept[key]
	_canvas.seen = _v["seen"]
	_canvas.level = int(_v["level"])
	add_child(_canvas)
	_canvas.lay_out()
	_go = RetroScreen.button(_canvas.verb(), func() -> void:
		if _canvas.pick >= 0 and _left() <= 0.0:
			Sfx.play_ui(get_tree(), "click")
			_games().request_answer.rpc_id(1, id, int(_v["try"]), _canvas.pick), top, true)
	_go.custom_minimum_size = Vector2(230, 46)
	_go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_locked = true


## Forget everything (a new case).
static func forget() -> void:
	_kept = {}


# --- the three tables ----------------------------------------------------------------------

class Table:
	extends Control
	var seen: Dictionary = {}
	var kept: Dictionary = {}
	var level: int = 0
	var pick: int = -1
	var spots: Array[Rect2] = []
	var _over: int = -1

	func verb() -> String:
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
