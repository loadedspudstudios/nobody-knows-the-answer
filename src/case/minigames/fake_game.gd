class_name FakeGame
extends MiniGame
## I1, Find the fake: a tray of things that look the same. The manual says what a real one looks like, and one of them
## breaks one rule.

const TRAYS: Dictionary = {
	"cards": {"name": "ACCESS CARDS", "kinds": ["Cleaner", "Guard", "Manager"], "marks": ["stripe", "stripes"], "worn": "Chipped corners"},
	"tickets": {"name": "TICKETS", "kinds": ["Coach", "Train", "Ferry"], "marks": ["hole", "holes"], "worn": "Torn corners"},
	"notes": {"name": "BANKNOTES", "kinds": ["Five", "Ten", "Twenty"], "marks": ["dot", "dots"], "worn": "Folded corners"},
}
const STAMPS: Array[String] = ["ROUND", "STAR", "SQUARE"]
const SIDES: Array[String] = ["LEFT", "RIGHT"]
const BANDS: Array[String] = ["BLUE", "RED"]
const SIZE: Array[int] = [4, 6, 10]


func title() -> String:
	return "Find the fake"


func praise() -> String:
	return "That's the fake!"


func blunder() -> String:
	return "threw out a real one"


func pages(level: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for tray: String in mixed(rng, TRAYS.keys()).slice(0, level + 1):
		var t: Dictionary = TRAYS[tray]
		var counts := mixed(rng, [1, 2, 3])
		var many := {}
		var rows: Array = []
		for k: int in 3:
			many[k] = counts[k]
			rows.append(row("%s: %d %s." % [t["kinds"][k], counts[k], t["marks"][0 if counts[k] == 1 else 1]], ["count", tray, counts[k]]))
		var steps: Array = [_real("Real ones have:", "", null, "count", "kind", many, rows)]
		if level == BRUTAL:  # the tiny exception
			var k := rng.randi_range(0, 2)
			var st := rng.randi_range(0, 2)
			var instead := int(other(rng, [1, 2, 3], counts[k]))
			steps[0]["but"] = {"kind": k, "stamp": st, "count": instead}
			rows.append(row("But a %s with a %s stamp: %d." % [t["kinds"][k], STAMPS[st], instead], ["stamp", st]))
		var on := rng.randi_range(0, 2)
		var caps := rng.randi_range(0, 1) == 1
		steps.append(_real("Look at the stamp.", "stamp", on, "caps", "", {"": caps}, [
			row("%s stamp: the name is in %s." % [STAMPS[on], "CAPITALS" if caps else "small letters"], ["stamp", on]), row("Other stamps: either is fine.")]))
		if level >= TRICKY:
			var odd := rng.randi_range(0, 1)
			steps.append(_real("Is the case number odd or even?", "", null, "parity", "number", {"odd": odd, "even": 1 - odd}, [
				row("Odd: real numbers end in an %s digit." % ["EVEN", "ODD"][odd], ["digits", odd]), row("Even: in an %s digit." % ["EVEN", "ODD"][1 - odd], ["digits", 1 - odd])]))
		if level == BRUTAL:
			var band := rng.randi_range(0, 1)
			var side := rng.randi_range(0, 1)
			steps.append(_real("What colour is the band?", "band", band, "side", "", {"": side}, [
				row("%s: the stamp is on the %s." % [BANDS[band], SIDES[side]], ["band", band]), row("%s: either side is fine." % BANDS[1 - band], ["band", 1 - band])]))
		out.append({"tab": t["name"], "which": [tray], "steps": steps, "title": title(), "foot": "%s mean nothing. Everybody is clumsy." % t["worn"]})
	return out


## A rule real ones keep: `attr` is map[by], if `when` is `is`.
static func _real(head: String, when: String, is_value: Variant, attr: String, by: String, map: Dictionary, rows: Array) -> Dictionary:
	return {"head": head, "do": "real", "when": when, "is": is_value, "attr": attr, "by": by, "map": map, "rows": rows}


static func keeps(s: Dictionary, it: Dictionary, facts: Dictionary) -> bool:
	if s["when"] != "" and it[s["when"]] != s["is"]:
		return true
	var want: Variant = s["map"][it["kind"] if s["by"] == "kind" else ("" if s["by"] == "" else facts[s["by"]])]
	var but: Dictionary = s.get("but", {})
	if not but.is_empty() and it["kind"] == but["kind"] and it["stamp"] == but["stamp"]:
		want = but["count"]
	return _value(it, str(s["attr"])) == want


static func _value(it: Dictionary, attr: String) -> Variant:
	return int(it["serial"]) % 2 if attr == "parity" else it[attr]


func things_in(seen: Dictionary) -> Array:
	return seen["items"]


func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var steps: Array = page_for(all_pages, seen)["steps"]
	return range((seen["items"] as Array).size()).filter(func(i: int) -> bool:
		return not steps.all(func(s: Dictionary) -> bool: return keeps(s, seen["items"][i], facts)))


func deal(level: int, rng: RandomNumberGenerator, all_pages: Array, facts: Dictionary) -> Dictionary:
	var p: Dictionary = pick(rng, all_pages)
	var steps: Array = p["steps"]
	var real := func(it: Dictionary) -> bool: return steps.all(func(s: Dictionary) -> bool: return keeps(s, it, facts))
	var make := func() -> Dictionary:
		return {"kind": rng.randi_range(0, 2), "count": rng.randi_range(1, 3), "stamp": rng.randi_range(0, 2), "caps": rng.randi_range(0, 1) == 1,
			"serial": rng.randi_range(100, 999), "worn": rng.randi_range(0, 2) == 0,
			"side": rng.randi_range(0, 1) if level == BRUTAL else 1, "band": rng.randi_range(0, 1) if level == BRUTAL else 0}
	var items: Array = []
	while items.size() < SIZE[level] - 1:
		var it: Dictionary = make.call()
		if real.call(it):
			items.append(it)
	# The fake is a real one with one thing wrong, and any of the rules can be the one it breaks.
	var fake: Dictionary = {}
	var broken: Dictionary = pick(rng, steps)
	while fake.is_empty():
		var it: Dictionary = make.call()
		if not real.call(it):
			continue
		var attr := "serial" if broken["attr"] == "parity" else str(broken["attr"])
		var bad := it.duplicate()
		bad[attr] = (make.call() as Dictionary)[attr]
		if not keeps(broken, bad, facts) and steps.all(func(s: Dictionary) -> bool: return s == broken or keeps(s, bad, facts)):
			fake = bad
	var at := rng.randi_range(0, items.size())
	items.insert(at, fake)
	return {"seen": {"page": p["which"][0], "items": items}, "answer": at, "trap": -1}
