class_name LiftGame
extends MiniGame
## F1, Lift the print: something dirty with marks on it. Brush it clean, say what the marks look like, and the manual
## says which one to lift. The rest are gloves, shoes and the lab's own thumbs.

const SHAPES: Array[String] = ["ARCH", "LOOP", "WHORL"]
const LEANS: Array[String] = ["LEFT", "RIGHT"]
const LINES: Array[String] = ["THIN", "THICK"]
const DIRT: Dictionary = {"coffee": "coffee", "flour": "flour", "jam": "jam", "ink": "ink", "soot": "soot", "honey": "honey"}
const SPILLS: Array[Array] = [["coffee", "ink"], ["flour", "soot"], ["jam", "honey"]]
const TABS: Array[String] = ["WET", "DRY", "STICKY"]
const MARKS: Array[int] = [3, 5, 7]


func title() -> String:
	return "Lift the print"


func praise() -> String:
	return "GOT IT!"


func blunder() -> String:
	return "lifted the wrong print"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for i: int in level + 1:
		var spills: Array = SPILLS[i] if level > EASY else [SPILLS[0][0], SPILLS[1][0], SPILLS[2][0]]
		var gone := mixed(rng, range(3))
		var drop := {}
		var rows: Array = []
		for k: int in spills.size():
			drop[spills[k]] = gone[k]
			rows.append(row("%s: ignore every %s." % [str(DIRT[spills[k]]).capitalize(), SHAPES[gone[k]]], ["dirt", spills[k]]))
		var steps: Array = [step("What's all over it?", "drop", "shape", "page", drop, rows)]
		if level >= TRICKY:
			var odd := rng.randi_range(0, 1)
			steps.append(step("Is the case number odd or even?", "keep", "lines", "number", {"odd": odd, "even": 1 - odd}, [
				row("Odd: only %s lines." % LINES[odd], ["lines", odd]), row("Even: only %s lines." % LINES[1 - odd], ["lines", 1 - odd])]))
		var lean := rng.randi_range(0, 1)
		if level == BRUTAL:
			var stamp := str(pick(rng, CaseLibrary.STAMPS))
			var with := rng.randi_range(0, 1) == 1
			var scars := {}
			for s: String in CaseLibrary.STAMPS:
				scars[s] = with if s == stamp else not with
			steps.append(step("What's stamped on the folder?", "keep", "scar", "stamp", scars, [
				row("%s: it %s a scar." % [stamp, "has" if with else "doesn't have"], ["scar", with]), row("Anything else: it %s." % ["doesn't" if with else "does"], ["scar", not with])]))
			steps.append(step("Did it rain that night?", "keep", "lean", "weather", {"rain": lean, "fog": 1 - lean, "clear": 1 - lean}, [
				row("Rain: lift the one that leans %s." % LEANS[lean], ["lean", lean]), row("No rain: the one that leans %s." % LEANS[1 - lean], ["lean", 1 - lean])]))
		else:
			steps.append(step("Of what's left:", "keep", "lean", "", {"": lean}, [row("Lift the one that leans %s." % LEANS[lean], ["lean", lean])]))
		out.append({"tab": TABS[i] if level > EASY else "", "which": spills, "steps": steps, "title": title(),
			"foot": "Two left? One is smudged. Leave that one alone." if level > EASY else "The others are ours. We should wear gloves."})
	return out


func things_in(seen: Dictionary) -> Array:
	return seen["marks"]


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	return super(all_pages, seen, facts).filter(func(i: int) -> bool: return not seen["marks"][i]["smudge"])


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var seen := {"page": pick(rng, p["which"])}
	var make := func() -> Dictionary:
		return {"shape": rng.randi_range(0, 2), "lean": rng.randi_range(0, 1), "lines": rng.randi_range(0, 1), "scar": level > EASY and rng.randi_range(0, 1) == 1, "smudge": false}
	var it: Dictionary = make.call()
	while not (p["steps"] as Array).all(func(s: Dictionary) -> bool: return stays(s, it, seen, facts)):
		it = make.call()
	var smudged: Array = []
	if level > EASY:  # the same print again, no use to anybody
		var twin := it.duplicate()
		twin["smudge"] = true
		smudged = [twin]
	var marks := _crowd(rng, p, seen, facts, MARKS[level] - smudged.size(), make, it) + smudged
	var order := mixed(rng, range(marks.size()))
	seen["marks"] = order.map(func(i: int) -> Dictionary: return marks[i])
	seen["grime"] = rng.randi()  # where the dirt lies
	return {"seen": seen, "answer": order.find(0), "trap": order.find(marks.size() - 1) if level > EASY else -1}
