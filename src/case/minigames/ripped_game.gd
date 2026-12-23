class_name RippedGame
extends MiniGame
## F6, Put it back together: something went through the shredder. Every piece carries a mark by its left rip and one by its
## right rip, and all rips look alike. The manual says which marks belong side by side and where to begin. The answer is
## the pieces in reading order, sent as one number (number_of()).

const THINGS: Array[String] = ["LETTER", "RECEIPT", "T-SHIRT"]
const PAPERS: Array[String] = ["PLAIN", "STRIPED", "DOTTED"]
const NEED: Array[int] = [4, 8, 13]  # Brutal: 14 pieces, and one never turned up
const SCRAPS: int = 3


func title() -> String:
	return "Put it back together"


func praise() -> String:
	return "IT'S ALL THERE!"


func blunder() -> String:
	return "taped it together wrong"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for thing: String in mixed(rng, THINGS).slice(0, level + 1):
		var m := mixed(rng, MixGame.SYMBOLS)
		var pairs := {}
		for i: int in range(0, 8, 2):
			pairs[m[i]] = m[i + 1]
			pairs[m[i + 1]] = m[i]
		var steps: Array = []
		if level == BRUTAL:
			var stray := rng.randi_range(0, 2)
			steps.append({"head": "Bin the strays.", "do": "bin", "map": stray, "rows": [row("Anything %s is from something else." % PAPERS[stray])]})
		var begin := mixed(rng, MixGame.SYMBOLS)
		if level == EASY:
			steps.append({"head": "Where does it begin?", "do": "start", "map": {"odd": begin[0], "even": begin[0]}, "rows": [
				row("The first piece has a %s on its left." % str(begin[0]).to_upper(), ["symbols", begin[0]])]})
		else:
			steps.append({"head": "Is the case number odd or even?", "do": "start", "map": {"odd": begin[0], "even": begin[1]}, "rows": [
				row("Odd: begin with a %s on the left." % str(begin[0]).to_upper(), ["symbols", begin[0]]),
				row("Even: begin with a %s on the left." % str(begin[1]).to_upper(), ["symbols", begin[1]])]})
		steps.append({"head": "These two always touch, either way round:", "do": "pairs", "map": pairs, "rows": [
			row("", ["symbols", m[0], m[1], "", m[2], m[3]]), row("", ["symbols", m[4], m[5], "", m[6], m[7]])]})
		if level == BRUTAL:
			steps.append({"head": "Two pieces fit?", "do": "tie", "map": true, "rows": [row("Take the one with the coffee ring first.")]})
			steps.append({"head": "Nothing fits?", "do": "gap", "map": true, "rows": [row("A piece is missing. Carry on with the paperclip.")]})
		out.append({"tab": thing if level > EASY else "", "which": [thing], "steps": steps, "title": title(),
			"foot": "Some are upside down. Turn those first." if level > EASY else "Left to right, like a book."})
	return out


static func number_of(order: Array, pieces: int) -> int:
	var n := 0
	for i: int in order:
		n = n * pieces + i
	return n


## The order the page leads to, or nothing if it ever leaves a choice.
static func order_of(p: Dictionary, seen: Dictionary, facts: Dictionary) -> Array:
	var pieces: Array = seen["pieces"]
	var rule := {}
	for s: Dictionary in p["steps"]:
		rule[s["do"]] = s["map"]
	var todo: Array = range(pieces.size()).filter(func(i: int) -> bool: return pieces[i]["paper"] != rule.get("bin", -1))
	var want: String = rule["start"][facts["number"]]
	var out: Array = []
	while out.size() < int(seen["need"]):
		var fit := todo.filter(func(i: int) -> bool: return pieces[i]["left"] == want)
		if fit.size() > 1 and rule.has("tie") and not out.is_empty():
			fit = fit.filter(func(i: int) -> bool: return pieces[i]["ring"])
		elif fit.is_empty() and rule.has("gap") and not out.is_empty():
			fit = todo.filter(func(i: int) -> bool: return pieces[i]["clip"])
		if fit.size() != 1:
			return []
		out.append(fit[0])
		todo.erase(fit[0])
		want = rule["pairs"][pieces[fit[0]]["right"]]
	return out


func count(seen: Dictionary) -> int:
	return int(pow((seen["pieces"] as Array).size(), int(seen["need"])))


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var order := order_of(page_for(all_pages, seen), seen, facts)
	return [] if order.is_empty() else [number_of(order, (seen["pieces"] as Array).size())]


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var rule := {}
	for s: Dictionary in p["steps"]:
		rule[s["do"]] = s["map"]
	var stray := int(rule.get("bin", -1))
	var paper := int(other(rng, [0, 1, 2], stray))
	while true:
		var lefts := _lefts(level, rng, rule["start"][facts["number"]])
		var gap := rng.randi_range(4, 9) if level == BRUTAL else -1  # that one never turned up
		var pieces: Array = []
		for i: int in lefts.size():
			if i == gap:
				continue
			var next: String = rule["pairs"][lefts[i + 1]] if i + 1 < lefts.size() else str(pick(rng, MixGame.SYMBOLS))
			var again := lefts.slice(i + 1).has(lefts[i])  # the first of two that fit
			var before := lefts.slice(0, i).has(lefts[i])
			pieces.append({"left": lefts[i], "right": next, "paper": paper, "clip": i == gap + 1 and level == BRUTAL,
				"ring": level == BRUTAL and (again or (not before and rng.randf() < 0.3)), "turned": level > EASY and rng.randf() < 0.35})
		for i: int in SCRAPS if level == BRUTAL else 0:
			pieces.append({"left": pick(rng, MixGame.SYMBOLS), "right": pick(rng, MixGame.SYMBOLS), "paper": stray, "clip": false, "ring": rng.randf() < 0.3, "turned": rng.randf() < 0.35})
		var on_table := mixed(rng, range(pieces.size()))
		var seen := {"page": p["which"][0], "need": NEED[level], "pieces": on_table.map(func(i: int) -> Dictionary: return pieces[i])}
		var order := range(NEED[level]).map(func(i: int) -> int: return on_table.find(i))
		if order_of(p, seen, facts) == order and order != range(NEED[level]):
			return {"seen": seen, "answer": number_of(order, pieces.size()), "trap": -1}
	return {}


## The marks on the left, from the first piece to the last. Only the first one has the starting mark.
func _lefts(level: int, rng: RandomNumberGenerator, start: String) -> Array:
	var rest: Array = MixGame.SYMBOLS.filter(func(s: String) -> bool: return s != start)
	if level < BRUTAL:
		return [start] + mixed(rng, rest).slice(0, NEED[level] - 1)
	return [start] + mixed(rng, rest + rest.slice(0, 6))
