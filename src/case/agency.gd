class_name Agency
## P2-07/P2-12: the host's persistent agency (reputation + case history) in user://agency.json.

static var path: String = "user://agency.json"  # the autotest swaps in its own file
var reputation: int = 0
var scores: Dictionary = {}  # P18-01: Break Room high scores, game id -> [{tag, name, score}], best first
var runs: Dictionary = {}  # P20-03: case id -> the seed it was last dealt with, so a replay differs
var played: Dictionary = {}  # P34-06: case id -> the mini games of that deal, so a replay starts with other ones
## P21-01, oldest first: {id, case_id, number, title, category, solved, gold, score, team: [names], when, seconds, reason,
## mistake, chosen: {who, how, why}, correct: {...}, people: [{name, tag, roles, look, title, earned, pose}]}.
## The host's file only. What a player may read of it is cut out by CaseRecords.
var history: Array = []


static func load_or_new() -> Agency:
	var a := Agency.new()
	if FileAccess.file_exists(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			a.reputation = int((d as Dictionary).get("reputation", 0))
			a.history = CaseRecords.clean_history((d as Dictionary).get("history", []))
			var raw: Variant = (d as Dictionary).get("runs", {})
			a.runs = raw if raw is Dictionary else {}
			var games: Variant = (d as Dictionary).get("played", {})
			a.played = games if games is Dictionary else {}
			a.scores = _clean_scores((d as Dictionary).get("scores", {}))
	return a


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"reputation": reputation, "history": history, "scores": scores, "runs": runs, "played": played}, "  "))


## Files a finished case and returns its record id.
func record(r: Dictionary, rep: int) -> int:
	reputation += rep
	r["id"] = int(history.back()["id"]) + 1 if not history.is_empty() else 1
	r["when"] = Time.get_datetime_string_from_system()
	history.append(r)
	save()
	return r["id"]


func find(id: int) -> Dictionary:
	for i: int in range(history.size() - 1, -1, -1):
		if int(history[i]["id"]) == id:
			return history[i]
	return {}


## P34-12: the culprits of a case this office has named correctly, in the order it caught them.
func caught(case_id: String) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in history:
		var who := str((r.get("chosen", {}) as Dictionary).get("who", ""))
		if r.get("solved", false) and str(r.get("case_id", "")) == case_id and who != "" and not who in out:
			out.append(who)
	return out


func public() -> Dictionary:
	## What everyone gets: reputation, the frames on the Case Wall, and how many cases and gold badges there have been.
	return {
		"reputation": reputation, "wall": history.slice(maxi(0, history.size() - CaseRecords.FRAMES)).map(CaseRecords.frame),
		"cases": history.size(), "golds": history.filter(func(r: Dictionary) -> bool: return bool(r.get("gold", false))).size(),
	}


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
