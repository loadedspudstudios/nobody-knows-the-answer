class_name RouteGame
extends MiniGame
## D4, Could they get there?: a map with streets and no times on it. The manual has the times and what was closed. Draw the
## quickest way. The answer is the streets on it, one bit each.

const HOW: Array[String] = ["ON FOOT", "BY BIKE", "BY CAR"]
const STREETS: Array[String] = ["GOOSE LANE", "PIE STREET", "MUD LANE", "SOCK STREET", "BACON ROAD", "ODD STREET", "NAP LANE", "WIG ROAD", "FROG LANE", "SOUP ROAD", "HAT STREET", "BELL ROAD"]
const KINDS: Array[String] = ["LANE", "STREET", "ROAD"]
const GRID: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3)]
const STOPS: Array[String] = ["PIE SHOP", "PET SHOP", "BANK"]


func title() -> String:
	return "Could they get there?"


func praise() -> String:
	return "THAT'S HOW THEY DID IT!"


func blunder() -> String:
	return "drove into roadworks"


## Every street of the map as [corner, corner].
static func edges(level: int) -> Array:
	var g := GRID[level]
	var out: Array = []
	for y: int in g.y:
		for x: int in g.x:
			if x + 1 < g.x:
				out.append([y * g.x + x, y * g.x + x + 1])
			if y + 1 < g.y:
				out.append([y * g.x + x, (y + 1) * g.x + x])
	return out


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var names := mixed(rng, STREETS).slice(0, edges(level).size())
	for how: String in mixed(rng, HOW).slice(0, level + 1):
		var took := {}
		var each := mixed(rng, names)
		var times := mixed(rng, [1, 2, 3, 4, 5, 6]).slice(0, mini(4, names.size()))
		times.sort()
		for i: int in each.size():
			took[each[i]] = times[i % times.size()]
		var steps: Array = [{"head": "Minutes for each street", "do": "took", "map": took, "rows": times.map(func(m: int) -> Dictionary:
			return row("%d: %s." % [m, ", ".join(each.filter(func(n: String) -> bool: return took[n] == m))]))}]
		var c := mixed(rng, names.filter(func(n: String) -> bool: return took[n] != times[-1]))  # nobody misses the slowest street
		steps.append({"head": "Closed for roadworks", "do": "closed", "map": {"odd": c[0], "even": c[1]}, "rows": [row("Odd case number: %s. Even: %s." % [c[0], c[1]])]})
		if level >= TRICKY:
			var w: String = pick(rng, ["rain", "fog", "clear"])
			var k: String = pick(rng, KINDS)
			steps.append({"head": TapeGame.ASK_OF[w], "do": "slow", "map": [w, k], "rows": [row("Then every %s takes twice as long." % k)]})
		if level == BRUTAL:
			var s: String = pick(rng, STOPS)
			steps.append({"head": "They always stop somewhere.", "do": "stop", "map": s, "rows": [row("The way has to go past the %s." % s)]})
		out.append({"tab": how if level > EASY else "", "which": [how], "steps": steps, "title": title(), "foot": "Find the quickest way. Add it up."})
	return out


func count(seen: Dictionary) -> int:
	return 1 << (seen["names"] as Array).size()


## Every way from A to B that never passes a corner twice, as [streets, corners].
static func _ways(all: Array, at: int, to: int, been: Array, used: int) -> Array:
	if at == to:
		return [[used, been]]
	var out: Array = []
	for i: int in all.size():
		var e: Array = all[i]
		if at in e:
			var next: int = e[1] if e[0] == at else e[0]
			if not next in been:
				out.append_array(_ways(all, next, to, been + [next], used | (1 << i)))
	return out


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	return _best(page_for(all_pages, seen), seen, facts)


## The quickest ways: all of them, if some take equally long.
static func _best(p: Dictionary, seen: Dictionary, facts: Dictionary, skip: String = "") -> Array:
	var names: Array = seen["names"]
	var took: Array = []
	var stop := ""
	for s: Dictionary in p["steps"]:
		if s["do"] == skip:
			continue
		match str(s["do"]):
			"took":
				took = names.map(func(n: String) -> int: return s["map"][n])
			"closed":
				took[names.find(s["map"][facts["number"]])] = 1000
			"slow":
				if s["map"][0] == facts["weather"]:
					took = range(names.size()).map(func(i: int) -> int: return took[i] * (2 if str(names[i]).ends_with(s["map"][1]) else 1))
			"stop":
				stop = s["map"]
	var best := 1000
	var out: Array = []
	for w: Array in _ways(edges(int(seen["size"])), int(seen["from"]), int(seen["to"]), [int(seen["from"])], 0):
		if stop != "" and not int(seen["stops"].find(stop)) in (w[1] as Array):
			continue
		var t := 0
		for i: int in names.size():
			t += int(took[i]) if int(w[0]) & (1 << i) else 0
		if t < best:
			best = t
			out = []
		if t == best and t < 1000:
			out.append(w[0])
	return out


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var g := GRID[level]
	var corners := g.x * g.y
	for n: int in 2000:
		var p: Dictionary = pick(rng, all_pages)
		var from := 0 if rng.randi_range(0, 1) == 0 else g.x * (g.y - 1)
		var to := corners - 1 - from
		var stops: Array = range(corners).map(func(_i: int) -> String: return "")
		if level == BRUTAL:
			var free := mixed(rng, range(corners).filter(func(i: int) -> bool: return i != from and i != to))
			for i: int in 3:
				stops[free[i]] = STOPS[i]
		var seen := {"page": p["which"][0], "size": level, "from": from, "to": to, "names": mixed(rng, (p["steps"][0]["map"] as Dictionary).keys()), "stops": stops}
		var got := _best(p, seen, facts)
		# without the roadworks, or without the stop, they'd have gone another way
		if got.size() == 1 and _best(p, seen, facts, "closed") != got and (level < BRUTAL or _best(p, seen, facts, "stop") != got):
			return {"seen": seen, "answer": got[0], "trap": -1}
	return {}
