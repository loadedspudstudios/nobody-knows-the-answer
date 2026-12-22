class_name CaseLibrary
## P2-04: loads handcrafted cases from res://data/cases/*.json.
## Only the host ever calls load_full(); clients receive public summaries and their own role's evidence.
## Export note: add "data/cases/*.json" to the export preset's non-resource include filter.

const DIR: String = "res://data/cases"


static func load_all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var files := DirAccess.get_files_at(DIR)
	files.sort()
	for f: String in files:
		if f.begins_with("case_") and f.ends_with(".json"):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/" + f))
			if data is Dictionary:
				out.append(data as Dictionary)
			else:
				push_error("Bad case file: %s" % f)
	return out


static func summary(c: Dictionary) -> Dictionary:
	## Public folder info: safe to send to every client.
	return {
		"id": c["id"], "number": c["number"], "title": c["title"], "type": c["type"],
		"difficulty": int(c["difficulty"]), "est_minutes": int(c["est_minutes"]),
		"suspects": (c["suspects"] as Array).size(), "special": c["special_condition"],
		"unlock": int(c["unlock_reputation"]),
	}


static func briefing(c: Dictionary) -> Dictionary:
	## Public briefing: everyone sees this when the case starts.
	var suspects: Array = []
	for s: Dictionary in c["suspects"]:
		suspects.append({"name": s["name"], "occupation": s["occupation"], "look": s["look"]})
	var out := {
		"number": c["number"], "title": c["title"], "summary": c["briefing"]["summary"],
		"victim": c["briefing"]["victim"], "location": c["briefing"]["location"],
		"time_window": c["briefing"]["time_window"], "suspects": suspects,
		"timer_seconds": int(c["timer_seconds"]),
	}
	if c.has("mood_now"):  # P19-02
		out["mood"] = Pacing.mood_public(c["mood_now"])
	return out


static func solution_text(c: Dictionary) -> Dictionary:
	## Only revealed at RESULTS.
	var s: Dictionary = c["solution"]
	var pick := func(list: Array, id: String, key: String) -> String:
		for e: Dictionary in list:
			if e["id"] == id:
				return e[key]
		return "?"
	return {
		"who": pick.call(c["suspects"], s["who"], "name"),
		"how": pick.call(c["methods"], s["how"], "label"),
		"why": pick.call(c["motives"], s["why"], "label"),
		"explanation": s["explanation"],
	}


static func stars(difficulty: int) -> String:
	return "★".repeat(difficulty) + "☆".repeat(maxi(0, 3 - difficulty))
