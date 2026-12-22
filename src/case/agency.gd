class_name Agency
## P2-07/P2-12: the host's persistent agency (reputation + case history) in user://agency.json.

static var path: String = "user://agency.json"  # the autotest swaps in its own file
const WALL_SIZE: int = 10

var reputation: int = 0
var scores: Dictionary = {}  # P18-01: Break Room high scores, game id -> [{tag, name, score}], best first
var runs: Dictionary = {}  # P20-03: case id -> the seed it was last dealt with, so a replay differs
var history: Array = []  # [{case_id, number, title, solved, score, team, when}]


static func load_or_new() -> Agency:
	var a := Agency.new()
	if FileAccess.file_exists(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			a.reputation = int((d as Dictionary).get("reputation", 0))
			a.history = (d as Dictionary).get("history", [])
			var raw: Variant = (d as Dictionary).get("runs", {})
			a.runs = raw if raw is Dictionary else {}
			a.scores = _clean_scores((d as Dictionary).get("scores", {}))
	return a


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"reputation": reputation, "history": history, "scores": scores, "runs": runs}, "  "))


func record(case_data: Dictionary, solved: bool, score: int, rep: int, team: Array, gold: bool = false) -> void:
	reputation += rep
	history.append({
		"case_id": case_data["id"], "number": case_data["number"], "title": case_data["title"],
		"solved": solved, "score": score, "team": team, "gold": gold, "when": Time.get_datetime_string_from_system(),
	})
	save()


func public() -> Dictionary:
	## What clients get: reputation + the most recent frames for the Case Wall.
	return {"reputation": reputation, "wall": history.slice(maxi(0, history.size() - WALL_SIZE))}


static func _clean_scores(raw: Variant) -> Dictionary:
	## The file can be old or edited by hand: keep only rows that look right.
	var out := {}
	if raw is Dictionary:
		for game: String in BreakGames.GAMES:
			var rows: Variant = (raw as Dictionary).get(game, [])
			var good: Array = []
			if rows is Array:
				for row: Variant in rows:
					if row is Dictionary and (row as Dictionary).get("name") is String and ((row as Dictionary).get("score") is float or (row as Dictionary).get("score") is int):
						good.append({"tag": str((row as Dictionary).get("tag", "")).left(16), "name": (row["name"] as String).left(24), "score": float(row["score"])})
			if not good.is_empty():
				out[game] = good.slice(0, BreakGames.KEEP)
	return out
