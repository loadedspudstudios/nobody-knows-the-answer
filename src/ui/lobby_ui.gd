extends CanvasLayer
## Phase 2 screens on top of the office: folder, vote banner, wardrobe, mugshot reveal,
## briefing side panel with role-swap window, investigation timer (stub), results newspaper, toasts.

var _root: Control
var _toast: Label
var _banner: PanelContainer
var _banner_text: Label
var _timer: Label
var _folder: PanelContainer
var _briefing: PanelContainer
var _briefing_text: Label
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
	UiKit.place(_timer, Vector2(0.5, 0), Vector2(-280, 44), Vector2(560, 80))
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_banner = UiKit.panel()
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.position = Vector2(-330, 90)
	_banner.custom_minimum_size = Vector2(660, 0)
	_banner.visible = false
	_root.add_child(_banner)
	_banner_text = UiKit.label("", 20, UiKit.INK, _banner)
	_banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_toast = UiKit.outlined("", 22, _root)
	UiKit.place(_toast, Vector2(0.5, 1), Vector2(-400, -120), Vector2(800, 60))
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_briefing = UiKit.panel()
	_briefing.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_briefing.offset_left = -390
	_briefing.offset_top = 90
	_briefing.offset_bottom = -60
	_briefing.offset_right = -16
	_briefing.visible = false
	_briefing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_briefing)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_briefing.add_child(scroll)
	_briefing_text = UiKit.label("", 15, UiKit.INK, scroll)
	_briefing_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_folder = UiKit.panel()
	_folder.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_folder.position = Vector2(-300, -220)
	_folder.custom_minimum_size = Vector2(600, 0)
	_folder.visible = false
	_root.add_child(_folder)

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


func _local_player() -> Player:
	return Player.find(get_tree(), multiplayer.get_unique_id())


func _set_modal(on: bool) -> void:
	_modal = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := _local_player()
	if p:
		p.input_enabled = not on


func show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.8)


# --- folder (P2-05) ------------------------------------------------------------------

func open_folder(s: Dictionary) -> void:
	if s.is_empty() or _modal:
		return
	_folder_case = s["id"]
	for c: Node in _folder.get_children():
		c.queue_free()
	var box := UiKit.vbox(_folder, 10)
	UiKit.label("CASE FILE #%s" % s["number"], 18, UiKit.INK, box)
	UiKit.label(str(s["title"]), 34, UiKit.INK, box)
	UiKit.label("%s   ·   %s   ·   about %d min" % [CaseLibrary.stars(int(s["difficulty"])), s["type"], int(s["est_minutes"])], 18, UiKit.INK, box)
	UiKit.label("Suspects: %d" % int(s["suspects"]), 18, UiKit.INK, box)
	if str(s["special"]) != "" and str(s["special"]) != "none":
		UiKit.label("Special condition: %s" % s["special"], 18, UiKit.INK, box)
	var buttons := UiKit.hbox(box, 12)
	# Rule of Three: Propose / Close (or just Close when locked).
	if _director().is_unlocked(s):
		UiKit.button("Propose to the team", _propose, buttons)
	else:
		UiKit.label("LOCKED: the agency needs %d reputation." % int(s["unlock"]), 18, Palette.COLORS["coral"], box)
	UiKit.button("Close", close_folder, buttons)
	_folder.visible = true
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

func _on_vote_started(info: Dictionary) -> void:
	_vote_info = info
	close_folder()
	_wardrobe.close()
	_timer_end_ms = Time.get_ticks_msec() + int(float(info["seconds"]) * 1000)
	_timer_title = "VOTE"
	_banner.visible = true


func _on_vote_updated(votes: Dictionary) -> void:
	if _vote_info.is_empty():
		return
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
	var b := _briefing_data
	var lines: PackedStringArray = [
		"CASE #%s: %s" % [b["number"], b["title"]], "",
		str(b["summary"]), "",
		"Victim: %s" % b["victim"], "Location: %s" % b["location"], "Time window: %s" % b["time_window"], "",
		"SUSPECTS",
	]
	for s: Dictionary in b["suspects"]:
		lines.append("• %s, %s" % [s["name"], s["occupation"]])
	lines.append("")
	lines.append("YOUR ROLE: %s" % Roles.display(_director().my_roles()))
	var team: PackedStringArray = []
	for id: int in _director().roles:
		if id != multiplayer.get_unique_id():
			team.append("%s: %s" % [Net.display_name(id), Roles.display(_director().roles[id])])
	lines.append("TEAM: " + "; ".join(team))
	_briefing_text.text = "\n".join(lines)


# --- investigation stub + results (P2-11) ----------------------------------------------------

func _on_investigation(seconds: float) -> void:
	_briefing.visible = false
	_timer_end_ms = Time.get_ticks_msec() + int(seconds * 1000)
	_timer_title = "CASE TIMER"
	show_toast("Investigation stub: the evidence tools arrive in Phase 3.")


func _on_results(r: Dictionary) -> void:
	last_result = r
	_timer_end_ms = 0
	_briefing.visible = false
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
	UiKit.label("THE TRUTH: It was %s. How: %s. Why: %s." % [sol["who"], sol["how"], sol["why"]], 22, UiKit.INK, box)
	UiKit.label(str(sol["explanation"]), 18, UiKit.INK, box)
	box.add_child(HSeparator.new())
	UiKit.label("Agents on the case: %s" % ", ".join(r["team"]), 18, UiKit.INK, box)
	UiKit.label("Score %d   ·   Reputation +%d (agency total %d)" % [int(r["score"]), int(r["rep"]), int(r["reputation"])], 20, UiKit.INK, box)
	_results_hint = UiKit.label("[Space] Back to the office", 18, UiKit.INK, box)
	_results.visible = true


func _on_lobby() -> void:
	_results.visible = false
	_briefing.visible = false
	_briefing_data = {}
	_timer_end_ms = 0
	_end_reveal()
	show_toast("Back at the office. Somebody fix the printer.")


# --- per-frame + input ----------------------------------------------------------------------

func _process(_delta: float) -> void:
	if _timer_end_ms > 0:
		var left := maxi(0, _timer_end_ms - Time.get_ticks_msec()) / 1000
		_timer.text = "%s  %d:%02d" % [_timer_title, left / 60, left % 60]
		if Session.state == Session.State.BRIEFING and Time.get_ticks_msec() < _swap_end_ms:
			_timer.text += "\nSwap roles: look at a teammate, press [F] (%ds)" % ((_swap_end_ms - Time.get_ticks_msec()) / 1000)
	else:
		_timer.text = ""


func _unhandled_input(event: InputEvent) -> void:
	var d := _director()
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
