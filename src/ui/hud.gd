extends CanvasLayer
## Office HUD: crosshair, interaction prompt, roster, session state, pause menu.

var _prompt: Label
var _roster: VBoxContainer
var _state: Label
const KEYS: String = "E interact · LMB throw · Q place/drop · Tab ping · C quick call · B emote · Enter chat · M mute · Esc menu and all keys"

var _hint: Label
var _cross: Control
var _status: Label  # P5: fire drill countdown, caffeine, ghost cooldowns
var _pause: PanelContainer
var _people: PeoplePanel  # P16-05, P17-03
var _shade: ColorRect
var _menu_box: VBoxContainer
var _settings: SettingsPanel  # P17-01
var _bound_player: Player = null


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var cross := ColorRect.new()
	cross.color = Color(1, 1, 1, 0.8)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross)
	_cross = cross
	UiKit.place(cross, Vector2(0.5, 0.5), Vector2(-3, -3), Vector2(6, 6))

	_prompt = _make_label(root, 26, Control.PRESET_CENTER)
	UiKit.place(_prompt, Vector2(0.5, 0.5), Vector2(-300, 40), Vector2(600, 40))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Look.pill(_prompt)

	_roster = UiKit.vbox(root, 0)
	_roster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(_roster, Vector2(0, 0), Vector2(16, 12), Vector2(300, 140))
	_state = _make_label(root, 20, Control.PRESET_TOP_RIGHT)
	UiKit.place(_state, Vector2(1, 0), Vector2(-280, 12), Vector2(264, 30))
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint = _make_label(root, 18, Control.PRESET_BOTTOM_LEFT)
	UiKit.place(_hint, Vector2(0, 1), Vector2(16, -36), Vector2(1200, 24))
	_hint.text = KEYS
	_hint.modulate = Color(1, 1, 1, 0.7)

	_status = _make_label(root, 22, Control.PRESET_CENTER_TOP)
	UiKit.place(_status, Vector2(0.5, 0), Vector2(-420, 138), Vector2(840, 90))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_build_pause(root)
	Net.roster_changed.connect(_refresh_roster)
	var voice := get_parent().get_node_or_null("Voice") as VoiceChat
	if voice:
		voice.talking_changed.connect(func(_id: int, _t: bool) -> void: _refresh_roster())
		voice.status_changed.connect(_refresh_roster)
	Settings.changed.connect(func(key: String) -> void:
		if key == "people":
			_refresh_roster())
	Session.state_changed.connect(func(_n: Session.State, _o: Session.State) -> void: _refresh_state())
	_refresh_roster()
	_refresh_state()
	_watch_manual.call_deferred()


## P33: only whoever has the manual is told how to open it.
func _watch_manual() -> void:
	var games := MiniGames.of(self) if get_tree().current_scene else null
	if games:
		games.manual_changed.connect(func() -> void: _hint.text = KEYS if games.manual.is_empty() else "T manual · G case folder · " + KEYS)


## P29-13: at the board the HUD keeps only who is here.
func clear_view(on: bool) -> void:
	for c: Control in [_hint, _state, _cross]:
		c.visible = not on
	# News from the office goes on the board's bottom frame, clear of everything pinned.
	UiKit.place(_status, Vector2(0.5, 0.92) if on else Vector2(0.5, 0), Vector2(-420, -34) if on else Vector2(-420, 138), Vector2(840, 30 if on else 90))


func _make_label(parent: Control, size: int, preset: Control.LayoutPreset) -> Label:
	var l := Label.new()
	l.set_anchors_and_offsets_preset(preset)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_font_override("font", Fonts.bold() if size >= 24 else Fonts.hand())
	l.add_theme_color_override("font_outline_color", Look.INK)
	l.add_theme_constant_override("outline_size", 7)
	parent.add_child(l)
	return l


func _process(_delta: float) -> void:
	if _bound_player == null or not is_instance_valid(_bound_player):
		for n: Node in get_tree().get_nodes_in_group("players"):
			var p := n as Player
			if p.is_local():
				_bound_player = p
				p.prompt_changed.connect(set_prompt)
				break


	_refresh_status()


func _refresh_status() -> void:
	var dist := get_parent().get_node_or_null("Distractions") as Distractions
	if dist == null or not multiplayer.has_multiplayer_peer():
		return
	var me := multiplayer.get_unique_id()
	var now := Time.get_ticks_msec()
	var lines: PackedStringArray = _connection_lines()
	if dist.drill_until_ms > now:
		lines.append("🔥 FIRE DRILL! Get to the assembly point by the EXIT: %ds" % ceili((dist.drill_until_ms - now) / 1000.0))
	elif dist.lock_until_ms > now:
		lines.append("Stations locked for the drill: %ds" % ceili((dist.lock_until_ms - now) / 1000.0))
	if dist.jammed:
		lines.append("Printer JAMMED: mash [E] at the printer (%d%%)" % int(dist.jam_progress * 100))
	lines.append_array(_office_life_lines(me, now))
	if dist.is_caffeinated(me):
		var left := (int(dist.caffeinated[me]) - now) / 1000
		lines.append("☕ Caffeinated %d:%02d" % [left / 60, left % 60])
	if _bound_player and is_instance_valid(_bound_player) and _bound_player.ghost:
		var cds: PackedStringArray = []
		for a: Array in [["possess", "E"], ["rattle", "R"], ["flicker", "F"]]:
			var cd := dist.my_ghost_cooldown(a[0])
			cds.append("%s [%s] %s" % [String(a[0]).capitalize(), a[1], "ready" if cd <= 0.0 else "%ds" % ceili(cd)])
		lines.append("👻 OFFICE GHOST · " + " · ".join(cds))
	_status.text = "\n".join(lines)


## Phase 19: what the Supervisor wants, what broke, and what's waiting at the front desk.
func _office_life_lines(me: int, now: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	var d := get_parent().get_node("Director") as Director
	var calls := get_parent().get_node_or_null("SupervisorCalls") as SupervisorCalls
	var trouble := get_parent().get_node_or_null("Interruptions") as Interruptions
	var staff := get_parent().get_node_or_null("OfficeStaff") as OfficeStaff
	if calls == null or trouble == null or staff == null or Session.state != Session.State.INVESTIGATION:
		return lines
	var mine: Array = d.roles.get(me, [])
	if trouble.power_out():
		lines.append("🔦 POWER CUT. Back on in %ds" % ceili((trouble.power_until_ms - now) / 1000.0))
	var chase := get_parent().get_node_or_null("CatChase") as CatChase
	if chase and chase.active:
		lines.append("🐈 The cat is after the mouse! Grab the cat with [E], or hold on to your papers")
	if calls.call_kind != "":
		var left := maxi(0, ceili((calls.call_until_ms - now) / 1000.0))
		if calls.may_answer(me):
			lines.append("📢 The Supervisor wants %s. Intercom on the island: %ds" % ["a STATUS UPDATE" if calls.call_kind == "status" else "a word with you", left])
		else:
			lines.append("📢 The Supervisor is waiting for %s: %ds" % ["the Lead" if calls.call_kind == "status" else Net.display_name(calls.call_target), left])
	if calls.form_target != 0:
		lines.append("📝 Your printing is on hold. Fill in the form at the front desk" if calls.form_target == me else "📝 %s has a form to fill in at the front desk" % Net.display_name(calls.form_target))
	for role: String in trouble.crashed:
		var p := trouble.reboot_progress()
		if trouble.my_reboot.get("role", "") == role and p >= 0.0:
			lines.append("Rebooting %s: %d%% (keep holding [E])" % [Roles.STATIONS[role], int(p * 100)])
		else:
			lines.append("💻 %s has CRASHED. Hold [E] there%s" % [Roles.STATIONS[role], ", or fetch IT" if role in mine else ""])
	if trouble.parcel_role in mine:
		lines.append("📦 There's a parcel on your desk. Move it")
	if staff.visitor_role in mine:
		lines.append("✉ A sealed envelope is waiting for you at the front desk")
	return lines


func _connection_lines() -> PackedStringArray:
	## P16: who we're waiting for, the paused clock, and why a late joiner is standing around.
	var lines: PackedStringArray = []
	var d := get_parent().get_node_or_null("Director") as Director
	if d == null:
		return lines
	var comms := get_parent().get_node_or_null("Comms") as Comms
	var deaf: Array = comms.flags.get(multiplayer.get_unique_id(), []) if comms else []
	if not deaf.is_empty():
		lines.append("🔇 %s can't hear you. Test your mic: Esc > Settings > Voice, or use Enter to type." % " and ".join(deaf.map(func(p: int) -> String: return Net.display_name(p))))
	if d.wait_note != "":
		lines.append("⏳ " + d.wait_note)
	for id: int in d.waiting_for():
		lines.append("📡 %s lost connection. Desk held %s" % [Net.display_name(id), ResumeStore.clock(ceilf(Net.away_left(id)))])
	if d.clock_paused:
		var left := (d.pause_until_ms - Time.get_ticks_msec()) / 1000.0
		lines.append("⏸ Case clock paused%s%s" % [" (%s)" % ResumeStore.clock(maxf(0.0, left)) if d.pause_until_ms > 0 else "", "   [P] start it" if Net.is_host() else ""])
	elif d.can_pause():
		lines.append("[P] Pause the case clock (once per case)")
	if Net.is_host():
		for id: int in Net.away:
			if d.can_hand_over(id):
				lines.append("[Esc] Hand %s's role to someone" % Net.display_name(id))
	return lines


func set_prompt(text: String) -> void:
	_prompt.text = text
	Look.hug(_prompt, Vector2(0.5, 0.5), 40.0)


func _refresh_roster() -> void:
	for c: Node in _roster.get_children():
		_roster.remove_child(c)
		c.queue_free()
	_roster_line("THE NOBODY AGENCY (%d/%d)" % [Net.players.size(), Net.max_players if Net.is_host() else Net.MAX_PLAYERS])
	var voice := get_parent().get_node_or_null("Voice") as VoiceChat
	var comms := get_parent().get_node_or_null("Comms") as Comms
	var ids: Array = Net.players.keys()
	ids.sort()
	for id: int in ids:
		var muted := Settings.person_muted(str(Net.players[id].get("tag", "")))
		var icon := "unheard" if comms and comms.flags.has(id) else ("talk" if voice and voice.is_talking(id) else "")
		_roster_line("• %s%s%s" % [Net.players[id]["name"], " (host)" if id == 1 else "", "  (muted)" if muted else ""], icon)
	for id: int in Net.away:
		_roster_line("• %s  (offline)" % Net.display_name(id))
	if voice and voice.available:
		_roster_line(voice.status_text())


func _roster_line(text: String, icon: String = "") -> void:
	var row := UiKit.hbox(_roster, 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _make_label(row, 20, Control.PRESET_TOP_LEFT)
	l.text = text
	if icon != "":
		var t := TextureRect.new()
		t.texture = Icons.texture(icon)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(26, 26)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(t)


func _refresh_state() -> void:
	_state.text = "OFFICE: %s" % Session.state_name(Session.state)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_menu"):
		if _settings.visible:
			_settings.close()
		else:
			_set_paused(not _pause.visible)
	elif event.is_action_pressed("pause_clock") and Net.is_host():
		(get_parent().get_node("Director") as Director).host_toggle_pause()


func is_paused() -> bool:
	return _shade.visible


func _set_paused(on: bool) -> void:
	_shade.visible = on
	_settings.visible = false
	_show_menu(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	if _bound_player:
		_bound_player.input_enabled = not on


func _show_menu(on: bool, leaving: bool = false) -> void:
	_pause.visible = on
	_people.visible = on
	for c: Node in _menu_box.get_children():
		_menu_box.remove_child(c)
		c.queue_free()
	# Rule of Three, twice: the ways out sit one step down, so nobody leaves by a slip of the mouse.
	var specs: Array = [["Resume", _set_paused.bind(false)], ["Settings", _open_settings], ["Leave...", _show_menu.bind(true, true)]]
	if leaving:
		specs = [["Back to the main menu", Net.leave], ["Quit game", _quit], ["Never mind", _show_menu.bind(true)]]
	for spec: Array in specs:
		var b := UiKit.button(spec[0], spec[1], _menu_box)
		b.custom_minimum_size = Vector2(240, 58)
		b.add_theme_font_size_override("font_size", 28)


func _open_settings() -> void:
	_pause.visible = false
	_people.visible = false
	_settings.visible = true


func _quit() -> void:
	if Net.is_host():
		(get_parent().get_node("Director") as Director).save_snapshot()  # P16-04
	get_tree().quit()


func _build_pause(root: Control) -> void:
	var over := CanvasLayer.new()  # above the leads card, toasts and station screens
	over.layer = 20
	add_child(over)
	_shade = ColorRect.new()
	_shade.color = Color(0.10, 0.06, 0.04, 0.55)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	over.add_child(_shade)
	root = _shade
	_people = PeoplePanel.new()
	_people.visible = false
	root.add_child(_people)
	UiKit.place(_people, Vector2(0.5, 0.5), Vector2(-140, -330), Vector2(600, 0))
	_pause = PanelContainer.new()
	_pause.theme = PaperKit.theme()
	_pause.add_theme_stylebox_override("panel", PaperKit.card_box())
	_pause.visible = false
	root.add_child(_pause)
	UiKit.place(_pause, Vector2(0.5, 0.5), Vector2(-460, -120), Vector2(290, 180))
	_menu_box = UiKit.vbox(_pause, 10)
	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.closed.connect(func() -> void: _show_menu(true))
	root.add_child(_settings)
	UiKit.place(_settings, Vector2(0.5, 0.5), Vector2(-340, -330), Vector2(680, 0))
