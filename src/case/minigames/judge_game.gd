class_name JudgeGame
extends MiniGame
## L4, Convince the judge: the Lead's own mini game. Everybody else knows one thing about the judge (it's in the last
## page of their case file), the manual says what that makes the judge want to hear, and the Lead writes the request: one to three lines.

const LOOKS: Array[String] = ["A BIG WIG", "A SMALL HAT", "NO HAIR"]
const LINES: Array[Array] = [["YOUR HONOUR", "DEAR JUDGE", "HELLO AGAIN"], ["IT'S THE LAW", "IT'S FOR A FRIEND", "IT'S NEARLY LUNCH"], ["THANK YOU", "HURRY UP", "LOVE, THE OFFICE"]]
const WHO: Array[String] = [Roles.FORENSIC, Roles.INTEL, Roles.FIELD]
const ASK: Dictionary = {Roles.FORENSIC: "Ask Forensics: what was for lunch?", Roles.INTEL: "Ask Intelligence: what pet?", Roles.FIELD: "Ask Field: what mood?"}
const KNOWS: Dictionary = {
	Roles.FORENSIC: ["SOUP", "PIE", "NOTHING"], Roles.INTEL: ["CAT", "PARROT", "SNAIL"], Roles.FIELD: ["WHISTLING", "YAWNING", "CRYING"]}
const SAID: Dictionary = {Roles.FORENSIC: "Lunch was %s.", Roles.INTEL: "There's a %s at home.", Roles.FIELD: "Seen %s this morning."}


## What each role happens to know. It's the same judge for everybody.
static func gossip(rng: RandomNumberGenerator) -> Dictionary:
	return {Roles.FORENSIC: rng.randi_range(0, 2), Roles.INTEL: rng.randi_range(0, 2), Roles.FIELD: rng.randi_range(0, 2)}


static func words(knows: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for r: String in knows:
		out.append(str(SAID[r]) % KNOWS[r][int(knows[r])])
	return out


func title() -> String:
	return "Convince the judge"


func praise() -> String:
	return "SIGNED!"


func blunder() -> String:
	return "upset the judge"


## A grumpy judge has one go in them, and then needs a long lunch.
func patience(level: int) -> float:
	return 4.0 if level == BRUTAL else 1.0


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for look: String in mixed(rng, LOOKS).slice(0, level + 1):
		var who := mixed(rng, WHO)
		var steps: Array = []
		for i: int in level + 1:
			var say := mixed(rng, [0, 1, 2])
			steps.append({"head": "Line %d. %s" % [i + 1, ASK[who[i]]], "do": "line", "by": who[i], "map": say, "rows": range(3).map(func(k: int) -> Dictionary:
				return row("%s: %s." % [KNOWS[who[i]][k], LINES[i][say[k]]]))})
		if level >= TRICKY:
			var w: String = pick(rng, ["rain", "fog", "clear"])
			var swap := mixed(rng, [0, 1, 2])
			steps.append({"head": TapeGame.ASK_OF[w], "do": "swap", "map": [w, swap[0], swap[1]], "rows": [row("Then swap %s and %s." % [LINES[1][swap[0]], LINES[1][swap[1]]])]})
		out.append({"tab": look if level > EASY else "", "which": [look], "steps": steps, "title": title(), "foot": "It's one letter, so every line has to be right."})
	return out


static func number_of(says: Array) -> int:
	var n := 0
	for i: int in range(says.size() - 1, -1, -1):
		n = n * 3 + int(says[i])
	return n


func count(seen: Dictionary) -> int:
	return int(pow(3, int(seen["lines"])))


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var says: Array = []
	for s: Dictionary in page_for(all_pages, seen)["steps"]:
		match str(s["do"]):
			"line":
				says.append(int(s["map"][int(facts["gossip"][s["by"]])]))
			"swap":
				if s["map"][0] == facts["weather"]:
					says[1] = int(s["map"][2]) if says[1] == int(s["map"][1]) else int(s["map"][1]) if says[1] == int(s["map"][2]) else says[1]
	return [number_of(says)]


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var seen := {"page": p["which"][0], "lines": level + 1}
	return {"seen": seen, "answer": left([p], seen, facts)[0], "trap": -1}
