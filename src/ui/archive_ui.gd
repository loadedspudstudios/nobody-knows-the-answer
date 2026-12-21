class_name ArchiveUI
extends CanvasLayer
## Phase 13 screen (any role holder, never ghosts): find-the-file in the Records Archive. Crank open 1 of 3 aisles,
## pick 1 of 3 shelves (by filing date), open 1 of 3 boxes (by code). Shows only what the host sent this client:
## the labels and this player's last result, never which aisle, shelf or box is right.

var _panel: PanelContainer
var _view: Dictionary = {}
var _shelf: int = -1
var _lock_until: float = 0.0
var _box_buttons: Array[Button] = []
var _lock_label: Label


func _archive() -> Archive:
	return get_parent().get_node("Archive") as Archive


func _ready() -> void:
	layer = 6
	_panel = UiKit.panel(Color(0.93, 0.89, 0.8))
	_panel.visible = false
	add_child(_panel)
	UiKit.place(_panel, Vector2(0.5, 0.5), Vector2(-500, -290), Vector2(1000, 580))
	_archive().view_changed.connect(_on_view)
	_archive().public_changed.connect(func() -> void:
		if _panel.visible:
			_build())
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func is_open() -> bool:
	return _panel.visible


func close() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
	_set_modal(false)


func _set_modal(on: bool) -> void:
	Activity.report(self, "room", on)  # P14-01
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = not on


func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible and event.is_action_pressed("pause_menu"):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _panel.visible:
		return
	var left := _lock_until - Time.get_ticks_msec() / 1000.0
	if _lock_label:
		_lock_label.text = "Dust everywhere. Try again in %ds" % ceili(left) if left > 0.0 else ""
	for b: Button in _box_buttons:
		if is_instance_valid(b):
			b.disabled = left > 0.0


func _on_view(v: Dictionary) -> void:
	if v.is_empty():
		_view = v
		close()
		return
	if int(v.get("open_aisle", -1)) != int(_view.get("open_aisle", -1)):
		_shelf = -1  # a different aisle: start the shelf pick again
	_view = v
	_lock_until = Time.get_ticks_msec() / 1000.0 + float(v.get("lock_s", 0.0))
	if v.get("open", false) and not _panel.visible:
		_panel.visible = true
		_set_modal(true)
		_build()
	elif _panel.visible:
		_build()


func _build() -> void:
	for c: Node in _panel.get_children():
		c.queue_free()
	_box_buttons = []
	var v := _view
	var a := _archive()
	var root := UiKit.vbox(_panel, 10)
	var head := UiKit.hbox(root, 16)
	UiKit.label("RECORDS ARCHIVE", 26, UiKit.INK, head)
	UiKit.label("Preserve. Protect. Solve.", 16, Color(0.45, 0.38, 0.28), head)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	UiKit.button("Close [Esc]", close, head).custom_minimum_size = Vector2(150, 40)
	if v.get("found", false):
		var screen := UiKit.panel(Color(0.98, 0.96, 0.9), Color(0.7, 0.15, 0.12), 4)
		root.add_child(screen)
		var sv := UiKit.vbox(screen, 6)
		UiKit.label("FILE FOUND", 30, Color(0.7, 0.15, 0.12), sv)
		UiKit.label(str(v.get("last", "")) if str(v.get("last", "")).begins_with("FOUND") or str(v.get("last", "")).begins_with("Already") else "Somebody on the team already found this case's file.", 18, UiKit.INK, sv)
		UiKit.label("It's at the station of whoever handles that kind of record. Ask them to read it out or print it.", 16, Color(0.35, 0.3, 0.25), sv)
		return
	UiKit.label("Someone on the team has the reference: an aisle, a filing date and a box code. Ask them.", 17, UiKit.INK, root)
	var open_aisle := int(v.get("open_aisle", 1))
	var jammed := int(v.get("jammed", -1))
	# 1. Aisle (cranking moves the shelving: mind your teammates).
	UiKit.label("1. Crank open an aisle", 19, UiKit.INK, root)
	var r1 := UiKit.hbox(root, 12)
	for i: int in 3:
		var open := i == open_aisle
		var b := UiKit.button(("● %s (open)" if open else "%s") % v["aisles"][i], func() -> void:
			Sfx.play_ui(get_tree(), "click")
			a.request_crank.rpc_id(1, i), r1)
		b.custom_minimum_size = Vector2(312, 48)
		b.add_theme_font_size_override("font_size", 17)
		b.disabled = open or jammed != -1
	# 2. Shelf (filed Jan-Apr, May-Aug, Sep-Dec). The top shelf needs the ladder.
	UiKit.label("2. Pick a shelf (by the date it was filed)", 19, UiKit.INK, root)
	var r2 := UiKit.hbox(root, 12)
	var on_ladder: bool = v.get("on_ladder", false)
	for k: int in 3:
		var sub: String = ["bottom", "middle", "top: on the ladder" if on_ladder else "top: needs the ladder"][k]
		var b := UiKit.button("%s%s\n(%s)" % ["▶ " if k == _shelf else "", v["shelves"][k], sub], func() -> void:
			Sfx.play_ui(get_tree(), "click")
			_shelf = k
			_build(), r2)
		b.custom_minimum_size = Vector2(312, 56)
		b.add_theme_font_size_override("font_size", 16)
	# 3. Box (by code).
	UiKit.label("3. Open a box", 19, UiKit.INK, root)
	var r3 := UiKit.hbox(root, 12)
	for j: int in 3:
		var b := UiKit.button("BOX %s" % v["boxes"][j], func() -> void:
			Sfx.play_ui(get_tree(), "paper")
			a.request_pick.rpc_id(1, open_aisle, _shelf, j), r3)
		b.custom_minimum_size = Vector2(312, 48)
		b.disabled = _shelf == -1
		if _shelf != -1:
			_box_buttons.append(b)
	var last := str(v.get("last", ""))
	var st := UiKit.label(last if last != "" else ("Cranking..." if jammed != -1 else "Pick a shelf, then a box."), 18,
		Color(0.6, 0.2, 0.15) if last.begins_with("MISFILED") else UiKit.INK, root)
	st.custom_minimum_size = Vector2(940, 0)
	_lock_label = UiKit.label("", 17, Color(0.6, 0.35, 0.15), root)
