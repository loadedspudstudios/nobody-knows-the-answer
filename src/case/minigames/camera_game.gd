class_name CameraGame
extends MiniGame
## I3, Camera wall: three cameras, a few moments, and people who walk off to the left or the right. The manual knows what
## the person wore and where every way out leads. Somebody else always has the same clothes on. The answer is the right
## person at the last moment, counted from the first camera.

const PLACES: Array[String] = ["HOTEL", "MUSEUM", "SHOPPING MALL"]
const TOPS: Array[String] = ["RED", "BLUE", "YELLOW", "WHITE"]
const HATS: Array[String] = ["NO HAT", "a CAP", "a TOP HAT"]
const MOMENTS: Array[int] = [2, 3, 3]
const CROWD: Array[int] = [1, 2, 3]  # people on each camera


func title() -> String:
	return "Camera wall"


func praise() -> String:
	return "GOT THEM!"


func blunder() -> String:
	return "followed the wrong person"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for place: String in mixed(rng, PLACES).slice(0, level + 1):
		var a := rng.randi_range(0, 3)
		var b := int(other(rng, [0, 1, 2, 3], a))
		var steps: Array = []
		if level == EASY:
			steps.append(step("Who are we after?", "keep", "top", "", {"": a}, [row("Somebody in a %s top." % TOPS[a])]))
		else:
			steps.append(step("Is the case number odd or even?", "keep", "top", "number", {"odd": a, "even": b}, [
				row("Odd: they wore a %s top." % TOPS[a]), row("Even: they wore a %s top." % TOPS[b])]))
		if level == BRUTAL:
			var h := rng.randi_range(0, 2)
			var i := int(other(rng, [0, 1, 2], h))
			steps.append(step("Did it rain that night?", "keep", "hat", "weather", {"rain": h, "fog": i, "clear": i}, [
				row("Rain: they had %s." % HATS[h]), row("No rain: they had %s." % HATS[i])]))
		var plan := {}
		var rows: Array = []
		for cam: int in 3:
			var rest := mixed(rng, [0, 1, 2].filter(func(c: int) -> bool: return c != cam))
			plan[cam] = rest
			rows.append(row("CAM %d: left goes to CAM %d, right to CAM %d." % [cam + 1, rest[0] + 1, rest[1] + 1]))
		steps.append({"head": "Which way did they walk off?", "do": "plan", "map": plan, "rows": rows})
		out.append({"tab": place if level > EASY else "", "which": [place], "steps": steps, "title": title(),
			"foot": "Start at the first picture. Somebody has the same clothes."})
	return out


func things_in(seen: Dictionary) -> Array:
	var out: Array = []
	for people: Array in (seen["moments"] as Array).back():
		out.append_array(people)
	return out


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var steps: Array = page_for(all_pages, seen)["steps"]
	var wear := steps.filter(func(s: Dictionary) -> bool: return s["do"] == "keep")
	var plan: Dictionary = steps.back()["map"]
	var at := -1
	var found := -1
	for t: int in (seen["moments"] as Array).size():
		var hits: Array = []
		for cam: int in 3:
			if at >= 0 and cam != at:
				continue
			var people: Array = seen["moments"][t][cam]
			for i: int in people.size():
				if wear.all(func(s: Dictionary) -> bool: return stays(s, people[i], seen, facts)):
					hits.append([cam, i])
		if hits.size() != 1:
			return []
		var cam: int = hits[0][0]
		at = plan[cam][int(seen["moments"][t][cam][hits[0][1]]["right"])]
		found = cam * (seen["moments"][t][cam] as Array).size() + int(hits[0][1])
	return [found]


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var wear := (p["steps"] as Array).filter(func(s: Dictionary) -> bool: return s["do"] == "keep")
	var plan: Dictionary = (p["steps"] as Array).back()["map"]
	var roll := func(wanted: bool) -> Dictionary:
		while true:
			var who := {"top": rng.randi_range(0, 3), "hat": rng.randi_range(0, 2), "right": rng.randi_range(0, 1)}
			if wear.all(func(s: Dictionary) -> bool: return stays(s, who, {}, facts)) == wanted:
				return who
		return {}
	var seen := {"page": p["which"][0], "moments": [], "fuzzy": level == BRUTAL}
	var cam := rng.randi_range(0, 2)
	for t: int in MOMENTS[level]:
		var wall: Array = []
		for c: int in 3:
			wall.append(range(CROWD[level]).map(func(_i: int) -> Dictionary: return roll.call(false)))
		var it: Dictionary = roll.call(true)
		wall[cam][rng.randi_range(0, CROWD[level] - 1)] = it
		if t > 0:  # the same clothes on the other screens
			for c: int in 3:
				if c != cam:
					var twin := it.duplicate()
					twin["right"] = rng.randi_range(0, 1)
					wall[c][rng.randi_range(0, CROWD[level] - 1)] = twin
		seen["moments"].append(wall)
		cam = plan[cam][int(it["right"])]
	return {"seen": seen, "answer": left([p], seen, facts)[0], "trap": -1}
