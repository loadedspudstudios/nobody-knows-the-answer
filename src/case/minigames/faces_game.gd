class_name FacesGame
extends MiniGame
## D6, Follow the details: sixteen faces by the station's sketch artist, the victim among them. The manual holds what the
## eyewitnesses said, and faces get turned down until one is left.

const PARTS: Dictionary = {
	"hat": ["none", "cap", "bowler"], "glasses": ["none", "round", "shades"], "beard": ["none", "walrus", "goatee"],
	"hair": ["bald", "short", "long", "curly"], "top": ["plain", "stripes", "spots"], "tall": [false, true], "look": [0, 1],
}
const SAID: Dictionary = {
	"hat": {"none": "No hat. Just head.", "cap": "They had a cap on.", "bowler": "A bowler hat. Very round."},
	"glasses": {"none": "No glasses. I'm sure.", "round": "Little round glasses.", "shades": "Dark glasses. At night!"},
	"beard": {"none": "Not a whisker on them.", "walrus": "A huge moustache.", "goatee": "A tiny beard. Pointy."},
	"hair": {"bald": "Bald as an egg.", "short": "Short, tidy hair.", "long": "Long hair, to the shoulders.", "curly": "Curls. So many curls."},
	"top": {"plain": "A plain top. Dull.", "stripes": "Stripes, like a mattress.", "spots": "Spots all over their top."},
	"tall": {false: "Short. Under the line.", true: "Tall! Over the line."},
	"look": {0: "They looked to the LEFT.", 1: "They looked to the RIGHT."},
}
const WITNESSES: Array[String] = ["The milkman", "Mrs. Crumb", "A man up a ladder", "The bus driver", "Somebody's nan", "A jogger", "The paper girl", "Two twins", "The vicar", "A cyclist"]
const ARTISTS: Array[Array] = [["DORIS"], ["DORIS", "COLIN"], ["DORIS", "BORIS", "DORRIS"]]
const COUNT: int = 16
const LEFT: Array[Array] = [[4, 2, 1], [6, 3, 2, 1], [8, 5, 3, 2, 1]]  # how many are still up after each report


func title() -> String:
	return "Follow the details"


func praise() -> String:
	return "That's them!"


func blunder() -> String:
	return "pointed at the wrong face"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for artist: String in ARTISTS[level]:
		var attrs := mixed(rng, PARTS.keys()).slice(0, (LEFT[level] as Array).size())
		var who := mixed(rng, WITNESSES)
		var steps: Array = []
		for i: int in attrs.size():
			var a: String = attrs[i]
			var v: Variant = pick(rng, PARTS[a])
			var says := func(k: int, x: Variant) -> Dictionary: return row("%s: \"%s\"" % [who[k], SAID[a][x]], [a, x])
			if (level == TRICKY and i == 2) or (level == BRUTAL and i in [1, 3]):  # two of them disagree, and the folder says who to believe
				var w: Variant = other(rng, PARTS[a], v)
				var one: Dictionary = says.call(i, v)
				var two: Dictionary = says.call(i + 5, w)
				if i == 3:
					one["text"] = "Rain: %s" % one["text"]
					two["text"] = "No rain: %s" % two["text"]
					steps.append(step("Did it rain that night?", "keep", a, "weather", {"rain": v, "fog": w, "clear": w}, [one, two]))
				else:
					one["text"] = "Odd: %s" % one["text"]
					two["text"] = "Even: %s" % two["text"]
					steps.append(step("Is the case number odd or even?", "keep", a, "number", {"odd": v, "even": w}, [one, two]))
			else:
				steps.append(step("" if i > 0 else "Turn down everybody who doesn't fit.", "keep", a, "", {"": v}, [says.call(i, v)]))
		out.append({"tab": artist if level > EASY else "", "which": [artist], "steps": steps, "title": title(),
			"foot": "The victim is on the board too. They always are." if level == EASY else "The artist signs the bottom of the board."})
	return out


func things_in(seen: Dictionary) -> Array:
	return seen["faces"]


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var steps: Array = p["steps"]
	var seen := {"page": p["which"][0]}
	var make := func() -> Dictionary:
		var f := {}
		for a: String in PARTS:
			f[a] = pick(rng, PARTS[a])
		return f
	# Somebody who fits every report before number `k` and not that one. `near`: that is the only one they miss.
	var until := func(k: int, near: bool) -> Dictionary:
		var f: Dictionary = make.call()
		for i: int in steps.size():
			var a: String = steps[i]["attr"]
			var want: Variant = steps[i]["map"]["" if steps[i]["by"] == "" else str(facts[steps[i]["by"]])]
			if i < k or (near and i > k):
				f[a] = want
			elif i == k:
				f[a] = other(rng, PARTS[a], want)
		return f
	var faces: Array = [until.call(steps.size(), false)]
	var up := COUNT
	for k: int in steps.size():
		var stay: int = LEFT[level][k]
		for i: int in up - stay:
			faces.append(until.call(k, i == 0 or (level == BRUTAL and i % 2 == 0)))
		up = stay
	var order := mixed(rng, range(COUNT))
	seen["faces"] = order.map(func(i: int) -> Dictionary: return faces[i])
	seen["victim"] = order.find(rng.randi_range(1, COUNT - 1))
	seen["name"] = facts["victim"]
	return {"seen": seen, "answer": order.find(0), "trap": -1}
