class_name Pacing
## P19-01/P19-02: the rules of the distraction Director, with no nodes and no state of their own, so the live game
## and the simulated 15-minute cases the tests run use exactly the same code (Pacing.tick).
##
## Every call takes `st` (what the Director remembers, see fresh()) and `ctx` (what the office looks like right now):
##   total: float            case length in seconds
##   peers: [int]            everyone with a role; leads: [int] who holds the Lead role
##   open: {kind: peer}      individual distractions nobody has dealt with yet
##   team_open: bool         a Fire Drill, a power cut or a cat chase is running
##   idle: {peer: seconds}   how long since they last did something
##   progress: float         0 to 1, see progress()
##   mood: String            one of MOODS
##   gap: float, mercy: bool (optional, P32-01) the drawer's rules: shorter gaps, and no easing off for a slow team

const QUIET_S: float = 180.0  # nothing happens in the first 3 minutes...
const QUIET_SHARE: float = 0.25  # ...or the first quarter of a very short case
const LAST_S: float = 45.0  # and nothing new starts in the last moments
const GAP_MIN: float = 55.0
const GAP_MAX: float = 95.0
const COOLDOWN_S: float = 60.0  # per player
const MAX_PER_PLAYER: int = 5
const IDLE_S: float = 30.0  # doing nothing for this long makes you the preferred target
const TEAM_ROOM_S: float = 20.0  # breathing room before a team event
const TEAM_WAIT: float = 0.2  # a struggling team's team event waits this share of the case, then is dropped
const STRUGGLING: float = -0.18
const CRUISING: float = 0.1
const SLOWEST: float = 2.6  # gap multiplier for a team that is far behind
const FASTEST: float = 0.62  # and for one that is far ahead
const PARTY_GAP: Dictionary = {1: 1.7, 2: 1.35, 3: 1.15}  # fewer people, fewer interruptions
const LEAD_KINDS: Array[String] = ["status", "manual"]  # only the Lead answers the intercom, and only the Lead has a manual
const TEAM_KINDS: Array[String] = ["fire_drill", "power_cut", "cat_chase"]

## P19-02. weights: how likely each individual distraction is. teams: when team events are due (share of the case).
## likes / hates: the kind of status report that works on him, and the kind that ends in paperwork.
const MOODS: Dictionary = {
	"micromanager": {
		"name": "The Micromanager", "blurb": "He wants a status update. And then an update on the update. Give him numbers.",
		"gap": 1.0, "teams": [0.55], "likes": "numbers", "hates": "brief",
		"weights": {"status": 6.0, "jam": 2.0, "phone": 2.0, "crash": 2.0, "delivery": 1.0, "coffee": 1.0, "manual": 2.0},
	},
	"bureaucrat": {
		"name": "The Bureaucrat", "blurb": "Nothing is official until it's a form. Do it by the book, whichever book that is.",
		"gap": 1.0, "teams": [0.6], "likes": "procedure", "hates": "drama",
		"weights": {"form": 6.0, "status": 1.0, "jam": 2.0, "phone": 1.0, "crash": 1.0, "delivery": 2.0, "coffee": 1.0, "manual": 2.0},
	},
	"chaos": {
		"name": "The Chaos Coordinator", "blurb": "He read a book about shaking things up. Expect drills, blackouts, and a love of drama.",
		"gap": 0.95, "teams": [0.35, 0.57, 0.8], "likes": "drama", "hates": "procedure",
		"weights": {"jam": 2.0, "phone": 2.0, "crash": 2.0, "delivery": 2.0, "coffee": 2.5, "manual": 2.0, "status": 1.0},
	},
	"slacker": {
		"name": "The Slacker", "blurb": "He's barely here. If he asks you something, it won't matter. Keep it short.",
		"gap": 1.6, "teams": [0.65], "likes": "brief", "hates": "numbers",
		"weights": {"pointless": 6.0, "phone": 1.5, "jam": 1.0, "coffee": 1.0, "manual": 2.0, "delivery": 0.5},
	},
}


static func mood_public(id: String) -> Dictionary:
	## What goes on the briefing.
	var m: Dictionary = MOODS[id]
	return {"id": id, "name": m["name"], "blurb": m["blurb"]}


# --- how is the team doing? --------------------------------------------------------------

static func progress(unlocked: int, hidden: int, links: int, slots: int) -> float:
	## Hidden evidence earned (most teams never find all of it), key links on the board, theory slots filled.
	return 0.5 * clampf(unlocked / maxf(1.0, hidden * 0.6), 0.0, 1.0) + 0.3 * clampf(links / 3.0, 0.0, 1.0) + 0.2 * clampf(slots / 3.0, 0.0, 1.0)


static func expected(share: float) -> float:
	## Where a steady team is after this share of the case timer.
	return clampf((share - 0.1) / 0.75, 0.0, 1.0)


static func standing(prog: float, share: float) -> float:
	## Below 0: behind the clock. Above 0: ahead of it.
	return prog - expected(share)


static func quiet_until(total: float) -> float:
	return minf(QUIET_S, total * QUIET_SHARE)


static func gap(now: float, total: float, players: int, prog: float, mood: String, rng: RandomNumberGenerator) -> float:
	var s := standing(prog, now / maxf(1.0, total))
	var pace := lerpf(1.0, SLOWEST, clampf(-s / 0.35, 0.0, 1.0)) if s < 0.0 else lerpf(1.0, FASTEST, clampf(s / 0.25, 0.0, 1.0))
	var q := quiet_until(total)
	var ramp := lerpf(1.3, 0.85, clampf((now - q) / maxf(1.0, total * 0.8 - q), 0.0, 1.0))  # things heat up
	return rng.randf_range(GAP_MIN, GAP_MAX) * pace * ramp * float(PARTY_GAP.get(players, 1.0)) * float(MOODS[mood]["gap"])


# --- what happens next? --------------------------------------------------------------------

static func fresh(total: float, rng: RandomNumberGenerator) -> Dictionary:
	return {"next": quiet_until(total) + rng.randf_range(3.0, 25.0), "hits": {}, "team_i": 0, "team_last": "", "last": -999.0, "hush": 0.0}


static func tick(now: float, st: Dictionary, ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	## {} or {kind, target, t}: the one thing the Director starts now. target is 0 for a team event.
	var total: float = ctx["total"]
	if now < quiet_until(total) or now > total - minf(LAST_S, total * 0.1) or now < float(st["hush"]) or ctx["team_open"]:
		return {}
	if not ctx.get("mercy", true):
		ctx["progress"] = maxf(ctx["progress"], expected(now / total))
	var team := _team(now, st, ctx, rng)
	if not team.is_empty():
		return team
	if now < float(st["next"]):
		return {}
	var pick := choose(now, st["hits"], ctx, rng)
	if pick.is_empty():
		st["next"] = now + 5.0  # everyone is busy or just had one
		return {}
	st["last"] = now
	st["next"] = now + gap(now, total, (ctx["peers"] as Array).size(), ctx["progress"], ctx["mood"], rng) * float(ctx.get("gap", 1.0))
	return pick


static func _team(now: float, st: Dictionary, ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var due: Array = MOODS[ctx["mood"]]["teams"]
	var i := int(st["team_i"])
	var total: float = ctx["total"]
	if i >= due.size() or now < float(due[i]) * total or now - float(st["last"]) < TEAM_ROOM_S:
		return {}
	if standing(ctx["progress"], now / total) < STRUGGLING:
		if now > (float(due[i]) + TEAM_WAIT) * total:
			st["team_i"] = i + 1  # they need the time more than they need a drill
		return {}
	st["team_i"] = i + 1
	var kinds: Array = TEAM_KINDS.filter(func(k: String) -> bool: return k != str(st["team_last"]))  # never the same one twice running
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	st["team_last"] = kind
	st["last"] = now
	st["next"] = maxf(float(st["next"]), now + GAP_MIN)
	return {"kind": kind, "target": 0, "t": now}


static func choose(now: float, hits: Dictionary, ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	## One individual distraction for one player who has nothing open, preferring whoever is idle, then whoever
	## has had the fewest. hits: peer -> {n: distractions so far, t: seconds when last hit}.
	var open: Dictionary = ctx["open"]
	var ok: Array = (ctx["peers"] as Array).filter(func(p: int) -> bool:
		var h: Dictionary = hits.get(p, {})
		return not open.values().has(p) and (h.is_empty() or (now - float(h["t"]) >= COOLDOWN_S and int(h["n"]) < MAX_PER_PLAYER)))
	var weights: Dictionary = {}
	for k: String in MOODS[ctx["mood"]]["weights"]:
		if open.has(k) or (k in ["status", "pointless"] and (open.has("status") or open.has("pointless"))):
			continue  # one of each at a time, and he only has one intercom
		if k in LEAD_KINDS and not ok.any(func(p: int) -> bool: return p in ctx["leads"]):
			continue
		weights[k] = MOODS[ctx["mood"]]["weights"][k]
	if ok.is_empty() or weights.is_empty():
		return {}
	var kind := _weighted(weights, rng)
	var pool: Array = ok.filter(func(p: int) -> bool: return p in ctx["leads"]) if kind in LEAD_KINDS else ok
	var idle: Array = pool.filter(func(p: int) -> bool: return float((ctx["idle"] as Dictionary).get(p, 0.0)) >= IDLE_S)
	if not idle.is_empty():
		pool = idle
	var count := func(p: int) -> int: return int((hits.get(p, {"n": 0}) as Dictionary)["n"])
	var fewest: int = pool.map(count).min()
	pool = pool.filter(func(p: int) -> bool: return count.call(p) == fewest)
	var target: int = pool[rng.randi_range(0, pool.size() - 1)]
	hits[target] = {"n": count.call(target) + 1, "t": now}
	return {"kind": kind, "target": target, "t": now}


static func _weighted(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var sum := 0.0
	for k: String in weights:
		sum += float(weights[k])
	var roll := rng.randf() * sum
	for k: String in weights:
		roll -= float(weights[k])
		if roll <= 0.0:
			return k
	return weights.keys().back()


# --- a whole case on paper ---------------------------------------------------------------------

static func simulate(total: float, players: int, mood: String, pace: float, seed: int) -> Array:
	## Every distraction of a pretend case, second by second. pace: how fast the team gets on compared with a steady
	## one (0.25 struggles, 1.3 cruises). Each entry: {kind, target, t, until}. Player 1 is the Lead.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var st := fresh(total, rng)
	var out: Array = []
	var ctx := {"total": total, "peers": range(1, players + 1), "leads": [1], "open": {}, "team_open": false, "idle": {}, "progress": 0.0, "mood": mood}
	for t: int in int(total):
		var open := {}
		ctx["team_open"] = false
		for e: Dictionary in out:
			if float(e["until"]) > t:
				if int(e["target"]) == 0:
					ctx["team_open"] = true
				else:
					open[e["kind"]] = e["target"]
		ctx["open"] = open
		ctx["progress"] = minf(1.0, expected(t / total) * pace)
		var pick := tick(float(t), st, ctx, rng)
		if not pick.is_empty():
			pick["until"] = t + (20.0 if int(pick["target"]) == 0 else rng.randf_range(8.0, 70.0))
			out.append(pick)
	return out
