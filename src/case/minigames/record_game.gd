class_name RecordGame
extends MiniGame
## I5, Find the right record: a slip that says who they want, and a drawer full of files with nothing but codes on them.
## The manual knows how this office turns a person into a code.

const OFFICES: Array[String] = ["TOWN HALL", "LIBRARY", "HOSPITAL"]
const TOWNS: Array[String] = ["EGGTON", "SOGGY BAY", "MUDFORD"]
const DECADES: Array[String] = ["the 60s", "the 70s", "the 80s"]
const WORK: Array[String] = ["BAKER", "PLUMBER", "CLOWN"]
const NAMES: Array[String] = ["Pat Sock", "Lee Pickle", "Sam Gravy", "Robin Mop", "Alex Trout", "Kim Biscuit"]
const LETTERS: Array[Array] = [["K", "M", "W", "X"], ["K", "M", "W", "X"], ["B", "D", "P", "T"]]
const STICKERS: Array[Array] = [["sun", "fish", "key"], ["sun", "fish", "key"], ["moon", "banana", "fish", "whale"]]
const FILES: Array[int] = [4, 6, 12]
const TABS: Array[String] = ["GOLD", "BLUE"]


func title() -> String:
	return "Find the right record"


func praise() -> String:
	return "FOUND THE FILE!"


func blunder() -> String:
	return "opened a stranger's file"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for office: String in mixed(rng, OFFICES).slice(0, level + 1):
		var l := mixed(rng, [0, 1, 2, 3])
		var d := mixed(rng, range(1, 10))
		var steps: Array = [
			step("The letter is the town.", "keep", "letter", "town", {"0": l[0], "1": l[1], "2": l[2]}, [
				row("  ".join(range(3).map(func(i: int) -> String: return "%s: %s." % [TOWNS[i], LETTERS[level][l[i]]])))]),
			step("The number is when they were born.", "keep", "digit", "born", {"0": d[0], "1": d[1], "2": d[2]}, [
				row("  ".join(range(3).map(func(i: int) -> String: return "%s: %d." % [DECADES[i].trim_prefix("the "), d[i]])))])]
		if level >= TRICKY:
			var s := mixed(rng, range((STICKERS[level] as Array).size()))
			steps.append(step("The sticker is their job.", "keep", "sticker", "work", {"0": s[0], "1": s[1], "2": s[2]}, range(3).map(func(i: int) -> Dictionary:
				return row(WORK[i], ["symbols", STICKERS[level][s[i]]]))))
		if level == BRUTAL:
			var t := rng.randi_range(0, 1)
			steps.append(step("Two people, same name?", "keep", "tab", "number", {"odd": t, "even": 1 - t}, [
				row("Odd case number: %s tab. Even: %s tab." % [TABS[t], TABS[1 - t]])]))
		out.append({"tab": office if level > EASY else "", "which": [office], "steps": steps, "title": title(), "foot": "Everything has to fit."})
	return out


func things_in(seen: Dictionary) -> Array:
	return seen["files"]


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var seen := {"page": p["which"][0], "name": pick(rng, NAMES), "town": rng.randi_range(0, 2), "born": rng.randi_range(0, 2), "work": rng.randi_range(0, 2)}
	var digits: Array = (p["steps"][1]["map"] as Dictionary).values()  # only numbers that mean something here
	var make := func() -> Dictionary: return {"letter": rng.randi_range(0, 3), "digit": pick(rng, digits), "sticker": rng.randi_range(0, (STICKERS[level] as Array).size() - 1), "tab": rng.randi_range(0, 1)}
	var it: Dictionary = make.call()
	while not (p["steps"] as Array).all(func(s: Dictionary) -> bool: return stays(s, it, seen, facts)):
		it = make.call()
	var files := mixed(rng, _crowd(rng, p, seen, facts, FILES[level], make, it))
	seen["files"] = files
	return {"seen": seen, "answer": left([p], seen, facts)[0], "trap": -1}
