class_name CaseRecords
## P21-01/P21-02: what goes in the filing cabinet after a case, and who may read which part of it. Host side.
## A case can be played again, so what the agency accused and what was on its board stay sealed for anybody who wasn't
## on that team. The team, the score and the worst mistake are on the wall for everyone.

const FRAMES: int = 5  # Case Wall
const INDEX_ROWS: int = 200  # how far back the binder goes
const BOARD_DIR: String = "user://boards"


## The line everyone remembers. `sums` is the whole team's counts added up.
static func worst_mistake(c: Dictionary, solved: bool, correct: Dictionary, chosen: Dictionary, left: float, parts: Dictionary, sums: Dictionary, paper_left: int) -> String:
	if chosen.is_empty() and not solved:
		return "Ran out of time while still pointing at things."
	if not correct.get("who", true):
		return "Incorrectly accused %s." % _described(c, str(chosen.get("who", "somebody")))
	if not solved:
		if not correct.get("how", true) and not correct.get("why", true):
			return "Got the right person and no idea how or why."
		return "Got the right person for the wrong reason." if correct.get("how", true) else "Got the right person doing the wrong thing."
	if left < 60.0:
		return "Finished with %d seconds to spare." % maxi(0, int(left))
	if int(parts.get("calls_wrong", 0)) > 0:
		return "Called a perfectly honest clue a liar."
	if paper_left == 0:
		return "Used every sheet of paper in the building."
	if int(parts.get("key_found", 1)) == 0:
		return "Not one right string on the board."
	if int(sums.get("coffee", 0)) >= 4:
		return "Needed %d coffees. Nobody slept until Thursday." % int(sums["coffee"])
	if int(sums.get("dig", 0)) >= 12:
		return "Went digging %d times. Some of it was the garden." % int(sums["dig"])
	return "No mistakes. Everyone is a little suspicious about that."


## "Kevin Pham, age 9"
static func _described(c: Dictionary, who: String) -> String:
	for s: Dictionary in c.get("suspects", []):
		if s["name"] == who:
			var job := str(s.get("occupation", ""))
			for stop: String in [",", ". "]:
				job = job.get_slice(stop, 0)
			var first := job.get_slice(" ", 0)
			if first != first.to_upper() and not first.contains("'"):
				job = job.left(1).to_lower() + job.substr(1)
			return "%s, %s" % [who, job] if job != "" else who
	return who


## What hangs on the wall and goes to every player.
static func frame(r: Dictionary) -> Dictionary:
	var out := row(r)
	out["people"] = _people(r)
	return out


## One line in the binder.
static func row(r: Dictionary) -> Dictionary:
	return {"id": int(r["id"]), "number": str(r["number"]), "title": str(r["title"]), "solved": bool(r["solved"]),
		"gold": bool(r.get("gold", false)), "score": int(r["score"]), "mistake": str(r.get("mistake", "")), "when": str(r.get("when", ""))}


## The whole record for one reader. `tag` is their public player tag.
static func detail(r: Dictionary, tag: String) -> Dictionary:
	var out := frame(r)
	out["category"] = str(r.get("category", ""))
	out["seconds"] = float(r.get("seconds", -1.0))
	out["team"] = r.get("team", [])
	out["sealed"] = not was_there(r, tag)
	if not out["sealed"]:
		out["chosen"] = r.get("chosen", {})
		out["correct"] = r.get("correct", {})
		out["kept"] = str(r.get("sealed", "")) != ""  # P32-05: nobody marked this one
	return out


static func was_there(r: Dictionary, tag: String) -> bool:
	return tag != "" and (r.get("people", []) as Array).any(func(p: Dictionary) -> bool: return str(p.get("tag", "")) == tag)


## Tags stay in the file: they'd let a reader match a face to a player.
static func _people(r: Dictionary) -> Array:
	return (r.get("people", []) as Array).map(func(p: Dictionary) -> Dictionary:
		return {"name": str(p.get("name", "")), "roles": p.get("roles", []), "title": str(p.get("title", "")),
			"look": Closet.clean(p.get("look", {})), "pose": clampi(int(p.get("pose", 0)), 0, 2)})


## agency.json is a file people can edit, and older ones have no ids: keep what looks like a record.
static func clean_history(raw: Variant) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	var next := 1
	for v: Variant in raw:
		if not v is Dictionary or not (v as Dictionary).has_all(["number", "title", "solved", "score"]):
			continue
		var r: Dictionary = v
		r["id"] = maxi(next, int(r["id"]) if r.get("id") is float or r.get("id") is int else next)
		next = int(r["id"]) + 1
		if not r.get("people") is Array:
			r["people"] = []
		r["people"] = (r["people"] as Array).filter(func(p: Variant) -> bool: return p is Dictionary)
		for k: String in ["chosen", "correct"]:
			if not r.get(k) is Dictionary:
				r[k] = {}
		out.append(r)
	return out


static func board_path(id: int) -> String:
	return "%s/rec_%d.jpg" % [BOARD_DIR, id]


static func keep_board(id: int, tex: Texture2D) -> void:
	DirAccess.make_dir_recursive_absolute(BOARD_DIR)
	tex.get_image().save_jpg(board_path(id), 0.85)


static func board_bytes(id: int) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(board_path(id)) if FileAccess.file_exists(board_path(id)) else PackedByteArray()
