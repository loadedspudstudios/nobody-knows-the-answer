class_name CaseTiers
## P32-01: the six difficulty tiers, one drawer each (Cases A to F). The numbers live in data/case_tiers.json, so the
## validator, the odds model (tools/case_odds.py) and the game all read the same ones.
##
##   paper  sheets per role                  wait   how much longer a wrong pick or a lab job takes
##   gap    time between interruptions       mercy  whether interruptions ease off for a team that is behind
##   strike  "how" and/or "why": the accusation form comes with one wrong answer already crossed off
##   mini   how hard the role mini games are: [0 easy, 1 tricky, 2 brutal; how many of them are one step harder]
##   rep    reputation for solving it        truth  what a lost case tells you: "all", "count" (how many of the three
##                                                  were right) or "none"
## Cases with more than one culprit (docs/10_Case_Depth.md): `culprits` per case, `need` clues to prove it and `deal` mini
## games per player for each team size, `lead_deal` the same for the Lead, how many needed clues are `open` from the start,
## and how many things are `untrue`. Drawers without these have no such cases yet.
## Export note: add "data/*.json" to the export preset's non-resource include filter.

const PATH: String = "res://data/case_tiers.json"

static var _all: Array = []


static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _all


static func count() -> int:
	return all().size()


static func of(difficulty: int) -> Dictionary:
	return all()[clampi(difficulty, 1, count()) - 1]


## The rules of a drawer in one line, for the folder. Empty for the first three: they have none.
static func line(difficulty: int) -> String:
	var t := of(difficulty)
	if int(t["paper"]) >= Roles.PAPER_PER_ROLE:
		return ""
	var out := "%s sheets each. Mistakes cost more." % ["No", "One", "Two", "Three"][int(t["paper"])]
	return out + (" Lose, and the answer stays in the drawer." if t["truth"] != "all" else "")


## What a lost case gives away. A solved one always prints the whole story.
static func sealed(difficulty: int, solved: bool) -> String:
	var t := str(of(difficulty)["truth"])
	return "" if solved or t == "all" else t
