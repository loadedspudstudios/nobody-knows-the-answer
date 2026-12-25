class_name TeamPage
extends Control
## P21-01/P21-03: the staff photo page, right after the verdict (P34-02): the team photo while it is being taken (everyone picks one of three
## poses), the worst mistake, who earned which title and what that opened up.

const POSES: Array[String] = ["Thumbs up", "You there!", "Hands in the air"]
const PHOTO: Rect2 = Rect2(48, 176, 660, 330)
const COL_X: float = 738.0

signal posed(which: int)

var _hint: Label
var _studio: SubViewport
var _cards: Array[PickCard] = []
var _r: Dictionary = {}


func _init() -> void:
	size = Newspaper.DESIGN
	custom_minimum_size = Newspaper.DESIGN


func print_page(r: Dictionary, me: int) -> void:
	_r = r
	_cards = []
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_type("THE DAILY CLUE", Vector2(48, 30), 16)
	_type("STAFF PHOTO", Vector2(390, 30), 16, 400, HORIZONTAL_ALIGNMENT_CENTER)
	_type("CASE #%s" % r["number"], Vector2(890, 30), 16, 242, HORIZONTAL_ALIGNMENT_RIGHT)
	_type("Worst mistake:", Vector2(48, 64), 20).add_theme_color_override("font_color", PaperKit.STAMP_RED)
	var pt := 46
	while pt > 20 and Fonts.headline().get_string_size(str(r["mistake"]), HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > 1076.0:
		pt -= 1
	var head := _text(str(r["mistake"]), Fonts.headline(), pt, Vector2(48, 88 + (74 - pt * 1.35) / 2), 1084)
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	_photo(r["photo"])
	_titles(r)
	if (r["photo_of"] as Dictionary).has(me):
		_type("How do you want to be remembered?", Vector2(48, 516), 17, 660)
		for i: int in 3:
			_cards.append(PickCard.make(self, Rect2(48 + i * 224, 540, 212, 146), POSES[i], func() -> void: posed.emit(i), i + 1))
	_gossip(r, me)
	_hint = PaperKit.write("[Space] Read the paper", 24, self, false, PaperKit.STAMP_RED)
	_hint.position = Vector2(COL_X, 656)
	_hint.size = Vector2(394, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func set_hint(words: String) -> void:
	if is_instance_valid(_hint):
		_hint.text = words


## Somebody (maybe you) changed how they stand.
func set_pose(who: int, which: int, me: int) -> void:
	if _studio:
		TeamPhoto.pose(_studio, who, which)
	if int((_r.get("photo_of", {}) as Dictionary).get(me, -1)) == who:
		for i: int in _cards.size():
			_cards[i].choose(i == which)


func stop() -> void:
	if _studio:
		_studio.queue_free()
		_studio = null


func _photo(people: Array) -> void:
	stop()
	if DisplayServer.get_name() == "headless":
		return
	_studio = TeamPhoto.studio(people)
	add_child(_studio)
	var t := TextureRect.new()
	t.texture = _studio.get_texture()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = PHOTO.position + Vector2(8, 8)
	t.size = PHOTO.size - Vector2(16, 16)
	add_child(t)


func _titles(r: Dictionary) -> void:
	_text("Handed out today", Fonts.headline(), 28, Vector2(COL_X, 170), 394)
	var y := 212.0
	var won: Dictionary = r["titles"]
	for p: Variant in r["photo_of"]:
		var who: Dictionary = r["photo"][int(r["photo_of"][p])]
		_type(str(who["name"]), Vector2(COL_X, y), 16, 394)
		if won.has(p):
			var id := str(won[p]["id"])
			PaperKit.paragraph(Titles.title_name(id), 26, self, Rect2(COL_X, y + 15, 394, 32)).add_theme_color_override("font_color", PaperKit.STAMP_RED)
			_type(Titles.why(id, int(won[p]["n"])), Vector2(COL_X, y + 46), 15, 394)
		else:
			_type("Nothing new. They know what they did.", Vector2(COL_X, y + 20), 15, 394)
		y += 76.0


func _gossip(r: Dictionary, me: int) -> void:
	var news: Array = (r["news"] as Dictionary).get(me, [])
	var words := "In your wardrobe: %s." % ", ".join(news) if not news.is_empty() else "Reputation is now %d." % int(r["reputation"])
	for u: Dictionary in OfficeGrowth.opened(int(r["reputation"]) - int(r["rep"]), int(r["reputation"])):
		words += " New in the office: %s." % str(u["name"])
	PaperKit.make(PaperKit.Bit.SHEET, self, Vector2(COL_X - 4, 534), Vector2(402, 112), 0.6, Color(0.99, 0.90, 0.60))
	PaperKit.paragraph(words, 24, self, Rect2(COL_X + 14, 546, 366, 88), false, 16)


func _text(words: String, font: Font, pt: int, at: Vector2, width: float) -> Label:
	var l := UiKit.label(words, pt, PaperKit.PENCIL, self)
	l.add_theme_font_override("font", font)
	l.custom_minimum_size.x = width
	l.position = at
	l.size = Vector2(width, 20)
	return l


func _type(words: String, at: Vector2, pt: int, width: float = 330.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := _text(words, Fonts.press(), pt, at, width)
	l.horizontal_alignment = align
	return l


func _draw() -> void:
	var r := Rect2(12, 6, size.x - 24, size.y - 12)
	draw_rect(Rect2(r.position + Vector2(9, 9), r.size), Color(0.1, 0.07, 0.04, 0.25))
	draw_rect(r, Newspaper.NEWSPRINT)
	draw_rect(r, PaperKit.PAPER_EDGE.darkened(0.1), false, 1.4)
	draw_line(Vector2(48, 24), Vector2(1132, 24), PaperKit.PENCIL, 3.0)
	draw_line(Vector2(48, 56), Vector2(1132, 56), PaperKit.PENCIL, 1.0)
	draw_line(Vector2(48, 166), Vector2(1132, 166), PaperKit.PENCIL, 1.0)
	draw_line(Vector2(723, 176), Vector2(723, 686), Color(PaperKit.PENCIL, 0.6), 1.0)
	draw_rect(PHOTO, Color(0.985, 0.98, 0.955))
	draw_rect(PHOTO, PaperKit.PENCIL, false, 2.0)
