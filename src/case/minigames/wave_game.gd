class_name WaveGame
extends MiniGame
## I4, Trace the call: an old oscilloscope with a wave on every line and three dials. The manual says which dial belongs
## to which wave, and what to set it to. The answer is how the three dials stand, one digit each.

const SCOPES: Array[String] = ["WIGGLEMASTER", "OLD GREEN", "SCOPE-O-RAMA"]
const DIALS: Array[String] = ["LEFT", "MIDDLE", "RIGHT"]
const SHAPES: Array[String] = ["ROUND", "SPIKY", "SQUARE"]
const TINTS: Array[String] = ["GREEN", "ORANGE"]


func title() -> String:
	return "Trace the call"


func praise() -> String:
	return "CALL TRACED!"


func blunder() -> String:
	return "overheated the scope"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for scope: String in mixed(rng, SCOPES).slice(0, level + 1):
		var n := mixed(rng, [2, 3, 4, 5, 6, 7]).slice(0, 3)
		var steps: Array = []
		if level == BRUTAL:
			var c := rng.randi_range(0, 1)
			steps.append({"head": "Two waves on one line?", "do": "tint", "map": c, "rows": [row("Only the %s one is our caller." % TINTS[c])]})
		if level >= TRICKY:
			var tall := rng.randi_range(0, 1) * 2
			steps.append({"head": "Is it tall or short?", "do": "dial", "map": [2 - tall, tall], "rows": [
				row("Tall: use the %s dial." % DIALS[tall]), row("Short: use the %s dial." % DIALS[2 - tall])]})
		if level == BRUTAL:
			steps.append({"head": "Does it shiver?", "do": "shiver", "map": 1, "rows": [row("Then use the MIDDLE dial instead.")]})
		steps.append({"head": "What shape is it?", "do": "shape", "map": n, "rows": range(3).map(func(i: int) -> Dictionary:
			return row("%s: set it to %d." % [SHAPES[i], n[i]], ["wave", i]))})
		if level == EASY:
			var up := rng.randi_range(0, 1)
			steps.append({"head": "Is it tall?", "do": "tall", "map": up * 2 - 1, "rows": [row("Yes: then one %s." % ["lower", "higher"][up]), row("No: leave it.")]})
		else:
			var o := rng.randi_range(0, 1)
			var how: Array[String] = ["lower", "higher"]
			steps.append({"head": "Is it fast?", "do": "fast", "map": {"odd": o * 2 - 1, "even": 1 - o * 2}, "rows": [
				row("Odd case number: one %s. Even: one %s." % [how[o], how[1 - o]]), row("Slow: leave it.")]})
		out.append({"tab": scope if level > EASY else "", "which": [scope], "steps": steps, "title": title(),
			"foot": "Every line has its own dial. The rest stay on 0." if level > EASY else "Only the LEFT dial works."})
	return out


static func number_of(dials: Array) -> int:
	return int(dials[0]) * 100 + int(dials[1]) * 10 + int(dials[2])


func count(_seen: Dictionary) -> int:
	return 1000


## [dial, number] for one line.
static func _set_for(p: Dictionary, waves: Array, facts: Dictionary) -> Array:
	var w: Dictionary = waves[0]
	var dial := 0
	var to := 0
	for s: Dictionary in p["steps"]:
		match str(s["do"]):
			"tint":
				w = waves.filter(func(x: Dictionary) -> bool: return x["tint"] == s["map"])[0]
			"dial":
				dial = s["map"][w["tall"]]
			"shiver":
				if w["shiver"] == 1:
					dial = 1
			"shape":
				to = s["map"][w["shape"]]
			"tall":
				to += s["map"] if w["tall"] == 1 else 0
			"fast":
				to += s["map"][facts["number"]] if w["fast"] == 1 else 0
	return [dial, to]


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var dials: Array = [0, 0, 0]
	for waves: Array in seen["lines"]:
		var s := _set_for(page_for(all_pages, seen), waves, facts)
		if dials[s[0]] != 0:
			return []
		dials[s[0]] = s[1]
	return [number_of(dials)]


## `lines`: one per dial in use, each with one wave, or two of different colours in Brutal.
func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var wave := func(tint: int) -> Dictionary: return {"shape": rng.randi_range(0, 2), "tall": rng.randi_range(0, 1), "fast": rng.randi_range(0, 1),
		"shiver": rng.randi_range(0, 1) if level == BRUTAL else 0, "tint": tint}
	while true:
		var lines: Array = []
		for i: int in level + 1:
			lines.append(mixed(rng, [wave.call(0), wave.call(1)]) if level == BRUTAL else [wave.call(0)])
		var seen := {"page": p["which"][0], "lines": lines, "dials": level > EASY}
		var got := left([p], seen, facts)
		if not got.is_empty():
			return {"seen": seen, "answer": got[0], "trap": -1}
	return {}
