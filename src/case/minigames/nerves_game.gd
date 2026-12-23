class_name NervesGame
extends MiniGame
## D5 and L3, Question a suspect with Behind the glass: what a suspect does when each of three questions comes near them.
## Only the Lead at the glass sees it, only Field sees what the suspect is drinking, and the chart in the manual says what
## it means. The answer is a question and a way to ask it. Interrogation runs the interview around it.

const DRINKS: Array[String] = ["TEA", "COFFEE", "WATER"]
const SIGNS: Array[String] = ["SWEATING", "HUMMING", "BLUSHING", "SHAKING", "GULPING", "TAPPING"]
const WAYS: Array[String] = ["GOOD COP", "BAD COP", "SAY NOTHING"]  # the same three as Interrogation.STANCES


func title() -> String:
	return "Question a suspect"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for drink: String in mixed(rng, DRINKS).slice(0, level + 1):
		var nerve := mixed(rng, SIGNS).slice(0, 3)
		var ways := mixed(rng, [0, 1, 2])
		var map := {}
		for i: int in 3:
			map[nerve[i]] = ways[i]
		var steps: Array = [{"head": "What hurts, and how to ask it", "do": "nerve", "map": map, "rows": range(3).map(func(i: int) -> Dictionary:
			return row("%s: %s." % [nerve[i], WAYS[ways[i]]], ["nerve", nerve[i]]))}]
		if level == BRUTAL:
			var act := mixed(rng, nerve)
			steps.append({"head": "One of those is an act. Ignore it.", "do": "act", "map": {"odd": act[0], "even": act[1]}, "rows": [
				row("Odd case number: %s." % act[0]), row("Even: %s." % act[1])]})
		if level >= TRICKY:
			var w: String = pick(rng, ["rain", "fog", "clear"])
			var swap := mixed(rng, [0, 1, 2])
			steps.append({"head": TapeGame.ASK_OF[w], "do": "swap", "map": [w, swap[0], swap[1]], "rows": [row("Then swap %s and %s." % [WAYS[swap[0]], WAYS[swap[1]]])]})
		out.append({"tab": drink if level > EASY else "", "which": [drink], "steps": steps, "title": title(), "foot": "Anything else they do is only a habit."})
	return out


func count(_seen: Dictionary) -> int:
	return 9


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var nerve := {}
	for s: Dictionary in page_for(all_pages, seen)["steps"]:
		match str(s["do"]):
			"nerve":
				nerve = (s["map"] as Dictionary).duplicate()
			"act":
				nerve.erase(s["map"][facts["number"]])
			"swap":
				if s["map"][0] == facts["weather"]:
					for k: String in nerve:
						nerve[k] = s["map"][2] if nerve[k] == s["map"][1] else s["map"][1] if nerve[k] == s["map"][2] else nerve[k]
	var out: Array = []
	for q: int in 3:
		for sign: String in seen["signs"][q]:
			if nerve.has(sign):
				out.append(q * 3 + int(nerve[sign]))
	return out


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var fit := all_pages.filter(func(p: Dictionary) -> bool: return want_page in (p["which"] as Array))
	var p: Dictionary = pick(rng, all_pages) if fit.is_empty() else fit[0]
	var nerve: Array = (p["steps"][0]["map"] as Dictionary).keys()
	var habits := mixed(rng, SIGNS.filter(func(s: String) -> bool: return not s in nerve))
	var act := ""
	if level == BRUTAL:
		act = p["steps"][1]["map"][facts["number"]]
		nerve.erase(act)
	var signs: Array = [[pick(rng, nerve)], [], []]
	if level == TRICKY:
		signs = [signs[0], [habits[0]], [habits[1]]]
	elif level == BRUTAL:  # one that hurts, one that's an act, and nothing but habits
		signs = [mixed(rng, signs[0] + [habits[0]]), mixed(rng, [act, habits[1]]), mixed(rng, [habits[0], habits[2]])]
	var seen := {"page": p["which"][0], "signs": mixed(rng, signs)}
	return {"seen": seen, "answer": left([p], seen, facts)[0], "trap": -1}
