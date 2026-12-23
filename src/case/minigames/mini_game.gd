class_name MiniGame
extends RefCounted
## Phase 33: one kind of mini game (docs/09_Role_Mini_Games.md). A kind deals two halves that only work together:
##
##   pages(level, rng)            the Lead's half: pages of rules. Each page: {tab, which, title, steps, foot}
##   deal(level, rng, pages, facts)  the other role's half and the answer: {seen, answer, trap}. The Lead's own games
##                                also have {notes}: role -> what that teammate reads out (their case file, last pages)
##
## `level` is EASY, TRICKY or BRUTAL. The same rng seed always deals the same thing, so nothing has to be saved.
## Harder levels add mess, lookalikes and pages. They never add another way of playing.
##
## A rule step is data, so the host can check that the manual alone leads to one answer (left()) and the page can draw
## it: {head, do, attr, by, map, rows}. "Drop" or "keep" everything whose `attr` is map[what `by` says], where `by` is
## something you can see (the dirt), something on the case folder (facts), or "" for a plain rule. Only the host ever
## holds both halves, except in a solo test.

const EASY: int = 0
const TRICKY: int = 1
const BRUTAL: int = 2

## What the case asks for, set by MiniGames before dealing. Most kinds need none of it.
var needs: Array = []  # pages the manual can't do without (MatchGame: the kinds of sample in this case)
var want_page: String = ""  # the page this table has to be about
var places: Array = []  # where on the object there is room (UvGame)


static func of(kind: String) -> MiniGame:
	match kind:
		"lift":
			return LiftGame.new()
		"fake":
			return FakeGame.new()
		"faces":
			return FacesGame.new()
		"match":
			return MatchGame.new()
		"uv":
			return UvGame.new()
		"mix":
			return MixGame.new()
		"test":
			return TestGame.new()
		"ripped":
			return RippedGame.new()
		"money":
			return MoneyGame.new()
		"camera":
			return CameraGame.new()
		"record":
			return RecordGame.new()
		"wave":
			return WaveGame.new()
		"message":
			return MessageGame.new()
		"witness":
			return WitnessGame.new()
		"tapes":
			return TapeGame.new()
		"fits":
			return FitsGame.new()
		"route":
			return RouteGame.new()
		"judge":
			return JudgeGame.new()
		"timeline":
			return TimelineGame.new()
		"lie":
			return LieGame.new()
		"nerves":
			return NervesGame.new()
	return null


func title() -> String:
	return ""


## What a right answer sounds like, and a wrong one (the player's name goes in front of it, for everybody to hear).
func praise() -> String:
	return ""


func blunder() -> String:
	return ""


## How much longer than usual a wrong answer takes to get over.
func patience(_level: int) -> float:
	return 1.0


func pages(_level: int, _rng: RandomNumberGenerator) -> Array:
	return []


func deal(_level: int, _rng: RandomNumberGenerator, _pages: Array, _facts: Dictionary) -> Dictionary:
	return {}


## What somebody with both halves would be left with, following the page to the letter. Always one thing.
func left(all_pages: Array, seen: Dictionary, facts: Dictionary) -> Array:
	var things := things_in(seen)
	var out: Array = range(things.size())
	for s: Dictionary in page_for(all_pages, seen)["steps"]:
		out = out.filter(func(i: int) -> bool: return stays(s, things[i], seen, facts))
	return out


func things_in(_seen: Dictionary) -> Array:
	return []


## How many different answers can be sent.
func count(seen: Dictionary) -> int:
	return things_in(seen).size()


## The page that fits what is on the table.
func page_for(all_pages: Array, seen: Dictionary) -> Dictionary:
	for p: Dictionary in all_pages:
		if str(seen["page"]) in (p["which"] as Array):
			return p
	return {}


static func stays(step: Dictionary, thing: Dictionary, seen: Dictionary, facts: Dictionary) -> bool:
	if str(step.get("do", "")) == "":
		return true  # only there to be read
	var by := str(step["by"])
	var key := "" if by == "" else str(seen.get(by, facts.get(by, "")))
	if not (step["map"] as Dictionary).has(key):
		return true
	var same: bool = thing[step["attr"]] == step["map"][key]
	return same if step["do"] == "keep" else not same


# --- for the kinds -------------------------------------------------------------------------

static func step(head: String, what: String, attr: String, by: String, map: Dictionary, rows: Array) -> Dictionary:
	return {"head": head, "do": what, "attr": attr, "by": by, "map": map, "rows": rows}


static func row(words: String, pic: Array = []) -> Dictionary:
	return {"text": words, "pic": pic}


static func pick(rng: RandomNumberGenerator, list: Array) -> Variant:
	return list[rng.randi_range(0, list.size() - 1)]


static func mixed(rng: RandomNumberGenerator, list: Array) -> Array:
	var out := list.duplicate()
	Roles._shuffle(out, rng)
	return out


## Something the target isn't.
static func other(rng: RandomNumberGenerator, list: Array, but: Variant) -> Variant:
	return pick(rng, list.filter(func(x: Variant) -> bool: return x != but))


## Things that all fail the page, plus the one that doesn't: `make` rolls one, `near` one of them per step fails only
## that step, so every step of the page is needed.
func _crowd(rng: RandomNumberGenerator, p: Dictionary, seen: Dictionary, facts: Dictionary, count: int, make: Callable, wanted: Dictionary) -> Array:
	var steps: Array = (p["steps"] as Array).filter(func(s: Dictionary) -> bool: return str(s.get("do", "")) != "")
	var out: Array = [wanted]
	var misses := func(t: Dictionary) -> Array:
		return range(steps.size()).filter(func(k: int) -> bool: return not stays(steps[k], t, seen, facts))
	for k: int in mixed(rng, range(steps.size())):
		if out.size() >= count:
			break
		for i: int in 60:
			var t: Dictionary = wanted.duplicate()
			t[steps[k]["attr"]] = (make.call() as Dictionary)[steps[k]["attr"]]
			if misses.call(t) == [k]:
				out.append(t)
				break
	while out.size() < count:
		var t: Dictionary = make.call()
		if not (misses.call(t) as Array).is_empty():
			out.append(t)
	return out
