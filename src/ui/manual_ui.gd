class_name ManualUI
extends CanvasLayer
## P33-03: the case manual, the Lead's half of every mini game. A fat old book with a tab per mini game: [T] opens it
## anywhere, on top of whatever else is open. The left page says what to ask, the right page holds the rules, which are
## dealt again for every case. It only ever shows what the host sent, and the host sends it only to the Lead.

const DESIGN: Vector2 = Vector2(1200, 700)
const LEFT: Rect2 = Rect2(66, 52, 470, 600)
const RIGHT: Rect2 = Rect2(612, 52, 470, 600)
## What the left page says: what they have, what to ask first, and a last word.
const WORDS: Dictionary = {
	"lift": ["They have something dirty with marks on it. Only one is worth lifting.", "What's all over it?", "Let them brush first. Don't rush a brush."],
	"fake": ["They have a tray. One thing on it isn't real.", "What's on the tray?", "Real things follow every rule. A fake breaks one."],
	"faces": ["They have 16 faces. One of them saw it happen.", "Who drew them?", "Read the reports from the top."],
	"match": ["They have a sample, and a few things it could come from. No two are the same.", "What are they comparing?", "The sample always lies about one thing."],
	"uv": ["They have something in the dark. A few spots on it glow.", "What colour is the lamp?", "Tell them to turn it all the way round."],
	"test": ["They have a dish of something, and a machine.", "What does it say on the machine?", "If it whistles, step back."],
	"ripped": ["They have pieces of something. Each has a mark on the left and one on the right.", "What got ripped?", "Don't ask who shredded it."],
	"money": ["They have a bank statement full of codes. One payment is crooked.", "Which bank is it?", "Honest people pay for soup too."],
	"camera": ["They have three cameras and a few pictures. We lost somebody.", "Where are the cameras?", "Follow the feet, not the clothes."],
	"record": ["They have a name, and files with only codes on them.", "Whose files are they?", "Letters sound alike. Say a word with it."],
	"wave": ["They have an old scope with a wave on it, and dials.", "What's the scope called?", "If it smokes, let it. Then off and on again."],
	"message": ["They have a note made of symbols, glued on coloured paper.", "What was it cut from?", "Ask for the paper as well as the symbol."],
	"witness": ["They have somebody on the phone who won't stop talking.", "What did they say when they picked up?", "Get a line read out word for word."],
	"tapes": ["They have a tape of the place as it is now.", "What's written on the tape?", "Go down the list. One thing is different."],
	"fits": ["They have photos. You have what the witness said, in their own words.", "What are the photos of?", "Rule them out one by one."],
	"route": ["They have a map without a single time on it.", "How did they get there?", "Have them read out the streets."],
	"nerves": ["You have the glass by the Interrogation door. They can't see a nervous suspect from where they sit.", "What did the suspect get to drink?", "Look at the glass first, then look it up here."],
	"judge": ["This one is yours: the letter is in your Suspect Files. Only the team knows this judge.", "What is on the judge's head?", "It's on the last page of their case file [G]."],
	"timeline": ["This one is yours: the cards are in your Suspect Files. Your team heard it all happen.", "What kind of clock is it?", "They wrote it down. Last pages of their case files [G]."],
	"lie": ["This one is yours: the statements are in your Suspect Files, and you can't read a word of them.", "What do they all speak?", "Ask who says something about the same thing."],
	"mix": ["They have bottles with symbols, and a flask.", "What shape is the flask?", "Order matters. So do eyebrows."],
}
const TAB: Array[Color] = [Color(0.93, 0.56, 0.42), Color(0.55, 0.75, 0.86), Color(0.95, 0.77, 0.36), Color(0.62, 0.78, 0.52), Color(0.80, 0.66, 0.86), Color(0.90, 0.68, 0.72), Color(0.72, 0.72, 0.70), Color(0.86, 0.72, 0.54)]

const ROLE_CHIP: Dictionary = {Roles.LEAD: "You", Roles.FORENSIC: "Forensics", Roles.INTEL: "Intel", Roles.FIELD: "Field"}

var _book: Book
var _chapter: int = 0
var _page: int = 0
var _was: Array = []  # mouse mode and walking, to put back
var _hint: Label


func _games() -> MiniGames:
	return get_parent().get_node("MiniGames") as MiniGames


func _me() -> Player:
	return Player.find(get_tree(), multiplayer.get_unique_id())


func _ready() -> void:
	layer = 7
	_book = Book.new()
	_book.visible = false
	add_child(_book)
	UiKit.fit(_book, DESIGN)
	UiKit.backdrop(_book)
	_games().manual_changed.connect(func() -> void:
		_chapter = 0
		_page = 0
		if _book.visible:
			if _games().manual.is_empty():
				close()
			else:
				_fill())
	_games().spoiled_changed.connect(func() -> void:
		if _book.visible:
			_fill())
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func is_open() -> bool:
	return _book.visible


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("manual"):
		if _book.visible:
			close()
		elif not _games().manual.is_empty():
			open()
		else:
			return
		get_viewport().set_input_as_handled()
	elif _book.visible and ev.is_action_pressed("pause_menu"):
		close()
		get_viewport().set_input_as_handled()
	elif _book.visible and ev.is_action_pressed("case_file"):  # half the rules want something off the folder
		close()


func open() -> void:
	if _book.visible or _games().manual.is_empty() or Session.state != Session.State.INVESTIGATION:
		return
	(get_parent().get_node("LobbyUI") as Node).call("close_folder")
	var p := _me()
	_was = [Input.mouse_mode, p.input_enabled if p else true]
	_book.visible = true
	_fill()
	Sfx.play_ui(get_tree(), "paper")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if p:
		p.input_enabled = false
	Activity.report(self, "manual", true)


func close() -> void:
	if not _book.visible:
		return
	_book.visible = false
	Input.mouse_mode = _was[0]
	var p := _me()
	if p:
		p.input_enabled = _was[1]
	Activity.report(self, "manual", false)


func turn_to(chapter: int, page: int) -> void:
	_chapter = clampi(chapter, 0, _games().manual.size() - 1)
	_page = clampi(page, 0, (_games().manual[_chapter]["pages"] as Array).size() - 1)
	Sfx.play_ui(get_tree(), "paper", -6.0, randf_range(0.95, 1.1))
	_fill()


func _fill() -> void:
	for c: Node in _book.get_children():
		_book.remove_child(c)
		c.queue_free()
	var all := _games().manual
	var role: String = all[_chapter]["role"]  # who is asking: a chip each, and only their tabs
	var roles: Array = []
	for c: Dictionary in all:
		if not c["role"] in roles:
			roles.append(c["role"])
	for i: int in roles.size() if roles.size() > 1 else 0:
		var first := range(all.size()).filter(func(k: int) -> bool: return all[k]["role"] == roles[i])[0] as int
		var chip := _sticky(str(ROLE_CHIP[roles[i]]), Rect2(1096 - (0 if roles[i] == role else 6), 34 + i * 40, 102, 36), Look.GOLD if roles[i] == role else Look.STEEL, 18)
		chip.pressed.connect(turn_to.bind(first, 0))
	var mine := range(all.size()).filter(func(k: int) -> bool: return all[k]["role"] == role)
	var top := 34.0 + (roles.size() * 40.0 + 14.0 if roles.size() > 1 else 36.0)
	var step := minf(86.0, (680.0 - top) / mine.size())
	for n_tab: int in mine.size():  # the tabs down the side
		var i: int = mine[n_tab]
		var b := _sticky(str(all[i]["title"]), Rect2(1096 + (0 if i == _chapter else -8), top + n_tab * step, 96, step - 10), TAB[n_tab % TAB.size()], 17)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(turn_to.bind(i, 0))
	var ch: Dictionary = all[_chapter]
	var pages: Array = ch["pages"]
	var words: Array = WORDS[ch["kind"]]
	# left: what to ask
	PaperKit.paragraph(str(ch["title"]).to_upper(), 46, _book, Rect2(LEFT.position, Vector2(LEFT.size.x, 60)), false, 28)
	PaperKit.make(PaperKit.Bit.RULE, _book, LEFT.position + Vector2(0, 62), Vector2(LEFT.size.x, 4))
	PaperKit.paragraph(str(words[0]), 27, _book, Rect2(LEFT.position + Vector2(0, 78), Vector2(LEFT.size.x, 100)), true)
	var y := LEFT.position.y + (158 if pages.size() > 2 else 192)
	if pages.size() > 1:
		PaperKit.paragraph("Ask: %s" % words[1], 30, _book, Rect2(LEFT.position.x, y, LEFT.size.x, 44))
		for i: int in pages.size():
			var b := _sticky("", Rect2(LEFT.position.x + (10 if i == _page else 0), y + 50 + i * 86, LEFT.size.x - 10, 76), Look.GOLD if i == _page else Look.CARD, 28)
			b.pressed.connect(turn_to.bind(_chapter, i))
			var art := PageArt.new()
			art.kind = ch["kind"]
			art.page = pages[i]
			art.size = b.size
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(art)
		y += 50 + pages.size() * 86
	else:
		var art := PageArt.new()
		art.kind = ch["kind"]
		art.page = pages[0]
		art.big = true
		art.position = Vector2(LEFT.position.x, y)
		art.size = Vector2(LEFT.size.x, 220)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_book.add_child(art)
	PaperKit.paragraph(str(words[2]), 23, _book, Rect2(LEFT.position.x, LEFT.end.y - 92, LEFT.size.x, 36))
	PaperKit.line("Case number, stamp and weather: on the folder [G]", 19, _book, Vector2(LEFT.position.x, LEFT.end.y - 44), false, PaperKit.FAINT)
	PaperKit.line("[T] close", 19, _book, Vector2(LEFT.position.x, LEFT.end.y - 18), false, PaperKit.FAINT)
	# right: the rules
	var p: Dictionary = pages[_page]
	var bad := _games().spoiled
	if str(bad.get("kind", "")) != str(ch["kind"]):
		_rules(_book, p)
		return
	match int(bad["way"]):
		0:
			_rules(_book, p)
			var mess := Coffee.new()
			mess.position = RIGHT.position - Vector2(14, 14)
			mess.size = RIGHT.size + Vector2(28, 28)
			mess.gone.connect(_mend)
			_book.add_child(mess)
		1:
			_pieces(p)
		_:
			_strip(p, 0, 0, 2)
			PaperKit.paragraph("Torn! The other half left on somebody's shoe. Shout until they bring it back.", 32, _book, Rect2(RIGHT.position + Vector2(20, 380), Vector2(RIGHT.size.x - 40, 160)), false, 20)


func _mend() -> void:
	_games().request_mended.rpc_id(1)


## P33-15: the page fell out in three pieces. Click two to swap them.
var _order: Array = []
var _held: int = -1


func _pieces(p: Dictionary) -> void:
	if _order.is_empty():
		_order = [[1, 2, 0], [2, 0, 1], [2, 1, 0]][randi_range(0, 2)]
		_held = -1
	for slot: int in 3:
		_strip(p, _order[slot], slot, 3)
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = RIGHT.position + Vector2(-8, slot * RIGHT.size.y / 3)
		b.size = Vector2(RIGHT.size.x + 16, RIGHT.size.y / 3 - 8)
		b.pressed.connect(_swap.bind(slot))
		var ring := RetroScreen.box(Color.TRANSPARENT, Look.GOLD, 5, 6)
		b.add_theme_stylebox_override("hover", ring)
		b.add_theme_stylebox_override("normal", ring if slot == _held else StyleBoxEmpty.new())
		_book.add_child(b)


func _swap(slot: int) -> void:
	Sfx.play_ui(get_tree(), "paper", -6.0, randf_range(0.95, 1.1))
	if _held < 0 or _held == slot:
		_held = slot if _held < 0 else -1
	else:
		var was: int = _order[slot]
		_order[slot] = _order[_held]
		_order[_held] = was
		_held = -1
		if _order == [0, 1, 2]:
			_order = []
			_mend()
			return
	_fill()


## One piece of the rules, out of `of`, lying at `slot`.
func _strip(p: Dictionary, piece: int, slot: int, of: int) -> void:
	var tall := RIGHT.size.y / of
	var paper := Panel.new()
	paper.add_theme_stylebox_override("panel", Look.slab(Look.PAPER, 2, 2, 0, 0, 4))
	paper.position = RIGHT.position + Vector2(-8, slot * tall)
	paper.size = Vector2(RIGHT.size.x + 16, tall - 8)
	paper.clip_contents = true
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(paper)
	var page := Control.new()
	page.position = -RIGHT.position + Vector2(8, -piece * tall)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(page)
	_rules(page, p)


func _rules(on: Control, p: Dictionary) -> void:
	var y := RIGHT.position.y
	if str(p["tab"]) != "":
		PaperKit.paragraph(str(p["tab"]), 36, on, Rect2(RIGHT.position, Vector2(RIGHT.size.x, 48)), false, 24)
		y += 54
	var heads := (p["steps"] as Array).filter(func(s: Dictionary) -> bool: return s["head"] != "").size()
	var rows := 0
	for s: Dictionary in p["steps"]:
		rows += (s["rows"] as Array).size()
	var room := RIGHT.end.y - 50.0 - y - heads * 36.0 - (p["steps"] as Array).size() * 8.0
	var tall := minf(72.0, room / rows)
	var n := 1
	for s: Dictionary in p["steps"]:
		if s["head"] != "":
			PaperKit.paragraph("%d. %s" % [n, s["head"]] if heads > 1 else str(s["head"]), 25, on, Rect2(RIGHT.position.x, y, RIGHT.size.x, 34), false, 18)
			n += 1
			y += 36
		for r: Dictionary in s["rows"]:
			var at := RIGHT.position.x + 8
			if (r["pic"] as Array).size() > 3 and r["pic"][0] == "symbols":  # the whole row is a picture
				var line := Pic.new()
				line.what = r["pic"]
				line.position = Vector2(at, y + 2)
				line.size = Vector2(RIGHT.size.x - 16, tall - 6)
				line.mouse_filter = Control.MOUSE_FILTER_IGNORE
				on.add_child(line)
				y += tall
				continue
			if not (r["pic"] as Array).is_empty():
				var pic := Pic.new()
				pic.what = r["pic"]
				pic.position = Vector2(at, y + 2)
				pic.size = Vector2(84, tall - 6)
				pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				on.add_child(pic)
			var l := PaperKit.paragraph(str(r["text"]), 24, on, Rect2(at + 96, y, RIGHT.size.x - 104, tall - 2), true, 15)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			y += tall
		y += 8
	PaperKit.paragraph(str(p["foot"]), 21, on, Rect2(RIGHT.position.x, RIGHT.end.y - 36, RIGHT.size.x, 36), false, 15).add_theme_color_override("font_color", PaperKit.STAMP_RED)


func _sticky(words: String, r: Rect2, color: Color, pt: int) -> Button:
	var b := Button.new()
	b.text = words
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Fonts.bold())
	b.add_theme_font_size_override("font_size", pt)
	Look.paint(b, color, 8, 6, 2)
	_book.add_child(b)
	return b


## A picture in the margin.
class Pic:
	extends Control
	var what: Array = []

	func _draw() -> void:
		MiniArt.pic(self, Rect2(Vector2.ZERO, size), what)


## Which page is this? The dirt, the tray or the artist it belongs to.
class PageArt:
	extends Control
	var kind: String = ""
	var page: Dictionary = {}
	var big: bool = false

	func _draw() -> void:
		var which: Array = page["which"]
		var h := size.y - (20.0 if big else 14.0)
		match kind:
			"lift":
				var wide := minf(h, size.x * 0.30)
				for i: int in which.size():
					var x := (size.x * (i + 0.5) / which.size()) if big else size.x - wide * (which.size() - i) * 1.02 + wide * 0.4
					MiniArt.pic(self, Rect2(Vector2(x - wide / 2, (size.y - wide) / 2), Vector2(wide, wide)), ["dirt", which[i]])
			"fake":
				var card := Rect2((size.x - 130.0) / 2, 10, 130, 190) if big else Rect2(size.x - 66, 8, 48, size.y - 18)
				if big:
					MiniArt.item(self, card, which[0], {"kind": 2, "count": 2, "stamp": 0, "caps": true, "serial": 100, "side": 1, "band": 0, "worn": true})
				else:
					Look.slab(MiniArt.TRAY[which[0]], 3, 6, 0, 0, 2).draw(get_canvas_item(), card)
					MiniArt.counts(self, card.get_center(), 46, which[0], 2)
			"faces":
				if big:
					MiniArt.face(self, Rect2((size.x - 300.0) / 2, 10, 300, 192), {"hat": "bowler", "glasses": "round", "beard": "walrus", "hair": "short", "top": "stripes", "tall": true, "look": 1})
			"uv":
				var r := Rect2(size.x / 2 - 60, 30, 120, 120) if big else Rect2(size.x - 74, 9, size.y - 18, size.y - 18)
				MiniArt.pic(self, r, ["glow", 0, 0])
				draw_arc(r.get_center(), r.size.x * 0.52, 0, TAU, 32, {"RED LAMP": Look.RED, "YELLOW LAMP": Look.GOLD, "GREY LAMP": Color(0.55, 0.55, 0.58)}[which[0]], r.size.x * 0.13, true)
			"mix":
				MiniArt.flask(self, Rect2(size.x / 2 - 65, 10, 130, 190) if big else Rect2(size.x - 66, 7, 44, size.y - 16), which[0], 0.6, Color(0.62, 0.78, 0.52))
			"test":
				MiniArt.dish(self, Vector2(size.x / 2, 130) if big else Vector2(size.x - 52, size.y * 0.56), 100.0 if big else 36.0, 0, 1, 0.4)
			"ripped":
				MiniArt.ripped(self, Rect2(size.x / 2 - 75, 0, 150, 200) if big else Rect2(size.x - 78, 7, 56, size.y - 16), which[0], {"left": "moon", "right": "key", "paper": 0, "ring": false, "clip": false})
			"money":
				var r := Rect2(size.x / 2 - 110, 20, 220, 160) if big else Rect2(size.x - 82, 10, 62, size.y - 20)
				draw_style_box(RetroScreen.box(Color.WHITE, Look.INK, 3, 4), r)
				for i: int in 4:
					var y := r.position.y + r.size.y * (0.2 + i * 0.2)
					draw_line(Vector2(r.position.x + r.size.x * 0.1, y), Vector2(r.position.x + r.size.x * 0.55, y), Look.INK if i != 2 else Look.RED, 6.0 if big else 3.0)
					draw_line(Vector2(r.position.x + r.size.x * 0.7, y), Vector2(r.position.x + r.size.x * 0.9, y), Look.INK if i != 2 else Look.RED, 6.0 if big else 3.0)
			"camera":
				var k := 100.0 if big else 30.0
				var c := Vector2(size.x / 2, 100) if big else Vector2(size.x - 48, size.y / 2)
				draw_style_box(RetroScreen.box(Color(0.62, 0.68, 0.70), Look.INK, 3, 5), Rect2(c - Vector2(k * 1.1, k * 0.9), Vector2(k * 2.2, k * 1.8)))
				MiniArt.walker(self, c + Vector2(0, k * 0.8), k * 1.5, 1, 2, true, 0.2)
			"record":
				MiniArt.record(self, Rect2(size.x / 2 - 90, 20, 180, 150) if big else Rect2(size.x - 90, 8, 70, size.y - 20), "M", {"digit": 7, "tab": 0}, "sun" if big else "")
			"wave":
				var r := Rect2(size.x / 2 - 130, 20, 260, 160) if big else Rect2(size.x - 98, 10, 80, size.y - 20)
				draw_style_box(RetroScreen.box(Color(0.08, 0.14, 0.10), Look.INK, 3, 8), r)
				MiniArt.wave(self, r.grow(-6), {"shape": 0, "tall": 1, "fast": 0, "shiver": 0, "tint": 0}, 0.0, 5.0 if big else 3.0)
			"message":
				for i: int in 3:
					var k := 74.0 if big else 34.0
					MiniArt.cutting(self, Vector2(size.x / 2 + (i - 1) * 84.0, 100) if big else Vector2(size.x - 100 + i * 38.0, size.y / 2), k, ["sun", "fish", "moon"][i], i, [0.1, -0.08, 0.12][i])
			"witness":
				MiniArt.sound(self, Vector2(size.x / 2, 100) if big else Vector2(size.x - 50, size.y / 2), 70.0 if big else 24.0, 1)
			"tapes":
				if big:
					for i: int in 3:
						MiniArt.thing(self, Rect2(size.x / 2 - 150 + i * 104, 50, 92, 92), ["CLOCK", "PICTURE", "GNOMES"][i], 1)
				else:
					MiniArt.thing(self, Rect2(size.x - 66, size.y / 2 - 24, 48, 48), "GNOMES" if which[0] == "BACKYARD" else "CLOCK" if which[0] == "OFFICE" else "FLOWERS", 1)
			"fits":
				MiniArt.fit(self, Rect2(size.x / 2 - 130, 30, 260, 150) if big else Rect2(size.x - 104, 8, 88, size.y - 20), which[0], {"color": 1, "top": 0, "dent": -1, "many": 2, "sticker": -1})
			"route":
				var o := Vector2(size.x / 2 - 110, 40) if big else Vector2(size.x - 96, 14)
				var u := 110.0 if big else 38.0
				for i: int in 3:
					draw_line(o + Vector2(i * u, 0), o + Vector2(i * u, u), Look.INK, u * 0.12)
				for i: int in 2:
					draw_line(o + Vector2(0, i * u), o + Vector2(2 * u, i * u), Look.INK, u * 0.12)
				draw_polyline(PackedVector2Array([o, o + Vector2(u, 0), o + Vector2(u, u), o + Vector2(2 * u, u)]), Look.RED, u * 0.10)
			"judge":
				MiniArt.judge(self, Rect2(size.x / 2 - 90, 0, 180, 215) if big else Rect2(size.x - 76, 5, 60, size.y - 12), which[0])
			"timeline":
				MiniArt.clock(self, Rect2(size.x / 2 - 90, 5, 180, 205) if big else Rect2(size.x - 80, 5, 64, size.y - 12), which[0])
			"lie":
				MiniArt.argue(self, Rect2(size.x / 2 - 170, 10, 340, 190) if big else Rect2(size.x - 124, 6, 110, size.y - 14), "YES!")
			"nerves":
				MiniArt.cup(self, Rect2(size.x / 2 - 90, 20, 180, 170) if big else Rect2(size.x - 84, 8, 70, size.y - 20), which[0])
			"match":
				if big:
					MiniArt.ground(self, Rect2(size.x / 2 - 150, 20, 300, 160), "MUD")
		if not big:
			var font := Fonts.scrawl() if kind == "faces" else Fonts.bold()
			draw_string(font, Vector2(20, size.y / 2 + 10), str(page["tab"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 32 if kind == "faces" else 28, Look.INK)


## The open book itself.
class Book:
	extends Control

	func _draw() -> void:
		var ci := get_canvas_item()
		Look.frame(self, Rect2(20, 14, 1100, 676), Color(0.50, 0.17, 0.16), Color(0.36, 0.11, 0.11), 16, 20)
		for i: int in 5:  # all the pages nobody has read
			var e := 5.0 - i
			Look.slab(Look.PAPER.darkened(0.10 if i % 2 == 0 else 0.03), 2, 8, 0, 0, 0, Color(0.72, 0.60, 0.46)).draw(ci, Rect2(40 - e * 1.6, 30 + e, 1060 + e * 3.2, 640))
		for r: Rect2 in [Rect2(40, 30, 530, 640), Rect2(570, 30, 530, 640)]:
			draw_style_box(RetroScreen.box(Look.PAPER, Color(0.72, 0.60, 0.46), 2, 8), r)
		for i: int in 16:  # the fold
			draw_rect(Rect2(570 - i * 2.4, 32, 2.4, 636), Color(0.45, 0.32, 0.22, 0.20 * (1.0 - i / 16.0)))
			draw_rect(Rect2(570 + i * 2.4, 32, 2.4, 636), Color(0.45, 0.32, 0.22, 0.20 * (1.0 - i / 16.0)))
		var ring := Vector2(486, 586)  # somebody put a mug down
		draw_arc(ring, 44, 0.3, TAU - 0.2, 48, Color(0.45, 0.28, 0.14, 0.16), 7.0, true)


## P33-15: coffee all over the page. Hold the button and wipe.
class Coffee:
	extends Control
	signal gone
	var _spots: Array = []  # [place, radius, seed, wipes left]

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for y: int in 7:
			for x: int in 5:
				_spots.append([Vector2((x + 0.5) * size.x / 5 + rng.randf_range(-14, 14), (y + 0.5) * size.y / 7 + rng.randf_range(-12, 12)), rng.randf_range(58, 72), rng.randi() % 1000, 2])

	func _gui_input(ev: InputEvent) -> void:
		var m := ev as InputEventMouseMotion
		if m and m.button_mask & MOUSE_BUTTON_MASK_LEFT:
			wipe(m.position)

	func wipe(at: Vector2) -> void:
		for s: Array in _spots:
			if s[3] > 0 and (s[0] as Vector2).distance_to(at) < 62.0 and Time.get_ticks_msec() - int(s[4] if s.size() > 4 else 0) > 130:
				s[3] = int(s[3]) - 1
				if s.size() < 5:
					s.append(0)
				s[4] = Time.get_ticks_msec()
		queue_redraw()
		if not _spots.any(func(s: Array) -> bool: return s[3] > 0):
			gone.emit()

	func _draw() -> void:
		for s: Array in _spots:
			if s[3] > 0:
				draw_colored_polygon(MiniArt._oval(s[0], s[1], s[1] * 0.86), Color(0.45, 0.27, 0.14, 1.0 if s[3] == 2 else 0.5))
		if _spots.all(func(s: Array) -> bool: return s[3] == 2):
			draw_string(Fonts.hand(), Vector2(0, size.y / 2), "Hold the mouse and wipe!", HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, Color(1, 0.95, 0.85))
