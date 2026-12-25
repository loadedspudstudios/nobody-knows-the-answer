class_name CaseVariation
## P20-03: the same case, dealt differently. A seed picks which false witness turns up, re-rolls the locker code, the
## Archive box and the CCTV decoys, and shuffles the suspects, minigame options and lab trays. In a case with `endings`
## it also picks who did it (CaseEndings). In the others the culprit, the method, the motive and everything that proves
## them stay put. Seed 0 is the case exactly as written, with the culprit it was first written for.
##
## tools/case_variants.py is the same thing in Python, so the validator can sweep 50 seeds of every case.
## Change both together: tools/check_variants.py fails if they ever disagree.

const DECOY_GAP_MIN: int = 6  # CCTV marks stay at least this many minutes apart
const FIXED_ORDER: Array[String] = ["lift", "death_window"]  # numbered lifts and clock times keep their order


## A tiny random number generator that gives the same numbers in GDScript and Python.
class Roll:
	var state: int

	func _init(s: int) -> void:
		state = s & 0x7fffffff
		for i: int in 3:
			pick(2)

	func pick(n: int) -> int:
		state = (state * 1103515245 + 12345) & 0x7fffffff
		return (state >> 8) % n

	func order(n: int) -> Array:
		var a: Array = range(n)
		for i: int in range(n - 1, 0, -1):
			var j := pick(i + 1)
			var t: int = a[i]
			a[i] = a[j]
			a[j] = t
		return a


static func apply(base: Dictionary, case_seed: int) -> Dictionary:
	var c := base.duplicate(true)
	var vary: Dictionary = c.get("vary", {})
	c.erase("vary")
	if case_seed == 0:
		for k: String in ["endings", "shared", "tasks"]:
			c.erase(k)
	c["variant"] = {"seed": case_seed, "herring": 0}
	if str(c.get("condition", "")) == "muted":
		c["muted_role"] = Roles.FIELD
	if case_seed == 0:
		return c
	if CaseEndings.has(base):  # P34-05: who did it this time
		c = CaseEndings.compose(c, base["endings"][CaseEndings.pick(base, case_seed)])
	var r := Roll.new(case_seed)
	var pool: Array = vary.get("herrings", [])
	var h := r.pick(pool.size() + 1)
	c["variant"]["herring"] = h
	if h > 0:
		_herring(c, pool[h - 1])
	for d: Dictionary in vary.get("details", []):
		var words: Array = d["pool"]
		c = _swap(c, str(d["find"]), str(words[r.pick(words.size())]))
	_locker(c, r)
	c = _archive(c, r)
	_cctv(c, r)
	_digs(c, r)
	_lab(c, r)
	c["suspects"] = _dealt(c["suspects"], r.order((c["suspects"] as Array).size()))
	if c.has("muted_role"):
		c["muted_role"] = Roles.ALL[r.pick(4)]
	_jobs(c, r)  # last, so a seed still deals the rest of the case the way it did before Phase 25
	return c


## The false witness of the night: their statement, what they admit when asked again, and the notes that go with it.
static func _herring(c: Dictionary, h: Dictionary) -> void:
	var w: Dictionary = c["witness_tells"][0]
	for e: Dictionary in c["evidence"]:
		if e["id"] == w["witness"]:
			e.merge(h["witness"], true)
		elif e["id"] == w["tell"]:
			e.merge(h["tell"], true)
	for j: Dictionary in c["jobs"]:  # P26: they are one of the Field department's interviews
		if j["id"] == w["job"]:
			var iv: Dictionary = h["interview"]
			var ask: Dictionary = (j["steps"] as Array).back()
			j["title"] = iv["title"]
			j["steps"][0]["prompt"] = iv["prompt"]
			ask["options"] = []
			for o: Dictionary in iv["options"]:
				if o.get("tells", false):
					ask["answer"] = (ask["options"] as Array).size()
				(ask["options"] as Array).append({"label": o["label"], "reply": o["reply"]})
	for v: Dictionary in c["two_views"]:
		if v["explains"] == w["tell"]:
			v.merge(h["view"], true)
	c["verifies"][w["witness"]]["text"] = h["verify"]
	w["kind"] = h["kind"]
	w["note"] = h["note"]
	for u: Dictionary in c["reliability"]["untrue"]:  # P27-03
		if u["item"] == w["witness"]:
			u["truth"] = h["truth"]


static func _swap(x: Variant, find: String, put: String) -> Variant:
	if x is String:
		return (x as String).replace(find, put)
	if x is Array:
		return (x as Array).map(func(y: Variant) -> Variant: return _swap(y, find, put))
	if x is Dictionary:
		var out := {}
		for k: Variant in x:
			out[k] = _swap(x[k], find, put)
		return out
	return x


static func _dealt(list: Array, order: Array) -> Array:
	return order.map(func(i: int) -> Variant: return list[i])


static func _minutes(hhmm: String) -> int:  # not Cctv's: this file must load without the game running, for the tools
	return int(hhmm.left(2)) * 60 + int(hhmm.right(2))


static func _locker(c: Dictionary, r: Roll) -> void:
	var lk: Dictionary = c["cctv"]["locker"]
	var code := str(100 + r.pick(900))
	for i: int in (c["evidence"] as Array).size():
		if c["evidence"][i]["id"] == lk["clue"]:
			c["evidence"][i] = _swap(c["evidence"][i], str(lk["code"]), code)
	lk["code"] = code


static func _archive(c: Dictionary, r: Roll) -> Dictionary:
	var old := str(c["archive"]["box"])
	var prefix := old.get_slice("-", 0)
	var nums: Array = []
	while nums.size() < 3:
		var n := 2 + r.pick(97)
		if not nums.has(n):
			nums.append(n)
	var box := "%s-%02d" % [prefix, nums[0]]
	nums.sort()
	c = _swap(c, old, box)
	c["archive"]["boxes"] = nums.map(func(n: int) -> String: return "%s-%02d" % [prefix, n])
	return c


## New decoy marks: moments with somebody to look at and nobody in two places at once.
static func _cctv(c: Dictionary, r: Roll) -> void:
	var cc: Dictionary = c["cctv"]
	var real := _minutes(cc["marks"][int(cc["answer"]["mark"])])
	var times: Array = [real]
	while times.size() < 3:
		var free: Array = []
		for t: int in range(_minutes(cc["window"][0]) + 2, _minutes(cc["window"][1]) - 1):
			if times.all(func(o: int) -> bool: return absi(o - t) >= DECOY_GAP_MIN) and _decoy_ok(cc, t):
				free.append(t)
		if free.is_empty():
			break
		times.append(free[r.pick(free.size())])
	if times.size() == 3:
		times.sort()
		cc["marks"] = times.map(func(t: int) -> String: return "%02d:%02d" % [t / 60 % 24, t % 60])
		cc["answer"]["mark"] = times.find(real)
	cc["feeds"] = _dealt(cc["feeds"], r.order(3))


static func _decoy_ok(cc: Dictionary, t: int) -> bool:
	var seen := {}
	for fd: Dictionary in cc["feeds"]:
		var here := {}
		for tr: Dictionary in fd["tracks"]:
			if _minutes(tr["from"]) <= t and t <= _minutes(tr["to"]):
				here[tr["who"]] = true
		for who: String in here:
			if seen.has(who):
				return false
			seen[who] = true
	return seen.size() >= 2


static func _digs(c: Dictionary, r: Roll) -> void:
	for g: Dictionary in c["digs"]:
		if g["action"] in FIXED_ORDER:
			continue
		g["options"] = _dealt(g["options"], r.order((g["options"] as Array).size()))
		if g.has("stops"):
			var o := r.order(3)
			g["stops"] = _dealt(g["stops"], o)
			g["order"] = (g["order"] as Array).map(func(i: float) -> int: return o.find(int(i)))


static func _lab(c: Dictionary, r: Roll) -> void:
	var lab: Dictionary = c["forensics_lab"]
	var m := r.order(3)
	lab["microscope"]["options"] = _dealt(lab["microscope"]["options"], m)
	lab["microscope"]["answer"] = m.find(int(lab["microscope"]["answer"]))
	var u := r.order(3)
	lab["uv"]["spots"] = _dealt(lab["uv"]["spots"], u)
	lab["uv"]["answer"] = u.find(int(lab["uv"]["answer"]))
	var x := r.order(3)
	lab["reagents"]["options"] = _dealt(lab["reagents"]["options"], x)
	lab["reagents"]["order"] = (lab["reagents"]["order"] as Array).map(func(i: float) -> int: return x.find(int(i)))


## P25: the three choices of every step of every lab and records job.
static func _jobs(c: Dictionary, r: Roll) -> void:
	for j: Dictionary in c.get("jobs", []):
		for s: Dictionary in j["steps"]:
			if s.has("options"):
				var o := r.order(3)
				s["options"] = _dealt(s["options"], o)
				s["answer"] = o.find(int(s["answer"]))
