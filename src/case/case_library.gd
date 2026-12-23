class_name CaseLibrary
## P2-04: loads handcrafted cases from res://data/cases/*.json.
## Only the host ever calls load_full(); clients receive public summaries and their own role's evidence.
## Export note: add "data/cases/*.json" to the export preset's non-resource include filter.

const DIR: String = "res://data/cases"
## P20-01: what kind of case it is: the stamp on the folder, and the minigame that comes with it. The last four are
## designed in docs/08_Later_Categories.md and have no minigame yet.
const CATEGORIES: Dictionary = {
	"murder": {"name": "MURDER", "color": "red", "signature": "Time of death"},
	"missing": {"name": "MISSING", "color": "blue", "signature": "Last seen trail"},
	"theft": {"name": "THEFT", "color": "darkwood", "signature": "Getaway route"},
	"espionage": {"name": "ESPIONAGE", "color": "navy", "signature": "Leak trace"},
	"blackmail": {"name": "BLACKMAIL", "color": "charcoal", "signature": ""},
	"heist": {"name": "HEIST", "color": "plant", "signature": ""},
	"cold_case": {"name": "COLD CASE", "color": "slate", "signature": ""},
	"serial": {"name": "SERIAL", "color": "coral", "signature": ""},
}
## P20-06: a twist on the office's own rules, printed on the folder.
const CONDITIONS: Dictionary = {
	"muted": {"name": "LOST VOICE", "line": "One of you can't talk. Slips, the board and quick calls still work."},
	"short_paper": {"name": "PAPER SHORTAGE", "line": "Two sheets each. Choose well."},
	"landscape": {"name": "SIDEWAYS PRINTER", "line": "Prints come out wide and cut off. Read the rest aloud."},
}


## P33-03: what else is on the outside of the folder. Some rules in the Lead's manual ask for it.
const STAMPS: Array[String] = ["URGENT", "OVERDUE", "COPY"]
const WEATHER: Dictionary = {"rain": "Rain. All night.", "fog": "Fog. Thick fog.", "clear": "Clear. Lots of stars."}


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
		"unlock": int(c["unlock_reputation"]), "category": c.get("category", ""), "condition": c.get("condition", ""),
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
		"timer_seconds": int(c["timer_seconds"]), "difficulty": int(c["difficulty"]),
	}
	var f := facts(c)
	out["stamp"] = f["stamp"]
	out["weather"] = f["weather"]
	for k: String in ["condition", "muted_role"]:  # P20-06
		if c.has(k):
			out[k] = c[k]
	if c.has("mood_now"):  # P19-02
		out["mood"] = Pacing.mood_public(c["mood_now"])
	return out


## P33-03: public, and dealt with the rest of the case, so a replay has other weather.
static func facts(c: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s/%d/folder" % [c["id"], int(c.get("variant", {}).get("seed", 0))]).hash()
	var who := str(c["briefing"]["victim"]).get_slice(" (", 0).get_slice(",", 0)
	return {"number": "odd" if int(c["number"]) % 2 == 1 else "even", "stamp": STAMPS[rng.randi_range(0, 2)],
		"weather": WEATHER.keys()[rng.randi_range(0, 2)], "victim": who}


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
	return "★".repeat(difficulty) + "☆".repeat(maxi(0, CaseTiers.count() - difficulty))
