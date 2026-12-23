class_name TestGame
extends MiniGame
## F5, Run the right test: something odd in a dish, and a machine with three buttons and no labels worth reading. The
## manual has one chart of yes-or-no questions per machine. It ends at one button and how long to hold it down.
## An answer is a button and where the counter stood when it was let go, as one number (number_of()).

const BUTTONS: Array[String] = ["HEAT", "SPIN", "ZAP"]
const MACHINES: Array[String] = ["WOBBLER 3000", "OLD BRENDA", "THE TOASTER"]
const COLORS: Array[String] = ["PINK", "YELLOW", "BLUE"]
const SMELLS: Array[String] = ["SOCKS", "MINT", "CHEESE"]
const SKINS: Array[String] = ["Is it just sitting there?", "Is it bubbling?", "Is it smoking?"]
const ASKS: Array[int] = [1, 2, 4]  # questions about the dish; from Tricky up one about the case folder follows
const TICKS: int = 10  # the counter stops at 9


func title() -> String:
	return "Run the right test"


func praise() -> String:
	return "PING! RESULT!"


func blunder() -> String:
	return "pressed the wrong button"


static func number_of(button: String, held: int) -> int:
	return BUTTONS.find(button) * TICKS + clampi(held, 0, TICKS - 1)


static func _press(way: Array) -> String:
	return "press %s." % way[0] if int(way[1]) == 0 else "%s. Let go at %d." % [way[0], way[1]]


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for machine: String in mixed(rng, MACHINES).slice(0, level + 1):
		var ways: Array = []  # no two ends of the chart are the same
		for b: String in BUTTONS:
			for held: int in [0] if level == EASY else [2, 3, 4, 5]:
				ways.append([b, held])
		ways = mixed(rng, ways)
		var asks: Array = []  # two values of a thing at most, so every question can still be a yes
		for attr: String in ["color", "smell", "skin"]:
			for v: int in mixed(rng, [0, 1, 2]).slice(0, 2):
				asks.append([attr, v])
		asks = mixed(rng, asks).slice(0, ASKS[level])
		if level > EASY:
			asks.append(pick(rng, [["number", "odd"], ["weather", "rain"]]))
		var steps: Array = []
		if level == BRUTAL:
			var lamp := rng.randi_range(0, 1)
			steps.append({"head": "", "do": "lamp", "map": lamp, "rows": [row("It keeps changing. Only look while the lamp is %s." % ["OFF", "ON"][lamp])]})
		for i: int in asks.size():
			var a: Array = asks[i]
			var head := ""
			match str(a[0]):
				"color":
					head = "Is it %s?" % COLORS[a[1]]
				"smell":
					head = "Does it smell of %s?" % SMELLS[a[1]]
				"skin":
					head = SKINS[a[1]]
				"number":
					head = "Is the case number odd?"
				_:
					head = "Did it rain that night?"
			var s := {"head": head, "do": "ask", "attr": a[0], "map": a[1], "yes": ways[i], "rows": [row("Yes: %s" % _press(ways[i]))]}
			if i == asks.size() - 1:
				s["no"] = ways[i + 1]
				s["rows"].append(row("No: %s" % _press(ways[i + 1])))
			steps.append(s)
		out.append({"tab": machine if level > EASY else "", "which": [machine], "steps": steps, "title": title(),
			"foot": "Stop at the first yes." if level > EASY else "Once is enough."})
	return out


## Where the chart ends for what is in the dish.
static func way_for(p: Dictionary, seen: Dictionary, facts: Dictionary) -> Array:
	var dish: Dictionary = seen["dish"][0]
	for s: Dictionary in p["steps"]:
		if s["do"] == "lamp":
			dish = seen["dish"][s["map"]]
		elif dish.get(s["attr"], facts.get(s["attr"])) == s["map"]:
			return s["yes"]
		elif s.has("no"):
			return s["no"]
	return []


func things_in(_seen: Dictionary) -> Array:
	return range(BUTTONS.size() * TICKS)


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var way := way_for(page_for(all_pages, seen), seen, facts)
	return [] if way.is_empty() else [number_of(way[0], way[1])]


## `dish`: what is in it while the lamp is off, and while it is on (the same thing twice below Brutal).
func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var last: Dictionary = (p["steps"] as Array).back()
	var ends: Array = (p["steps"] as Array).filter(func(s: Dictionary) -> bool: return s["do"] == "ask" and not s.has("no")).map(func(s: Dictionary) -> Array: return s["yes"])
	ends.append_array([last["yes"], last["no"]] if level == EASY else [last["yes"] if facts[last["attr"]] == last["map"] else last["no"]])
	var goal: Array = pick(rng, ends)
	var make := func() -> Dictionary: return {"color": rng.randi_range(0, 2), "smell": rng.randi_range(0, 2), "skin": rng.randi_range(0, 2)}
	var seen := {"page": p["which"][0], "buttons": mixed(rng, BUTTONS), "holds": level > EASY, "changes": level == BRUTAL}
	while true:
		var a: Dictionary = make.call()
		seen["dish"] = [a, make.call() if level == BRUTAL else a]
		if way_for(p, seen, facts) != goal:
			continue
		# in Brutal the other half of the time it has to look like something else
		if level < BRUTAL or way_for(p, seen.merged({"dish": [seen["dish"][1], seen["dish"][0]]}, true), facts) != goal:
			break
	return {"seen": seen, "answer": number_of(goal[0], goal[1]), "trap": -1}
