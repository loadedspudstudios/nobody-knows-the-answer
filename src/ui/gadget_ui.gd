class_name GadgetUI
extends CanvasLayer
## P33-23, P33-24: what you do on a thing instead of on a computer: the oscilloscope, the TV and its VCR, the face board, the
## microscope. It is set down on the desk in front of you. Opened by the thing (Gadget), never by a computer.
## A thing can hold several digs and jobs; a job goes on here until it is finished.

const PAD: float = 36.0
const TOP: float = 84.0
const HEAD: float = 58.0  # the line with the button
const PAGE: float = 400.0  # a report, or a step without a table

var _desk: Desk
var _thing: String = ""
var _task: String = ""  # the dig or the job in front of you
var _sig: String = ""  # what is on the desk now, so only a real change lays it out again


func _ready() -> void:
	layer = 6
	_desk = Desk.make(self, Vector2(MiniView.WIDE + PAD * 2, 600), Desk.Top.WOOD, 0.95)
	_desk.closed.connect(close)
	_games().games_changed.connect(func(_id: String) -> void: _refresh(true))
	(get_parent().get_node("Casework") as Casework).jobs_changed.connect(func(_id: String) -> void: _refresh(true))
	Session.state_changed.connect(func(n: Session.State, _o: Session.State) -> void:
		if n != Session.State.INVESTIGATION:
			close())


func _games() -> MiniGames:
	return get_parent().get_node("MiniGames") as MiniGames


func _pack() -> PackUI:
	return get_parent().get_node("PackUI") as PackUI


func is_open() -> bool:
	return _desk.visible


func open(thing: String, task: String = "") -> void:
	var all := _games().on_thing(thing)
	if all.is_empty() or is_open():
		return
	_thing = thing
	_task = task if task != "" else str(all[0]["id"])
	_sig = ""
	_desk.visible = true
	_set_modal(true)
	_refresh()
	Sfx.play_ui(get_tree(), "thunk", -8.0)


## The mini game of a job's step, or of a dig ({} for a step without one).
func _game() -> Dictionary:
	var job := (get_parent().get_node("Casework") as Casework).mine(_task)
	if job.is_empty():
		return _games().mine(_task)
	return {} if job["done"] or not MiniGames.STEP_KIND.has(job["now"].get("type", "")) else _games().mine("%s/%d" % [_task, int(job["step"])])


func _refresh(moved_on: bool = false) -> void:
	if not is_open():
		return
	var all := _games().on_thing(_thing)
	if not all.any(func(t: Dictionary) -> bool: return t["id"] == _task):
		if all.is_empty() and _games().games.is_empty():  # cleared, and about to be sent again
			return
		close()
		return
	var g := _game()
	var job := (get_parent().get_node("Casework") as Casework).mine(_task)
	if g.is_empty() and not job.is_empty() and not job["done"] and MiniGames.STEP_KIND.has(job["now"].get("type", "")):
		return  # that step is on its way
	var open := all.filter(func(t: Dictionary) -> bool: return not t["done"] and t["id"] != _task)
	var sig := str([_task, g.get("id", ""), g.get("done", false), job.get("done", false), open.size()])
	if sig == _sig:
		return
	if moved_on and _sig != "" and not sig.begins_with(_sig.rsplit(",", true, 1)[0]):
		Sfx.play_ui(get_tree(), "ding")
	_sig = sig
	var paper: bool = g.is_empty()
	var kind := str(g.get("kind", ""))
	_desk.resize(Vector2(MiniView.WIDE + PAD * 2, TOP + (PAGE if paper else HEAD + MiniView.tall(kind)) + PAD), 0.95)
	_desk.lay_out(str(_title(all)) if paper else str(MiniGame.of(kind).title()))
	if not open.is_empty():
		var next := PaperKit.tab("Next one  ▸", func() -> void:
			_task = str(open[0]["id"])
			_refresh(), _desk, Look.GOLD)
		next.position = Vector2(_desk.size.x - 290, 22)
	if paper:
		var sheet := Panel.new()
		sheet.add_theme_stylebox_override("panel", Look.slab(Look.PAPER, 3, 8, 0, 0, 4))
		sheet.position = Vector2(PAD, TOP)
		sheet.size = Vector2(MiniView.WIDE, PAGE)
		_desk.add_child(sheet)
		var step := CaseworkView.make(_task, MiniView.WIDE - 40)
		step.on_desk = true
		step.open_item.connect(func(eid: String) -> void: _pack().open(CaseworkView.item_of(self, eid)))
		step.position = Vector2(20, 14)
		step.size.x = MiniView.WIDE - 40
		sheet.add_child(step)
		return
	var view := MiniView.make(str(g["id"]))
	view.on_desk = true
	view.position = Vector2(PAD, TOP)
	view.size.x = MiniView.WIDE
	_desk.add_child(view)


func _title(all: Array) -> String:
	return all.filter(func(t: Dictionary) -> bool: return t["id"] == _task)[0]["title"]


func close() -> void:
	if not is_open():
		return
	_desk.visible = false
	_desk.lay_out("")
	_set_modal(false)


func _set_modal(on: bool) -> void:
	Activity.report(self, "station", on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	if p:
		p.input_enabled = not on


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("pause_menu") and not _pack().is_open():
		close()
		get_viewport().set_input_as_handled()
