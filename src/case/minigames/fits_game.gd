class_name FitsGame
extends MiniGame
## D3, What fits the description?: photos of vans, suitcases or toolboxes. The manual has the witness's own words and
## what this kind of witness means by them. Things only, never people (those are in FacesGame).

const THINGS: Dictionary = {  # what the photos show: its name, what sits on top, what there are one to three of
	"van": ["VANS", "a roof rack", ["door", "doors"]],
	"case": ["SUITCASES", "a hat on top", ["buckle", "buckles"]],
	"box": ["TOOLBOXES", "a hammer on top", ["drawer", "drawers"]],
}
const COLORS: Array[String] = ["RED", "BLUE", "YELLOW"]
const FEELS: Array[Array] = [["an ANGRY", "a HOT", "a FURIOUS"], ["a SAD", "a CHILLY", "a LONELY"], ["a CHEERFUL", "a SUNNY", "a SILLY"]]
const SIDES: Array[String] = ["LEFT", "RIGHT"]
const PICTURES: Array[String] = ["sun", "fish", "moon"]
const PHOTOS: Array[int] = [2, 3, 6]


func title() -> String:
	return "What fits the description?"


func praise() -> String:
	return "THAT'S THE ONE!"


func blunder() -> String:
	return "arrested a parked van"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for thing: String in mixed(rng, THINGS.keys()).slice(0, level + 1):
		var t: Array = THINGS[thing]
		var c := rng.randi_range(0, 2)
		var steps: Array = [
			{"head": "\"It was sort of %s one.\"" % str(pick(rng, FEELS[c])), "do": "color", "map": c, "rows": [row("That means %s." % COLORS[c])]}]
		var d := rng.randi_range(0, 1)
		steps.append({"head": "\"It was hurt on the %s.\"" % SIDES[d], "do": "dent", "map": d, "rows": [
			row("The dent. With %s, it's on the %s." % [t[1], SIDES[1 - d]], ["fit", thing, 1])]})
		if level >= TRICKY:
			var n := rng.randi_range(1, 3)
			steps.append({"head": "\"It winked at me %s.\"" % ["once", "twice", "three times"][n - 1], "do": "many", "map": n, "rows": [row("%d %s." % [n, t[2][0 if n == 1 else 1]])]})
			var s := mixed(rng, [0, 1, 2])
			var w: String = pick(rng, ["rain", "fog", "clear"])
			steps.append({"head": "\"There was a picture on it.\"", "do": "sticker", "map": [s[0], w, s[1]], "rows": [
				row("%s: this one." % {"rain": "If it rained", "fog": "If it was foggy", "clear": "On a clear night"}[w], ["symbols", PICTURES[s[1]]]), row("Otherwise: this one.", ["symbols", PICTURES[s[0]]])]})
		if level == BRUTAL:
			var o := mixed(rng, [0, 2, 3])
			steps.append({"head": "One of those is wrong.", "do": "wrong", "map": {"odd": o[0], "even": o[1]}, "rows": [
				row("Odd case number: number %d. Even: number %d." % [o[0] + 1, o[1] + 1])]})
		out.append({"tab": t[0] if level > EASY else "", "which": [thing], "steps": steps, "title": title(),
			"foot": "Wrong means: it's anything but that." if level == BRUTAL else "Everything has to fit."})
	return out


static func fits(p: Dictionary, x: Dictionary, facts: Dictionary) -> Array:
	var out: Array = []
	var wrong := -1
	for s: Dictionary in p["steps"]:
		match str(s["do"]):
			"color", "many":
				out.append(x[s["do"]] == s["map"])
			"dent":
				out.append(x["dent"] == (1 - int(s["map"]) if x["top"] == 1 else s["map"]))
			"sticker":
				out.append(x["sticker"] == s["map"][2 if facts["weather"] == s["map"][1] else 0])
			"wrong":
				wrong = s["map"][facts["number"]]
	if wrong >= 0:
		out[wrong] = not out[wrong]
	return out


func things_in(seen: Dictionary) -> Array:
	return seen["photos"]


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var p := page_for(all_pages, seen)
	return range((seen["photos"] as Array).size()).filter(func(i: int) -> bool: return not false in fits(p, seen["photos"][i], facts))


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var make := func() -> Dictionary: return {"color": rng.randi_range(0, 2), "top": rng.randi_range(0, 1), "dent": rng.randi_range(0, 1),
		"many": rng.randi_range(1, 3), "sticker": rng.randi_range(0, 2)}
	var it: Dictionary = make.call()
	while false in fits(p, it, facts):
		it = make.call()
	# Every other photo gets one thing wrong, a different one each time while there are enough.
	var photos: Array = [it]
	var n: int = fits(p, it, facts).size()
	var miss := mixed(rng, range(n))
	while photos.size() < PHOTOS[level]:
		var x: Dictionary = make.call()
		var ok := fits(p, x, facts)
		if ok.count(false) == 1 and ok.find(false) == miss[(photos.size() - 1) % n] and not x in photos:
			photos.append(x)
	photos = mixed(rng, photos)
	return {"seen": {"page": p["which"][0], "photos": photos}, "answer": photos.find(it), "trap": -1}
