class_name Agency
## P2-07/P2-12: the host's persistent agency (reputation + case history) in user://agency.json.

static var path: String = "user://agency.json"  # the autotest swaps in its own file
const WALL_SIZE: int = 10

var reputation: int = 0
var history: Array = []  # [{case_id, number, title, solved, score, team, when}]


static func load_or_new() -> Agency:
	var a := Agency.new()
	if FileAccess.file_exists(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			a.reputation = int((d as Dictionary).get("reputation", 0))
			a.history = (d as Dictionary).get("history", [])
	return a


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"reputation": reputation, "history": history}, "  "))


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
