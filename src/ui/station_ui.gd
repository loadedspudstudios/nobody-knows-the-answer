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
var _dig: Dictionary = {}  # P3B: the minigame open in the viewer
var _dig_lock_label: Label
var _dust: Dictionary = {}  # dig_id -> 0..1 dusting progress (lift)
var _enhance: Dictionary = {}  # dig_id -> {"index": int, "step": int}
var _inbox_btn: Button  # P14-02/03: leads + request slips
var _last_item: Dictionary = {}  # the last evidence item viewed (a slip answer prints it)
var _compose: Dictionary = {}  # P14-03 slip being written: {to, kind, subject, board}
const ACTION_VERB: Dictionary = {
	"interview": "Ask", "reinterview": "Ask", "warrant": "Request", "lift": "Use", "hotspot": "Inspect",
	"labtest": "Run", "crossref": "Compare", "money": "Follow", "phone": "Dial", "enhance": "Enhance", "travel": "Check",
}


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _leads() -> Leads:
	return get_parent().get_node_or_null("Leads") as Leads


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
	inv.dig_result.connect(func(_d: String, _i: int, _r: String) -> void: if not _dig.is_empty(): _refresh_viewer())
	inv.digs_changed.connect(func() -> void: if _panel.visible: _show_tool(_tool, _dig.get("id", "")))
	inv.accusation_options_changed.connect(func() -> void: if _tool == "accusation": _refresh_viewer())
	var leads := _leads()
	if leads:
		leads.changed.connect(func() -> void:
			_refresh_inbox_btn()
			if _tool == "inbox":
				_refresh_viewer())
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
	# P14-02/03: leads and request slips sit in their own row under the three tools.
	var work := UiKit.hbox(root, 8)
	_inbox_btn = UiKit.button("", _show_tool.bind("inbox"), work)
	_inbox_btn.custom_minimum_size = Vector2(300, 34)
	UiKit.button("✉ Send a request slip", _show_tool.bind("compose"), work).custom_minimum_size = Vector2(240, 34)
	_refresh_inbox_btn()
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
	Activity.report(self, "station", on)  # P14-01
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


func _show_tool(tool: String, keep_dig: String = "") -> void:
	_tool = tool
	_item = {}
	_dig = {}
	_search = ""
	_zoom = 0
	for b: Node in _tabs.get_children():
		(b as Button).button_pressed = b.get_meta("tool") == tool
	for c: Node in _list.get_children():
		c.queue_free()
	if tool == "inbox" or tool == "compose":
		UiKit.label("Leads point at something that can change the board. Request slips are questions from teammates." if tool == "inbox" else "Ask another station a question. Works without a microphone.", 16, UiKit.INK, _list)
	elif tool == "theory" or tool == "accusation":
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
	# P3B: minigames for this tool sit under the evidence, marked with a diamond.
	for g: Dictionary in _inv().digs:
		if g["tool"] != tool:
			continue
		var b := Button.new()
		var st: Dictionary = _inv().dig_state.get(g["id"], {})
		b.text = "%s %s" % ["✔" if st.get("done", false) else "◆", g["title"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size = Vector2(300, 38)
		b.add_theme_color_override("font_color", Color(0.15, 0.35, 0.6))
		b.pressed.connect(func() -> void:
			_item = {}
			_dig = g
			_refresh_viewer())
		_list.add_child(b)
		if g["id"] == keep_dig or (_item.is_empty() and _dig.is_empty()):
			_item = {}
			_dig = g
	_refresh_viewer()


func _clear_viewer() -> void:
	for c: Node in _viewer.get_children():
		c.queue_free()
	_hold_btn = null
	_lab_label = null
	_dig_lock_label = null


func _refresh_viewer() -> void:
	if _viewer == null:
		return
	_clear_viewer()
	match _tool:
		"inbox":
			_view_inbox()
			return
		"compose":
			_view_compose()
			return
		"theory":
			_view_theory()
			return
		"accusation":
			_view_accusation()
			return
	if not _dig.is_empty():
		_view_dig()
		return
	if _item.is_empty():
		return
	# Pick up the latest copy (lab results update the body).
	for e: Dictionary in _inv().evidence:
		if e["id"] == _item["id"]:
			_item = e
	_last_item = _item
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
	# P15-08: is it on the board, who put it there, how is it marked? "Find on board" points at it.
	var board := get_tree().get_first_node_in_group("board") as InvestigationBoard
	if board:
		var iid := board.find_eid(str(_item["id"]))
		if iid == "":
			UiKit.label("Not on the board yet.", 15, Color(0.45, 0.45, 0.45), row)
		else:
			var it: Dictionary = board.items[iid]
			UiKit.button("📌 Find on board", func() -> void:
				board.highlight(iid)
				close(), row)
			var info := "On the board, pinned by %s" % str(it.get("nm", "?"))
			if str(it.get("mk", "")) != "":
				info += " · %s by %s" % [str(it["mk"]).to_upper(), it["mby"]]
			UiKit.label(info, 15, Color(0.3, 0.3, 0.35), row)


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
	if _dig_lock_label and is_instance_valid(_dig_lock_label) and not _dig.is_empty():
		var left := _dig_lock_left()
		if left > 0:
			_dig_lock_label.text = "Busy… %ds" % ceili(left)
		elif _dig_lock_label.text.begins_with("Busy"):
			_refresh_viewer()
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
	var board := get_tree().get_first_node_in_group("board") as InvestigationBoard
	for field: String in ["who", "how", "why"]:
		UiKit.label({"who": "WHO did it?", "how": "HOW?", "why": "WHY?"}[field], 20, UiKit.INK, _viewer)
		# P15-03: what the team pinned in this slot, as a reminder only (no pre-pick, no hint).
		if board:
			var pinned := board.slot_contents(field)
			var memo := "Your board's %s slot: %s" % [field.to_upper(), "; ".join(pinned).left(150) if not pinned.is_empty() else "(empty)"]
			var ml := UiKit.label(memo, 14, Color(0.4, 0.4, 0.45), _viewer)
			ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ml.custom_minimum_size = Vector2(760, 0)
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


# --- P3B: data-gathering minigames ---------------------------------------------------------

func _dig_lock_left() -> float:
	var st: Dictionary = _inv().dig_state.get(_dig.get("id", ""), {})
	return maxf(0.0, (int(st.get("lock_until_ms", 0)) - Time.get_ticks_msec()) / 1000.0)


func _pick(index: int) -> void:
	_inv().request_dig.rpc_id(1, str(_dig["id"]), index)


func _view_dig() -> void:
	var g := _dig
	var st: Dictionary = _inv().dig_state.get(g["id"], {})
	var replies: Dictionary = st.get("replies", {})
	var done: bool = st.get("done", false)
	var locked := _dig_lock_left() > 0.0
	UiKit.label(str(g["title"]), 26, UiKit.INK, _viewer)
	if str(g.get("prompt", "")) != "":
		UiKit.label(str(g["prompt"]), 17, Color(0.3, 0.3, 0.35), _viewer)
	var usable := func(i: int) -> bool:
		return not done and not locked and (g.get("repeat", false) or not replies.has(i))
	match str(g["action"]):
		"hotspot", "enhance":
			_dig_photo(g, usable)
		"lift":
			_dig_lift(g, usable)
		_:
			_dig_buttons(g, usable)
	_dig_lock_label = UiKit.label("", 18, Color(0.6, 0.35, 0.1), _viewer)
	if locked:
		_dig_lock_label.text = "Busy… %ds" % ceili(_dig_lock_left())
	elif done:
		_dig_lock_label.text = "Done. Anything you found is now in your tools." if replies.size() > 0 else "Done."
	if not replies.is_empty():
		UiKit.label("Notes", 20, UiKit.INK, _viewer)
		var keys: Array = replies.keys()
		keys.sort()
		for i: int in keys:
			var note := UiKit.label("• %s\n   %s" % [g["options"][i]["label"], replies[i]], 17, UiKit.INK, _viewer)
			note.custom_minimum_size = Vector2(700, 0)


func _dig_buttons(g: Dictionary, usable: Callable) -> void:
	var verb: String = ACTION_VERB.get(g["action"], "Pick")
	for i: int in (g["options"] as Array).size():
		var b := Button.new()
		b.text = "%s: %s" % [verb, g["options"][i]["label"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(620, 44)
		b.disabled = not usable.call(i)
		b.pressed.connect(_pick.bind(i))
		_viewer.add_child(b)


func _dig_photo(g: Dictionary, usable: Callable) -> void:
	## Hotspot: click one of three marked spots. Enhance: pick a region, then press ENHANCE three times.
	var enh: Dictionary = _enhance.get(g["id"], {})
	var photo := ColorRect.new()
	photo.color = Color(0.72, 0.77, 0.82)
	photo.custom_minimum_size = Vector2(700, 300)
	photo.mouse_filter = Control.MOUSE_FILTER_PASS
	_viewer.add_child(photo)
	var cap := UiKit.label("[ PHOTO ]", 18, Color(0.3, 0.3, 0.35), photo)
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	cap.position = Vector2(12, 10)
	for i: int in (g["options"] as Array).size():
		var o: Dictionary = g["options"][i]
		var pos: Array = o.get("pos", [0.5, 0.5])
		var b := Button.new()
		var chosen: bool = enh.get("index", -1) == i
		b.text = ("◎ " if g["action"] == "hotspot" else "▢ ") + str(o["label"])
		if chosen:
			b.text = "▣ %s  (x%d)" % [o["label"], int(pow(2, int(enh.get("step", 0))))]
		b.disabled = not usable.call(i)
		b.position = Vector2(float(pos[0]) * 700.0 - 80.0, float(pos[1]) * 300.0 - 18.0)
		b.size = Vector2(160, 36)
		b.clip_text = true
		b.tooltip_text = str(o["label"])
		b.pressed.connect(func() -> void:
			if g["action"] == "hotspot":
				_pick(i)
			else:
				_enhance[g["id"]] = {"index": i, "step": 0}
				_refresh_viewer())
		photo.add_child(b)
	if g["action"] == "enhance" and enh.has("index"):
		var step: int = enh.get("step", 0)
		var eb := UiKit.button("ENHANCE! (%d/3)" % (step + 1), func() -> void:
			var nstep := step + 1
			if nstep >= 3:
				_enhance.erase(g["id"])
				_pick(int(enh["index"]))
			else:
				_enhance[g["id"]] = {"index": enh["index"], "step": nstep}
				_refresh_viewer(), _viewer)
		eb.custom_minimum_size = Vector2(260, 48)
		eb.disabled = not usable.call(int(enh["index"]))
	elif g["action"] == "enhance":
		UiKit.label("Pick a region on the photo first.", 16, Color(0.3, 0.3, 0.35), _viewer)


func _dig_lift(g: Dictionary, usable: Callable) -> void:
	## Lift the print: brush the surface (move the mouse over it with the button held) until it's dusted.
	var dust: float = _dust.get(g["id"], 0.0)
	var pad := ColorRect.new()
	pad.color = Color(0.25, 0.25, 0.28).lerp(Color(0.8, 0.8, 0.82), dust)
	pad.custom_minimum_size = Vector2(700, 140)
	pad.mouse_filter = Control.MOUSE_FILTER_STOP
	_viewer.add_child(pad)
	var cap := UiKit.label("Hold the mouse button and brush here to dust the surface: %d%%" % int(dust * 100), 18, Color(0.95, 0.95, 0.95) if dust < 0.5 else UiKit.INK, pad)
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	cap.position = Vector2(16, 54)
	var gid: String = g["id"]
	pad.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and ((ev as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var before: float = _dust.get(gid, 0.0)
			var now := minf(1.0, before + (ev as InputEventMouseMotion).relative.length() / 1600.0)
			_dust[gid] = now
			pad.color = Color(0.25, 0.25, 0.28).lerp(Color(0.8, 0.8, 0.82), now)
			cap.text = "Hold the mouse button and brush here to dust the surface: %d%%" % int(now * 100)
			if before < 1.0 and now >= 1.0:
				_refresh_viewer.call_deferred())
	if dust >= 1.0 or not (_inv().dig_state.get(gid, {}).get("replies", {}) as Dictionary).is_empty():
		UiKit.label("Dusted. Pick the best lift:", 17, UiKit.INK, _viewer)
		_dig_buttons(g, usable)


func debug_dust(dig_id: String) -> void:
	_dust[dig_id] = 1.0


# --- P14-02/03: leads and request slips ------------------------------------------------------

func _refresh_inbox_btn() -> void:
	if _inbox_btn == null or not is_instance_valid(_inbox_btn):
		return
	var l := _leads()
	var leads := l.my_leads.size() if l else 0
	var slips := l.my_slips.size() if l else 0
	_inbox_btn.text = "🔎 Leads %d · 📨 Slips %d" % [leads, slips]
	_inbox_btn.add_theme_color_override("font_color", Color(0.7, 0.15, 0.1) if slips > 0 else UiKit.INK)


func _view_inbox() -> void:
	var l := _leads()
	if l == null:
		return
	UiKit.label("REQUEST SLIPS", 24, UiKit.INK, _viewer)
	if l.my_slips.is_empty():
		UiKit.label("No slips waiting.", 16, Color(0.35, 0.35, 0.4), _viewer)
	for s: Dictionary in l.my_slips:
		var card := UiKit.panel(Color(1.0, 0.97, 0.85), UiKit.INK, 2)
		_viewer.add_child(card)
		var v := UiKit.vbox(card, 6)
		UiKit.label("To the %s, from %s (%s)" % [Roles.NAMES[s["to_role"]], s["from"], s["from_role"]], 15, Color(0.4, 0.4, 0.45), v)
		UiKit.label("%s  Subject: %s" % [Leads.KINDS[int(s["kind"])], s["subject"]], 19, UiKit.INK, v).custom_minimum_size = Vector2(660, 0)
		var row := UiKit.hbox(v, 8)
		var sid: String = s["id"]
		var answer: Dictionary = _last_item if not _last_item.is_empty() and _last_item.get("role", "") == s["to_role"] else {}
		if answer.is_empty():
			UiKit.label("(Open the item you want to send in your tools, then come back to print it.)", 14, Color(0.35, 0.35, 0.4), v)
		else:
			var eid: String = answer["id"]
			var pb := UiKit.button("Print '%s' (1 sheet)" % str(answer["title"]).left(28), func() -> void: l.request_answer.rpc_id(1, sid, eid), row)
			pb.disabled = int(_inv().paper.get(s["to_role"], 0)) <= 0
		UiKit.button("Tick: nothing here (free)", func() -> void: l.request_answer.rpc_id(1, sid, ""), row)
	UiKit.label("LEADS", 24, UiKit.INK, _viewer)
	if l.my_leads.is_empty():
		UiKit.label("No leads right now. If you run out of things to do, one turns up here.", 16, Color(0.35, 0.35, 0.4), _viewer)
	for ld: Dictionary in l.my_leads:
		var row := UiKit.hbox(_viewer, 8)
		var t := UiKit.label("• " + str(ld["text"]), 17, UiKit.INK, row)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(500, 0)
		var lid: String = ld["id"]
		if str(ld["tool"]) != "":
			UiKit.button("Go", _go_lead.bind(ld), row).custom_minimum_size = Vector2(60, 34)
		UiKit.button("Dismiss", func() -> void: l.request_dismiss.rpc_id(1, lid), row).custom_minimum_size = Vector2(90, 34)


func _go_lead(ld: Dictionary) -> void:
	var tool := str(ld["tool"])
	var has := false
	for t: Array in Roles.TOOLS[role]:
		has = has or t[0] == tool
	if not has:
		for r: String in _director_roles():
			for t: Array in Roles.TOOLS[r]:
				if t[0] == tool:
					open(r)  # the lead is for your other station (combined roles)
	_show_tool(tool, str(ld.get("dig", "")))
	if str(ld.get("eid", "")) != "":
		for e: Dictionary in _inv().evidence:
			if e["id"] == ld["eid"]:
				_item = e
				_dig = {}
				_refresh_viewer()


func _director_roles() -> Array:
	var d := get_parent().get_node_or_null("Director") as Director
	return d.my_roles() if d else []


func _view_compose() -> void:
	var l := _leads()
	if l == null:
		return
	UiKit.label("REQUEST SLIP", 24, UiKit.INK, _viewer)
	var targets := l.slip_targets(multiplayer.get_unique_id())
	if targets.is_empty():
		UiKit.label("Nobody else holds a station right now.", 16, UiKit.INK, _viewer)
		return
	UiKit.label("To which station?", 18, UiKit.INK, _viewer)
	var r1 := UiKit.hbox(_viewer, 8)
	for r: String in targets:
		_choice(r1, Roles.NAMES[r], _compose.get("to", "") == r, func() -> void: _compose["to"] = r)
	UiKit.label("What do you want to know?", 18, UiKit.INK, _viewer)
	var r2 := UiKit.hbox(_viewer, 8)
	for i: int in Leads.KINDS.size():
		_choice(r2, Leads.KINDS[i], int(_compose.get("kind", -1)) == i, func() -> void: _compose["kind"] = i)
	var use_board: bool = _compose.get("board", false)
	var head := UiKit.hbox(_viewer, 8)
	UiKit.label("About whom?" if not use_board else "About which board item?", 18, UiKit.INK, head)
	UiKit.button("Use a board item instead" if not use_board else "Use a suspect instead", func() -> void:
		_compose["board"] = not use_board
		_compose.erase("subject")
		_refresh_viewer(), head).custom_minimum_size = Vector2(240, 30)
	var r3 := UiKit.hbox(_viewer, 8)
	var subjects := l.subject_options(use_board)
	if subjects.is_empty():
		UiKit.label("Nothing pinned on the board yet.", 15, Color(0.35, 0.35, 0.4), r3)
	for pair: Array in subjects:
		_choice(r3, str(pair[1]).left(26), _compose.get("subject", "") == pair[0], func() -> void: _compose["subject"] = pair[0])
	var ready: bool = _compose.get("to", "") in targets and int(_compose.get("kind", -1)) >= 0 and _compose.get("subject", "") != ""
	var send := UiKit.button("Send the slip", func() -> void:
		l.request_slip.rpc_id(1, str(_compose["to"]), int(_compose["kind"]), str(_compose["subject"]))
		_compose = {}
		_refresh_viewer(), _viewer)
	send.custom_minimum_size = Vector2(240, 44)
	send.disabled = not ready


func _choice(row: HBoxContainer, text: String, on: bool, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_pressed = on
	b.custom_minimum_size = Vector2(220, 40)
	b.clip_text = true
	b.tooltip_text = text
	b.pressed.connect(func() -> void:
		cb.call()
		_refresh_viewer())
	row.add_child(b)
