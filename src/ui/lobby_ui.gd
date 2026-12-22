extends CanvasLayer
## Phase 2 screens on top of the office: folder, vote banner, wardrobe, mugshot reveal,
## briefing side panel with role-swap window, investigation timer (stub), results newspaper, toasts.

var _root: Control
var _toast: Label
var _banner: PanelContainer
var _banner_text: Label
var _timer: Label
var _folder: CaseFile  # P29-02: the folder in the lobby, and the open case file during a case (G)
var _briefing: CaseFile  # the same file, held at the side while everybody still walks around
var _results: PanelContainer
var _wardrobe: WardrobeUI
var _reveal: RevealSequence
var _modal: bool = false
var _folder_case: String = ""
var _vote_info: Dictionary = {}
var _timer_end_ms: int = 0
var _timer_title: String = ""
var _swap_end_ms: int = 0
var _briefing_data: Dictionary = {}
var _results_end_ms: int = 0
var _results_hint: Label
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

	_banner = UiKit.panel()
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.position = Vector2(-330, 90)
	_banner.custom_minimum_size = Vector2(660, 0)
	_banner.visible = false
	_root.add_child(_banner)
	_banner_text = UiKit.label("", 20, UiKit.INK, _banner)
	_banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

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

	_briefing = CaseFile.new()
	_briefing.visible = false
	_root.add_child(_briefing)
	UiKit.fit(_briefing, CaseFile.DESIGN, 0.78, Vector2(0.995, 0.97))
	_folder = CaseFile.new()
	_folder.visible = false
	_root.add_child(_folder)
	UiKit.fit(_folder, CaseFile.DESIGN, 0.94)
	_folder.closed.connect(close_folder)

	_results = UiKit.panel(UiKit.PAPER, UiKit.INK, 8)
	_results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_results.offset_left = 120
	_results.offset_right = -120
	_results.offset_top = 50
	_results.offset_bottom = -50
	_results.visible = false
	_root.add_child(_results)

	_wardrobe = WardrobeUI.new()
	_wardrobe.closed.connect(func() -> void: _set_modal(false))
	_root.add_child(_wardrobe)
	_reveal = RevealSequence.new()
	_root.add_child(_reveal)

	_final_banner = UiKit.panel(Color(0.85, 0.15, 0.15), Color.BLACK, 6)
	_final_banner.visible = false
	_final_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	above.add_child(_final_banner)
	UiKit.place(_final_banner, Vector2(0.5, 0.5), Vector2(-360, -200), Vector2(720, 120))
	_final_text = UiKit.outlined("", 40, _final_banner)
	_final_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_printer_label = UiKit.outlined("", 18, _root)
	UiKit.place(_printer_label, Vector2(1, 0), Vector2(-360, 44), Vector2(344, 30))
	_printer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_reader = UiKit.panel(PaperKit.PAPER, PaperKit.PAPER_EDGE, 2)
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


func show_toast(text: String) -> void:
	_toast.text = text
	get_tree().call_group("retro_screens", &"balloon", text)  # P29-03
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()  # an older toast's fade must not cut this one short
	_toast_tween = create_tween()
	_toast_tween.tween_interval(clampf(text.length() / 18.0, 3.0, 9.0))  # long phone tips stay readable
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.8)


# --- folder (P2-05) ------------------------------------------------------------------

func open_folder(s: Dictionary) -> void:
	if s.is_empty() or _modal:
		return
	_folder_case = s["id"]
	var open_to_us: bool = _director().is_unlocked(s)
	_folder.set_up("CASE #%s" % s["number"])
	var cover := _folder.add_page(str(s["title"]), "Case file #%s" % s["number"])
	var facts := UiKit.vbox(cover, 8)  # clear of the photo
	facts.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	facts.custom_minimum_size.x = 268
	PaperKit.write(CaseLibrary.stars(int(s["difficulty"])), 30, facts, false, Color(0.80, 0.55, 0.12))
	PaperKit.field("Type", str(s["type"]), facts, 22)
	PaperKit.field("Takes about", "%d minutes" % int(s["est_minutes"]), facts, 22)
	if str(s["special"]) != "" and str(s["special"]) != "none":
		PaperKit.field("Special condition", str(s["special"]), facts, 22)
	var sheet := cover.get_parent() as Control
	PaperKit.photo(sheet, Vector2(316, 152), Vector2(158, 176), 4.0, null, "photo", "the scene")
	PaperKit.tape(sheet, Vector2(352, 142), 84, -4)
	if not open_to_us:
		PaperKit.stamp(sheet, Vector2(130, 430), "LOCKED", -9)
		PaperKit.write("The agency needs %d reputation for this one." % int(s["unlock"]), 20, cover, false, PaperKit.STAMP_RED).custom_minimum_size.x = 250
	var people := _folder.add_page("Persons of interest", "Case file #%s" % s["number"])
	var row := Control.new()
	row.custom_minimum_size = Vector2(430, 230)
	people.add_child(row)
	var n := mini(3, int(s["suspects"]))
	for i: int in n:
		PaperKit.photo(row, Vector2(4 + i * 142, 22 + (i % 2) * 14), Vector2(132, 164), [-3.0, 2.0, -1.5][i], null, "mugshot", "No. %d" % (i + 1))
		PaperKit.tape(row, Vector2(36 + i * 142, 12 + (i % 2) * 14), 66, [4, -5, 3][i])
	PaperKit.write("%d suspects. Names are handed out when the team takes the case." % int(s["suspects"]), 24, people)
	# Rule of Three: Propose / Close (or just Close when locked).
	if open_to_us:
		_folder.add_action("Propose to the team", _propose)
	_folder.add_action("Close", close_folder, false)
	_folder.show_page(0)
	_open_file()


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


# --- vote (P2-06) ------------------------------------------------------------------------

var _last_votes: Dictionary = {}


func _on_vote_started(info: Dictionary) -> void:
	_vote_info = info
	_last_votes = {}
	Sfx.play_ui(get_tree(), "ding", -6.0)
	close_folder()
	_close_resume()
	_wardrobe.close()
	_timer_end_ms = Time.get_ticks_msec() + int(float(info["seconds"]) * 1000)
	_timer_title = "VOTE"
	_banner.visible = true


func _on_vote_updated(votes: Dictionary) -> void:
	if _vote_info.is_empty():
		return
	for id: int in votes:  # P6-08: a blip for each fresh vote
		if votes[id] != null and _last_votes.get(id) == null:
			Sfx.play_ui(get_tree(), "vote_yes" if votes[id] == true else "vote_no", -6.0)
	_last_votes = votes.duplicate()
	var s: Dictionary = _vote_info["summary"]
	var marks: PackedStringArray = []
	for id: int in votes:
		var v: Variant = votes[id]
		marks.append("%s %s" % [Net.display_name(id), "✔" if v == true else ("✘" if v == false else "…")])
	var mine: Variant = votes.get(multiplayer.get_unique_id(), true)
	_banner_text.text = "%s proposes Case #%s: %s %s\n%s\n%s" % [
		_vote_info["proposer_name"], s["number"], s["title"], CaseLibrary.stars(int(s["difficulty"])),
		"   ".join(marks), "[Y] Take the case     [N] Not today" if mine == null else "Waiting for the others…"]


func _on_vote_ended(text: String) -> void:
	_vote_info = {}
	_banner.visible = false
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
	var over := "Case file #%s" % b["number"]
	f.set_up("CASE #%s" % b["number"])
	var p1 := f.add_page(str(b["title"]), over)
	PaperKit.write(str(b["summary"]), 17, p1, true).custom_minimum_size.x = 430
	PaperKit.make(PaperKit.Bit.RULE, p1, Vector2.ZERO, Vector2(434, 4))
	PaperKit.field("Victim", str(b["victim"]), p1, 18)
	PaperKit.field("Location", str(b["location"]), p1, 18)
	PaperKit.field("Time window", str(b["time_window"]), p1, 18)
	var p2 := f.add_page("Suspects", over)
	var i := 0
	for s: Dictionary in b["suspects"]:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(434, 132)
		p2.add_child(slot)
		PaperKit.photo(slot, Vector2(4, 4), Vector2(104, 122), [-3.0, 2.5, -1.5][i % 3], null, "mugshot")
		PaperKit.tape(slot, Vector2(28, -4), 56, [5, -6, 3][i % 3])
		var words := UiKit.vbox(slot, -1)
		words.position = Vector2(126, 6)
		words.size = Vector2(304, 122)
		words.custom_minimum_size.x = 304
		PaperKit.write(str(s["name"]), 26, words)
		PaperKit.write(str(s["occupation"]), 16, words, true)
		PaperKit.write(str(s["look"]), 17, words, false, PaperKit.FAINT.darkened(0.25))
		i += 1
	var p3 := f.add_page("On the case", over)
	PaperKit.field("Your job", Roles.display(_director().my_roles()), p3, 22)
	for id: int in _director().roles:
		if id != multiplayer.get_unique_id():
			PaperKit.field(Net.display_name(id), Roles.display(_director().roles[id]), p3, 18)
	PaperKit.make(PaperKit.Bit.RULE, p3, Vector2.ZERO, Vector2(434, 4))
	if b.has("mood"):  # P19-02
		PaperKit.field("Today's Supervisor", "%s. %s" % [b["mood"]["name"], b["mood"]["blurb"]], p3, 18)
	PaperKit.write("One accusation. Who, How and Why must all be right.", 20, p3)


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
	show_toast("Go to your station and press E. The briefing cards are on the island, and [G] opens the case file.")


func _on_clock(left: float) -> void:
	## P16: rejoining, pausing or resuming a case sets the clock without the "go to your station" send-off.
	_briefing.visible = false
	_timer_end_ms = Time.get_ticks_msec() + int(left * 1000)
	_timer_title = "CASE TIMER"
	_refresh_paper_hud()


# --- P16-04: "Resume case 004 (11:20 left)" ------------------------------------------------------

var _resume: PanelContainer


func _on_resume_offer(info: Dictionary) -> void:
	_resume = UiKit.panel()
	_root.add_child(_resume)
	UiKit.place(_resume, Vector2(0.5, 0.5), Vector2(-320, -150), Vector2(640, 0))
	var box := UiKit.vbox(_resume, 12)
	box.custom_minimum_size = Vector2(600, 0)
	UiKit.label("UNFINISHED BUSINESS", 18, UiKit.INK, box)
	UiKit.label("Case #%s: %s" % [info["number"], info["title"]], 30, UiKit.INK, box)
	var team: Array = info["team"]
	UiKit.label("The office went dark with %s on the clock.%s" % [ResumeStore.clock(info["left"]),
		"" if team.is_empty() else " The clock waits until %s %s back." % [" and ".join(team), "is" if team.size() == 1 else "are"]], 18, UiKit.INK, box)
	var row := UiKit.hbox(box, 12)
	UiKit.button("Resume case %s (%s left)" % [info["number"], ResumeStore.clock(info["left"])], func() -> void:
		_close_resume()
		_director().host_resume(), row)
	UiKit.button("Shred it", func() -> void:
		_close_resume()
		_director().host_shred_resume(), row)
	_set_modal(true)


func _close_resume() -> void:
	if _resume:
		_resume.queue_free()
		_resume = null
		_set_modal(false)


func _on_results(r: Dictionary) -> void:
	last_result = r
	Sfx.play_ui(get_tree(), "solved" if r["solved"] else "failed", -2.0)
	_timer_end_ms = 0
	_briefing.visible = false
	close_folder()
	for c: Node in _results.get_children():
		c.queue_free()
	var box := UiKit.vbox(_results, 10)
	var mast := UiKit.label("THE DAILY CLUE", 30, UiKit.INK, box)
	mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(HSeparator.new())
	var headline := "AGENCY CRACKS CASE #%s!" % r["number"] if r["solved"] else "AGENCY BAFFLED BY %s" % str(r["title"]).to_upper()
	var h := UiKit.label(headline, 46, UiKit.INK, box)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.label(str(r["reason"]), 20, UiKit.INK, box)
	var sol: Dictionary = r["solution"]
	var correct: Dictionary = r.get("correct", {})
	var chosen: Dictionary = r.get("chosen", {})
	if not chosen.is_empty():
		for field: String in ["who", "how", "why"]:
			var ok: bool = correct.get(field, false)
			UiKit.label("%s  %s: you said \"%s\"" % ["✔" if ok else "✘", field.to_upper(), chosen[field]], 20, Color(0.15, 0.5, 0.2) if ok else Color(0.7, 0.15, 0.15), box)
	UiKit.label("THE TRUTH: It was %s. How: %s. Why: %s." % [sol["who"], sol["how"], sol["why"]], 22, UiKit.INK, box)
	UiKit.label(str(sol["explanation"]), 18, UiKit.INK, box)
	box.add_child(HSeparator.new())
	UiKit.label("Agents on the case: %s" % ", ".join(r["team"]), 18, UiKit.INK, box)
	var parts: Dictionary = r.get("parts", {})
	var row := UiKit.hbox(box, 16)
	var col := UiKit.vbox(row, 6)
	col.custom_minimum_size = Vector2(560, 0)  # autowrap labels in a VBox inside an HBox need a width
	if not parts.is_empty():
		UiKit.label("Solved %d + Board links %d + Time %d + Paper left %d = %d / 100" % [parts["solved"], parts["links"], parts["time"], parts["paper"], parts["total"]], 16, UiKit.INK, col)
		UiKit.label("Key links on the board: %d of %d found" % [int(parts.get("key_found", 0)), int(parts.get("key_total", 3))], 16, UiKit.INK, col)
	# P4-10: the finished board, as the case display.
	var board := get_tree().current_scene.get_node_or_null("InvestigationBoard") as InvestigationBoard
	if board:
		var shot := TextureRect.new()
		shot.custom_minimum_size = Vector2(440, 97)
		shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(shot)
		_fill_snapshot(board, shot)
	UiKit.label("Score %d   ·   Reputation +%d (agency total %d)%s" % [int(r["score"]), int(r["rep"]), int(r["reputation"]), "   ·   GOLD BADGE!" if r.get("gold", false) else ""], 18, UiKit.INK, col)
	_results_hint = UiKit.label("[Space] Back to the office", 18, UiKit.INK, box)
	_results.visible = true
	_results.pivot_offset = _results.size / 2
	_results.rotation = -TAU * 1.5
	_results.scale = Vector2.ONE * 0.05
	var tw := create_tween().set_parallel()
	tw.tween_property(_results, "rotation", 0.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_results, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _fill_snapshot(board: InvestigationBoard, shot: TextureRect) -> void:
	var tex := await board.take_snapshot()
	if tex and is_instance_valid(shot):
		shot.texture = tex
	elif is_instance_valid(shot):
		shot.queue_free()


func _on_lobby() -> void:
	close_folder()
	_results.visible = false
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
		parts.append("%s %d/%d" % [Roles.NAMES[r].split(" ")[0], int(inv.paper.get(r, 0)), Roles.PAPER_PER_ROLE])
	_paper_text = "Paper: " + ", ".join(parts)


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
	_reader.add_child(SheetRenderer.build_page(d))
	_reader.visible = true
	var model := str(d.get("model", ""))
	if EvidenceView.has_model(model) and EvidenceView.cached(model) == null:  # not printed here yet: take the photo now
		if await EvidenceView.photo(self, model) and _reader.visible and _reader.get_meta(&"d", {}) == d:
			for c: Node in _reader.get_children():
				c.queue_free()
			_reader.add_child(SheetRenderer.build_page(d))


# --- per-frame + input ----------------------------------------------------------------------

func _process(_delta: float) -> void:
	if _timer_end_ms > 0:
		var left := maxi(0, _timer_end_ms - Time.get_ticks_msec()) / 1000
		var paused := _director().clock_paused
		if paused:
			left = int(_director().clock_left)
		_timer.text = "%s  %d:%02d%s" % [_timer_title, left / 60, left % 60, "  (PAUSED)" if paused else ""]
		if Session.state == Session.State.BRIEFING and Time.get_ticks_msec() < _swap_end_ms:
			_timer.text += "\nSwap roles: look at a teammate, press [F] (%ds)" % ((_swap_end_ms - Time.get_ticks_msec()) / 1000)
	else:
		_timer.text = ""
	if Session.state == Session.State.INVESTIGATION and _paper_text != "":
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
				d.request_continue.rpc_id(1)
				if _results_hint:
					_results_hint.text = "Waiting for the rest of the agency…"
