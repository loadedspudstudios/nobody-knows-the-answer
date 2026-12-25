extends CanvasLayer
## Phase 2 screens on top of the office: folder, vote (P28-07: stickers on a floating folder), wardrobe, mugshot reveal,
## briefing side panel with role-swap window, investigation timer (stub), results newspaper, toasts.

var _root: Control
var _toast: Label
var _vote: VoteFolder  # P28-07
var _timer: Label
var _folder: CaseFile  # P29-02: the folder in the lobby, and the open case file during a case (G)
var _briefing: CaseFile  # the same file, held at the side while everybody still walks around
var _results: Newspaper
var _wardrobe: WardrobeUI
var _records: RecordUI  # P21-02
var _recap: RecapPage  # P27-05: page two
var _team_page: TeamPage  # P21-01, P34-02: the staff photo, before the paper
var _turn_ms: int = 0  # when the paper turns itself over
var _reveal: RevealSequence
var _modal: bool = false
var _folder_case: String = ""
var _vote_info: Dictionary = {}
var _timer_end_ms: int = 0
var _timer_title: String = ""
var _swap_end_ms: int = 0
var _briefing_data: Dictionary = {}
var _results_end_ms: int = 0
var _final_banner: PanelContainer
var _final_text: Label
var _final_end_ms: int = 0
var _printer_label: Label
var _reader: PanelContainer
## Exposed for the autotest's privacy checks.
var last_briefing: Dictionary = {}
var last_result: Dictionary = {}
var last_panels: Array = []


func _director() -> Director:
	return get_parent().get_node("Director") as Director


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_timer = UiKit.outlined("", 26, _root)
	UiKit.place(_timer, Vector2(0.5, 0), Vector2(-400, 44), Vector2(800, 80))
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_vote = VoteFolder.new()
	_vote.visible = false
	_root.add_child(_vote)
	UiKit.fit(_vote, VoteFolder.DESIGN, 0.44, Vector2(0.5, 0.17))

	# P29-03: a computer fills the view, so FINAL ANSWER? sits above it (toasts turn into desktop balloons).
	var over := CanvasLayer.new()
	over.layer = 8
	add_child(over)
	var above := Control.new()
	above.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	above.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(above)
	_toast = UiKit.outlined("", 22, _root)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(_toast, Vector2(0.5, 1), Vector2(-420, -175), Vector2(840, 100))
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Look.pill(_toast)

	_briefing = CaseFile.new()
	_briefing.visible = false
	_briefing.visibility_changed.connect(_place_toast)
	_root.add_child(_briefing)
	UiKit.fit(_briefing, CaseFile.DESIGN, 0.70, Vector2(0.985, 0.96))
	_folder = CaseFile.new()
	_folder.visible = false
	_root.add_child(_folder)
	UiKit.fit(_folder, CaseFile.DESIGN, 0.90)
	UiKit.backdrop(_folder)
	_folder.closed.connect(close_folder)

	_results = Newspaper.new()  # P29-11
	_results.visible = false
	_root.add_child(_results)
	UiKit.fit(_results, Newspaper.DESIGN, 0.96)
	UiKit.backdrop(_results)

	_wardrobe = WardrobeUI.new()
	_wardrobe.closed.connect(func() -> void: _set_modal(false))
	_root.add_child(_wardrobe)
	_records = RecordUI.new()
	_records.closed.connect(func() -> void: _set_modal(false))
	_root.add_child(_records)
	_recap = RecapPage.new()
	_recap.visible = false
	_root.add_child(_recap)
	UiKit.fit(_recap, Newspaper.DESIGN, 0.96)
	UiKit.backdrop(_recap)
	_team_page = TeamPage.new()
	_team_page.visible = false
	_team_page.posed.connect(func(i: int) -> void: _director().request_pose.rpc_id(1, i))
	_root.add_child(_team_page)
	UiKit.fit(_team_page, Newspaper.DESIGN, 0.96)
	UiKit.backdrop(_team_page)
	_reveal = RevealSequence.new()
	_root.add_child(_reveal)

	_final_banner = UiKit.panel(Look.RED)
	_final_banner.visible = false
	_final_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	above.add_child(_final_banner)
	UiKit.place(_final_banner, Vector2(0.5, 0.5), Vector2(-360, -200), Vector2(720, 120))
	_final_text = UiKit.outlined("", 40, _final_banner)
	_final_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_printer_label = UiKit.outlined("", 18, _root)
	UiKit.place(_printer_label, Vector2(1, 0), Vector2(-360, 44), Vector2(344, 30))
	_printer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_reader = UiKit.panel(PaperKit.PAPER)
	_reader.visible = false
	_root.add_child(_reader)
	UiKit.place(_reader, Vector2(0.5, 0.5), Vector2(-230, -330), Vector2(460, 660))
	var inv := get_parent().get_node("Investigation") as Investigation
	inv.final_answer.connect(_on_final)
	inv.printer_changed.connect(func(q: int) -> void: _printer_label.text = "Printer: %d page%s queued" % [q, "" if q == 1 else "s"] if q > 0 else "")
	inv.paper_changed.connect(_refresh_paper_hud)

	var d := _director()
	d.toast.connect(show_toast)
	d.vote_started.connect(_on_vote_started)
	d.vote_updated.connect(_on_vote_updated)
	d.vote_ended.connect(_on_vote_ended)
	d.reveal_started.connect(_on_reveal)
	d.skip_updated.connect(func(c: int, n: int) -> void: _reveal.set_skip("[Space] Skip (%d/%d)" % [c, n]))
	d.briefing_started.connect(_on_briefing)
	d.roles_changed.connect(_refresh_briefing)
	d.investigation_started.connect(_on_investigation)
	d.results_shown.connect(_on_results)
	d.returned_to_lobby.connect(_on_lobby)
	d.pose_changed.connect(func(who: int, pose: int) -> void: _team_page.set_pose(who, pose, multiplayer.get_unique_id()))
	d.clock_synced.connect(_on_clock)
	d.case_file_synced.connect(func(b: Dictionary) -> void: _briefing_data = b)
	d.resume_offered.connect(_on_resume_offer)


func _local_player() -> Player:
	return Player.find(get_tree(), multiplayer.get_unique_id())


func _set_modal(on: bool) -> void:
	_modal = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := _local_player()
	if p:
		p.input_enabled = not on


var _toast_tween: Tween
var _clear: bool = false


## P29-13: at the board only the clock stays, in the corner.
func clear_view(on: bool) -> void:
	_clear = on
	UiKit.place(_timer, Vector2(1, 0) if on else Vector2(0.5, 0), Vector2(-416, 10) if on else Vector2(-400, 44), Vector2(400, 40) if on else Vector2(800, 80))
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if on else HORIZONTAL_ALIGNMENT_CENTER
	if on:
		_toast.modulate.a = 0.0
		if _toast_tween:
			_toast_tween.kill()


func show_toast(text: String) -> void:
	_toast.text = text
	_place_toast()
	get_tree().call_group("retro_screens", &"balloon", text)  # P29-03
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()  # an older toast's fade must not cut this one short
	_toast_tween = create_tween()
	_toast_tween.tween_interval(clampf(text.length() / 18.0, 3.0, 9.0))  # long phone tips stay readable
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.8)


func _place_toast() -> void:
	Look.hug(_toast, Vector2(0.25 if _briefing.visible else 0.5, 1), -165.0, 560.0 if _briefing.visible else 840.0)  # beside the case file, not under it


# --- folder (P2-05) ------------------------------------------------------------------

func open_folder(s: Dictionary) -> void:
	if s.is_empty() or _modal:
		return
	_folder_case = s["id"]
	var open_to_us: bool = _director().is_unlocked(s)
	_folder.set_up("CASE #%s" % s["number"])
	var cover := _folder.add_page(str(s["title"]))
	var facts := UiKit.vbox(cover, 10)  # clear of the photo
	facts.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	facts.custom_minimum_size.x = 400
	PaperKit.write(CaseLibrary.stars(int(s["difficulty"])), 44, facts, false, Look.ORANGE)
	PaperKit.field("Drawer", "%s, %s" % [CaseTiers.of(int(s["difficulty"]))["letter"], str(CaseTiers.of(int(s["difficulty"]))["name"]).to_lower()], facts, 27)
	PaperKit.field("Type", str(s["type"]), facts, 27)
	PaperKit.field("Takes about", "%d minutes" % int(s["est_minutes"]), facts, 27)
	if str(s["special"]) != "" and str(s["special"]) != "none" and str(s.get("condition", "")) == "":
		PaperKit.field("Special condition", str(s["special"]), facts, 27)
	var sheet := cover.get_parent() as Control
	PaperKit.photo(sheet, Vector2(512, 100), Vector2(222, 242), 4.0, null, "scene:%s" % s["number"], "the scene")
	var cat: Dictionary = CaseLibrary.CATEGORIES.get(str(s.get("category", "")), {})  # P20-01
	if not cat.is_empty():
		PaperKit.stamp(sheet, Vector2(566, 346), str(cat["name"]), 4, Palette.COLORS[cat["color"]])
	var rules := CaseTiers.line(int(s["difficulty"]))
	if rules == "":
		_condition_sticker(sheet, str(s.get("condition", "")), Vector2(40, 412))
	else:  # P32-02: the drawer's own rules. A special condition is explained in the briefing.
		var extra: Dictionary = CaseLibrary.CONDITIONS.get(str(s.get("condition", "")), {})
		var head := str(CaseTiers.of(int(s["difficulty"]))["name"])
		_sticker(sheet, head if extra.is_empty() else "%s, plus: %s" % [head, extra["name"]], rules, Vector2(40, 412))
	var caught: Dictionary = (_director().agency_public.get("caught", {}) as Dictionary).get(str(s["number"]), {})
	if not caught.is_empty() and open_to_us:  # P34-12
		CaughtRow.make(sheet, Vector2(274, 166), caught, Look.INK, true)
	if not open_to_us:
		PaperKit.stamp(sheet, Vector2(330, 340), "LOCKED", -7)
		PaperKit.write("Needs %d reputation." % int(s["unlock"]), 23, facts, false, PaperKit.STAMP_RED)
	var people := _folder.add_page("Persons of interest")
	var row := Control.new()
	row.custom_minimum_size = Vector2(CaseFile.WIDTH, 280)
	people.add_child(row)
	var n := mini(3, int(s["suspects"]))
	for i: int in n:
		PaperKit.photo(row, Vector2(36 + i * 226, 14 + (i % 2) * 12), Vector2(188, 226), [-3.0, 2.0, -1.5][i], null, "mugshot", "No. %d" % (i + 1))
	PaperKit.write("%d suspects. Names are handed out when the team takes the case." % int(s["suspects"]), 26, people)
	# Rule of Three: Propose / Close (or just Close when locked).
	if open_to_us:
		_folder.add_action("Propose to the team", _propose)
	_folder.add_action("Close", close_folder, false)
	_folder.show_page(0)
	_open_file()


## P20-06: the red sticker for a case played under a special condition.
func _condition_sticker(sheet: Control, id: String, at: Vector2) -> void:
	var c: Dictionary = CaseLibrary.CONDITIONS.get(id, {})
	if not c.is_empty():
		_sticker(sheet, str(c["name"]), str(c["line"]), at)


func _sticker(sheet: Control, head: String, line: String, at: Vector2) -> void:
	var red: Color = Palette.COLORS["red"]
	var wide := CaseFile.WIDTH
	PaperKit.make(PaperKit.Bit.SHEET, sheet, at, Vector2(wide, 92), -0.4, red)
	for bit: Array in [[head.to_upper(), 33, 6, 40], [line, 24, 47, 38]]:
		var l := PaperKit.paragraph(bit[0], bit[1], sheet, Rect2(at + Vector2(16, bit[2]), Vector2(wide - 32, bit[3])), false, 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color", Color.WHITE)


func _open_file() -> void:
	_folder.visible = true
	Sfx.play_ui(get_tree(), "paper", -6.0)
	_folder.modulate.a = 0.0
	create_tween().tween_property(_folder, "modulate:a", 1.0, 0.12)
	_set_modal(true)


func _propose() -> void:
	var id := _folder_case
	close_folder()
	_director().request_propose.rpc_id(1, id)


func close_folder() -> void:
	if _folder.visible:
		_folder.visible = false
		_set_modal(false)


func open_wardrobe() -> void:
	if _modal:
		return
	_set_modal(true)
	_wardrobe.open()


func open_records(id: int) -> void:
	if _modal:
		return
	_set_modal(true)
	_records.open(id)


# --- vote (P2-06) ------------------------------------------------------------------------

var _last_votes: Dictionary = {}


func _on_vote_started(info: Dictionary) -> void:
	_vote_info = info
	_last_votes = {}
	Sfx.play_ui(get_tree(), "ding", -6.0)
	close_folder()
	_close_resume()
	_wardrobe.close()
	_records.close()
	_timer_end_ms = Time.get_ticks_msec() + int(float(info["seconds"]) * 1000)
	_timer_title = "VOTE"
	_vote.open(info)


func _on_vote_updated(votes: Dictionary) -> void:
	if _vote_info.is_empty():
		return
	for id: int in votes:  # P6-08: a blip for each fresh vote
		if votes[id] != null and _last_votes.get(id) == null:
			Sfx.play_ui(get_tree(), "vote_yes" if votes[id] == true else "vote_no", -6.0)
	_last_votes = votes.duplicate()
	_vote.show_votes(votes)


func _on_vote_ended(text: String) -> void:
	_vote_info = {}
	_vote.put_down()
	_timer_end_ms = 0
	show_toast(text)


# --- reveal (P2-09) ------------------------------------------------------------------------

func _on_reveal(panels: Array, panel_seconds: float, skippable: bool) -> void:
	last_panels = panels
	_set_modal(false)
	var p := _local_player()
	if p:
		p.input_enabled = false
	await _reveal.play(panels, panel_seconds, skippable)


func _end_reveal() -> void:
	_reveal.stop()
	var p := _local_player()
	if p:
		p.input_enabled = true


# --- briefing (P2-10) ------------------------------------------------------------------------

func _on_briefing(b: Dictionary, seconds: float, swap_seconds: float) -> void:
	_end_reveal()
	last_briefing = b
	_briefing_data = b
	_timer_end_ms = Time.get_ticks_msec() + int(seconds * 1000)
	_timer_title = "BRIEFING"
	_swap_end_ms = Time.get_ticks_msec() + int(swap_seconds * 1000)
	_briefing.visible = true
	_refresh_briefing()


func _refresh_briefing() -> void:
	if _briefing_data.is_empty() or not _briefing.visible:
		return
	var at := _briefing.page
	_fill_case_file(_briefing)
	_briefing.show_page(at)
	_briefing.set_docked(true, "[G] turn the page")


## P29-02: the public case file, three pages: the case, the suspects, the team. Nothing here is anyone's evidence.
func _fill_case_file(f: CaseFile) -> void:
	var b := _briefing_data
	f.set_up("CASE #%s" % b["number"])
	var p1 := f.add_page(str(b["title"]))
	PaperKit.write(str(b["summary"]), 23, p1, true).custom_minimum_size.x = CaseFile.WIDTH
	PaperKit.make(PaperKit.Bit.RULE, p1, Vector2.ZERO, Vector2(CaseFile.WIDTH, 4))
	var row := UiKit.hbox(p1, 22)
	var facts := UiKit.vbox(row, 6)
	facts.custom_minimum_size.x = 480
	PaperKit.field("Victim", str(b["victim"]), facts, 23)
	PaperKit.field("Location", str(b["location"]), facts, 23)
	PaperKit.field("Time window", str(b["time_window"]), facts, 23)
	var pic := Control.new()
	row.add_child(pic)
	PaperKit.photo(pic, Vector2(10, 6), Vector2(180, 200), 3.0, null, "scene:%s" % b["number"], "the scene")
	# P33-03: some rules in the manual ask for the weather and the stamp
	PaperKit.line("Weather: %s" % CaseLibrary.WEATHER[b["weather"]], 22, pic, Vector2(0, 214), true)
	PaperKit.stamp(p1.get_parent(), Vector2(545 - 16 * str(b["stamp"]).length(), 512), str(b["stamp"]), 7.0)
	var p2 := f.add_page("Suspects")
	var i := 0
	for s: Dictionary in b["suspects"]:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(CaseFile.WIDTH, 123)
		p2.add_child(slot)
		PaperKit.photo(slot, Vector2(6, 2), Vector2(106, 118), [-3.0, 2.5, -1.5][i % 3], null, "mugshot")
		var words := UiKit.vbox(slot, 0)
		words.position = Vector2(138, 6)
		words.size = Vector2(566, 118)
		words.custom_minimum_size.x = 566
		PaperKit.write(str(s["name"]), 30, words)
		PaperKit.write(str(s["occupation"]), 22, words, true)
		PaperKit.write(str(s["look"]), 21, words, true, PaperKit.FAINT)
		i += 1
	var p3 := f.add_page("On the case")
	p3.add_theme_constant_override("separation", 4)
	PaperKit.field("Your job", Roles.display(_director().my_roles()), p3, 26)
	var team: Array[String] = []
	for id: int in _director().roles:
		if id != multiplayer.get_unique_id():
			team.append("%s: %s" % [Net.display_name(id), Roles.display(_director().roles[id])])
	if not team.is_empty():
		PaperKit.field("Your team", "\n".join(team), p3, 22)
	PaperKit.make(PaperKit.Bit.RULE, p3, Vector2.ZERO, Vector2(CaseFile.WIDTH, 4))
	if b.has("mood"):  # P19-02
		PaperKit.field("Today's Supervisor", "%s. %s" % [b["mood"]["name"], b["mood"]["blurb"]], p3, 21)
	if str(b.get("condition", "")) == "":
		PaperKit.write("One accusation. Who, How and Why must all be right.", 25, p3)
	else:  # P20-06
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(CaseFile.WIDTH, 98)
		p3.add_child(slot)
		_condition_sticker(slot, str(b["condition"]), Vector2(0, 2))
	var knows := MiniGames.of(self).gossip if MiniGames.of(self) else {}
	if not knows.is_empty() and Session.state == Session.State.INVESTIGATION:  # P33-15: for when the Lead asks
		var p4 := f.add_page("The judge")
		PaperKit.write("Everybody in town knows something about the judge. This is what you heard. The Lead may ask.", 23, p4, true).custom_minimum_size.x = CaseFile.WIDTH
		PaperKit.make(PaperKit.Bit.RULE, p4, Vector2.ZERO, Vector2(CaseFile.WIDTH, 4))
		for line: String in JudgeGame.words(knows):
			PaperKit.write(line, 36, p4)
	for n: Dictionary in MiniGames.of(self).notes.values() if MiniGames.of(self) and Session.state == Session.State.INVESTIGATION else []:  # P33-16
		for sheet: Dictionary in n["sheets"]:
			var on := f.add_page(str(sheet["head"]) if n["kind"] == "timeline" else "Statement: %s" % str(sheet["head"]))
			PaperKit.write("The Lead can't see this. Read it out.", 23, on, true)
			for k: int in (sheet["lines"] as Array).size():
				PaperKit.write("%s%s" % ["" if n["kind"] == "timeline" else "%d. " % (k + 1), sheet["lines"][k]["text"]], 30 if n["kind"] == "timeline" else 36, on)


func _case_file_key() -> void:
	match Session.state:
		Session.State.BRIEFING:
			if _briefing.visible:
				_briefing.flip(1, true)
		Session.State.INVESTIGATION:
			var p := _local_player()
			if _folder.visible:
				close_folder()
			elif not _briefing_data.is_empty() and not _director().my_roles().is_empty() and p and p.input_enabled:
				_fill_case_file(_folder)
				_folder.show_page(0)
				_folder.set_docked(false)
				_open_file()


# --- investigation stub + results (P2-11) ----------------------------------------------------

func _on_investigation(seconds: float) -> void:
	_briefing.visible = false
	_timer_end_ms = Time.get_ticks_msec() + int(seconds * 1000)
	_timer_title = "CASE TIMER"
	_refresh_paper_hud()
	show_toast("You've lost your voice! Use quick calls, request slips and the board." if _director().has_lost_voice(multiplayer.get_unique_id())
		else ("You have the manual: press [T]. Your team can see the evidence, you can read the rules. Talk to them!" if Roles.LEAD in _director().my_roles()
		else "Go to your station and press E. The Lead has the manual: tell them what you see. [G] opens the case file."))


func _on_clock(left: float) -> void:
	## P16: rejoining, pausing or resuming a case sets the clock without the "go to your station" send-off.
	_briefing.visible = false
	_timer_end_ms = Time.get_ticks_msec() + int(left * 1000)
	_timer_title = "CASE TIMER"
	_refresh_paper_hud()


# --- P16-04: "Resume case 004 (11:20 left)" ------------------------------------------------------

var _resume: Desk


func _on_resume_offer(info: Dictionary) -> void:
	_resume = Desk.make(_root, Vector2(900, 470), Desk.Top.WOOD, 0.72)
	_resume.visible = true
	_resume.lay_out("UNFINISHED BUSINESS", "", false)
	PaperKit.make(PaperKit.Bit.SHEET, _resume, Vector2(54, 98), Vector2(792, 196), 0.8, PaperKit.MANILA_DARK)
	PaperKit.make(PaperKit.Bit.SHEET, _resume, Vector2(54, 98), Vector2(792, 196), -0.5, PaperKit.MANILA)
	PaperKit.paperclip(_resume, Vector2(84, 80), 5)
	PaperKit.paragraph("#%s  %s" % [info["number"], info["title"]], 50, _resume, Rect2(120, 112, 700, 116), false, 30)
	var team: Array = info["team"]
	PaperKit.paragraph("%s left%s" % [ResumeStore.clock(info["left"]), "" if team.is_empty() else ". Waiting for %s." % " and ".join(team)], 32, _resume, Rect2(120, 234, 700, 50), false, 20)
	var go := PaperKit.tab("Resume the case", func() -> void:
		_close_resume()
		_director().host_resume(), _resume, Look.GREEN, 38)
	go.position = Vector2(54, 330)
	go.size = Vector2(440, 96)
	var no := PaperKit.tab("Shred it", func() -> void:
		_close_resume()
		_director().host_shred_resume(), _resume, Look.RED, 38)
	no.position = Vector2(524, 330)
	no.size = Vector2(322, 96)
	_set_modal(true)


func _close_resume() -> void:
	if _resume:
		_resume.queue_free()
		_resume = null
		_set_modal(false)


var _verdict: VerdictScene  # P34-02


func _on_results(r: Dictionary) -> void:
	last_result = r
	_timer_end_ms = 0
	_briefing.visible = false
	close_folder()
	_results.visible = false
	_recap.visible = false
	_team_page.print_page(r, multiplayer.get_unique_id())
	_results.print_edition(r, get_tree().current_scene.get_node_or_null("InvestigationBoard") as InvestigationBoard)
	_results.set_hint("[Space] Turn the page" if r.has("recap") else LAST_HINT)
	if r.has("recap"):  # ghosts don't get one
		_recap.print_page(r)
	if VerdictScene.can_play(r):
		_verdict = VerdictScene.play(self, r)
		_verdict.finished.connect(_show_photo)
	else:  # the clock ran out: nothing on his desk to stamp
		Sfx.play_ui(get_tree(), "solved" if r["solved"] else "failed", -2.0)
		_show_photo()


const PAGE_ONE_MS: int = 20000
const PAGE_TWO_MS: int = 18000
const LAST_HINT: String = "[Space] Back to the office"


## P34-02: the team photo comes straight after the stamp. The mouse is free to pick a pose; the number keys work too.
func _show_photo() -> void:
	_verdict = null
	_team_page.visible = true
	_turn_ms = Time.get_ticks_msec() + PAGE_ONE_MS
	Sfx.play_ui(get_tree(), "paper", -6.0)
	_set_modal(true)


## Then the front page, and P27-05: who found what.
func turn_page() -> void:
	_turn_ms = 0
	if _team_page.visible:
		_team_page.visible = false
		_team_page.stop()
		_set_modal(false)
		_results.visible = true
		_results.spin_in()
		if last_result.has("recap"):
			_turn_ms = Time.get_ticks_msec() + PAGE_TWO_MS
	else:
		_results.visible = false
		_recap.visible = true
	Sfx.play_ui(get_tree(), "paper", -6.0)


## Is this the last page of the paper?
func _at_the_end() -> bool:
	return _recap.visible or (_results.visible and not last_result.has("recap"))


func _on_lobby() -> void:
	close_folder()
	_results.visible = false
	_recap.visible = false
	_turn_ms = 0
	if is_instance_valid(_verdict):
		_verdict.queue_free()
	_verdict = null
	_team_page.stop()
	if _team_page.visible:
		_team_page.visible = false
		_set_modal(false)
	_reader.visible = false
	_final_banner.visible = false
	_final_end_ms = 0
	_paper_text = ""
	_printer_label.text = ""
	_briefing.visible = false
	_briefing_data = {}
	_timer_end_ms = 0
	_end_reveal()
	show_toast("Back at the office. Somebody fix the printer.")


# --- Phase 3 overlays -----------------------------------------------------------------------

func _on_final(state: String, who_name: String, seconds: float) -> void:
	match state:
		"start":
			_final_banner.visible = true
			_final_end_ms = Time.get_ticks_msec() + int(seconds * 1000)
			_final_text.set_meta("who", who_name)
			Sfx.play_ui(get_tree(), "stinger", -6.0, 0.8)
		"cancel":
			_final_banner.visible = false
			_final_end_ms = 0
			show_toast("%s let go. Not final yet." % who_name)
		"done":
			_final_banner.visible = false
			_final_end_ms = 0


func _refresh_paper_hud() -> void:
	var inv := get_parent().get_node("Investigation") as Investigation
	var mine: Array = _director().my_roles()
	if mine.is_empty() or Session.state != Session.State.INVESTIGATION:
		_printer_label.tooltip_text = ""
		return
	var parts: PackedStringArray = []
	for r: String in mine:
		parts.append("%s %d/%d" % [Roles.NAMES[r].split(" ")[0], int(inv.paper.get(r, 0)), _director().paper_max()])
	_paper_text = "Paper: " + (", ".join(parts) if mine.size() > 1 else parts[0].get_slice(" ", 1))


var _paper_text: String = ""


func toggle_reader(sheet: Sheet) -> void:
	toggle_reader_data(sheet.data if sheet else {})


func toggle_reader_data(d: Dictionary) -> void:
	for c: Node in _reader.get_children():
		c.queue_free()
	if _reader.visible or d.is_empty():
		_reader.visible = false
		return
	_reader.set_meta(&"d", d)
	var px := Vector2(Sheet.page_px(d)) + Vector2(40, 66)  # P20-06: a wide page needs a wide frame
	UiKit.place(_reader, Vector2(0.5, 0.5), -px / 2, px)
	_reader.add_child(SheetRenderer.build_page(d))
	_reader.visible = true
	var model := str(d.get("model", ""))
	if EvidenceView.has_model(model) and EvidenceView.cached(model) == null:  # not printed here yet: take the photo now
		if await EvidenceView.photo(self, model) and _reader.visible and _reader.get_meta(&"d", {}) == d:
			for c: Node in _reader.get_children():
				c.queue_free()
			_reader.add_child(SheetRenderer.build_page(d))


## P33-04: the team's strikes, next to the clock they speed up.
func _strikes() -> String:
	var n := MiniGames.of(self).strikes if Session.state == Session.State.INVESTIGATION else 0
	return "\nSTRIKES  " + "✗".repeat(n) + "○".repeat(MiniGames.MAX_STRIKES - n) if n > 0 else ""


# --- per-frame + input ----------------------------------------------------------------------

func _process(_delta: float) -> void:
	if _turn_ms > 0 and Time.get_ticks_msec() > _turn_ms and (_team_page.visible or _results.visible):
		turn_page()
	if _timer_end_ms > 0:
		var left := maxi(0, _timer_end_ms - Time.get_ticks_msec()) / 1000
		var paused := _director().clock_paused
		if paused:
			left = int(_director().clock_left)
		elif Session.state == Session.State.INVESTIGATION:
			left = int(_director().time_left())
		_timer.text = "%s  %d:%02d%s%s" % [_timer_title, left / 60, left % 60, "  (PAUSED)" if paused else "", _strikes()]
		if Session.state == Session.State.BRIEFING and Time.get_ticks_msec() < _swap_end_ms:
			_timer.text += "\nSwap roles: look at a teammate, press [F] (%ds)" % ((_swap_end_ms - Time.get_ticks_msec()) / 1000)
	else:
		_timer.text = ""
	if Session.state == Session.State.INVESTIGATION and _paper_text != "" and not _clear:
		_timer.text += "\n" + _paper_text
	if _final_end_ms > 0:
		var secs := maxf(0.0, (_final_end_ms - Time.get_ticks_msec()) / 1000.0)
		_final_text.text = "FINAL ANSWER?\n%s is filing the accusation… %.1f" % [_final_text.get_meta("who", "The Lead"), secs]


func _unhandled_input(event: InputEvent) -> void:
	var d := _director()
	if event.is_action_pressed("case_file"):
		_case_file_key()
		get_viewport().set_input_as_handled()
		return
	if _folder.visible and Session.state == Session.State.INVESTIGATION and event.is_action_pressed("pause_menu"):
		close_folder()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("inspect"):
		var p := _local_player()
		var held: Sheet = null
		for n: Node in get_tree().get_nodes_in_group("sheets"):
			if (n as Sheet).holder_id == multiplayer.get_unique_id():
				held = n as Sheet
		if held or _reader.visible:
			toggle_reader(held)
			get_viewport().set_input_as_handled()
			return
	match Session.state:
		Session.State.LOBBY:
			if event.is_action_pressed("pause_menu") and _modal:
				close_folder()
				_wardrobe.close()
				_records.close()
				get_viewport().set_input_as_handled()
		Session.State.VOTE:
			if event.is_action_pressed("vote_yes"):
				d.request_vote.rpc_id(1, true)
			elif event.is_action_pressed("vote_no"):
				d.request_vote.rpc_id(1, false)
		Session.State.REVEAL:
			if event.is_action_pressed("skip"):
				d.request_skip.rpc_id(1)
		Session.State.BRIEFING:
			if event.is_action_pressed("swap_role"):
				var p := _local_player()
				var target := p.looked_at_player() if p else null
				if target:
					d.request_swap.rpc_id(1, target.peer_id)
				else:
					show_toast("Look at the teammate you want to swap roles with.")
		Session.State.RESULTS:
			if event.is_action_pressed("skip"):
				if is_instance_valid(_verdict):
					_verdict.skip()
				elif _at_the_end():
					d.request_continue.rpc_id(1)
					(_recap if _recap.visible else _results).call("set_hint", "Waiting for the rest of the agency…")
				else:
					turn_page()
			elif _team_page.visible and event is InputEventKey and event.is_pressed():
				var pick := (event as InputEventKey).physical_keycode - KEY_1
				if pick >= 0 and pick < 3:
					d.request_pose.rpc_id(1, pick)
