class_name LeadsUI
extends CanvasLayer
## P14-02/03: a small card stack at the right edge of the screen during a case: this player's open leads and any
## request slips waiting for them. Read-only (work them at the station). P14-06: an office ghost sees their haunt
## bingo card here instead. Everything shown arrived for this player alone.

const MAX_TASKS: int = 6  # more only turn up when testing

var _panel: PanelContainer
var _box: VBoxContainer


func _leads() -> Leads:
	return get_parent().get_node_or_null("Leads") as Leads


func _dist() -> Distractions:
	return get_parent().get_node_or_null("Distractions") as Distractions


func _inv() -> Investigation:
	return get_parent().get_node_or_null("Investigation") as Investigation


func _ready() -> void:
	layer = 2
	_panel = UiKit.panel(PaperKit.PAPER)  # P29-09: a slip of paper in the same hand as the rest
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)
	UiKit.place(_panel, Vector2(1, 0), Vector2(-356, 60), Vector2(340, 10))
	_box = UiKit.vbox(_panel, 4)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _leads()
	if l:
		l.changed.connect(refresh)
	var d := _dist()
	if d:
		d.bingo_changed.connect(refresh)
	var inv := _inv()
	if inv:
		inv.tasks_changed.connect(refresh)
		inv.digs_changed.connect(refresh)
		inv.dig_result.connect(func(_d: String, _i: int, _r: String) -> void: refresh())
		Casework.of(self).jobs_changed.connect(func(_id: String) -> void: refresh())
	Session.state_changed.connect(func(_n: Session.State, _o: Session.State) -> void: refresh())
	refresh()


func refresh() -> void:
	for c: Node in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var lines: Array = []  # [text, size, color]
	var d := _dist()
	if d and not d.my_bingo.is_empty():
		var done := (d.my_bingo as Array).filter(func(sq: Dictionary) -> bool: return sq["done"]).size()
		lines.append(["👻 HAUNT BINGO %d/3" % done, 18, UiKit.INK])
		for sq: Dictionary in d.my_bingo:
			lines.append(["%s %s" % ["☑" if sq["done"] else "☐", sq["text"]], 15, Color(0.2, 0.2, 0.3)])
	if _inv() and Session.state == Session.State.INVESTIGATION:  # P33-18: the set this player was dealt
		var tasks := _inv().my_tasks()
		if not tasks.is_empty():
			lines.append(["YOUR TASKS (%d/%d)" % [tasks.filter(func(t: Dictionary) -> bool: return t["done"]).size(), tasks.size()], 18, UiKit.INK])
			for t: Dictionary in tasks.slice(0, MAX_TASKS):
				lines.append(["%s %s" % ["☑" if t["done"] else "☐", str(t["title"]) + ("  (on %s)" % t["where"] if t["where"] != "" else "")], 15, Color(0.45, 0.45, 0.5) if t["done"] else Color(0.2, 0.2, 0.3)])
	var l := _leads()
	if l and Session.state == Session.State.INVESTIGATION:
		if not l.my_slips.is_empty():
			lines.append(["📨 REQUEST SLIPS (%d)" % l.my_slips.size(), 18, Color(0.6, 0.15, 0.1)])
			for s: Dictionary in l.my_slips:
				lines.append(["%s asks: %s (%s)" % [s["from"], Leads.kind_text(int(s["kind"])), s["subject"]], 15, Color(0.2, 0.2, 0.3)])
		if not l.my_leads.is_empty():
			lines.append(["🔎 LEADS (%d/%d)" % [l.my_leads.size(), Leads.MAX_LEADS], 18, UiKit.INK])
			for ld: Dictionary in l.my_leads:
				lines.append(["• " + str(ld["text"]).trim_prefix("Untried: "), 17, Color(0.2, 0.2, 0.3)])
	for ln: Array in lines:
		var lab := PaperKit.write(ln[0], int(ln[1]) + (5 if ln[1] == 18 else 2), _box, false, ln[2])
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.custom_minimum_size = Vector2(320, 0)
	_panel.visible = not lines.is_empty()
	_shrink.call_deferred()


func _shrink() -> void:
	## A PanelContainer only ever grows to fit; drop it back to its contents' height after a change.
	_panel.offset_bottom = _panel.offset_top + 10
	_panel.reset_size()
