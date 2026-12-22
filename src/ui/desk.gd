class_name Desk
extends Control
## P29-14: the worktop every hands-on screen sits on, like the Records Archive's counter: one big flat object with a
## name plate and a way out. What you can pick lies on it as things (PickCard), never as grey buttons.

signal closed

enum Top { WOOD, STEEL, TILE }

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
	return d


## Wipes the worktop for a new screen. With `leave` false there is no way out but picking something.
func lay_out(title: String, beside: String = "", leave: bool = true) -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	plate = title
	aside = beside
	if leave:
		PaperKit.tab("✕", func() -> void: closed.emit(), self, PaperKit.TAB_BLUE).position = Vector2(size.x - 76, 24)
	queue_redraw()


func resize(design: Vector2, share: float = 0.9) -> void:
	UiKit.fit(self, design, share)


func ink() -> Color:
	return Color(0.98, 0.93, 0.83) if top == Top.WOOD else BoardPiece.INK


## Three things side by side. `at` is the row's area; returns the cards.
func row(at: Rect2, labels: Array, pressed: Callable, numbered: bool = true) -> Array[PickCard]:
	var out: Array[PickCard] = []
	var gap := 26.0
	var w := (at.size.x - gap * (labels.size() - 1)) / maxf(1.0, labels.size())
	for i: int in labels.size():
		out.append(PickCard.make(self, Rect2(at.position + Vector2(i * (w + gap), 0), Vector2(w, at.size.y)), str(labels[i]), pressed.bind(i), i + 1 if numbered else 0))
	return out


func _draw() -> void:
	var col: Color = {Top.WOOD: (Palette.COLORS["wood"] as Color).darkened(0.26), Top.STEEL: (Palette.COLORS["steel"] as Color).lightened(0.12),
		Top.TILE: (Palette.COLORS["mint"] as Color).lerp(Color.WHITE, 0.25)}[top]
	draw_style_box(RetroScreen.box(Color(0.05, 0.04, 0.03, 0.4), Color.TRANSPARENT, 0, 18), Rect2(Vector2(8, 12), size))
	draw_style_box(RetroScreen.box(col.darkened(0.20), col.darkened(0.48), 4, 16), Rect2(Vector2.ZERO, size))
	var inner := Rect2(14, 14, size.x - 28, size.y - 28)
	draw_style_box(RetroScreen.box(col, col.darkened(0.28), 2, 10), inner)
	match top:
		Top.WOOD:
			for i: int in 5:
				var y := 14 + inner.size.y * (i + 1) / 6.0
				draw_line(Vector2(16, y), Vector2(size.x - 16, y), col.darkened(0.14), 2.0)
		Top.TILE:
			var s := 86.0
			for i: int in int(inner.size.x / s) + 1:
				for j: int in int(inner.size.y / s) + 1:
					if (i + j) % 2:
						draw_rect(Rect2(inner.position + Vector2(i, j) * s, Vector2(s, s)).intersection(inner.grow(-4)), col.darkened(0.06))
		Top.STEEL:
			for c: Vector2 in [Vector2(32, 32), Vector2(32, size.y - 32), Vector2(size.x - 32, size.y - 32)]:
				draw_circle(c, 7, col.darkened(0.3))
				draw_line(c - Vector2(4, 4), c + Vector2(4, 4), col.darkened(0.55), 2.5)
	if plate != "":
		var f := Fonts.typed()
		var w := f.get_string_size(plate, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var r := Rect2(54, 28, w + 60, 46)
		draw_style_box(RetroScreen.box(Color(0.86, 0.69, 0.33), Color(0.46, 0.33, 0.12), 3, 5), r)
		for x: float in [r.position.x + 13, r.end.x - 13]:
			draw_circle(Vector2(x, 51), 3.4, Color(0.45, 0.32, 0.12))
		draw_string(f, Vector2(84, 60), plate, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.25, 0.17, 0.09))
		if aside != "":
			draw_string(Fonts.hand(), Vector2(r.end.x + 24, 61), aside, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, ink())
