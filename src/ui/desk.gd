class_name Desk
extends Control
## P29-14, P30-03: the board every hands-on screen sits on: a thick rounded panel of wood, steel or tile with a name tag
## and a way out. What you can pick lies on it as things (PickCard), never as grey buttons.

signal closed

enum Top { WOOD, STEEL, TILE, FOLDER }  # FOLDER is a form: the same card frame as a case file

var top: Top = Top.WOOD
var plate: String = ""
var aside: String = ""  # a few words beside the plate


## `share` is how much of the window it may fill.
static func make(parent: Node, design: Vector2, kind: Top = Top.WOOD, share: float = 0.9) -> Desk:
	var d := Desk.new()
	d.top = kind
	d.visible = false
	parent.add_child(d)
	UiKit.fit(d, design, share)
	UiKit.backdrop(d)
	return d


## Wipes the worktop for a new screen. With `leave` false there is no way out but picking something.
func lay_out(title: String, beside: String = "", leave: bool = true) -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	plate = title
	aside = beside
	if leave:
		PaperKit.tab("✕", func() -> void: closed.emit(), self, PaperKit.TAB_BLUE).position = Vector2(size.x - 84, 6 if top == Top.FOLDER else 22)
	queue_redraw()


func resize(design: Vector2, share: float = 0.9) -> void:
	UiKit.fit(self, design, share)


func ink() -> Color:
	return Color(0.98, 0.93, 0.83) if top == Top.WOOD else Look.INK


## Three things side by side. `at` is the row's area; returns the cards.
func row(at: Rect2, labels: Array, pressed: Callable, numbered: bool = true) -> Array[PickCard]:
	var out: Array[PickCard] = []
	var gap := 26.0
	var w := (at.size.x - gap * (labels.size() - 1)) / maxf(1.0, labels.size())
	for i: int in labels.size():
		out.append(PickCard.make(self, Rect2(at.position + Vector2(i * (w + gap), 0), Vector2(w, at.size.y)), str(labels[i]), pressed.bind(i), i + 1 if numbered else 0))
	return out


func _draw() -> void:
	if top == Top.FOLDER:
		Look.frame(self, Rect2(0, 18, size.x, size.y - 18), Look.FRAME, Look.PAPER, 16, 22)
		var end := Look.tag(self, Vector2(34, 0), plate, 28)
		if aside != "":
			draw_string(Fonts.hand(), Vector2(end + 22, 68), aside, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, PaperKit.FAINT)
		return
	var face: Color = {Top.WOOD: Look.WOOD, Top.STEEL: Look.STEEL, Top.TILE: Color(0.62, 0.74, 0.70)}[top]
	Look.frame(self, Rect2(Vector2.ZERO, size), face.darkened(0.22) if top == Top.WOOD else face.lightened(0.10), face, 16, 24)
	match top:
		Top.WOOD:
			for i: int in 5:
				var y := 16 + (size.y - 32) * (i + 1) / 6.0
				draw_line(Vector2(20, y), Vector2(size.x - 20, y), Color(face.darkened(0.3), 0.55), 2.0)
				draw_line(Vector2(20, y + 2), Vector2(size.x - 20, y + 2), Color(face.lightened(0.2), 0.25), 1.5)
		Top.TILE:
			var inner := Rect2(20, 20, size.x - 40, size.y - 40)
			for i: int in range(1, int(inner.size.x / 86.0) + 1):
				draw_line(Vector2(20 + i * 86, 20), Vector2(20 + i * 86, inner.end.y), Color(1, 1, 1, 0.13), 3.0)
			for j: int in range(1, int(inner.size.y / 86.0) + 1):
				draw_line(Vector2(20, 20 + j * 86), Vector2(inner.end.x, 20 + j * 86), Color(1, 1, 1, 0.13), 3.0)
	if plate != "":
		var end := Look.tag(self, Vector2(44, 26), plate, 28)
		if aside != "":
			draw_string(Fonts.hand(), Vector2(end + 24, 58), aside, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, ink())
