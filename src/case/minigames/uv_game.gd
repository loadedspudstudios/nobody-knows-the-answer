class_name UvGame
extends MiniGame
## F3, UV lamp search: things glow when the lamp passes over them. The manual says which glow is the fingerprint and which
## is lunch. The marks sit on the real object on the lab's table.

const COLORS: Array[String] = ["GREEN", "BLUE", "ORANGE"]
const WHAT: Array[String] = ["milk", "toothpaste", "soup"]  # what the colour that never counts turns out to be
const SHAPES: Array[String] = ["RINGS", "STARS", "DROPS"]
const MOVES: Array[String] = ["STAYS", "FADES", "BLINKS"]
const LAMPS: Array[String] = ["RED LAMP", "YELLOW LAMP", "GREY LAMP"]
const MARKS: Array[int] = [3, 4, 6]
const MORE: Array[Array] = [[-0.067, 0.038, 0.042], [-0.067, 0.098, -0.042], [0.018, 0.092, 0.046]]  # room for more on the mug


func title() -> String:
	return "UV lamp search"


func praise() -> String:
	return "RIDGES!"


func blunder() -> String:
	return "picked the wrong glow"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for lamp: String in mixed(rng, LAMPS).slice(0, level + 1):
		var c := rng.randi_range(0, 2)
		var steps: Array = [step("Forget the food.", "drop", "color", "", {"": c}, [row("%s is %s. Always." % [COLORS[c], pick(rng, WHAT)], ["glow", c, 0])])]
		if level >= TRICKY:
			var s := rng.randi_range(0, 2)
			var t := int(other(rng, [0, 1, 2], s))
			steps.append(step("Is the case number odd or even?", "keep", "shape", "number", {"odd": s, "even": t}, [
				row("Odd: only %s." % SHAPES[s], ["glow", -1, s]), row("Even: only %s." % SHAPES[t], ["glow", -1, t])]))
		var m := rng.randi_range(0, 2)
		if level == BRUTAL:
			var n := int(other(rng, [0, 1, 2], m))
			steps.append(step("Did it rain that night?", "keep", "move", "weather", {"rain": m, "fog": n, "clear": n}, [
				row("Rain: the print %s." % MOVES[m]), row("No rain: the print %s." % MOVES[n])]))
		else:
			steps.append(step("Of what's left:", "keep", "move", "", {"": m}, [row("The print is the one that %s." % MOVES[m])]))
		out.append({"tab": lamp if level > EASY else "", "which": [lamp], "steps": steps, "title": title(), "foot": "Don't lick it to check."})
	return out


func things_in(seen: Dictionary) -> Array:
	return seen["glows"]


## `places`: where on the object there is room for a mark.
func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var seen := {"page": p["which"][0]}
	var make := func() -> Dictionary: return {"color": rng.randi_range(0, 2), "shape": rng.randi_range(0, 2), "move": rng.randi_range(0, 2)}
	var it: Dictionary = make.call()
	while not (p["steps"] as Array).all(func(s: Dictionary) -> bool: return stays(s, it, seen, facts)):
		it = make.call()
	var glows := _crowd(rng, p, seen, facts, MARKS[level], make, it)
	var order := mixed(rng, range(glows.size()))
	seen["glows"] = order.map(func(i: int) -> Dictionary: return glows[i])
	seen["at"] = mixed(rng, places.slice(0, 3) + MORE).slice(0, glows.size()) if level > EASY else mixed(rng, places.slice(0, 3) if places.size() >= 3 else MORE)
	seen["flicker"] = level == BRUTAL
	return {"seen": seen, "answer": order.find(0), "trap": -1}
