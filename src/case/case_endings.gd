class_name CaseEndings
## P34-05, P34-06: a case with more than one possible culprit (docs/10_Case_Depth.md). The case file holds what is the
## same whoever did it, and an `endings` list: one culprit each, with their method, motive, clues and what the side rooms
## turn up. The seed picks the ending, and the dealer picks which mini game earns which clue.
##
## Only the host has any of this. What is on the table at the start is the same in every ending, and so are the names of
## the mini games, or a replay would give itself away on the first page.
##
## tools/case_endings.py is the same thing in Python. Change both together: tools/check_variants.py compares them.

const SALT: int = 0x2F6E2B1  # the ending has its own dice, so adding one doesn't change what else a seed deals
const ROOMS: Array[String] = ["interrogation", "forensics_lab", "cctv", "archive", "visitor", "phone_tips"]
const PLAYED: Array[String] = ["compare", "uv", "ripped", "money", "camera", "record", "message", "phone", "tape", "fits"]  # MiniGames.STEP_KIND, which can't be read without the game running
const QUESTIONS: Array[String] = ["who", "how", "why"]


static func has(c: Dictionary) -> bool:
	return not (c.get("endings", []) as Array).is_empty()


## Which ending a seed deals: its place in the list.
static func pick(base: Dictionary, case_seed: int) -> int:
	return CaseVariation.Roll.new(case_seed ^ SALT).pick((base["endings"] as Array).size())


## The case as this ending has it, with every clue it could deal. Its clues carry `ways`: the tasks that can earn them.
static func compose(base: Dictionary, ending: Dictionary) -> Dictionary:
	var c := base.duplicate(true)
	var e := ending.duplicate(true)
	c.erase("endings")
	var shared: Array = c["shared"]
	c["evidence"] = (c["evidence"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] in shared) + (e["evidence"] as Array)
	c.erase("shared")
	c["solution"] = {"who": e["who"], "how": e["how"], "why": e["why"], "explanation": e["explanation"]}
	c["key_links"] = []
	for q: String in QUESTIONS:
		for s: Dictionary in e["proof"][q]:
			(c["key_links"] as Array).append({"a": s["a"], "b": s.get("b", ""), "type": s.get("twine", ""), "answers": q})
	c["reliability"] = {"untrue": e["untrue"], "half": e.get("half", [])}
	c["contradictions"] = []
	c["chains"] = []
	c["handoffs"] = []
	var tell: String = c["witness_tells"][0]["tell"]
	c["two_views"] = (c["two_views"] as Array).filter(func(v: Dictionary) -> bool: return v["explains"] == tell)
	for k: String in ROOMS:
		if (e["rooms"] as Dictionary).has(k):
			c[k] = lay(c[k], e["rooms"][k])
	c["tasks"] = lay(c["tasks"], e.get("tasks", {}))
	c["first_on_board"] = e["first_on_board"]
	c["ending"] = e["id"]
	return c


## `over` on top of `base`: dictionaries go into each other, anything else replaces what was there.
static func lay(base: Variant, over: Variant) -> Variant:
	if not (base is Dictionary and over is Dictionary):
		return over
	var out: Dictionary = (base as Dictionary).duplicate()
	for k: Variant in over:
		out[k] = lay(out[k], over[k]) if out.has(k) else over[k]
	return out


## The clues of the proof that have to be earned, in the order of the proof.
static func needed(c: Dictionary) -> Array:
	var out: Array = []
	for k: Dictionary in c["key_links"]:
		for x: String in ["a", "b"]:
			if k[x] != "" and not k[x] in out:
				out.append(k[x])
	return out


## Every player gets the needed clues of their departments first, each from one of its mini games, then some support.
## `avoid`: what this office played the last time, so a replay doesn't start with the same mini games.
static func deal(base: Dictionary, team: int, avoid: Array = []) -> Dictionary:
	var c := base.duplicate(true)
	var t := CaseTiers.of(int(c["difficulty"]))
	var many := clampi(team, 2, 4)
	var r := CaseVariation.Roll.new(int(c["variant"]["seed"]) + 7919 * team)
	var by := {}
	for e: Dictionary in c["evidence"]:
		by[e["id"]] = e
	var must := needed(c)
	var hung: Array = (c["first_on_board"] as Array).slice(0, 4 - many)
	var tasks := CaseDealer.tasks_of(c)
	var from := {}  # task -> the clue it earns in this deal
	var dealt: Array = []
	for slot: Array in Roles.slots_for(team):
		var mine: Array = []
		var here := func(id: String) -> bool: return by[id]["role"] in slot and by[id].has("ways") and not id in hung
		var earn := must.filter(here)
		for n: int in range(1, 9):  # the clue with the fewest ways picks first
			for id: String in earn:
				if (by[id]["ways"] as Array).size() == n:
					var way := _way(by[id]["ways"], from, avoid, r)
					if way != "":
						from[way] = id
						mine.append(way)
		var most: Array = t["lead_deal"] if Roles.LEAD in slot else t["deal"][str(many)]
		var want := maxi(int(most[0]) + r.pick(int(most[1]) - int(most[0]) + 1), mine.size())
		var rest := by.keys().filter(func(id: String) -> bool: return here.call(id) and not id in must)
		rest = r.order(rest.size()).map(func(i: int) -> String: return rest[i])
		var turn: Array = r.order(slot.size()).map(func(i: int) -> String: return slot[i])
		while mine.size() < want:
			var best := ""
			var least := 99
			for role: String in turn:
				var has := mine.filter(func(id: String) -> bool: return tasks[id]["role"] == role).size()
				if has < least and rest.any(func(id: String) -> bool: return by[id]["role"] == role and _free(by[id]["ways"], from)):
					best = role
					least = has
			if best == "":
				break
			for id: String in rest:
				if by[id]["role"] == best and _free(by[id]["ways"], from):
					var way := _way(by[id]["ways"], from, avoid, r)
					from[way] = id
					mine.append(way)
					rest.erase(id)
					break
		dealt.append(mine)
	_build(c, tasks, from, by, hung)
	if t["short"]:
		CaseDealer.shorten(c, r)
	c["dealt"] = dealt
	c["earns"] = from
	return c


static func _free(ways: Array, from: Dictionary) -> bool:
	return ways.any(func(w: String) -> bool: return not from.has(w))


static func _way(ways: Array, from: Dictionary, avoid: Array, r: CaseVariation.Roll) -> String:
	var order: Array = r.order(ways.size()).map(func(i: int) -> String: return ways[i])
	for fresh: bool in [true, false]:
		for w: String in order:
			if not from.has(w) and not (fresh and w in avoid):
				return w
	return ""


## Leave the dealt mini games and the clues they earn, what is open for everybody, what hangs on the board already and
## what the side rooms turn up.
static func _build(c: Dictionary, tasks: Dictionary, from: Dictionary, by: Dictionary, hung: Array) -> void:
	var parts := {}
	for id: String in from:
		for p: String in tasks[id]["parts"]:
			parts[p] = true
	c["digs"] = (c["digs"] as Array).filter(func(g: Dictionary) -> bool: return parts.has(g["id"]) and str(g.get("after_inconclusive", "")) == "")
	c["jobs"] = (c["jobs"] as Array).filter(func(j: Dictionary) -> bool: return parts.has(j["id"]))
	for g: Dictionary in c["digs"]:
		if from.has(g["id"]):
			_dig(g, c["tasks"].get(g["id"], {}), by[from[g["id"]]])
	for j: Dictionary in c["jobs"]:
		if from[j["id"]] != c["witness_tells"][0]["tell"]:  # that one is the interview with the false witness, just as it is written
			_job(j, c["tasks"].get(j["id"], {}), by[from[j["id"]]])
	var earned := from.values()
	c["evidence"] = (c["evidence"] as Array).filter(func(e: Dictionary) -> bool: return not e.has("ways") or e["id"] in earned or e["id"] in hung)
	for e: Dictionary in c["evidence"]:
		e.erase("ways")
		if e["id"] in hung:
			e["hidden"] = false
			e["handed"] = true
		if e.has("leads_from"):
			e["leads_from"] = (e["leads_from"] as Array).filter(func(f: Dictionary) -> bool: return not (f.has("dig") or f.has("job")))
	c.erase("tasks")
	c.erase("first_on_board")
	c["hung"] = hung


static func _found(e: Dictionary) -> String:
	return "New in your case file: %s." % e["title"]


static func _dig(g: Dictionary, is_now: Dictionary, e: Dictionary) -> void:
	for k: String in ["single", "repeat", "requires"]:
		g.erase(k)
	g.merge(is_now, true)
	if is_now.has("options"):  # one that is played with the answers in view
		for o: Dictionary in g["options"]:
			if o.get("right", false):
				o["unlocks"] = e["id"]
				o.erase("right")
	else:
		g["options"] = [{"label": g["title"], "reply": _found(e), "unlocks": e["id"]}]


## A job keeps the steps that are played with the manual. Its words say nothing about who did it.
static func _job(j: Dictionary, is_now: Dictionary, e: Dictionary) -> void:
	j["title"] = is_now.get("title", j["title"])
	j["unlocks"] = e["id"]
	j.erase("witness")
	if j["kind"] != "exam":
		j["steps"] = (j["steps"] as Array).filter(func(s: Dictionary) -> bool: return s["type"] in PLAYED)
	for s: Dictionary in j["steps"]:
		match str(s["type"]):
			"photo", "uv":
				pass
			"tape":
				s["spots"] = is_now["spots"]
			"phone":
				s["say"] = is_now["say"]
			_:
				for k: String in ["options", "answer", "wanted"]:
					s.erase(k)
				s["done"] = "Done"
				s["reply"] = _found(e)
