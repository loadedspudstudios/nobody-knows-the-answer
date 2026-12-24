class_name CaughtRow
extends Control
## P34-12: "1 of 3 caught": a small booking photo for every culprit this office has caught in a case, and an empty one for
## each that is still out there. On the folder and on the page of an old case. Everyone in the office may see it: it is
## what the office found out itself, and it says nothing about who did it this time.

const PIC: Vector2 = Vector2(66, 76)


## `info` = Director.agency_public["caught"][case number]: {of, who: [{name, mug}]}.
static func make(parent: Control, at: Vector2, info: Dictionary, ink: Color = Look.INK, words_below: bool = false) -> CaughtRow:
	var row := CaughtRow.new()
	row.position = at
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var who: Array = info["who"]
	for i: int in int(info["of"]):
		var spot := Vector2(i * (PIC.x + 6), 0)
		if i >= who.size():
			PaperKit.photo(row, spot, PIC, [-2.0, 1.5, -1.0][i % 3], null, "mugshot")
			continue
		var pic := BoardPiece.build({"kind": "mugshot", "title": who[i]["name"], "mug": who[i]["mug"], "pin": {"piece": "mug", "big": str(who[i]["name"]).get_slice(" ", 0), "fact": "caught"}})
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		pic.scale = Vector2.ONE * PIC.y / BoardPiece.SIZE.y
		pic.position = spot
	PaperKit.line("%d of %d caught" % [who.size(), int(info["of"])], 26, row, Vector2(2, PIC.y + 8) if words_below else Vector2(int(info["of"]) * (PIC.x + 6) + 12, 22), false, ink)
	return row
