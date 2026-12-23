class_name VoteFolder
extends Control
## P28-07: the proposed case floats in front of everybody while they vote, and each vote slaps that player's own sticker on it.
## Which way someone voted is in the sticker's mark and colour (the game's), the words are theirs.

const DESIGN: Vector2 = Vector2(1120, 420)
const TILT: Array[float] = [-5.0, 3.5, -2.5, 5.5]
const LINGER_S: float = 2.2  # after a no, so the culprit can be admired

var stickers: Dictionary = {}  # peer -> VoteSticker
var _spots: Dictionary = {}  # peer -> middle of their place on the folder
var _hint: Label
var _bob: float = 0.0
var _paper: Control
var _turn: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func open(info: Dictionary) -> void:
	_turn += 1
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	stickers = {}
	_spots = {}
	var s: Dictionary = info["summary"]
	_paper = Control.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.size = DESIGN
	_paper.pivot_offset = DESIGN / 2
	add_child(_paper)
	_paper.draw.connect(_draw_folder)
	var no := PaperKit.line("CASE #%s" % s["number"], 34, _paper, Vector2(52, 8), true, Look.INK)
	no.name = "No"
	var title := PaperKit.paragraph(str(s["title"]), 54, _paper, Rect2(44, 66, 780, 70), false, 30)
	title.add_theme_color_override("font_color", Look.INK)
	PaperKit.line(CaseLibrary.stars(int(s["difficulty"])), 34, _paper, Vector2(850, 78), false, Look.RED)
	PaperKit.line("%s wants to take this case." % info["proposer_name"], 32, _paper, Vector2(46, 130), false, Look.INK)
	_hint = PaperKit.paragraph("", 34, _paper, Rect2(44, 352, DESIGN.x - 88, 48), false, 24)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", Look.INK)
	visible = true
	modulate.a = 1.0
	_paper.scale = Vector2(0.7, 0.7)
	create_tween().tween_property(_paper, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw_folder() -> void:
	var ci := _paper.get_canvas_item()
	var manila := Color(0.94, 0.79, 0.52)
	Look.slab(manila.darkened(0.10), 4, 16, 0, 0, 0).draw(ci, Rect2(24, 0, 330, 80))
	Look.slab(manila, 4, 18, 0, 0, 9).draw(ci, Rect2(8, 50, DESIGN.x - 20, DESIGN.y - 66))
	for peer: int in _spots:
		var r := Rect2(_spots[peer] - VoteSticker.CUT / 2 + Vector2(10, 8), VoteSticker.CUT - Vector2(20, 20))
		_paper.draw_style_box(RetroScreen.box(Color(Look.INK, 0.05), Color(Look.INK, 0.35), 3, 20), r)
		_paper.draw_string(Fonts.hand(), Vector2(r.position.x, r.end.y + 38), Net.display_name(peer), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, Look.INK)


func show_votes(votes: Dictionary) -> void:
	if _paper == null:
		return
	if _spots.size() != votes.size() or votes.keys().any(func(p: int) -> bool: return not _spots.has(p)):
		_set_places(votes.keys())
	for peer: int in votes:
		if votes[peer] == null or stickers.has(peer):
			continue
		var i := _spots.keys().find(peer)
		var st := VoteSticker.make(_paper, _spots[peer] - VoteSticker.CUT / 2, votes[peer], AgentFile.sticker(peer, votes[peer]), TILT[i % 4])
		stickers[peer] = st
		st.slap()
		Sfx.play_ui(get_tree(), "sticker", -4.0, 1.0 + 0.06 * i)
	var mine: Variant = votes.get(multiplayer.get_unique_id(), true)
	_hint.text = "[Y] Take the case        [N] Not today" if mine == null and not false in votes.values() else ("Waiting for the others…" if null in votes.values() else "")


func _set_places(peers: Array) -> void:
	_spots = {}
	var ids := peers.duplicate()
	ids.sort_custom(func(a: int, b: int) -> bool: return Net.color_index(a) < Net.color_index(b))
	var step := minf(270.0, (DESIGN.x - 60) / maxf(ids.size(), 1))
	for i: int in ids.size():
		_spots[ids[i]] = Vector2(DESIGN.x / 2 + (i - (ids.size() - 1) / 2.0) * step, 236)
	for peer: int in stickers.keys():
		if _spots.has(peer):
			(stickers[peer] as VoteSticker).position = _spots[peer] - VoteSticker.CUT / 2
		else:  # they left
			(stickers[peer] as VoteSticker).queue_free()
			stickers.erase(peer)
	_paper.queue_redraw()


## The vote is over. A yes goes straight into the reveal; after a no the folder hangs there a moment, then drops away.
func put_down() -> void:
	if not visible or _paper == null:
		return
	_turn += 1
	var turn := _turn
	_hint.text = ""
	if stickers.values().all(func(s: VoteSticker) -> bool: return s.yes) and stickers.size() == _spots.size():
		visible = false
		return
	await get_tree().create_timer(LINGER_S).timeout
	if turn != _turn:
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(_paper, "position:y", 160.0, 0.3).set_ease(Tween.EASE_IN)
	await tw.finished
	if turn == _turn:
		visible = false


func _process(delta: float) -> void:
	if visible and _paper and modulate.a == 1.0:
		_bob += delta
		_paper.position.y = sin(_bob * 1.6) * 4.0
		_paper.rotation = sin(_bob * 1.1) * 0.006
