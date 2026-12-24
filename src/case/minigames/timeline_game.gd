class_name TimelineGame
extends MiniGame
## L5, Build the timeline: the Lead's own mini game. Everybody else wrote down what they heard last night, each by their
## own watch, and no two watches agree. The manual says how wrong each watch is. The Lead puts it all in order.

const WHAT: Array[String] = ["A BELL RANG", "A DOG BARKED", "THE LIGHTS WENT OUT", "A CAR ALARM", "A BIN FELL OVER", "SOMEBODY SANG", "GLASS BROKE", "THE PHONE RANG", "A CAT SCREAMED", "A DOOR SLAMMED"]
const CLOCKS: Array[String] = ["CUCKOO CLOCK", "ALARM CLOCK", "TOWER CLOCK"]
const ANCHORS: Array[String] = ["the rain stopped", "the last bus left", "the news came on"]
const WHO: Array[String] = [Roles.FORENSIC, Roles.INTEL, Roles.FIELD]
const SHORT: Dictionary = {Roles.FORENSIC: "Forensics", Roles.INTEL: "Intelligence", Roles.FIELD: "Field"}
const NEED: Array[int] = [3, 5, 8]
const FROM: int = 21 * 60 + 30  # nothing happens before this, or after TO
const TO: int = 23 * 60 + 25


func title() -> String:
	return "Build the timeline"


func praise() -> String:
	return "THERE'S A GAP!"


func blunder() -> String:
	return "got the night in the wrong order"


static func clock(t: int) -> String:
	return "%02d:%02d" % [t / 60, t % 60]


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for face: String in mixed(rng, CLOCKS).slice(0, level + 1):
		var off := {}
		var how := mixed(rng, [0, -5 * rng.randi_range(2, 6), 5 * rng.randi_range(2, 6)])
		for i: int in 3:
			off[WHO[i]] = how[i]
		var steps: Array = [{"head": "Whose watch was it?", "do": "watch", "map": off, "rows": WHO.map(func(r: String) -> Dictionary:
			var words := "%s: right on time." if off[r] == 0 else "%s: slow. Add %d minutes." if off[r] > 0 else "%s: fast. Take off %d minutes."
			return row(words % ([SHORT[r]] if off[r] == 0 else [SHORT[r], absi(off[r])])))}]
		if level >= TRICKY:
			var at := {}
			var when := mixed(rng, range(FROM + 20, TO - 20, 10))
			for i: int in 3:
				at[i] = when[i]
			steps.append({"head": "No time, only 'after' something?", "do": "after", "map": at, "rows": range(3).map(func(i: int) -> Dictionary:
				return row("%s at %s." % [ANCHORS[i].left(1).to_upper() + ANCHORS[i].substr(1), clock(at[i])]))})
		if level == BRUTAL:
			var fixed := {}
			var when := mixed(rng, range(FROM, TO, 5))
			var which := mixed(rng, range(WHAT.size()))
			for i: int in 3:
				fixed[which[i]] = when[i]
			steps.append({"head": "These never change. If they say another time, they're wrong.", "do": "fixed", "map": fixed, "rows": fixed.keys().map(func(e: int) -> Dictionary:
				return row("%s: always %s." % [WHAT[e], clock(fixed[e])]))})
		out.append({"tab": face if level > EASY else "", "which": [face], "steps": steps, "title": title(), "foot": "Fix the watches first. Then sort."})
	return out


static func number_of(order: Array) -> int:
	return RippedGame.number_of(order, order.size())


func count(seen: Dictionary) -> int:
	return int(pow((seen["what"] as Array).size(), (seen["what"] as Array).size()))


## When it really was, going by these rules ("" leaves the watch as it is).
static func when(rule: Dictionary, who: String, note: Dictionary) -> int:
	if (rule.get("fixed", {}) as Dictionary).has(int(note["what"])):
		return int(rule["fixed"][int(note["what"])])
	if int(note["after"]) >= 0:
		return int(rule["after"][int(note["after"])]) + int(note["mins"])
	return int(note["mins"]) + int((rule.get("watch", {}) as Dictionary).get(who, 0))


## The order these rules lead to ([] if two things come out at the same time).
static func order_of(rule: Dictionary, seen: Dictionary, notes: Dictionary) -> Array:
	var at := {}
	for r: String in notes:
		for sheet: Dictionary in notes[r]:
			for n: Dictionary in sheet["lines"]:
				at[(seen["what"] as Array).find(int(n["what"]))] = when(rule, r, n)
	var order := range((seen["what"] as Array).size())
	for i: int in order:
		if not at.has(i) or at.values().count(at[i]) > 1:
			return []
	order.sort_custom(func(a: int, b: int) -> bool: return at[a] < at[b])
	return order


static func rules_on(p: Dictionary) -> Dictionary:
	var rule := {}
	for s: Dictionary in p["steps"]:
		rule[s["do"]] = s["map"]
	return rule


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var order := order_of(rules_on(page_for(all_pages, seen)), seen, facts["notes"])
	return [] if order.is_empty() else [number_of(order)]


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, _facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var rule := rules_on(p)
	var fixed: Dictionary = rule.get("fixed", {})
	while true:
		var what: Array = fixed.keys()
		what = mixed(rng, what + mixed(rng, range(WHAT.size()).filter(func(e: int) -> bool: return not fixed.has(e))).slice(0, NEED[level] - what.size()))
		var free := mixed(rng, range(FROM, TO, 5).filter(func(t: int) -> bool: return not t in fixed.values()))
		var who := mixed(rng, WHO)
		var liar: int = pick(rng, fixed.keys()) if level == BRUTAL else -1
		var loose := mixed(rng, what.filter(func(e: int) -> bool: return not fixed.has(e))).slice(0, [0, 2, 3][level])
		var notes := {}
		for i: int in what.size():
			var e: int = what[i]
			var r: String = who[i % 3]
			var t: int = fixed[e] if fixed.has(e) else free.pop_back()
			var n := {"what": e, "after": -1, "mins": t - int(rule["watch"][r])}
			if e == liar:
				n["mins"] = clampi(int(n["mins"]) + 5 * rng.randi_range(8, 16) * (1 if rng.randf() < 0.5 else -1), 20 * 60, 24 * 60 - 5)
			if e in loose:
				var near: Array = (rule["after"] as Dictionary).keys().filter(func(a: int) -> bool: return t - int(rule["after"][a]) >= 5)
				if near.is_empty():
					continue
				n["after"] = pick(rng, near)
				n["mins"] = t - int(rule["after"][n["after"]])
			n["text"] = "%s: %s" % [WHAT[e], clock(n["mins"]) if int(n["after"]) < 0 else "%d minutes after %s" % [n["mins"], ANCHORS[n["after"]]]]
			(notes.get_or_add(r, [{"head": "Last night, by the %s watch" % SHORT[r], "lines": []}])[0]["lines"] as Array).append(n)
		var seen := {"page": p["which"][0], "what": what}
		var order := order_of(rule, seen, notes)
		if order.is_empty():
			continue
		var fooled := true  # every rule on the page has to change something
		for k: String in ["watch", "fixed"]:
			if rule.has(k):
				var less := rule.duplicate()
				less.erase(k)
				fooled = fooled and order_of(less, seen, notes) != order
		if fooled and order != range(what.size()):
			return {"seen": seen, "answer": number_of(order), "trap": -1, "notes": notes}
	return {}
