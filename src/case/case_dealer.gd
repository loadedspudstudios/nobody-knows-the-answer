class_name CaseDealer
## P33-18: which tasks a team gets. A case file holds six tasks for every department and three for the Lead; the drawer
## says how many of them each player is dealt (`tasks` and `lead` in data/case_tiers.json). A player with several
## departments still gets one set, mixed from all of them.
##
## A task whose clue the team can't do without is dealt first. The clues of everything that isn't dealt are handed over
## at the start: they stop being hidden and are marked `handed`. The same case, seed and team size always deal the same.
##
## tools/case_dealer.py is the same thing in Python, so the validator can deal every case. Change both together:
## tools/check_variants.py fails if they ever disagree.

const SOLO: Array[String] = ["hotspot", "death_window", "getaway", "leak", "trail", "reinterview"]  # these don't need the manual
const GAMES_IN_JOB: Array[String] = ["ripped", "compare", "record", "message"]


## `team`: how many people are playing. The case that comes back has only the dealt tasks in it, and `dealt`: what each
## of the players got, a list of task ids per slot of Roles.slots_for().
static func deal(base: Dictionary, team: int, avoid: Array = []) -> Dictionary:
	if base.has("ending"):
		return CaseEndings.deal(base, team, avoid)  # P34-06
	var c := base.duplicate(true)
	var t := CaseTiers.of(int(c["difficulty"]))
	var r := CaseVariation.Roll.new(int(c["variant"]["seed"]) + 7919 * team)
	var tasks := tasks_of(c)
	var must := musts(c)
	var dealt: Array = []
	var kept := {}
	for slot: Array in Roles.slots_for(team):
		var want := int(t["lead"])
		if not Roles.LEAD in slot:
			want = int(t["tasks"][0]) + r.pick(int(t["tasks"][1]) - int(t["tasks"][0]) + 1)
		var mine := _hand(tasks, must, slot, want, r)
		dealt.append(mine)
		for id: String in mine:
			for part: String in tasks[id]["parts"]:
				kept[part] = true
	_strip(c, kept)
	if t["short"]:
		shorten(c, r)
	c["dealt"] = dealt
	return c


## Every task of the case: id -> {role, parts (digs and jobs that go together), gives (its clue or ""), solo}.
static func tasks_of(c: Dictionary) -> Dictionary:
	var out := {}
	for g: Dictionary in c["digs"]:
		if str(g.get("after_inconclusive", "")) != "" or g["action"] == "faces":
			continue  # the second try at a smudged print, and the way to a witness: part of another task
		var gives := ""
		for o: Dictionary in g["options"]:
			if str(o.get("unlocks", "")) != "":
				gives = o["unlocks"]
		out[g["id"]] = {"role": g["role"], "parts": [g["id"]], "gives": gives, "solo": g["action"] in SOLO}
	for g: Dictionary in c["digs"]:
		if str(g.get("after_inconclusive", "")) != "":
			(out[g["after_inconclusive"]]["parts"] as Array).append(g["id"])
	for j: Dictionary in c["jobs"]:
		out[j["id"]] = {"role": j["role"], "parts": [j["id"]], "gives": j["unlocks"], "solo": false}
		if str(j.get("after", "")) != "":
			(out[j["id"]]["parts"] as Array).append(j["after"])
	return out


## The clues nobody can do without, the most important first: both ends of the links that prove the case, then whatever
## takes the frame apart.
static func musts(c: Dictionary) -> Array:
	var out: Array = []
	for k: Dictionary in c["key_links"]:
		for x: String in ["a", "b"]:
			if not k[x] in out:
				out.append(k[x])
	for i: String in (c.get("frame", {}) as Dictionary).get("cleared_by", []):
		if not i in out:
			out.append(i)
	return out


static func _hand(tasks: Dictionary, must: Array, slot: Array, want: int, r: CaseVariation.Roll) -> Array:
	var ids: Array = tasks.keys().filter(func(id: String) -> bool: return tasks[id]["role"] in slot)
	ids = r.order(ids.size()).map(func(i: int) -> String: return ids[i])
	var mine: Array = []
	for eid: String in must:
		for id: String in ids:
			if tasks[id]["gives"] == eid and mine.size() < want and not id in mine:
				mine.append(id)
	if mine.all(func(id: String) -> bool: return tasks[id]["solo"]):  # everybody needs the Lead at least once
		for id: String in ids:
			if not tasks[id]["solo"] and mine.size() < want:
				mine.append(id)
				break
	var turn: Array = r.order(slot.size()).map(func(i: int) -> String: return slot[i])
	while mine.size() < want:
		# the department that has the least so far goes next
		var best := ""
		var least := 99
		for role: String in turn:
			var has := mine.filter(func(id: String) -> bool: return tasks[id]["role"] == role).size()
			if has < least and ids.any(func(id: String) -> bool: return tasks[id]["role"] == role and not id in mine):
				best = role
				least = has
		if best == "":
			break
		for id: String in ids:
			if tasks[id]["role"] == best and not id in mine:
				mine.append(id)
				break
	return mine


## Take out everything that isn't dealt, and hand its clue over.
static func _strip(c: Dictionary, kept: Dictionary) -> void:
	var given := {}
	for g: Dictionary in c["digs"]:
		for o: Dictionary in g["options"]:
			if str(o.get("unlocks", "")) != "" and not kept.has(g["id"]):
				given[o["unlocks"]] = true
	for j: Dictionary in c["jobs"]:
		if not kept.has(j["id"]):
			given[j["unlocks"]] = true
	c["digs"] = (c["digs"] as Array).filter(func(g: Dictionary) -> bool: return kept.has(g["id"]))
	c["jobs"] = (c["jobs"] as Array).filter(func(j: Dictionary) -> bool: return kept.has(j["id"]))
	c["chains"] = (c["chains"] as Array).filter(func(h: Dictionary) -> bool: return kept.has(h["to"]["dig"]))
	for e: Dictionary in c["evidence"]:
		if given.has(e["id"]):
			e["hidden"] = false
			e["handed"] = true
		if e.has("leads_from"):
			e["leads_from"] = (e["leads_from"] as Array).filter(func(f: Dictionary) -> bool: return kept.has(f.get("dig", f.get("job", ""))) or not (f.has("dig") or f.has("job")))


## The easy drawers: one mini game per job, not two in a row.
static func shorten(c: Dictionary, r: CaseVariation.Roll) -> void:
	for j: Dictionary in c["jobs"]:
		var steps: Array = j["steps"]
		if steps.size() == 2 and steps.all(func(s: Dictionary) -> bool: return s["type"] in GAMES_IN_JOB):
			j["steps"] = [steps[r.pick(2)]]
