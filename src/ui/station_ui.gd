extends CanvasLayer
## P3-02..P3-06: the workstation screen. Three tool tabs (Rule of Three), an item list, a document
## viewer and a Print button that spends the role's paper. Everything shown here is this player's
## private evidence; it never goes anywhere unless they print it or read it aloud.

var role: String = ""
var _panel: PanelContainer
var _tabs: HBoxContainer
var _list: VBoxContainer
var _viewer: VBoxContainer
var _paper: Label
var _tool: String = ""
var _item: Dictionary = {}
var _search: String = ""
var _zoom: int = 0
var _picks: Dictionary = {}
var _hold_btn: Button
var _lab_label: Label


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _ready() -> void:
	_panel = UiKit.panel(Color(0.93, 0.94, 0.92))
	_panel.visible = false
	add_child(_panel)
	UiKit.place(_panel, Vector2(0.5, 0.5), Vector2(-560, -320), Vector2(1120, 640))
	var inv := _inv()
	inv.paper_changed.connect(_refresh_paper)
	inv.evidence_changed.connect(func() -> void:
		_picks = {}
		if _panel.visible:
			_show_tool(_tool))
	inv.compare_result.connect(func(_e: String, _i: int, _m: bool) -> void: _refresh_viewer())
	inv.lab_changed.connect(func(_e: String) -> void: _refresh_viewer())
	inv.accusation_options_changed.connect(func() -> void: if _tool == "accusation": _refresh_viewer())
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func is_open() -> bool:
	return _panel.visible


func open(r: String) -> void:
	role = r
	for c: Node in _panel.get_children():
		c.queue_free()
	var root := UiKit.vbox(_panel, 10)
	var head := UiKit.hbox(root, 16)
	UiKit.label("%s · %s" % [Roles.NAMES[role].to_upper(), Roles.STATIONS[role]], 26, UiKit.INK, head)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_paper = UiKit.label("", 20, UiKit.INK, head)
	UiKit.button("Close [Esc]", close, head).custom_minimum_size = Vector2(150, 40)
	_tabs = UiKit.hbox(root, 8)
	for t: Array in Roles.TOOLS[role]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(240, 40)
		b.pressed.connect(_show_tool.bind(t[0]))
		b.set_meta("tool", t[0])
		_tabs.add_child(b)
	var body := UiKit.hbox(root, 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(320, 500)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(list_scroll)
	_list = UiKit.vbox(list_scroll, 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var view_scroll := ScrollContainer.new()
	view_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view_scroll.custom_minimum_size = Vector2(0, 500)
	view_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(view_scroll)
	_viewer = UiKit.vbox(view_scroll, 10)
	_viewer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.visible = true
	_set_modal(true)
	_refresh_paper()
	_show_tool(Roles.TOOLS[role][0][0])


func close() -> void:
	if not _panel.visible:
		return
	_release_hold()
	_panel.visible = false
	_set_modal(false)


func _set_modal(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = not on


func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible and event.is_action_pressed("pause_menu"):
		close()
		get_viewport().set_input_as_handled()


func _refresh_paper() -> void:
	if _paper == null or role == "":
		return
	var left := int(_inv().paper.get(role, 0))
	_paper.text = "Paper %s%s %d/%d" % ["▮".repeat(left), "▯".repeat(maxi(0, Roles.PAPER_PER_ROLE - left)), left, Roles.PAPER_PER_ROLE]


func _items(tool: String) -> Array:
	return _inv().evidence.filter(func(e: Dictionary) -> bool: return e["tool"] == tool)


func _show_tool(tool: String) -> void:
	_tool = tool
	_item = {}
	_search = ""
	_zoom = 0
	for b: Node in _tabs.get_children():
		(b as Button).button_pressed = b.get_meta("tool") == tool
	for c: Node in _list.get_children():
		c.queue_free()
	if tool == "theory" or tool == "accusation":
		UiKit.label("Pick one answer in each row, then hold the button. Everyone sees FINAL ANSWER? while you hold." if tool == "accusation" else "Write a theory. Theory cards print free.", 16, UiKit.INK, _list)
	else:
		var items := _items(tool)
		if items.is_empty():
			UiKit.label("Nothing in this tool for this case.", 16, UiKit.INK, _list)
		for e: Dictionary in items:
			var b := Button.new()
			b.text = e["title"]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.custom_minimum_size = Vector2(300, 38)
			b.pressed.connect(func() -> void:
				_item = e
				_refresh_viewer())
			_list.add_child(b)
		if not items.is_empty():
			_item = items[0]
	_refresh_viewer()


func _clear_viewer() -> void:
	for c: Node in _viewer.get_children():
		c.queue_free()
	_hold_btn = null
	_lab_label = null


func _refresh_viewer() -> void:
	if _viewer == null:
		return
	_clear_viewer()
	match _tool:
		"theory":
			_view_theory()
			return
		"accusation":
			_view_accusation()
			return
	if _item.is_empty():
		return
	# Pick up the latest copy (lab results update the body).
	for e: Dictionary in _inv().evidence:
		if e["id"] == _item["id"]:
			_item = e
	UiKit.label(str(_item["title"]), 26, UiKit.INK, _viewer)
	if _item.has("timestamp"):
		UiKit.label("Time: %s" % _item["timestamp"], 16, Color(0.6, 0.2, 0.2), _viewer)
	if _tool in ["comms_logs", "money_records", "access_logs"]:
		_search_box()
	if _tool in ["evidence_exam", "scene_photos", "location_map", "print_compare"]:
		_photo_box()
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.add_theme_color_override("default_color", UiKit.INK)
	text.add_theme_font_size_override("normal_font_size", [18, 24, 30][_zoom])
	text.text = _highlight(str(_item["body"]), _search)
	text.custom_minimum_size = Vector2(700, 0)
	_viewer.add_child(text)
	match _tool:
		"print_compare":
			_compare_row()
		"lab_request":
			_lab_row()
	var row := UiKit.hbox(_viewer, 10)
	var printable: bool = _item["kind"] != "lab" or _inv().labs.get(_item["id"], {}).get("state", "") == "done"
	var b := UiKit.button("Print finding (1 sheet)", func() -> void: _inv().request_print.rpc_id(1, str(_item["id"])), row)
	b.disabled = not printable or int(_inv().paper.get(role, 0)) <= 0


func _highlight(body: String, term: String) -> String:
	var safe := body.replace("[", "[lb]")
	if term.strip_edges().length() < 2:
		return safe
	var out := ""
	var lower := safe.to_lower()
	var t := term.to_lower()
	var i := 0
	while true:
		var j := lower.find(t, i)
		if j < 0:
			out += safe.substr(i)
			break
		out += safe.substr(i, j - i) + "[bgcolor=#f5d76e]" + safe.substr(j, t.length()) + "[/bgcolor]"
		i = j + t.length()
	return out


func _search_box() -> void:
	var row := UiKit.hbox(_viewer, 8)
	UiKit.label("Search:", 16, UiKit.INK, row)
	var edit := LineEdit.new()
	edit.text = _search
	edit.placeholder_text = "badge number, time, name…"
	edit.custom_minimum_size = Vector2(320, 36)
	edit.text_submitted.connect(func(t: String) -> void:
		_search = t
		_refresh_viewer())
	row.add_child(edit)
	UiKit.button("Highlight", func() -> void:
		_search = edit.text
		_refresh_viewer(), row).custom_minimum_size = Vector2(120, 36)


func _photo_box() -> void:
	var photo := ColorRect.new()
	photo.color = Color(0.78, 0.82, 0.86)
	photo.custom_minimum_size = Vector2(0, 90 + 60 * _zoom)
	_viewer.add_child(photo)
	var cap := UiKit.label("[ %s ]  zoom %dx" % [str(_item["kind"]).to_upper(), _zoom + 1], 18, Color(0.3, 0.3, 0.35), photo)
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	cap.position = Vector2(12, 12)
	var row := UiKit.hbox(_viewer, 8)
	for z: int in 3:
		var b := Button.new()
		b.text = "Zoom %dx" % (z + 1)
		b.toggle_mode = true
		b.button_pressed = z == _zoom
		b.custom_minimum_size = Vector2(110, 34)
		b.pressed.connect(func() -> void:
			_zoom = z
			_refresh_viewer())
		row.add_child(b)


func _compare_row() -> void:
	UiKit.label("Compare against the suspect print cards:", 16, UiKit.INK, _viewer)
	var row := UiKit.hbox(_viewer, 8)
	var results: Dictionary = _inv().compares.get(_item["id"], {})
	for i: int in _inv().suspects.size():
		var b := Button.new()
		var name: String = _inv().suspects[i]
		if results.has(i):
			b.text = "%s: %s" % [name, "MATCH!" if results[i] else "no match"]
		else:
			b.text = "Card: %s" % name
		b.custom_minimum_size = Vector2(220, 40)
		var eid: String = _item["id"]
		b.pressed.connect(func() -> void: _inv().request_compare.rpc_id(1, eid, i))
		row.add_child(b)


func _lab_row() -> void:
	var st: Dictionary = _inv().labs.get(_item["id"], {})
	var state: String = st.get("state", "idle")
	_lab_label = UiKit.label("", 18, Color(0.2, 0.4, 0.3), _viewer)
	if state == "idle":
		var eid: String = _item["id"]
		UiKit.button("Send sample to the lab", func() -> void: _inv().request_lab.rpc_id(1, eid), _viewer)
	elif state == "running":
		_lab_label.text = "At the lab…"
	else:
		_lab_label.text = "Result is back. A copy printed automatically (free)."


func _process(_delta: float) -> void:
	if _lab_label and is_instance_valid(_lab_label) and not _item.is_empty():
		var st: Dictionary = _inv().labs.get(_item.get("id", ""), {})
		if st.get("state", "") == "running":
			_lab_label.text = "At the lab… %ds (the result prints automatically)" % maxi(0, (int(st["until_ms"]) - Time.get_ticks_msec()) / 1000)


# --- Lead: theory cards + accusation ----------------------------------------------------

func _view_theory() -> void:
	UiKit.label("Theory card", 26, UiKit.INK, _viewer)
	var edit := TextEdit.new()
	edit.custom_minimum_size = Vector2(700, 160)
	edit.placeholder_text = "e.g. Marty came back at 23:10 with the dolly."
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_viewer.add_child(edit)
	UiKit.label("Up to %d characters. Pin it on the board and argue about it." % Investigation.MAX_THEORY_CHARS, 14, UiKit.INK, _viewer)
	UiKit.button("Print theory card (free)", func() -> void:
		if edit.text.strip_edges() != "":
			_inv().request_theory.rpc_id(1, edit.text.left(Investigation.MAX_THEORY_CHARS))
			edit.text = "", _viewer)


func _view_accusation() -> void:
	var inv := _inv()
	UiKit.label("ACCUSATION FORM", 28, UiKit.INK, _viewer)
	if inv.submitted:
		UiKit.label("The accusation has been filed. No take-backs.", 20, UiKit.INK, _viewer)
		return
	if inv.accusation_options.is_empty():
		UiKit.label("Only the Lead Investigator can file the accusation.", 18, UiKit.INK, _viewer)
		return
	UiKit.label("One shot. Who, How AND Why must all be right.", 18, Color(0.6, 0.2, 0.2), _viewer)
	for field: String in ["who", "how", "why"]:
		UiKit.label({"who": "WHO did it?", "how": "HOW?", "why": "WHY?"}[field], 20, UiKit.INK, _viewer)
		var row := UiKit.hbox(_viewer, 8)
		var group := ButtonGroup.new()
		for pair: Array in inv.accusation_options[field]:
			var b := Button.new()
			b.text = pair[1]
			b.toggle_mode = true
			b.button_group = group
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(250, 56)
			b.tooltip_text = pair[1]
			b.button_pressed = _picks.get(field, "") == pair[0]
			b.pressed.connect(func() -> void:
				_picks[field] = pair[0]
				_update_hold())
			row.add_child(b)
	_hold_btn = Button.new()
	_hold_btn.text = "HOLD to file the accusation (3 s)"
	_hold_btn.custom_minimum_size = Vector2(420, 52)
	_hold_btn.button_down.connect(func() -> void: inv.request_final.rpc_id(1, _picks))
	_hold_btn.button_up.connect(_release_hold)
	_viewer.add_child(_hold_btn)
	_update_hold()


func _update_hold() -> void:
	if _hold_btn:
		_hold_btn.disabled = _picks.size() < 3


func _release_hold() -> void:
	if _tool == "accusation" and not _inv().submitted:
		_inv().request_final_cancel.rpc_id(1)
