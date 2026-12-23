class_name TapeGame
extends MiniGame
## D2, Search the scene: video tapes of the place as it is now, on an old TV. The manual knows how it looked before. One
## thing on every tape has changed. The answer is which one, a digit per tape.

const ROOMS: Array[String] = ["HOUSE", "OFFICE", "BACKYARD"]
const THINGS: Dictionary = {
	"HOUSE": ["CLOCK", "PICTURE", "LAMP", "FLOWERS", "DOOR", "MUGS"],
	"OFFICE": ["CLOCK", "PICTURE", "LAMP", "MUGS", "DOOR", "BIN"],
	"BACKYARD": ["GNOMES", "SOCKS", "FLOWERS", "BIN", "DOOR", "LAMP"],
}
const STATES: Dictionary = {
	"CLOCK": ["3 o'clock", "6 o'clock", "9 o'clock"], "PICTURE": ["straight", "crooked", "upside down"], "LAMP": ["on", "off", "knocked over"],
	"FLOWERS": ["1", "2", "3"], "DOOR": ["shut", "ajar", "wide open"], "MUGS": ["1", "2", "3"], "BIN": ["empty", "full", "tipped over"],
	"GNOMES": ["1", "2", "3"], "SOCKS": ["1", "2", "3"],
}
const JUNK: Array[String] = ["BOX", "CAT", "PIZZA"]
const LISTED: Array[int] = [3, 4, 5]
const MESS: Array[int] = [0, 2, 3]
const ASK_OF: Dictionary = {"rain": "Did it rain that night?", "fog": "Was it foggy that night?", "clear": "Was it a clear night?"}


func title() -> String:
	return "Search the scene"


func praise() -> String:
	return "THAT WASN'T THERE BEFORE!"


func blunder() -> String:
	return "arrested the furniture"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for room: String in mixed(rng, ROOMS).slice(0, 1 if level == EASY else 3):
		var things := mixed(rng, THINGS[room]).slice(0, LISTED[level])
		var was := {}
		for t: String in things:
			was[t] = rng.randi_range(0, 2)
		var steps: Array = [{"head": "How it looked before", "do": "before", "map": was, "rows": things.map(func(t: String) -> Dictionary:
			return row("%s: %s." % [t, STATES[t][was[t]]], ["thing", t, was[t]]))}]
		if level >= TRICKY:
			var w: String = pick(rng, ASK_OF.keys())
			var t: String = things[0]
			var to: int = other(rng, [0, 1, 2], was[t])
			steps.append({"head": ASK_OF[w], "do": "weather", "map": [w, t, to], "rows": [row("Yes: then %s: %s." % [t, STATES[t][to]], ["thing", t, to])]})
		if level == BRUTAL:
			var o := rng.randi_range(1, 2)
			steps.append({"head": "The cleaner has been in.", "do": "harmless", "map": {"odd": things[o], "even": things[3 - o]}, "rows": [
				row("Odd case number: ignore the %s. Even: ignore the %s." % [things[o], things[3 - o]])]})
		out.append({"tab": room if level > EASY else "", "which": [room], "steps": steps, "title": title(), "foot": "Not on the list? It was always there."})
	return out


static func number_of(picks: Array) -> int:
	var n := 0
	for i: int in range(picks.size() - 1, -1, -1):
		n = n * 10 + int(picks[i])
	return n


func count(seen: Dictionary) -> int:
	return int(pow(10, (seen["tapes"] as Array).size()))


## [how everything was, the thing to ignore] on this night.
static func _before(p: Dictionary, facts: Dictionary) -> Array:
	var was := {}
	var skip := ""
	for s: Dictionary in p["steps"]:
		match str(s["do"]):
			"before":
				was = (s["map"] as Dictionary).duplicate()
			"weather":
				if s["map"][0] == facts["weather"]:
					was[s["map"][1]] = s["map"][2]
			"harmless":
				skip = s["map"][facts["number"]]
	return [was, skip]


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var picks: Array = []
	for t: Dictionary in seen["tapes"]:
		var b := _before(page_for(all_pages, t), facts)
		var odd: Array = range((t["things"] as Array).size()).filter(func(i: int) -> bool:
			var x: Array = t["things"][i]
			return x[0] != b[1] and (b[0] as Dictionary).has(x[0]) and b[0][x[0]] != x[1])
		if odd.size() != 1:
			return []
		picks.append(odd[0])
	return [number_of(picks)]


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var tapes: Array = []
	for p: Dictionary in mixed(rng, all_pages):
		var b := _before(p, facts)
		var was: Dictionary = b[0]
		var it: String = pick(rng, was.keys().filter(func(t: String) -> bool: return t != b[1]))
		var things: Array = was.keys().map(func(t: String) -> Array: return [t, other(rng, [0, 1, 2], was[t]) if t in [it, b[1]] else was[t]])
		for j: String in mixed(rng, JUNK).slice(0, MESS[level]):
			things.append([j, 0])
		tapes.append({"page": p["which"][0], "things": mixed(rng, things)})
	var seen := {"tapes": tapes}
	return {"seen": seen, "answer": left(all_pages, seen, facts)[0], "trap": -1}
