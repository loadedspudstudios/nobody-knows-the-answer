"""P33-18: which tasks a team gets. The same dealer as src/case/case_dealer.gd, for the validator and the odds model.
Change both together: tools/check_variants.py fails if they ever disagree."""
import copy, json, os
from case_variants import Roll
import case_endings

TIERS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "case_tiers.json"), encoding="utf-8"))
SLOTS = {2: [["lead"], ["forensic", "intel", "field"]], 3: [["lead"], ["forensic", "intel"], ["field"]],
         4: [["lead"], ["forensic"], ["intel"], ["field"]]}
SOLO = {"hotspot", "death_window", "getaway", "leak", "trail", "reinterview"}
GAMES_IN_JOB = {"ripped", "compare", "record", "message"}


def tasks_of(c):
    """Every task of the case: id -> {role, parts, gives, solo}"""
    out = {}
    for g in c["digs"]:
        if g.get("after_inconclusive") or g["action"] == "faces": continue
        gives = ""
        for o in g["options"]:
            if o.get("unlocks"): gives = o["unlocks"]
        out[g["id"]] = {"role": g["role"], "parts": [g["id"]], "gives": gives, "solo": g["action"] in SOLO}
    for g in c["digs"]:
        if g.get("after_inconclusive"): out[g["after_inconclusive"]]["parts"].append(g["id"])
    for j in c["jobs"]:
        out[j["id"]] = {"role": j["role"], "parts": [j["id"]] + ([j["after"]] if j.get("after") else []), "gives": j["unlocks"], "solo": False}
    return out


def musts(c):
    out = []
    for i in [k[x] for k in c["key_links"] for x in ("a", "b")] + c.get("frame", {}).get("cleared_by", []):
        if i not in out: out.append(i)
    return out


def hand(tasks, must, slot, want, r):
    ids = [i for i in tasks if tasks[i]["role"] in slot]
    ids = [ids[i] for i in r.order(len(ids))]
    mine = []
    for eid in must:
        for i in ids:
            if tasks[i]["gives"] == eid and len(mine) < want and i not in mine: mine.append(i)
    if all(tasks[i]["solo"] for i in mine):
        for i in ids:
            if not tasks[i]["solo"] and len(mine) < want:
                mine.append(i)
                break
    turn = [slot[i] for i in r.order(len(slot))]
    while len(mine) < want:
        best, least = "", 99
        for role in turn:
            has = sum(tasks[i]["role"] == role for i in mine)
            if has < least and any(tasks[i]["role"] == role and i not in mine for i in ids): best, least = role, has
        if not best: break
        mine.append(next(i for i in ids if tasks[i]["role"] == best and i not in mine))
    return mine


def shorten(c, r):
    for j in c["jobs"]:
        if len(j["steps"]) == 2 and all(s["type"] in GAMES_IN_JOB for s in j["steps"]): j["steps"] = [j["steps"][r.pick(2)]]


def deal(base, team, avoid=()):
    if "ending" in base: return case_endings.deal(base, team, avoid)  # P34-06
    c = copy.deepcopy(base)
    t = TIERS[min(max(c["difficulty"], 1), len(TIERS)) - 1]
    r = Roll(c["variant"]["seed"] + 7919 * team)
    tasks, must, dealt, kept = tasks_of(c), musts(c), [], set()
    for slot in SLOTS[min(max(team, 2), 4)]:
        want = t["lead"] if "lead" in slot else t["tasks"][0] + r.pick(t["tasks"][1] - t["tasks"][0] + 1)
        mine = hand(tasks, must, slot, want, r)
        dealt.append(mine)
        kept |= {p for i in mine for p in tasks[i]["parts"]}
    given = {o["unlocks"] for g in c["digs"] if g["id"] not in kept for o in g["options"] if o.get("unlocks")}
    given |= {j["unlocks"] for j in c["jobs"] if j["id"] not in kept}
    c["digs"] = [g for g in c["digs"] if g["id"] in kept]
    c["jobs"] = [j for j in c["jobs"] if j["id"] in kept]
    c["chains"] = [h for h in c["chains"] if h["to"]["dig"] in kept]
    for e in c["evidence"]:
        if e["id"] in given: e["hidden"], e["handed"] = False, True
        if "leads_from" in e: e["leads_from"] = [f for f in e["leads_from"] if f.get("dig", f.get("job", "")) in kept or not ("dig" in f or "job" in f)]
    if t["short"]: shorten(c, r)
    c["dealt"] = dealt
    return c
