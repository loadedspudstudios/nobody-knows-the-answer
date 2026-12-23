class_name LieGame
extends MiniGame
## L6, Catch the lie: the Lead's own mini game. The team has the statements, and everybody in them talks in local words.
## The manual says what those mean. Two lines can't both be true, and the Lead marks them without seeing a single word.

const TALK: Array[String] = ["HARBOUR TALK", "FARM TALK", "OFFICE TALK"]
const NAMES: Array[String] = ["BRENDA", "SIDNEY", "OLGA", "MAUD", "TREVOR", "GLENDA"]
const HABITS: Array[String] = ["HAS A COLD", "LOST A BET", "WEARS SLIPPERS", "HATES MONDAYS"]
const KINDS: Array[String] = ["Colours", "Numbers", "Times"]
const TOPICS: Array[Array] = [["The van was %s.", 0], ["The hat was %s.", 0], ["The boat was %s.", 0],
	["I counted %s dogs.", 1], ["There were %s people.", 1], ["I heard %s bangs.", 1],
	["The bell rang at %s.", 2], ["The lights went out at %s.", 2], ["The gate shut at %s.", 2]]
const PLAIN: Array[Array] = [["RED", "BLUE", "GREEN"], ["TWO", "THREE", "FOUR"], ["EIGHT", "NINE", "TEN"]]
const LOCAL: Array[Array] = [["FLUMPY", "WIBBLY", "SNAZZY"], ["UMPTY", "ZILLY", "DOZZLE"], ["BUNTIME", "OWLTIME", "SOCKTIME"]]
## Per level: how many statements, lines in each, how many other topics turn up twice, and how many three times.
const SIZES: Array[Array] = [[2, 2, 1, 0], [3, 3, 2, 1], [4, 4, 2, 2]]


func title() -> String:
	return "Catch the lie"


func praise() -> String:
	return "CAUGHT!"


func blunder() -> String:
	return "called an honest person a liar"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for talk: String in mixed(rng, TALK).slice(0, level + 1):
		var steps: Array = []
		for k: int in 3:
			var means := mixed(rng, [0, 1, 2])
			steps.append({"head": KINDS[k], "do": "word", "by": k, "map": means, "rows": [
				row(". ".join(range(3).map(func(i: int) -> String: return "%s is %s" % [LOCAL[k][i], PLAIN[k][means[i]]])) + ".")]})
		if level == BRUTAL:
			var bad := mixed(rng, [0, 1, 2, -1])
			steps.append({"head": "Who is just bad at it? Those are honest mistakes.", "do": "excuse", "map": bad, "rows": range(4).map(func(i: int) -> Dictionary:
				return row("%s: %s" % [HABITS[i], "never wrong." if bad[i] < 0 else "gets %s wrong." % KINDS[bad[i]].to_lower()]))})
		out.append({"tab": talk if level > EASY else "", "which": [talk], "steps": steps, "title": title(),
			"foot": "The same thing in two different words isn't a lie."})
	return out


func count(seen: Dictionary) -> int:
	var n := int(seen["sheets"].size()) * int(seen["lines"])
	return n * n


static func number_of(a: int, b: int, seen: Dictionary) -> int:
	return mini(a, b) * (seen["sheets"] as Array).size() * int(seen["lines"]) + maxi(a, b)


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var means := {}
	var bad: Array = [-1, -1, -1, -1]
	for s: Dictionary in page_for(all_pages, seen)["steps"]:
		if s["do"] == "word":
			means[s["by"]] = s["map"]
		else:
			bad = s["map"]
	var all := {}
	for r: String in facts["notes"]:
		for sheet: Dictionary in facts["notes"][r]:
			for i: int in (sheet["lines"] as Array).size():
				all[int(sheet["sheet"]) * int(seen["lines"]) + i] = (sheet["lines"][i] as Dictionary).merged({"habit": sheet["habit"]})
	var out: Array = []
	for a: int in all:
		for b: int in all:
			var x: Dictionary = all[a]
			var y: Dictionary = all[b]
			if a >= b or x["topic"] != y["topic"]:
				continue
			var kind := int(TOPICS[x["topic"]][1])
			var says := [x, y].map(func(l: Dictionary) -> int: return int(means[kind][l["word"]]) if l["local"] else int(l["word"]))
			if says[0] != says[1] and int(bad[x["habit"]]) != kind and int(bad[y["habit"]]) != kind:
				out.append(number_of(a, b, seen))
	return out


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, _facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var how := SIZES[level]
	var means := {}
	var bad: Array = [-1, -1, -1, -1]
	for s: Dictionary in p["steps"]:
		if s["do"] == "word":
			means[s["by"]] = s["map"]
		else:
			bad = s["map"]
	while true:
		var habits := mixed(rng, [0, 1, 2, 3])
		var topics := mixed(rng, range(TOPICS.size()))
		var sheets: Array = range(int(how[0])).map(func(_i: int) -> Array: return [])
		var lies := 3 if level == BRUTAL else 1  # two of those are honest mistakes
		var ok := true
		for t: int in lies + int(how[2]) + int(how[3]):
			var topic: int = topics[t]
			var kind := int(TOPICS[topic][1])
			var room := mixed(rng, range(sheets.size()).filter(func(i: int) -> bool: return (sheets[i] as Array).size() < int(how[1])))
			if t > 0 and t < lies:  # one of the two is bad at this
				room = room.filter(func(i: int) -> bool: return bad[habits[i]] == kind) + room.filter(func(i: int) -> bool: return bad[habits[i]] != kind)
				ok = ok and not room.is_empty() and bad[habits[room[0]]] == kind
			elif t == 0 and level == BRUTAL:
				room = room.filter(func(i: int) -> bool: return bad[habits[i]] != kind)
			var many := 2 if t < lies + int(how[2]) else 3
			if not ok or room.size() < many:
				ok = false
				break
			var truth := rng.randi_range(0, 2)
			var flip := rng.randi_range(0, 1)
			for i: int in many:
				var means_it := truth if i == 0 or t >= lies else int(other(rng, [0, 1, 2], truth))
				var local := (i + flip) % 2 == 0
				var word: int = (means[kind] as Array).find(means_it) if local else means_it
				(sheets[room[i]] as Array).append({"topic": topic, "word": word, "local": local, "text": str(TOPICS[topic][0]) % (LOCAL if local else PLAIN)[kind][word]})
		if not ok or sheets.any(func(s: Array) -> bool: return s.size() != int(how[1])):
			continue
		var names := mixed(rng, NAMES).slice(0, sheets.size())
		var seen := {"page": p["which"][0], "sheets": names, "lines": how[1]}
		var who := mixed(rng, TimelineGame.WHO)
		var notes := {}
		for i: int in sheets.size():
			var head: String = names[i] + (", who %s" % HABITS[habits[i]].to_lower().replace("monday", "Monday") if level == BRUTAL else "")
			(notes.get_or_add(who[i % 3], []) as Array).append({"head": head, "sheet": i, "habit": habits[i], "lines": mixed(rng, sheets[i])})
		var got := left([p], seen, {"notes": notes})
		if got.size() == 1:
			return {"seen": seen, "answer": got[0], "trap": -1, "notes": notes}
	return {}
