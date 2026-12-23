class_name CaseworkView
extends VBoxContainer
## P25, P26: one lab, records or field job, one step at a time, inside a computer's white page. Used by the station and by the lab's
## print database. It only draws what the host sent and only sends what was picked.

signal open_item(eid: String)

const FINANCE_ICON: Array[String] = ["record", "log", "mugshot"]
const PLAY_SPEED: float = 3.0  # tape minutes per second

var job_id: String = ""
var wide: float = 762.0
var _v: Dictionary = {}
var _ref: int = -1  # the reference lying on the sample
var _lock: Label
var _buttons: Array[Button] = []
var _was_locked: bool = false
var _feed: CctvFeed
var _line: CctvUI.Timeline
var _clock: Label
var _playing: bool = false
var _t: float = -1.0


static func make(id: String, width: float) -> CaseworkView:
	var c := CaseworkView.new()
	c.job_id = id
	c.wide = width
	c.add_theme_constant_override("separation", 10)
	return c


func _ready() -> void:
	Casework.of(self).jobs_changed.connect(_on_changed)
	_build()


func _on_changed(id: String) -> void:
	if is_inside_tree() and (id == job_id or id == ""):  # the station may have put this page away a moment ago
		var old := _v
		_build()
		if not _v.is_empty() and not old.is_empty() and str(_v["last"]) != "":
			Sfx.play_ui(get_tree(), "ding" if _v["good"] else "failed")


func _left() -> float:
	return maxf(0.0, (int(_v.get("lock_until_ms", 0)) - Time.get_ticks_msec()) / 1000.0)


func _process(delta: float) -> void:
	var left := _left()
	if _lock and (left > 0.0 or _was_locked):
		_lock.text = "Busy… %ds" % ceili(left) if left > 0.0 else ""
		_lock.visible = left > 0.0
		for b: Button in _buttons:
			if is_instance_valid(b):
				b.disabled = left > 0.0 or b.get_meta("used", false)
		_was_locked = left > 0.0
	if _playing and _line:
		_line.set_value(_line.value + delta * PLAY_SPEED)
		_playing = _line.value < _line.max_value


func send(payload: Variant) -> void:
	if not _v.is_empty() and not _v["done"] and _left() <= 0.0:
		Sfx.play_ui(get_tree(), "click")
		Casework.of(self).request_step.rpc_id(1, job_id, int(_v["step"]), payload)


func _build() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_buttons = []
	_feed = null
	_line = null
	var fresh := Casework.of(self).mine(job_id)
	if int(fresh.get("step", 0)) != int(_v.get("step", 0)) or fresh.is_empty():
		_ref = -1
		_playing = false
	_v = fresh
	if _v.is_empty():
		return
	UiKit.label(str(_v["title"]), 28, UiKit.INK, self)
	_crumbs()
	if _v["done"]:
		_finished()
		return
	var now: Dictionary = _v["now"]
	if str(now["prompt"]) != "":
		UiKit.label(str(now["prompt"]), 23, UiKit.INK, self)
	match str(now["type"]):
		"compare":
			_compare(now)
		"still":
			_tape(now)
		"who":
			var row := UiKit.hbox(self, 14)
			_frame(now, row)
			_cards(now, row, wide - 360.0)
		"approach":
			_approach(now)
		"ask":
			_ask(now)
		"spot":
			_spots(now)
		"profile":
			_profiles(now)
		_:
			_cards(now, self, wide)
	if str(_v["last"]) != "" and str(now["type"]) != "ask":
		UiKit.label(str(_v["last"]), 21, RetroScreen.GREEN.darkened(0.35) if _v["good"] else Color(0.62, 0.20, 0.16), self)
	_lock = UiKit.label("", 19, Color(0.6, 0.35, 0.1), self)
	_lock.visible = false
	_was_locked = true


## Where you have been: PLUM KNITWEAR  ›  ENTRY FEE  ›  ?
func _crumbs() -> void:
	var trail: Array = _v["trail"]
	if trail.is_empty():
		return
	var row := UiKit.hbox(self, 6)
	for i: int in trail.size() + (0 if _v["done"] else 1):
		if i > 0:
			UiKit.label("›", 22, RetroScreen.MUTED, row).autowrap_mode = TextServer.AUTOWRAP_OFF
		var chip := PanelContainer.new()
		var on := i < trail.size()
		chip.add_theme_stylebox_override("panel", RetroScreen.box(RetroScreen.BLUE if on else Color(0.86, 0.85, 0.80), RetroScreen.LINE, 1, 6, 12, 3))
		row.add_child(chip)
		UiKit.label(str(trail[i]) if on else "?", 18, Color.WHITE if on else RetroScreen.MUTED, chip).autowrap_mode = TextServer.AUTOWRAP_OFF


func _finished() -> void:
	var out := RetroScreen.terminal(self)
	var item := item_of(self, str(_v["eid"]))
	var signed := str(_v.get("conf", ""))
	RetroScreen.print_line(out, "REPORT READY" if signed == "" else "SIGNED. THEY'RE %s." % signed, 40, Color(0.75, 1.0, 0.8))
	RetroScreen.print_line(out, str(item.get("title", "")), 28)
	var b := RetroScreen.button("Open the report", func() -> void: open_item.emit(str(_v["eid"])), self, true)
	b.custom_minimum_size = Vector2(230, 48)


# --- P26-02: a witness on the phone ---------------------------------------------------------------

const APPROACH_NOTE: Array[String] = ["never quite sure", "by the book", "only 2 questions"]


func _desk(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(wide, height)
	add_child(c)
	return c


func _approach(now: Dictionary) -> void:
	var desk := _desk(290)
	var w := (wide - 32.0) / 3.0
	for i: int in 3:
		var b := PickCard.make(desk, Rect2(i * (w + 16.0), 0, w, 286), "%s (%s)" % [now["options"][i]["label"], APPROACH_NOTE[i]], send.bind(i))
		b.set_meta("used", false)
		b.disabled = _left() > 0.0
		_buttons.append(b)


## Their face, the last thing they said, and three things to ask next.
func _ask(now: Dictionary) -> void:
	var name_of_them := str(_v["title"]).trim_prefix("Interview: ").get_slice(",", 0)
	var desk := _desk(204)
	var them := PickCard.make(desk, Rect2(0, 0, 170, 204), name_of_them, Callable())
	them.show_face(BoardPiece.random_face(name_of_them))
	them.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bubble := InterviewUI.Bubble.new()
	bubble.position = Vector2(176, 0)
	bubble.size = Vector2(wide - 176, 200)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk.add_child(bubble)
	PaperKit.paragraph("“%s”" % str(_v["last"]), 38, desk, Rect2(224, 14, wide - 250, 158), false, 20).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.label("Question %d of %d" % [int(_v["asks"][0]), int(_v["asks"][1])], 23, UiKit.INK, self)
	var row := UiKit.hbox(self, 12)
	for i: int in 3:
		var b := _pick_button(row, i, now)
		b.custom_minimum_size = Vector2((wide - 24.0) / 3.0, 104)
		b.pressed.connect(send.bind(i))
		_centred(b, str(now["options"][i]["label"]), 25, Fonts.hand(), Rect2(12, 6, b.custom_minimum_size.x - 24, 90))


# --- P26-05: looking round a scene, P26-06: who or what fits ---------------------------------------

func _spots(now: Dictionary) -> void:
	var v := SceneView.make(str(now["scene"]), str(now["place"]), Vector2(wide, 330 if int(_v["step"]) == 0 else 258))
	add_child(v)
	for i: int in 3:
		var o: Dictionary = now["options"][i]
		var b := _pick_button(v, i, now)
		v.remove_child(b)
		b.text = str(o["label"])
		b.add_theme_font_size_override("font_size", 23)
		v.pin(b, Vector2(float(o["pos"][0]), float(o["pos"][1])))
		b.pressed.connect(send.bind(i))


func _profiles(now: Dictionary) -> void:
	var said := UiKit.hbox(self, 10)
	for w: String in now["wanted"]:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", Look.slab(Look.GOLD, 3, 9, 14, 5, 3))
		said.add_child(chip)
		UiKit.label(w, 24, RetroScreen.INK, chip).autowrap_mode = TextServer.AUTOWRAP_OFF
	var row := UiKit.hbox(self, 12)
	for i: int in 3:
		var o: Dictionary = now["options"][i]
		var b := _pick_button(row, i, now)
		var w := (wide - 24.0) / 3.0
		b.custom_minimum_size = Vector2(w, 236)
		b.pressed.connect(send.bind(i))
		_centred(b, str(o["label"]), 27, Fonts.bold(), Rect2(10, 8, w - 20, 62))
		for k: int in 3:
			_centred(b, str(o["facts"][k]), 23, Fonts.hand(), Rect2(10, 78 + k * 48, w - 20, 44))


static func item_of(n: Node, eid: String) -> Dictionary:
	for e: Dictionary in (n.get_tree().current_scene.get_node("Investigation") as Investigation).evidence:
		if e["id"] == eid:
			return e
	return {}


# --- three things to choose from --------------------------------------------------------------

func _cards(now: Dictionary, parent: Control, width: float) -> void:
	var row := UiKit.hbox(parent, 12)
	var options: Array = now["options"]
	for i: int in options.size():
		var o: Dictionary = options[i]
		var b := _pick_button(row, i, now)
		b.custom_minimum_size = Vector2((width - 24.0) / 3.0, 168)
		b.pressed.connect(send.bind(i))
		var kind := str(o.get("icon", FINANCE_ICON[mini(int(_v["step"]), 2)] if _v["kind"] == "finance" else "record"))
		PaperKit.icon(b, kind, Vector2(76, 60)).position = Vector2(b.custom_minimum_size.x / 2 - 38, 12)
		_centred(b, str(o["label"]), 22, Fonts.hand(), Rect2(10, 74, b.custom_minimum_size.x - 20, 54 if o.has("sub") else 84))
		if o.has("sub"):
			_centred(b, str(o["sub"]), 21, Fonts.bold(), Rect2(10, 128, b.custom_minimum_size.x - 20, 30))


func _pick_button(parent: Control, i: int, now: Dictionary) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"CardButton"
	b.set_meta("used", i in (now["used"] as Array))
	b.disabled = b.get_meta("used") or _left() > 0.0
	if b.get_meta("used"):
		b.modulate = Color(1, 1, 1, 0.45)
	parent.add_child(b)
	_buttons.append(b)
	return b


func _centred(b: Control, words: String, pt: int, font: Font, area: Rect2) -> void:
	var l := Label.new()
	l.text = words
	l.clip_text = true  # or the label measures itself at zero width and grows out of the card
	l.add_theme_font_override("font", font)
	l.add_theme_color_override("font_color", RetroScreen.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("line_spacing", -4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	while pt > 13 and font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, pt).y > area.size.y - 6:
		pt -= 1
	l.add_theme_font_size_override("font_size", pt)
	b.add_child(l)
	l.position = area.position
	l.size = area.size


# --- P25-03, P25-04: the comparison microscope --------------------------------------------------

func _compare(now: Dictionary) -> void:
	var test := str(now["test"])
	var row := UiKit.hbox(self, 18)
	var left := UiKit.vbox(row, 4)
	var pic := Vector2(286, 262)
	var sample := PatternView.make(test, now["sample"], pic, true)
	left.add_child(sample)
	UiKit.label("From the scene", 20, RetroScreen.MUTED, left).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var col := UiKit.vbox(row, 8)
	var refs := UiKit.hbox(col, 10)
	var ask := RetroScreen.button("", func() -> void: send(_ref), col, true)
	ask.custom_minimum_size = Vector2(wide - pic.x - 18, 52)
	var w := (wide - pic.x - 18.0 - 20.0) / 3.0
	var cards: Array[Button] = []
	var choose := func(i: int) -> void:
		_ref = i
		var ok := i >= 0 and not (i in (now["used"] as Array))
		sample.lay_over(now["options"][i]["look"] if ok else [])
		ask.text = "It's a match!" if ok else "Lay one over the sample"
		ask.set_meta("used", not ok)
		ask.disabled = not ok or _left() > 0.0
		for j: int in cards.size():
			cards[j].button_pressed = ok and j == i
	for i: int in (now["options"] as Array).size():
		var o: Dictionary = now["options"][i]
		var b := _pick_button(refs, i, now)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(w, 202)
		var side := w - 20.0
		var p := PatternView.make(test, o["look"], Vector2(side, 132))
		b.add_child(p)
		p.position = Vector2(10, 10)
		_centred(b, str(o["label"]), 20, Fonts.hand(), Rect2(6, 144, w - 12, 54))
		b.pressed.connect(func() -> void:
			Sfx.play_ui(get_tree(), "click")
			choose.call(i))
		cards.append(b)
	_buttons.append(ask)
	choose.call(_ref)


# --- P25-06: the tape ------------------------------------------------------------------------------

func _tape(now: Dictionary) -> void:
	_feed = CctvFeed.new()
	_feed.big = true
	_feed.custom_minimum_size = Vector2(wide - 190, 206)
	var top := UiKit.hbox(self, 14)
	top.add_child(_feed)
	var side := UiKit.vbox(top, 12)
	side.custom_minimum_size.x = 176
	var w0 := float(Cctv.minutes(now["window"][0]))
	var w1 := float(Cctv.minutes(now["window"][1]))
	if _t < w0 or _t > w1:
		_t = w0
	_feed.show_feed(now["feed"], now["cast"], _t)
	_clock = RetroScreen.print_line(RetroScreen.terminal(side), Cctv.clock(_t), 40)
	_clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	RetroScreen.button("▶ Play", func() -> void: _playing = not _playing, side).custom_minimum_size = Vector2(176, 52)
	_line = CctvUI.Timeline.new()
	_line.min_value = w0
	_line.max_value = w1
	_line.custom_minimum_size = Vector2(wide, 54)
	add_child(_line)
	var snap := RetroScreen.button("Capture", func() -> void:
		_playing = false
		send(_t), side, true)
	snap.custom_minimum_size = Vector2(176, 52)
	_buttons.append(snap)
	_line.changed.connect(func(t: float) -> void:
		_t = t
		_feed.set_time(t)
		_clock.text = Cctv.clock(t))
	_line.grabbed.connect(func() -> void: _playing = false)
	_line.set_value(_t)


## The still you took, as a print with a white edge.
func _frame(now: Dictionary, parent: Control) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", RetroScreen.box(Color.WHITE, Look.INK, 3, 4, 8, 8))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(p)
	var f := CctvFeed.new()
	f.big = true
	f.custom_minimum_size = Vector2(328, 200)
	p.add_child(f)
	f.show_feed(now["feed"], now["cast"], float(now["shot"]))
