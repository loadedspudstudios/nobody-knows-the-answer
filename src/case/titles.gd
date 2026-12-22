class_name Titles
## P21-03: titles you earn by how you worked a case. The host counts what everyone did (Activity) and hands out at most
## one title per player and one player per title each case. What you hold is saved in your own profile, and the one you
## wear is your line in the mugshot reveal and your name on the Case Wall.
##
## "by" is the number that counts, "from" how many it takes, "why" the line on the results page ("{n}" = your number).

const ALL: Dictionary = {
	"filing_cabinet": {"name": "The Human Filing Cabinet", "by": "print", "from": 3, "why": "Printed {n} sheets."},
	"timeline": {"name": "Timeline Terrorist", "by": "timeline", "from": 2, "why": "Put {n} things on the timeline."},
	"misidentification": {"name": "Chief of Misidentification", "by": "wrong_who", "from": 1, "why": "Accused the wrong person. In writing."},
	"enthusiast": {"name": "The Evidence Enthusiast", "by": "dig", "from": 4, "why": "Went digging {n} times."},
	"fingerprint": {"name": "Professional Fingerprint Guy", "by": "compare", "from": 1, "why": "Compared prints. Professionally."},
	"coffee_addict": {"name": "The Coffee Addict", "by": "coffee", "from": 2, "why": "Drank {n} coffees on the clock."},
	"wrongfully_accused": {"name": "The Wrongfully Accused", "by": "blameless", "from": 1, "why": "Did the most work on a lost case."},
	"string_theorist": {"name": "The String Theorist", "by": "string", "from": 3, "why": "Tied {n} strings."},
	"novelist": {"name": "Sticky Note Novelist", "by": "note", "from": 3, "why": "Wrote {n} notes."},
	"coworker": {"name": "Coworker of the Month", "by": "helped", "from": 3, "why": "Helped a teammate {n} times."},
	"room_service": {"name": "Has Been In Every Room", "by": "room", "from": 6, "why": "Got {n} things done away from a desk."},
	"eleventh_hour": {"name": "Eleventh Hour Genius", "by": "last_minute", "from": 1, "why": "Solved it with under a minute left."},
	"good_at_this": {"name": "Actually Good At This", "by": "gold", "from": 1, "why": "Filed a gold badge accusation."},
	"present": {"name": "Technically Present", "by": "", "from": 1, "why": "Was in the building."},
}


static func title_name(id: String) -> String:
	return str(ALL[id]["name"]) if ALL.has(id) else ""


static func why(id: String, n: int) -> String:
	return str(ALL[id]["why"]).replace("{n}", str(n))


## Only ids that exist, each once.
static func clean(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for id: Variant in raw:
			if id is String and ALL.has(id) and not id in out:
				out.append(id)
	return out


## counts: {who: {number name: n}}; held: {who: [title ids]}. Returns {who: {"id", "n"}}.
## New titles go first, then whoever beat the bar by most, so nobody collects the same one all night while there is
## something else to find. The first time a case earns somebody nothing, they get "Technically Present".
static func award(counts: Dictionary, held: Dictionary) -> Dictionary:
	var claims: Array = []
	var order: Array = ALL.keys()
	for who: Variant in counts:
		for id: String in ALL:
			var n := int((counts[who] as Dictionary).get(ALL[id]["by"], 0))
			if ALL[id]["by"] != "" and n >= int(ALL[id]["from"]):
				claims.append({"who": who, "id": id, "n": n, "new": not id in (held.get(who, []) as Array), "by": float(n) / float(ALL[id]["from"])})
	claims.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["new"] != b["new"]:
			return a["new"]
		if a["by"] != b["by"]:
			return a["by"] > b["by"]
		if a["id"] != b["id"]:
			return order.find(a["id"]) < order.find(b["id"])
		return str(a["who"]) < str(b["who"]))
	var out := {}
	var gone := {}
	for c: Dictionary in claims:
		if not out.has(c["who"]) and not gone.has(c["id"]):
			out[c["who"]] = {"id": c["id"], "n": c["n"]}
			gone[c["id"]] = true
	for who: Variant in counts:
		if not out.has(who) and not "present" in (held.get(who, []) as Array):
			out[who] = {"id": "present", "n": 1}
	return out
