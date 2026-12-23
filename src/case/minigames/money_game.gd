class_name MoneyGame
extends MiniGame
## I2, Follow the money: bank statements full of codes and no names. One payment on every statement is the crooked one,
## and it leads to the next statement. The manual says what a crooked payment looks like at this bank. The answer is the
## row picked on each statement, sent as one number (number_of()).

const BANKS: Array[String] = ["PIGGY BANK", "BANK OF MUM", "TRUST US LTD"]
const LETTERS: Array[Array] = [["K", "M", "W", "X"], ["K", "M", "W", "X"], ["B", "D", "P", "T"]]  # Brutal: they all sound the same
const DAYS: Array[Array] = [["MON", "TUE", "WED", "THU"], ["SAT", "SUN"]]
const FOR: Array[String] = ["Soup", "More soup", "Hats", "A second hat", "Gravel", "Cheese", "Misc", "Misc misc", "Balloons", "Stamps", "Ladder hire", "Wigs"]
const ROWS: Array[int] = [4, 5, 6]
const HOPS: Array[int] = [1, 2, 4]


func title() -> String:
	return "Follow the money"


func praise() -> String:
	return "THERE IT GOES!"


func blunder() -> String:
	return "accused an honest shop"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for bank: String in mixed(rng, BANKS).slice(0, level + 1):
		var l := rng.randi_range(0, 3)
		var steps: Array = [step("Skip the real shops.", "drop", "letter", "", {"": l}, [row("Codes that start with %s are real." % LETTERS[level][l])])]
		if level >= TRICKY:
			var d := rng.randi_range(0, 1)
			var days: Array[String] = ["Monday to Thursday", "at the weekend"]
			steps.append(step("Is the case number odd or even?", "keep", "weekend", "number", {"odd": d, "even": 1 - d}, [
				row("Odd: crooks paid %s." % days[d]), row("Even: crooks paid %s." % days[1 - d])]))
		if level == BRUTAL:
			var t := rng.randi_range(0, 1)
			var ends: Array[String] = ["an EVEN", "an ODD"]
			steps.append(step("Did it rain that night?", "keep", "tail", "weather", {"rain": t, "fog": 1 - t, "clear": 1 - t}, [
				row("Rain: the code ends in %s number." % ends[t]), row("No rain: the code ends in %s number." % ends[1 - t])]))
		var r := rng.randi_range(0, 1)
		steps.append(step("Of what's left, look at the amount.", "keep", "round", "", {"": r}, [
			row(["Crooks always add a few cents.", "Crooks like round numbers. No cents."][r])]))
		out.append({"tab": bank if level > EASY else "", "which": [bank], "steps": steps, "title": title(),
			"foot": "One crook on the page." if level == EASY else "Do the same on every statement."})
	return out


static func number_of(picks: Array, rows: int) -> int:
	var n := 0
	for i: int in picks:
		n = n * rows + i
	return n


func count(seen: Dictionary) -> int:
	return int(pow((seen["stops"][0] as Array).size(), (seen["stops"] as Array).size()))


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var ways: Array = [[]]
	for rows: Array in seen["stops"]:
		var fit := range(rows.size()).filter(func(i: int) -> bool:
			return (page_for(all_pages, seen)["steps"] as Array).all(func(s: Dictionary) -> bool: return stays(s, rows[i], seen, facts)))
		var longer: Array = []
		for w: Array in ways:
			for i: int in fit:
				longer.append(w + [i])
		ways = longer
	return ways.map(func(w: Array) -> int: return number_of(w, (seen["stops"][0] as Array).size()))


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var seen := {"page": p["which"][0], "stops": []}
	var make := func() -> Dictionary: return {"letter": rng.randi_range(0, 3), "weekend": rng.randi_range(0, 1), "tail": rng.randi_range(0, 1), "round": rng.randi_range(0, 1)}
	for hop: int in HOPS[level]:
		var it: Dictionary = make.call()
		while not (p["steps"] as Array).all(func(s: Dictionary) -> bool: return stays(s, it, seen, facts)):
			it = make.call()
		var rows := mixed(rng, _crowd(rng, p, seen, facts, ROWS[level], make, it))
		var what := mixed(rng, FOR)
		for i: int in rows.size():
			var r: Dictionary = rows[i]
			r["code"] = "%s%d%d" % [LETTERS[level][r["letter"]], rng.randi_range(1, 9), rng.randi_range(0, 4) * 2 + int(r["tail"])]
			r["day"] = pick(rng, DAYS[r["weekend"]])
			r["amount"] = "$%d" % (rng.randi_range(2, 99) * 10) if r["round"] == 1 else "$%d.%02d" % [rng.randi_range(20, 990), rng.randi_range(1, 99)]
			r["for"] = what[i]
		seen["stops"].append(rows)
	return {"seen": seen, "answer": left([p], seen, facts)[0], "trap": -1}
