class_name MixGame
extends MiniGame
## F4, Mix the chemicals: bottles with odd symbols and no names. The manual knows the pouring order. Pour them right and the
## flask turns a colour; the case says what that colour means. An answer is an order, sent as its number (number_of()).

const SYMBOLS: Array[String] = ["moon", "banana", "fish", "whale", "sun", "flower", "key", "spoon"]  # in lookalike pairs
const FLASKS: Array[String] = ["ROUND FLASK", "POINTY FLASK", "SQUARE FLASK"]
const LIST: Array[int] = [4, 5, 7]
const BOTTLES: Array[int] = [2, 3, 5]


func title() -> String:
	return "Mix the chemicals"


func praise() -> String:
	return "IT CHANGED COLOUR!"


func blunder() -> String:
	return "made a horrible smell"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for flask: String in mixed(rng, FLASKS).slice(0, level + 1):
		var list: Array = []
		if level == EASY:  # one of each pair, so nothing looks like anything else
			for i: int in 4:
				list.append(SYMBOLS[i * 2 + rng.randi_range(0, 1)])
			list = mixed(rng, list)
		else:
			list = mixed(rng, SYMBOLS).slice(0, LIST[level])
		var rows: Array = [row("  ".join(list.map(func(s: String) -> String: return s.to_upper())), ["symbols"] + list)]
		var odd := rng.randi_range(0, 1) == 1
		var ways: Array[String] = ["RIGHT to LEFT", "LEFT to RIGHT"]
		var steps: Array = [{"head": "Find their bottles in this row.", "do": "row", "map": list, "rows": rows},
			{"head": "Is the case number odd or even?", "do": "way", "map": {"odd": odd, "even": not odd}, "rows": [
				row("Odd: pour from %s." % ways[int(odd)]), row("Even: pour from %s." % ways[int(not odd)])]}]
		if level >= TRICKY:
			var late := str(pick(rng, list))
			steps.append({"head": "Got a %s?" % late.to_upper(), "do": "late", "map": late, "rows": [row("The %s always goes LAST." % late.to_upper(), ["symbols", late])]})
		if level == BRUTAL:
			steps.append({"head": "Did it rain that night?", "do": "swap", "map": "rain", "rows": [row("Rain: now swap the first two."), row("No rain: leave them alone.")]})
		out.append({"tab": flask if level > EASY else "", "which": [flask], "steps": steps, "title": title(),
			"foot": "They won't have every bottle. Skip those." if level < BRUTAL else "A banana is not a moon. Ask twice."})
	return out


## The bottles in pouring order, following the page from the top.
static func order_of(p: Dictionary, bottles: Array, facts: Dictionary) -> Array:
	var out: Array = []
	for s: Dictionary in p["steps"]:
		match str(s["do"]):
			"row":
				out = (s["map"] as Array).filter(func(x: String) -> bool: return x in bottles)
			"way":
				if not s["map"][facts["number"]]:
					out.reverse()
			"late":
				if s["map"] in out:
					out.erase(s["map"])
					out.append(s["map"])
			"swap":
				if facts["weather"] == s["map"]:
					var a: Variant = out[0]
					out[0] = out[1]
					out[1] = a
	return out


## Every order of n bottles has a number: 0 is as they stand on the shelf.
static func number_of(order: Array) -> int:
	var rest: Array = range(order.size())
	var n := 0
	for x: int in order:
		n = n * rest.size() + rest.find(x)
		rest.erase(x)
	return n


func things_in(seen: Dictionary) -> Array:
	var n := 1
	for i: int in (seen["bottles"] as Array).size():
		n *= i + 1
	return range(n)


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var bottles: Array = seen["bottles"]
	return [number_of(order_of(page_for(all_pages, seen), bottles, facts).map(func(s: String) -> int: return bottles.find(s)))]


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var seen := {"page": p["which"][0], "bottles": mixed(rng, mixed(rng, p["steps"][0]["map"]).slice(0, BOTTLES[level]))}
	seen["tint"] = range(BOTTLES[level]).map(func(_i: int) -> float: return rng.randi_range(0, 99) / 100.0)  # two decimals: comes out of a save the same
	return {"seen": seen, "answer": left([p], seen, facts)[0], "trap": -1}
