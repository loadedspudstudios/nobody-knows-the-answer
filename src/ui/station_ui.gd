extends CanvasLayer
## P3-02..P3-06: the workstation screen. Three tool tabs (Rule of Three), an item list, a document
## viewer and a Print button that spends the role's paper. Everything shown here is this player's
## private evidence; it never goes anywhere unless they print it or read it aloud.
## P29-03: it runs on the agency's old computers (RetroScreen): tools are browser tabs, evidence is a list of
## picture cards, physical items sit on a turntable, and leads and slips are the mail program on the taskbar.

var role: String = ""
var _panel: RetroScreen
var _tabs: HBoxContainer
var _browser_btn: Button
var _compose_btn: Button
var _last_tool: String = ""  # what the browser shows when you come back from the mail
var _list: VBoxContainer
var _viewer: VBoxContainer
var _tool: String = ""
var _item: Dictionary = {}
var _search: String = ""
var _zoom: int = 0
var _picks: Dictionary = {}
var _hold_btn: Button
var _lab_label: Label
var _dig: Dictionary = {}  # P3B: the minigame open in the viewer
var _dig_lock_label: Label
var _job: String = ""  # P25: the lab or records job open in the viewer
var _dust: Dictionary = {}  # dig_id -> 0..1 dusting progress (lift)
var _check_line: int = -1  # P26-04: the line of a statement picked to be checked (-1 none, -2 not checking)
var _card: String = "theory"  # P26-08: the kind of card the Lead is making
var _chance: Array = [-1, -1]  # suspect, reason
var _inbox_btn: Button  # P14-02/03: leads + request slips
var _last_item: Dictionary = {}  # the last evidence item viewed (a slip answer prints it)
var _compose: Dictionary = {}  # P14-03 slip being written: {to, kind, subject, board}
const ACTION_VERB: Dictionary = {
	"interview": "Ask", "reinterview": "Ask", "warrant": "Request", "lift": "Use", "hotspot": "Inspect",
	"labtest": "Run", "crossref": "Compare", "phone": "Dial", "travel": "Check",
	"trail": "Follow", "getaway": "Check", "leak": "Compare", "death_window": "Time",
}


const JOB_ICON: Dictionary = {"exam": "print", "compare": "lab", "finance": "record", "cctv": "photo", "search": "log",
	"witness": "statement", "scene": "photo", "identify": "mugshot"}
const DIG_ICON: Dictionary = {  # the picture on a task card without a model
	"interview": "statement", "reinterview": "statement", "warrant": "record", "lift": "print", "hotspot": "photo",
	"labtest": "lab", "crossref": "match", "phone": "log", "travel": "map",
	"trail": "map", "getaway": "log", "leak": "email", "death_window": "lab",
}


func _inv() -> Investigation:
	return get_parent().get_node("Investigation") as Investigation


func _pack_ui() -> PackUI:
	return get_parent().get_node("PackUI") as PackUI


func _leads() -> Leads:
	return get_parent().get_node_or_null("Leads") as Leads


func _ready() -> void:
	_panel = RetroScreen.new()
	_panel.visible = false
	add_child(_panel)
	UiKit.fit(_panel, RetroScreen.DESIGN)
	UiKit.backdrop(_panel)
	_panel.closed.connect(close)
	var inv := _inv()
	inv.paper_changed.connect(_refresh_paper)
	inv.evidence_changed.connect(func() -> void:
		_picks = {}
		if _panel.visible:
			_show_tool(_tool, _job))
	inv.compare_result.connect(func(_e: String, _i: int, _m: bool) -> void: _refresh_viewer())
	inv.lab_changed.connect(func(_e: String) -> void: _refresh_viewer())
	inv.dig_result.connect(func(_d: String, _i: int, _r: String) -> void: if not _dig.is_empty(): _refresh_viewer())
	inv.digs_changed.connect(func() -> void: if _panel.visible: _show_tool(_tool, _dig.get("id", "")))
	_watch_jobs.call_deferred()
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


func _watch_jobs() -> void:
	Casework.of(self).jobs_changed.connect(func(id: String) -> void:
		if _panel.visible and _tool != "inbox" and _tool != "compose" and (id == "" or Casework.of(self).mine(id).get("tool", "") == _tool):
			_mark_job(id))


func is_open() -> bool:
	return _panel.visible


func open(r: String) -> void:
	role = r
	_panel.clear_body()
	_tabs = _panel.tabs
	for box: Control in [_tabs, _panel.chips]:
		for c: Node in box.get_children():
			box.remove_child(c)
			c.queue_free()
	for t: Array in Roles.TOOLS[role]:
		_panel.add_tab(t[1], _show_tool.bind(t[0])).set_meta("tool", t[0])
	_last_tool = Roles.TOOLS[role][0][0]
	_browser_btn = _panel.add_chip("Netsnooper", func() -> void: _show_tool(_last_tool))
	# P14-02/03: leads and request slips are the mail program, next to the browser on the taskbar.
	_inbox_btn = _panel.add_chip("", _show_tool.bind("inbox"))
	_compose_btn = _panel.add_chip("✉ New request slip", _show_tool.bind("compose"))
	_refresh_inbox_btn()
	var body := UiKit.hbox(_panel.body, 12)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(336, 0)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(list_scroll)
	_list = UiKit.vbox(list_scroll, 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewer = RetroScreen.page(body)
	if not _panel.visible:
		_panel.power_on.call_deferred()
	_panel.visible = true
	_set_modal(true)
	_refresh_paper()
	_show_tool(Roles.TOOLS[role][0][0])


func close() -> void:
	if not _panel.visible:
		return
	_release_hold()
	_pack_ui().close()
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
	if role == "":
		return
	var left := int(_inv().paper.get(role, 0))
	var full: int = (get_parent().get_node("Director") as Director).paper_max()
	_panel.tray.text = "Paper %s%s %d/%d" % ["▮".repeat(left), "▯".repeat(maxi(0, full - left)), left, full]


func _items(tool: String) -> Array:
	return _inv().evidence.filter(func(e: Dictionary) -> bool: return e["tool"] == tool)


func _show_tool(tool: String, keep_dig: String = "") -> void:
	_tool = tool
	_job = ""
	_item = {}
	_dig = {}
	_search = ""
	_check_line = -2
	_zoom = 0
	for b: Node in _tabs.get_children():
		(b as Button).button_pressed = b.get_meta("tool") == tool
	var mail := tool == "inbox" or tool == "compose"
	if not mail:
		_last_tool = tool
	_browser_btn.button_pressed = not mail
	_inbox_btn.button_pressed = tool == "inbox"
	_compose_btn.button_pressed = tool == "compose"
	_panel.show_tabs(not mail)
	if mail:
		_panel.set_app("Outluck Express", "Inbox" if tool == "inbox" else "New request slip")
	else:
		_panel.set_app("Netsnooper  ·  %s  ·  %s" % [Roles.NAMES[role], Roles.STATIONS[role]],
			"http://%s.nobody.agency/%s" % [role.replace("_", "-"), tool.replace("_", "-")])
	for c: Node in _list.get_children():
		c.queue_free()
	if tool == "inbox" or tool == "compose":
		UiKit.label("Leads point at something that can change the board. Request slips are questions from teammates." if tool == "inbox" else "Ask another station a question. Works without a microphone.", 19, UiKit.INK, _list)
	elif tool == "theory" or tool == "accusation":
		if tool == "accusation":
			UiKit.label("Pick one answer in each row, then hold the button. Everyone sees FINAL ANSWER? while you hold.", 19, UiKit.INK, _list)
		else:
			_card_list()
	else:
		var items := _items(tool)
		if items.is_empty():
			UiKit.label("Nothing in this tool for this case.", 19, UiKit.INK, _list)
		for e: Dictionary in items:
			var b := RetroScreen.card(_list, str(e.get("model", "")), str(e["kind"]), str(e["title"]), _card_note(e))
			b.set_meta("id", e["id"])
			b.pressed.connect(func() -> void:
				_item = e
				_dig = {}
				_job = ""
				_check_line = -2
				_refresh_viewer())
		if not items.is_empty():
			_item = items[0]
	# P3B: minigames for this tool sit under the evidence, marked with a diamond.
	for g: Dictionary in _inv().digs:
		if g["tool"] != tool:
			continue
		var st: Dictionary = _inv().dig_state.get(g["id"], {})
		var fresh: bool = not st.get("done", false)
		var b := RetroScreen.card(_list, str(g.get("model", "")), DIG_ICON.get(g["action"], "record"), str(g["title"]),
			"◆ To do" if fresh else "✔ Done", Color(0.12, 0.38, 0.72) if fresh else RetroScreen.GREEN.darkened(0.2))
		b.set_meta("id", g["id"])
		b.pressed.connect(func() -> void:
			_item = {}
			_job = ""
			_dig = g
			_refresh_viewer())
		if g["id"] == keep_dig or (_item.is_empty() and _dig.is_empty()):
			_item = {}
			_dig = g
	# P25: the longer lab and records jobs.
	for j: Dictionary in Casework.of(self).jobs:
		if j["tool"] != tool:
			continue
		var id := str(j["id"])
		var b := RetroScreen.card(_list, str(j["model"]) if j["kind"] == "exam" else "", JOB_ICON[j["kind"]], str(j["title"]), _job_note(j)[0], _job_note(j)[1])
		b.set_meta("id", id)
		b.pressed.connect(func() -> void:
			_item = {}
			_dig = {}
			_job = id
			_refresh_viewer())
		if id == keep_dig or (_item.is_empty() and _dig.is_empty() and _job == ""):
			_item = {}
			_dig = {}
			_job = id
	# P24-06: what a teammate's find would open. It says who to ask, not what about.
	for w: Dictionary in _inv().waiting:
		if w["tool"] == tool:
			var b := RetroScreen.card(_list, "", "match", str(w["ask"]), "Waiting for %s" % EvidenceType.SHORT[w["needs"]], RetroScreen.MUTED)
			b.set_meta("id", "wait:" + str(w["id"]))
			b.disabled = true
			b.mouse_filter = Control.MOUSE_FILTER_PASS
	_refresh_viewer()


func _job_note(j: Dictionary) -> Array:
	if j["done"]:
		return ["✔ Done", RetroScreen.GREEN.darkened(0.2)]
	return ["◆ On the tray in the lab" if j["kind"] == "exam" else "◆ To do", Color(0.12, 0.38, 0.72)]


## A job moved on. Its own view redraws itself; the list only needs a new line, unless jobs came or went.
func _mark_job(id: String) -> void:
	for b: Node in _list.get_children():
		if id != "" and b.get_meta("id", "") == id and not b.is_queued_for_deletion() and not Casework.of(self).mine(id)["done"]:
			return
	_show_tool(_tool, _job if _job != "" else str(_dig.get("id", "")))


## P25: open a report from the job that made it.
func _open_item(eid: String) -> void:
	for e: Dictionary in _inv().evidence:
		if e["id"] == eid:
			_show_tool(e["tool"])
			_item = e
			_dig = {}
			_job = ""
			_refresh_viewer()


func _view_job() -> void:
	var j := Casework.of(self).mine(_job)
	if j.get("kind", "") != "exam" or j["done"]:
		var view := CaseworkView.make(_job, 762.0)
		view.open_item.connect(_open_item)
		_viewer.add_child(view)
		return
	UiKit.label(str(j["title"]), 28, UiKit.INK, _viewer)
	_exam_mat(str(j["model"]))
	UiKit.label("It's in a sealed bag on the exam table.", 25, UiKit.INK, _viewer)
	UiKit.label("Go to the Forensics Lab to open it.", 25, UiKit.INK, _viewer)


func _card_note(e: Dictionary) -> String:
	var note := (str(e["state"]).left(1) + str(e["state"]).substr(1).to_lower()) if e.has("state") else str(e["kind"]).capitalize()
	if e.has("timestamp"):
		note += "  ·  %s" % e["timestamp"]
	var board := get_tree().get_first_node_in_group("board") as InvestigationBoard
	if board and board.find_eid(str(e["id"])) != "":
		note += "  ·  %s on the board" % EvidenceType.number(board.items[board.find_eid(str(e["id"]))]["d"])
	return note


func _clear_viewer() -> void:
	for c: Node in _viewer.get_children():
		_viewer.remove_child(c)
		c.queue_free()
	var open_id: String = _job if _job != "" else str(_dig.get("id", _item.get("id", "")))
	for b: Node in _list.get_children():
		if b is Button:
			(b as Button).button_pressed = b.get_meta("id", "") == open_id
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
	if _job != "":
		_view_job()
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
	UiKit.label(str(_item["title"]), 28, UiKit.INK, _viewer)
	var under: PackedStringArray = []
	if _item.has("state"):
		under.append(str(_item["state"]))
	if _item.has("timestamp"):
		under.append("Time: %s" % _item["timestamp"])
	if not under.is_empty():
		UiKit.label("   ".join(under), 21, Color(0.6, 0.2, 0.2), _viewer)
	var logs := _tool in ["comms_logs", "money_records", "access_logs"]
	var into: Control = _viewer
	var wide := 762.0
	if logs:
		_search_box()
		into = RetroScreen.terminal(_viewer)
		wide = 722.0
	elif EvidenceView.has_model(str(_item.get("model", ""))):
		_exam_mat(str(_item["model"]), 214)
	else:
		into = UiKit.hbox(_viewer, 20)
		var pic := Control.new()
		pic.custom_minimum_size = Vector2(190, 184)
		into.add_child(pic)
		PaperKit.photo(pic, Vector2(6, 8), Vector2(172, 160), -2.0, null, str(_item["kind"]))
		wide = 560.0
	if _check_line > -2 and _item.has("state"):
		_view_check(into, wide)
		return
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.add_theme_color_override("default_color", RetroScreen.PHOSPHOR if logs else UiKit.INK)
	text.add_theme_font_size_override("normal_font_size", [21, 26, 32][_zoom] + (3 if logs else 0))
	if logs:
		text.add_theme_font_override("normal_font", Fonts.terminal())
	text.text = _highlight(str(_item["body"]), _search)
	text.custom_minimum_size = Vector2(wide, 0)
	into.add_child(text)
	match _tool:
		"print_compare":
			_compare_row()
		"lab_request":
			_lab_row()
	var row := UiKit.hbox(_viewer, 10)
	var printable: bool = _item["kind"] != "lab" or _inv().labs.get(_item["id"], {}).get("state", "") == "done"
	var b := _btn("Pack it (1 sheet)", func() -> void: _pack_ui().open(_item), row, true)  # P24-03
	b.disabled = not printable or int(_inv().paper.get(role, 0)) <= 0
	if _item.has("state"):  # P26-04
		var ask := _btn("Is it true?", func() -> void:
			_check_line = -1
			_refresh_viewer(), row)
		ask.disabled = str(_item["state"]).ends_with(EvidenceType.CHECKING)
	# P15-08: is it on the board, who put it there? "Find on board" points at it.
	var board := get_tree().get_first_node_in_group("board") as InvestigationBoard
	if board:
		var iid := board.find_eid(str(_item["id"]))
		if iid == "":
			UiKit.label("Not on the board yet.", 18, Color(0.45, 0.45, 0.45), row)
		else:
			var it: Dictionary = board.items[iid]
			_btn("📌 Find on board", func() -> void:
				board.highlight(iid)
				close(), row)
			var info := "On the board, pinned by %s" % str(it.get("nm", "?"))
			UiKit.label(info, 18, Color(0.3, 0.3, 0.35), row)
	_text_size_row(row)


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
		out += safe.substr(i, j - i) + "[bgcolor=#2f7a45]" + safe.substr(j, t.length()) + "[/bgcolor]"
		i = j + t.length()
	return out


func _search_box() -> void:
	var row := UiKit.hbox(_viewer, 8)
	UiKit.label("Search:", 19, UiKit.INK, row)
	var edit := LineEdit.new()
	edit.text = _search
	edit.placeholder_text = "badge number, time, name…"
	edit.custom_minimum_size = Vector2(320, 36)
	edit.text_submitted.connect(func(t: String) -> void:
		_search = t
		_refresh_viewer())
	row.add_child(edit)
	_btn("Highlight", func() -> void:
		_search = edit.text
		_refresh_viewer(), row).custom_minimum_size = Vector2(120, 36)


## P29-05: the real thing, on the exam mat.
func _exam_mat(model: String, height: float = 262.0) -> EvidenceView:
	var v := EvidenceView.make(model, Vector2(762, height))
	_viewer.add_child(v)
	UiKit.label("Drag to turn it. Scroll to zoom.", 17, RetroScreen.MUTED, _viewer)
	return v


func _text_size_row(row: HBoxContainer) -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	UiKit.label("Text size", 17, RetroScreen.MUTED, row)
	for z: int in 3:
		var b := _btn("A", func() -> void:
			_zoom = z
			_refresh_viewer(), row)
		b.add_theme_font_size_override("font_size", [13, 16, 20][z])
		b.toggle_mode = true
		b.button_pressed = z == _zoom
		b.custom_minimum_size = Vector2(36, 32)


func _btn(text: String, cb: Callable, parent: Control, green: bool = false) -> Button:
	return RetroScreen.button(text, cb, parent, green)


func _compare_row() -> void:
	UiKit.label("Compare against the suspect print cards:", 19, UiKit.INK, _viewer)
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
		_btn("Send sample to the lab", func() -> void: _inv().request_lab.rpc_id(1, eid), _viewer)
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

const CARDS: Array[Array] = [["theory", "Theory", "write it yourself", "text"], ["clash", "Contradiction", "these can't both be true", "match"],
	["chance", "Opportunity", "who could have done it?", "mugshot"], ["timeline", "Print the timeline", "1 sheet", "log"]]


## P26-08: three kinds of card, and the timeline sheet (P26-07).
func _card_list() -> void:
	for c: Array in CARDS:
		var b := RetroScreen.card(_list, "", c[3], c[1], c[2])
		b.set_meta("id", c[0])
		b.pressed.connect(func() -> void:
			_card = c[0]
			_refresh_viewer())


func _view_theory() -> void:
	for b: Node in _list.get_children():
		if b is Button:
			(b as Button).button_pressed = b.get_meta("id", "") == _card
	var board := get_tree().get_first_node_in_group("board") as InvestigationBoard
	match _card:
		"clash":
			_view_clash(board)
			return
		"chance":
			_view_chance()
			return
		"timeline":
			_view_timeline(board)
			return
	UiKit.label("Theory card", 28, UiKit.INK, _viewer)
	var edit := TextEdit.new()
	edit.custom_minimum_size = Vector2(762, 160)
	edit.placeholder_text = "e.g. Marty came back at 23:10 with the dolly."
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_viewer.add_child(edit)
	UiKit.label("Up to %d characters. Pin it on the board and argue about it." % Investigation.MAX_THEORY_CHARS, 17, UiKit.INK, _viewer)
	_btn("Print theory card (free)", func() -> void:
		if edit.text.strip_edges() != "":
			_inv().request_theory.rpc_id(1, edit.text.left(Investigation.MAX_THEORY_CHARS))
			edit.text = "", _viewer)


## P26-08: the red strings on the board, newest first. The card repeats what the string says; it doesn't say who's right.
func _view_clash(board: InvestigationBoard) -> void:
	UiKit.label("Which two can't both be true?", 28, UiKit.INK, _viewer)
	var list := board.clashes() if board else []
	if list.is_empty():
		UiKit.label("Run a red string between two things on the board first.", 25, UiKit.INK, _viewer)
	for c: Dictionary in list:
		var b := Button.new()
		b.theme_type_variation = &"CardButton"
		b.custom_minimum_size = Vector2(762, 104)
		b.tooltip_text = "Print it (free)"
		_viewer.add_child(b)
		var pic := ClashRow.new()
		pic.ends = [c["a"], c["b"]]
		pic.size = b.custom_minimum_size
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		b.pressed.connect(func() -> void: _print_card(func() -> void: _inv().request_clash.rpc_id(1, str(c["sid"]))))
	if not list.is_empty():
		UiKit.label("Pick one to print it (free). Pinned, it hangs on its string.", 21, UiKit.INK, _viewer)


func _view_chance() -> void:
	UiKit.label("Who could have done it?", 28, UiKit.INK, _viewer)
	var faces := Control.new()
	faces.custom_minimum_size = Vector2(762, 236)
	_viewer.add_child(faces)
	var names := _inv().suspects
	for i: int in names.size():
		var b := PickCard.make(faces, Rect2(i * 257, 0, 246, 236), str(names[i]), func() -> void:
			_chance[0] = i
			_refresh_viewer())
		b.show_face(_mug_of(str(names[i])))
		b.choose(_chance[0] == i)
	var row := UiKit.hbox(_viewer, 11)
	for i: int in Investigation.CHANCES.size():
		var b := _btn(Investigation.CHANCES[i], func() -> void:
			_chance[1] = i
			_refresh_viewer(), row)
		b.toggle_mode = true
		b.button_pressed = _chance[1] == i
		b.custom_minimum_size = Vector2(246, 58)
		b.add_theme_font_size_override("font_size", 24)
	var ready: bool = _chance[0] >= 0 and _chance[1] >= 0
	var out := _btn("Print it (free)", func() -> void:
		var pick := _chance
		_chance = [-1, -1]
		_print_card(func() -> void: _inv().request_chance.rpc_id(1, pick[0], pick[1]))
		_refresh_viewer(), _viewer, true)
	out.custom_minimum_size = Vector2(246, 50)
	out.disabled = not ready


## The booking photo everybody was given, off the board or the floor.
func _mug_of(who: String) -> Dictionary:
	var board := get_tree().get_first_node_in_group("board") as InvestigationBoard
	var seen: Array = board.items.values().map(func(it: Dictionary) -> Dictionary: return it["d"]) if board else []
	for s: Node in get_tree().get_nodes_in_group("sheets"):
		seen.append((s as Sheet).data)
	for d: Dictionary in seen:
		if str(d.get("kind", "")) == "mugshot" and str(d.get("title", "")).ends_with(who):
			return d.get("mug", {})
	return BoardPiece.random_face(who)


func _view_timeline(board: InvestigationBoard) -> void:
	UiKit.label("The night so far", 28, UiKit.INK, _viewer)
	var row := board.timeline_row() if board else []
	if row.size() < 2:
		UiKit.label("Pin two things with a time on them in the TIMELINE first.", 25, UiKit.INK, _viewer)
		return
	var out := RetroScreen.terminal(_viewer)
	for d: Dictionary in row.slice(-9):
		RetroScreen.print_line(out, "%s  %s" % [d["time"], Investigation._line_of(d)], 27)
	var b := _btn("Print it (1 sheet)", func() -> void: _print_card(func() -> void: _inv().request_timeline.rpc_id(1)), _viewer, true)
	b.custom_minimum_size = Vector2(246, 50)
	b.disabled = int(_inv().paper.get(role, 0)) <= 0


func _print_card(send: Callable) -> void:
	send.call()
	Sfx.play_ui(get_tree(), "click")


## Two things and the red cross between them.
class ClashRow:
	extends BoardPiece

	func _draw() -> void:
		for i: int in 2:
			var r := Rect2(12 + i * (size.x / 2 + 26), 12, size.x / 2 - 50, size.y - 24)
			clash_end(r, ends[i], 34)
		clash_cross(size / 2, 24)


# --- Field: is it true? (P26-04) --------------------------------------------------------

func _view_check(into: Control, wide: float) -> void:
	var col := UiKit.vbox(into, 8)
	UiKit.label("Which part?", 25, UiKit.INK, col)
	var lines := Investigation.lines_of(str(_item["body"]))
	for i: int in lines.size():
		var b := Button.new()
		b.theme_type_variation = &"CardButton"
		b.toggle_mode = true
		b.button_pressed = _check_line == i
		b.text = lines[i]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(wide, 62)
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(func() -> void:
			_check_line = i
			_refresh_viewer())
		col.add_child(b)
	UiKit.label("Who can check it?", 25, UiKit.INK, _viewer)
	var row := UiKit.hbox(_viewer, 10)
	var eid := str(_item["id"])
	var line := _check_line
	for r: String in [Roles.INTEL, Roles.FORENSIC]:
		var b := _btn("Ask %s" % ("Intelligence" if r == Roles.INTEL else "Forensics"), func() -> void:
			_inv().request_check.rpc_id(1, eid, line, r)
			_check_line = -2
			_refresh_viewer(), row, true)
		b.custom_minimum_size = Vector2(230, 52)
		b.disabled = line < 0 or not r in _leads().slip_targets(multiplayer.get_unique_id())
	_btn("Never mind", func() -> void:
		_check_line = -2
		_refresh_viewer(), row).custom_minimum_size = Vector2(150, 52)


func _view_accusation() -> void:
	var inv := _inv()
	var top := UiKit.hbox(_viewer, 20)
	UiKit.label("ACCUSATION FORM", 24, UiKit.INK, top)
	if inv.submitted:
		UiKit.label("The accusation has been filed. No take-backs.", 20, UiKit.INK, _viewer)
		return
	if inv.accusation_options.is_empty():
		UiKit.label("Only the Lead Investigator can file the accusation.", 18, UiKit.INK, _viewer)
		return
	UiKit.label("One shot. Who, How AND Why must all be right.", 20, Color(0.6, 0.2, 0.2), top)
	var board := get_tree().get_first_node_in_group("board") as InvestigationBoard
	for field: String in ["who", "how", "why"]:
		var head := UiKit.hbox(_viewer, 14)
		UiKit.label({"who": "WHO did it?", "how": "HOW?", "why": "WHY?"}[field], 20, UiKit.INK, head)
		# P15-03: what the team pinned in this slot, as a reminder only (no pre-pick, no hint).
		if board:
			var pinned := board.slot_contents(field)
			var memo := "Your board's %s slot: %s" % [field.to_upper(), "; ".join(pinned).left(150) if not pinned.is_empty() else "(empty)"]
			var ml := UiKit.label(memo, 17, Color(0.4, 0.4, 0.45), head)
			ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ml.custom_minimum_size = Vector2(600, 0)
		var row := UiKit.hbox(_viewer, 8)
		var group := ButtonGroup.new()
		if (inv.accusation_options[field] as Array).size() < 3:  # P32-02
			row.add_child(_struck_note())
		for pair: Array in inv.accusation_options[field]:
			var b := Button.new()
			b.text = pair[1]
			b.toggle_mode = true
			b.button_group = group
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(248, 56)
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


func _struck_note() -> Label:
	var l := UiKit.label("The Supervisor crossed one off.", 17, Color(0.4, 0.4, 0.45))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(248, 56)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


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
		UiKit.label(str(g["prompt"]), 20, Color(0.3, 0.3, 0.35), _viewer)
	var usable := func(i: int) -> bool:
		return not done and not locked and (g.get("repeat", false) or not replies.has(i))
	match str(g["action"]):
		"hotspot":
			_dig_photo(g, usable)
		"lift":
			_dig_lift(g, usable)
		"trail", "getaway", "leak", "death_window":  # P20-02
			SignatureView.build(g, _viewer, st.get("order", []), usable, locked, _pick, func(order: Array) -> void: _inv().request_dig_order.rpc_id(1, str(g["id"]), order))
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
			var note := UiKit.label("• %s\n   %s" % [g["options"][i]["label"], replies[i]], 20, UiKit.INK, _viewer)
			note.custom_minimum_size = Vector2(762, 0)


func _dig_buttons(g: Dictionary, usable: Callable) -> void:
	var verb: String = ACTION_VERB.get(g["action"], "Pick")
	for i: int in (g["options"] as Array).size():
		var b := Button.new()
		b.text = "%s: %s" % [verb, g["options"][i]["label"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(680, 46)
		b.disabled = not usable.call(i)
		b.pressed.connect(_pick.bind(i))
		_viewer.add_child(b)


func _dig_photo(g: Dictionary, usable: Callable) -> void:
	## Click one of three marked spots.
	if EvidenceView.has_model(str(g.get("model", ""))):
		var mat := _exam_mat(str(g["model"]))
		for i: int in (g["options"] as Array).size():
			var o: Dictionary = g["options"][i]
			var at: Array = o.get("at", [0, 0, 0])
			var pin := Button.new()
			pin.theme_type_variation = &"PinButton"
			pin.text = str(o["label"])
			pin.disabled = not usable.call(i)
			pin.pressed.connect(_pick.bind(i))
			mat.pin(pin, Vector3(float(at[0]), float(at[1]), float(at[2])))
		return
	var photo := ColorRect.new()
	photo.color = Color(0.72, 0.77, 0.82)
	photo.custom_minimum_size = Vector2(762, 270)
	photo.mouse_filter = Control.MOUSE_FILTER_PASS
	_viewer.add_child(photo)
	var still := StillFrame.new()
	still.set_anchors_preset(Control.PRESET_FULL_RECT)
	still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.add_child(still)
	for i: int in (g["options"] as Array).size():
		var o: Dictionary = g["options"][i]
		var pos: Array = o.get("pos", [0.5, 0.5])
		var b := Button.new()
		b.text = "◎ " + str(o["label"])
		b.disabled = not usable.call(i)
		b.position = Vector2(float(pos[0]) * 762.0 - 95.0, float(pos[1]) * 270.0 - 18.0)
		b.size = Vector2(190, 36)
		b.clip_text = true
		b.tooltip_text = str(o["label"])
		b.pressed.connect(_pick.bind(i))
		photo.add_child(b)


func _dig_lift(g: Dictionary, usable: Callable) -> void:
	## Lift the print: brush the surface (move the mouse over it with the button held) until it's dusted.
	var dust: float = _dust.get(g["id"], 0.0)
	var known := dust >= 1.0 or not (_inv().dig_state.get(g["id"], {}).get("replies", {}) as Dictionary).is_empty()
	if known:  # the card comes off the surface once it is dusted
		_exam_mat("PROP_EvPrintCard", 150)
		UiKit.label("Dusted. Pick the best lift:", 20, UiKit.INK, _viewer)
		_dig_buttons(g, usable)
		return
	if EvidenceView.has_model(str(g.get("model", ""))):
		_exam_mat(str(g["model"]), 210)
	var pad := ColorRect.new()
	pad.color = Color(0.25, 0.25, 0.28).lerp(Color(0.8, 0.8, 0.82), dust)
	pad.custom_minimum_size = Vector2(762, 96)
	pad.mouse_filter = Control.MOUSE_FILTER_STOP
	_viewer.add_child(pad)
	var cap := UiKit.label("Hold the mouse button and brush here to dust the surface: %d%%" % int(dust * 100), 18, Color(0.95, 0.95, 0.95) if dust < 0.5 else UiKit.INK, pad)
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	cap.position = Vector2(16, 34)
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
	_inbox_btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35) if slips > 0 else Color.WHITE)


func _view_inbox() -> void:
	var l := _leads()
	if l == null:
		return
	UiKit.label("REQUEST SLIPS", 28, UiKit.INK, _viewer)
	if l.my_slips.is_empty():
		UiKit.label("No slips waiting.", 19, Color(0.35, 0.35, 0.4), _viewer)
	for s: Dictionary in l.my_slips:
		var card := UiKit.panel(Color(1.0, 0.97, 0.85), UiKit.INK, 2)
		_viewer.add_child(card)
		var v := UiKit.vbox(card, 6)
		UiKit.label("To the %s, from %s (%s)" % [Roles.NAMES[s["to_role"]], s["from"], s["from_role"]], 18, Color(0.4, 0.4, 0.45), v)
		UiKit.label("%s  %s" % [Leads.kind_text(int(s["kind"])), s["subject"]], 19, UiKit.INK, v).custom_minimum_size = Vector2(722, 0)
		var row := UiKit.hbox(v, 8)
		var sid: String = s["id"]
		var answer: Dictionary = _last_item if not _last_item.is_empty() and _last_item.get("role", "") == s["to_role"] else {}
		if answer.is_empty():
			UiKit.label("(Open the item you want to send in your tools, then come back to pack it.)", 17, Color(0.35, 0.35, 0.4), v)
		else:
			var pb := _btn("Pack '%s' (1 sheet)" % str(answer["title"]).left(28), func() -> void: _pack_ui().open(answer, sid), row)
			pb.disabled = int(_inv().paper.get(s["to_role"], 0)) <= 0
		_btn("Tick: nothing here (free)", func() -> void: l.request_answer.rpc_id(1, sid, ""), row)
	UiKit.label("LEADS", 28, UiKit.INK, _viewer)
	if l.my_leads.is_empty():
		UiKit.label("No leads right now. If you run out of things to do, one turns up here.", 19, Color(0.35, 0.35, 0.4), _viewer)
	for ld: Dictionary in l.my_leads:
		var row := UiKit.hbox(_viewer, 8)
		var t := UiKit.label("• " + str(ld["text"]), 20, UiKit.INK, row)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(500, 0)
		var lid: String = ld["id"]
		if str(ld["tool"]) != "":
			_btn("Go", _go_lead.bind(ld), row).custom_minimum_size = Vector2(60, 34)
		elif str(ld["kind"]) == "ask":  # P24-05: a question for a teammate, already written
			_btn("Ask", func() -> void: l.request_lead_slip.rpc_id(1, lid), row).custom_minimum_size = Vector2(60, 34)
		_btn("Dismiss", func() -> void: l.request_dismiss.rpc_id(1, lid), row).custom_minimum_size = Vector2(90, 34)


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
				_job = ""
				_refresh_viewer()


func _director_roles() -> Array:
	var d := get_parent().get_node_or_null("Director") as Director
	return d.my_roles() if d else []


func _view_compose() -> void:
	var l := _leads()
	if l == null:
		return
	UiKit.label("REQUEST SLIP", 28, UiKit.INK, _viewer)
	var targets := l.slip_targets(multiplayer.get_unique_id())
	if targets.is_empty():
		UiKit.label("Nobody else holds a station right now.", 19, UiKit.INK, _viewer)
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
	_btn("Use a board item instead" if not use_board else "Use a suspect instead", func() -> void:
		_compose["board"] = not use_board
		_compose.erase("subject")
		_refresh_viewer(), head).custom_minimum_size = Vector2(240, 30)
	var r3 := UiKit.hbox(_viewer, 8)
	var subjects := l.subject_options(use_board)
	if subjects.is_empty():
		UiKit.label("Nothing pinned on the board yet.", 18, Color(0.35, 0.35, 0.4), r3)
	for pair: Array in subjects:
		_choice(r3, str(pair[1]).left(26), _compose.get("subject", "") == pair[0], func() -> void: _compose["subject"] = pair[0])
	var ready: bool = _compose.get("to", "") in targets and int(_compose.get("kind", -1)) >= 0 and _compose.get("subject", "") != ""
	var send := _btn("Send the slip", func() -> void:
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


## The picture behind a hotspot exam of something with no model: a blocky dusk scene with a viewfinder, the same for every case.
class StillFrame:
	extends Control

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h * 0.62), Color(0.55, 0.63, 0.70))
		draw_rect(Rect2(0, h * 0.62, w, h * 0.38), Color(0.43, 0.47, 0.50))
		for i: int in 7:
			var bw := w / 7.0
			var bh: float = h * [0.30, 0.42, 0.24, 0.38, 0.46, 0.28, 0.36][i]
			draw_rect(Rect2(i * bw, h * 0.62 - bh, bw - 6, bh), Color(0.42, 0.49, 0.56))
			for k: int in 3:
				draw_rect(Rect2(i * bw + 14 + k * 24, h * 0.62 - bh + 14, 12, 14), Color(0.86, 0.82, 0.62, 0.7 if (i + k) % 3 == 0 else 0.12))
		for x: int in range(0, int(w), 10):
			draw_line(Vector2(x, 0), Vector2(x, h), Color(1, 1, 1, 0.03))
		for y: int in range(0, int(h), 10):
			draw_line(Vector2(0, y), Vector2(w, y), Color(0, 0, 0, 0.05))
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var at := Vector2(14, 14) + c * (size - Vector2(28, 28))
			draw_line(at, at + Vector2(26 * (1 - 2 * c.x), 0), Color.WHITE, 2.0)
			draw_line(at, at + Vector2(0, 26 * (1 - 2 * c.y)), Color.WHITE, 2.0)
