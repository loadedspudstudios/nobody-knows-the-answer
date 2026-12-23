class_name MatchGame
extends MiniGame
## F2, Match the pattern: a sample from the scene and a few references. None of them is a perfect twin: what the sample was
## found on spoils one part of it, and the manual says which part lies and what that means. The pictures are PatternView's.

## What can be told apart on each kind of sample: [name, [words], [numbers]], in the order of PatternView's `look`.
const PARTS: Dictionary = {
	"print": [["the shape", ["arch", "loop", "whorl"], [0, 1, 2]], ["the lean", ["left", "right"], [-16, 16]], ["the scar", ["no scar", "a scar"], [0, 30]]],
	"casing": [["the lines", ["upright", "slanted"], [0, 45]], ["the dent", ["round", "square", "star"], [0, 1, 2]], ["how many lines", ["few", "lots"], [4, 9]]],
	"shoe": [["the sole", ["bars", "waves", "dots", "diamonds"], [0, 1, 2, 3]], ["the heel", ["round", "square"], [0, 1]], ["the length", ["short", "long"], [0, 2]]],
	"fabric": [["the weave", ["knitted", "stripes", "checks", "zigzag"], [0, 1, 2, 3]], ["the background", ["blue", "green", "red"], [1, 2, 6]], ["the pattern colour", ["yellow", "black", "cream"], [3, 4, 5]]],
	"hair": [["the colour", ["brown", "blond", "grey"], [0, 1, 3]], ["the curls", ["straight", "curly"], [0, 3]], ["the middle", ["plain", "a line", "dots"], [0, 1, 2]]],
	"toolmark": [["the first gap", ["narrow", "wide"], [12, 34]], ["the middle gap", ["narrow", "wide"], [12, 34]], ["the last gap", ["narrow", "wide"], [12, 34]]],
	"blood": [["A", ["clumps", "smooth"], [1, 0]], ["B", ["clumps", "smooth"], [1, 0]], ["D", ["clumps", "smooth"], [1, 0]]],
	"dna": [["the top band", ["high", "low"], [6, 24]], ["the middle band", ["high", "low"], [40, 58]], ["the bottom band", ["high", "low"], [76, 94]]],
}
const TESTS: Array[String] = ["print", "casing", "shoe", "fabric", "hair", "toolmark", "blood", "dna"]
const NAMES: Dictionary = {"print": "FINGERPRINTS", "casing": "BULLET CASES", "shoe": "SHOE PRINTS", "fabric": "CLOTH", "hair": "HAIR", "toolmark": "TOOL MARKS", "blood": "BLOOD", "dna": "DNA"}
const GROUND: Array[String] = ["MUD", "CARPET", "GLASS"]
const REFS: Array[int] = [2, 3, 3]


func title() -> String:
	return "Match the pattern"


func praise() -> String:
	return "IT'S A MATCH!"


func blunder() -> String:
	return "matched the wrong one"


## `needs`: the kinds of sample this case has. Harder manuals have a page too many.
func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var tests: Array = needs.duplicate() if not needs.is_empty() else [TESTS[0]]
	while tests.size() < level + 1:
		tests.append(other(rng, TESTS.filter(func(t: String) -> bool: return not t in tests), ""))
	var out: Array = []
	for t: String in mixed(rng, tests):
		var names: Array = (PARTS[t] as Array).map(func(p: Array) -> String: return p[0])
		var lies := mixed(rng, range(3))
		var by := {}
		var rows: Array = []
		for i: int in 3:
			by[GROUND[i]] = lies[i]
			rows.append(row("%s: %s lies." % [GROUND[i].capitalize(), names[lies[i]]], ["ground", GROUND[i]]))
		var steps: Array = [_rule("What was it found on?", "liar", "ground", by, rows)]
		if level >= TRICKY:
			var odd := rng.randi_range(0, 1) == 1
			steps.append(_rule("Is the case number odd or even?", "liar_must", "number", {"odd": odd, "even": not odd}, [
				row("Odd: the liar %s." % ["is DIFFERENT on the right one", "was honest. It has to match"][int(odd)]),
				row("Even: the liar %s." % ["is DIFFERENT on the right one", "was honest. It has to match"][int(not odd)])]))
		if level == BRUTAL:
			var f := rng.randi_range(0, 2)
			steps.append(_rule("Did it rain that night?", "washed", "weather", {"rain": f}, [
				row("Rain: %s must be DIFFERENT too." % names[f]), row("No rain: nothing else to do.")]))
		out.append({"tab": NAMES[t], "which": [t], "steps": steps, "title": title(),
			"foot": "Everything else has to match." if level == EASY else "Whatever isn't in here has to match."})
	return out


static func _rule(head: String, what: String, by: String, map: Dictionary, rows: Array) -> Dictionary:
	return {"head": head, "do": what, "attr": "", "by": by, "map": map, "rows": rows}


## What the page wants of each part: 1 the same, 0 different, -1 doesn't matter.
static func wants(p: Dictionary, seen: Dictionary, facts: Dictionary) -> Array:
	var out: Array = [1, 1, 1]
	var liar := 0
	for s: Dictionary in p["steps"]:
		match str(s["do"]):
			"liar":
				liar = int(s["map"][seen["ground"]])
				out[liar] = -1
			"liar_must":
				out[liar] = 1 if s["map"][facts["number"]] else 0
			"washed":
				if (s["map"] as Dictionary).has(facts["weather"]):
					out[int(s["map"][facts["weather"]])] = 0
	return out


func things_in(seen: Dictionary) -> Array:
	return seen["refs"]


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var want := wants(page_for(all_pages, seen), seen, facts)
	return range((seen["refs"] as Array).size()).filter(func(i: int) -> bool:
		return range(3).all(func(k: int) -> bool: return want[k] == -1 or int(seen["refs"][i][k] == seen["sample"][k]) == want[k]))


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var test := want_page if want_page != "" else str(pick(rng, all_pages)["which"][0])
	var seen := {"page": test, "ground": pick(rng, GROUND)}
	var want := wants(page_for(all_pages, seen), seen, facts)
	var parts: Array = PARTS[test]
	var sample: Array = parts.map(func(p: Array) -> int: return int(pick(rng, p[2])))
	var like := func(same: Array) -> Array:
		return range(3).map(func(k: int) -> int: return sample[k] if int(same[k]) == 1 else int(other(rng, parts[k][2], sample[k])))
	var right: Array = want.map(func(w: int) -> int: return w if w != -1 else 0)
	var kinds: Array = [right]
	for k: int in mixed(rng, range(3)):  # each of the others is wrong in one part that counts
		if want[k] != -1 and kinds.size() < REFS[level]:
			var near := right.duplicate()
			near[k] = 1 - int(near[k])
			if want.has(-1):
				near[want.find(-1)] = 1
			kinds.append(near)
	var refs: Array = kinds.map(func(s: Array) -> Array: return like.call(s))
	var order := mixed(rng, range(refs.size()))
	seen["sample"] = sample
	seen["refs"] = order.map(func(i: int) -> Array: return refs[i])
	seen["turned"] = level == BRUTAL
	return {"seen": seen, "answer": order.find(0), "trap": -1}
