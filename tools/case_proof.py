"""P34-04: does the evidence prove the answer? For every culprit of a case with `endings`, at 2, 3 and 4 players, dealt
many ways (docs/10_Case_Depth.md, section 12). tools/validate_cases.py runs it.

    python3 tools/case_proof.py --selftest           breaks a good case in every way it knows and checks that it notices
    python3 tools/case_proof.py --read 001 marty     the needed clues of one ending and nothing else, for a cold read

It trusts `rules_out`. Whether the words really prove it only a cold read can tell."""
import copy, glob, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import case_variants, case_dealer, case_endings

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POOL = {"who": "suspects", "how": "methods", "why": "motives"}
THEMES = {"big_theft", "grand_theft_auto", "kidnapping", "murder", "inside_job", "leak"}
TWINE = {"contradicts", "supports", "linked"}
SPLIT = {5: [2, 2, 1], 6: [2, 2, 2], 7: [3, 2, 2], 8: [3, 3, 2], 9: [3, 3, 3], 10: [4, 3, 3]}  # Who, How, Why
ENDING = {"id", "who", "how", "why", "explanation", "proof", "first_on_board", "evidence", "untrue", "half", "tasks", "rooms"}
SECRET = {"interrogation": {"suspects"}}  # what an ending may change about a room everybody can walk into


def ends(step): return [step[k] for k in ("a", "b") if step.get(k)]


def left(case, ending, have):
    """The answers that still fit, per question, for a team that has these clues. A step counts when they have all of it."""
    out = {}
    for q, pool in POOL.items():
        gone = {x for s in ending["proof"][q] if set(ends(s)) <= have for x in s["rules_out"]}
        out[q] = [x["id"] for x in case[pool] if x["id"] not in gone]
    return out


def words(g):
    """What a mini game shows before it is done, with the choices in no particular order. The gate cards and cameras of a
    getaway route are the puzzle itself, so they may differ, and what a mini game waits for never leaves the host."""
    if isinstance(g, dict): return {k: words(v) for k, v in g.items() if k not in ("unlocks", "reply", "retry_s", "answer", "delay_s", "card", "cam", "needs")}
    if isinstance(g, list): return sorted((words(x) for x in g), key=lambda x: json.dumps(x, sort_keys=True))
    return g


def check(base, sweep, check_items=None, check_rooms=None, shared_errs=None):
    errs, cid = [], base["id"]
    t = case_dealer.TIERS[base["difficulty"] - 1]
    bad = lambda *w: errs.append("%s: %s" % (cid, " ".join(map(str, w))))
    by0 = {e["id"]: e for e in base["evidence"]}
    if base.get("theme") not in THEMES: bad("theme must be one of", sorted(THEMES))
    if "need" not in t: bad("drawer", t["letter"], "has no `need` in data/case_tiers.json yet"); return errs
    if len(base["endings"]) != t["culprits"]: bad("needs", t["culprits"], "culprits, has", len(base["endings"]))
    for k in ("who", "how", "why"):
        if len({e[k] for e in base["endings"]}) != len(base["endings"]): bad("two endings have the same", k)
    if not any(all(e[k] == base["solution"][k] for k in POOL) for e in base["endings"]): bad("the solution it was first written with has no ending")
    for i in base["shared"]:
        if i not in by0: bad("shared", i, "is not in the case")
    tasks = case_dealer.tasks_of(base)
    names = {x["id"]: x["name"] for x in base["suspects"]}
    for i, now in base["tasks"].items():
        if i not in tasks: bad("tasks names", i, "which is no mini game"); continue
        said = now.get("title", "") + " " + now.get("prompt", "")
        if len(now.get("title", "x")) > 44: bad("task", i, "title is longer than 44 characters")
        for n in names.values():
            if any(w in said for w in n.split() if len(w) > 3): bad("task", i, "names", n, "before anybody has done anything")
    for n, e in enumerate(base["endings"]):
        check_ending(base, n, e, t, tasks, sweep, errs, check_items, check_rooms, shared_errs)
    # whoever did it, the first page is the same
    opened = [json.dumps([[x for x in case_variants.apply(base, 7, n)["evidence"] if not x.get("hidden")], [(g["id"], g["title"]) for g in base["digs"]]]) for n in range(len(base["endings"]))]
    if len(set(opened)) != 1: bad("the opening gives away who did it")
    if errs: return errs
    # and so is every mini game: only what it earns may differ
    shown = {}
    for n in range(len(base["endings"])):
        for s in range(1, min(sweep, 12) + 1):
            for team in (2, 3, 4):
                c = case_dealer.deal(case_variants.apply(base, s, n), team)
                for g in c["digs"] + c["jobs"]:
                    if c["earns"].get(g["id"]) == c["witness_tells"][0]["tell"]: continue
                    shown.setdefault((g["id"], s, team), set()).add(json.dumps(words(g), sort_keys=True))
    for i in sorted({k[0] for k, w in shown.items() if len(w) > 1}): bad("mini game", i, "looks different when somebody else did it")
    # and the seeds use all of them
    picks = [case_endings.pick(base, s) for s in range(1, 301)]
    if min(picks.count(n) for n in range(len(base["endings"]))) < 300 / len(base["endings"]) * 0.7: bad("some culprits hardly ever turn up")
    return errs


def check_ending(base, n, e, t, tasks, sweep, errs, check_items, check_rooms, shared_errs):
    cid = "%s %s" % (base["id"], e.get("id"))
    bad = lambda *w: errs.append("%s: %s" % (cid, " ".join(map(str, w))))
    if set(e) - ENDING or ENDING - {"half", "tasks"} - set(e): bad("has the wrong keys", sorted(set(e) ^ ENDING)); return
    for q, pool in POOL.items():
        if e[q] not in {x["id"] for x in base[pool]}: bad("bad", q); return
    mine = {x["id"]: x for x in e["evidence"]}
    if len(mine) != len(e["evidence"]) or set(mine) & set(base["shared"]): bad("has an item twice"); return
    for i, x in mine.items():
        if not x.get("hidden"): bad(i, "is open at the start, so the opening differs")
    c = case_variants.apply(base, 7, n)
    by = {x["id"]: x for x in c["evidence"]}
    steps = [(q, s) for q in POOL for s in e["proof"][q]]
    for q, s in steps:
        for i in ends(s):
            if i not in by: bad("proof names", i, "which isn't in this ending"); return
            if by[i]["slot"] != q: bad(i, "proves", q, "but says", by[i]["slot"])
        if len(ends(s)) == 2 and s.get("twine") not in TWINE: bad(q, "step needs a twine")
        if len(ends(s)) == 1 and "twine" in s: bad(q, "step has twine but only one end")
        if e[q] in s["rules_out"]: bad(q, "step rules out the right answer")
        roles = {by[i]["role"] for i in ends(s)}
        if len(ends(s)) == 2 and any(roles <= set(slot) for slot in case_dealer.SLOTS[3]): bad(q, "step", ends(s), "sits with one player at 3 players")
    # 1, 2: together they leave one answer, and without any one of them at least two
    need = case_endings.needed(c)
    if {q: [e[q]] for q in POOL} != left(base, e, set(need)): bad("the proof leaves", left(base, e, set(need)))
    for i in need:
        if all(len(x) == 1 for x in left(base, e, set(need) - {i}).values()): bad("can do without", i)
    # 3: the ladder
    opened = [i for i in need if not by[i].get("hidden")]
    if len(need) != t["need"]["4"]: bad("needs", t["need"]["4"], "clues at 4 players, has", len(need))
    if len(opened) != t["open"]: bad("needs", t["open"], "of them open from the start, has", opened)
    split = [len({i for s in e["proof"][q] for i in ends(s)}) for q in POOL]
    if split != SPLIT.get(len(need), split): bad("who / how / why clues are", split, "instead of", SPLIT.get(len(need)))
    if len(e["untrue"]) != t["untrue"]: bad("needs", t["untrue"], "untrue things, has", len(e["untrue"]))
    hang = e["first_on_board"]
    if len(set(hang)) != 2 or any(i not in need or i in opened for i in hang): bad("first_on_board needs two needed clues that aren't open")
    elif len({by[i]["slot"] for i in hang}) != 2: bad("first_on_board fills one word twice")
    # 5: two ways or more, all with the Lead's help
    for i, x in by.items():
        for w in x.get("ways", []):
            if w not in tasks: bad(i, "ways names", w, "which is no mini game")
            elif tasks[w]["role"] != x["role"]: bad(i, "can't come from", w, "of another department")
            elif i in need and tasks[w]["solo"]: bad("needed clue", i, "comes from", w, "which doesn't need the Lead")
        if i in need and i not in opened and len(set(x.get("ways", []))) < 2: bad("needed clue", i, "needs two ways or more")
        if x["role"] == "lead" and i in need and "ways" in x and {k for k, v in tasks.items() if v["role"] == "lead"} != set(x["ways"]): bad("all the Lead's mini games must be able to earn", i)
        if x["role"] != "lead" and "ways" in x and x["kind"] == "lab": bad(i, "would wait for the lab as well: make its kind record")
    for i, now in e.get("tasks", {}).items():
        if "title" in now: bad("task", i, "has its own title, which gives the ending away")
        if "options" in now and sum(bool(o.get("right")) for o in now["options"]) != 1: bad("task", i, "needs one right option")
        for nd in now.get("needs", []):
            if nd["eid"] not in need or nd["text"] not in by[nd["eid"]]["body"]: bad("task", i, "needs", nd["eid"], "to say", repr(nd["text"]))
        for o in now.get("options", []):
            if len(o["label"]) > 18 or any(len(o.get(k, "")) > 34 for k in ("card", "cam")): bad("task", i, "has an option that doesn't fit its card:", o["label"])
            if len(o.get("copy", o["label"])) > 200: bad("task", i, "copy is too long")
        if "stops" in now and (len(now["stops"]) != 3 or sorted(now.get("order", [])) != [0, 1, 2] or any(len(x["label"]) > 16 for x in now["stops"])): bad("task", i, "needs 3 stops (16 characters) and their order")
    # rooms: only what they turn up may differ, and everybody can walk in
    for k, v in e["rooms"].items():
        if k not in case_endings.ROOMS: bad("has a room nobody knows:", k)
        if k == "interrogation" and (set(v) - {"suspects"} or any(set(x) - {"crack_line", "crack"} for x in v.get("suspects", {}).values())): bad("changes a question or a nervous habit, which gives the ending away")
        if k == "archive" and set(v) - {"unlocks"}: bad("moves the Archive box, which is on an item everybody starts with")
    hidden = {i for i, x in by.items() if x.get("hidden")}
    earned = {i: x["ways"] for i, x in by.items() if x.get("ways")}
    if check_items: check_items(c, cid)
    if check_rooms:
        found = {i: list(w) for i, w in earned.items()}
        check_rooms(c, cid, c.get("rooms", []), hidden, found)
        for i in hidden - set(found): bad(i, "can never be found")
        for i, w in found.items():
            if i in earned and w != earned[i]: bad(i, "comes from a mini game and from a room")
    # 7: every lie can be shown false with a clue this deal always has
    if any(u["item"] not in by or by[u["item"]].get("hidden") for u in e["untrue"]): bad("untrue names an item that isn't open from the start")
    if {u["item"] for u in e["untrue"]} & set(e.get("half", [])): bad("has an item that is untrue and half true")
    for i in e.get("half", []):
        if i not in by: bad("half names missing item", i)
    lied = [u["item"] for u in e["untrue"] if u["kind"] == "lie" and e["who"] in by.get(u["item"], {}).get("about", [])]
    if not lied: bad("the culprit doesn't lie")
    tell = c["witness_tells"][0]
    if tell["witness"] not in {u["item"] for u in e["untrue"]}: bad("the false witness isn't on the untrue list")
    if by[tell["tell"]].get("ways") != [tell["job"]]: bad("the false witness can only be asked again in", tell["job"])
    for u in e["untrue"]:
        if set(u) != {"item", "kind", "truth", "by"} or not 1 <= len(u["truth"]) <= 42: bad("untrue", u.get("item"), "needs item, kind, by and a truth of 1-42 characters")
        if u["by"] not in need and (u["by"] not in by or by[u["by"]].get("hidden")): bad("untrue", u["item"], "is shown up by", u["by"], "which a deal may leave out")
    # what is really dealt
    for seed in range(1, sweep + 1):
        v = case_variants.apply(base, seed, n)
        prev = []
        for team in (2, 3, 4):
            d = case_dealer.deal(v, team, prev)
            prev = [i for s in d["dealt"] for i in s]
            for p in deal_problems(base, e, d, team, t, tasks): bad("at", team, "players", p, "(seed %d)" % seed)


def deal_problems(base, e, d, team, t, tasks):
    out, earns = [], d["earns"]
    items = {x["id"]: x for x in d["evidence"]}
    need = case_endings.needed(d)
    start = {i for i, x in items.items() if not x.get("hidden")}
    got = start | set(earns.values())
    if any(len(x) != 1 for x in left(base, e, got).values()): out.append("the deal can't prove it: missing %s" % sorted(set(need) - got))
    find = [i for i in need if i not in start]
    if len([i for i in need if i not in d["hung"]]) != t["need"][str(team)]: out.append("has the wrong number of needed clues")
    gives = {x["id"]: next(o["unlocks"] for o in x["options"] if o.get("unlocks")) for x in d["digs"] if x["id"] in earns}
    gives.update({x["id"]: x["unlocks"] for x in d["jobs"]})
    if gives != earns: out.append("a mini game gives another clue than it was dealt")
    if len(earns) != sum(map(len, d["dealt"])): out.append("a mini game was dealt twice")
    for slot, mine in zip(case_dealer.SLOTS[team], d["dealt"]):
        lo, hi = t["lead_deal"] if "lead" in slot else t["deal"][str(team)]
        if not lo <= len(mine) <= hi: out.append("the %s player gets %d mini games" % ("+".join(slot), len(mine)))
        if any(tasks[i]["role"] not in slot for i in mine): out.append("a mini game of another department")
        if not any(earns[i] in find for i in mine): out.append("the %s player has nothing the team needs" % "+".join(slot))
        # nobody has a whole answer
        own = {i for i, x in items.items() if x["role"] in slot and i in need}
        if team > 2 and all(len(x) == 1 for x in left(base, e, own).values()): out.append("the %s player can prove it alone" % "+".join(slot))
    for r in {x["role"] for x in items.values()}:
        if sum(items[i]["role"] == r and i not in d["hung"] for i in need) > (2 if d.get("condition") == "short_paper" else t["paper"]): out.append("there isn't enough paper for the proof")
    if any("ways" in x for x in items.values()) or "tasks" in d: out.append("the deal still says how it was made")
    if any(x["id"] in d["hung"] and x.get("hidden") for x in items.values()): out.append("a clue on the board is hidden")
    return out


def sheet(base):
    """The part of the case sheet about who it could have been."""
    L = ["", "## The %d ways it could have happened" % len(base["endings"]), "", "Everything above is how the case was first written. In a real game one of these is dealt (theme: %s). The mini games that can earn a clue are in brackets." % base["theme"].replace("_", " "), ""]
    names = {x["id"]: x.get("name") or x["label"] for p in POOL.values() for x in base[p]}
    for n, e in enumerate(base["endings"]):
        c = case_variants.apply(base, 7, n); by = {x["id"]: x for x in c["evidence"]}; raw = {x["id"]: x for x in e["evidence"]}
        need = case_endings.needed(c)
        L += ["### %s" % names[e["who"]], "", "%s. %s. %s" % (names[e["how"]], names[e["why"]], e["explanation"]), ""]
        for q in POOL:
            for s in e["proof"][q]:
                L.append("- **%s:** %s. Rules out %s." % (q.upper(), (" %s " % s.get("twine")).join("%s (%s)" % (i, by[i]["title"]) for i in ends(s)), " and ".join(names[x] for x in s["rules_out"])))
        L += ["- On the board already: %s with 3 players, %s too with 2" % tuple(e["first_on_board"]), "", "| | Clue | Earned by | Says |", "|---|---|---|---|"]
        for x in e["evidence"]:
            L.append("| %s | %s %s (%s) | %s | %s |" % ("**needed**" if x["id"] in need else "", x["id"], x["title"], x["role"], ", ".join(x["ways"]) if "ways" in x else "a side room or the visitor", raw[x["id"]]["body"].replace("\n", " / ").replace("|", "/")))
        L.append("")
    return L


def read(base, e):
    c = case_variants.apply(base, 7, [x["id"] for x in base["endings"]].index(e["id"])); by = {x["id"]: x for x in c["evidence"]}
    print("%s\n%s\n" % (base["title"], base["briefing"]["summary"]))
    for x in base["suspects"]: print("  %s, %s. %s. %s" % (x["name"], x["occupation"], x["look"], x["id_tag"]))
    for q, p in POOL.items(): print("  %s: %s" % (q.upper(), " / ".join(x.get("name") or x["label"] for x in base[p])))
    for i in sorted({i for i in by if not by[i].get("hidden")} | set(case_endings.needed(c))): print("\n[%s] %s\n%s" % (i, by[i]["title"], by[i]["body"]))


def selftest():
    """A checker that never complains proves nothing, so break a good case and see."""
    cases = [json.load(open(f, encoding="utf-8")) for f in sorted(glob.glob(os.path.join(ROOT, "data", "cases", "case_*.json")))]
    good = next(c for c in cases if c.get("endings"))
    first = lambda c: c["endings"][0]
    item = lambda c, i: next(x for x in first(c)["evidence"] if x["id"] == i)
    who = lambda c: first(c)["proof"]["who"][0]
    log = who(good)["b"]
    def second_culprit(c): first(c)["proof"]["who"][0]["rules_out"].pop()
    def guilty_ruled_out(c): who(c)["rules_out"].append(first(c)["who"])
    def not_needed(c): first(c)["proof"]["who"].append({"a": who(c)["a"], "rules_out": who(c)["rules_out"]})
    def one_way(c): item(c, log)["ways"] = item(c, log)["ways"][:1]
    def wrong_department(c): item(c, log)["ways"][0] = "D7"
    def open_early(c): item(c, log)["hidden"] = False
    def lost(c): first(c)["evidence"].remove(item(c, log))
    def nothing_to_find(c): first(c)["first_on_board"] = [log, log]
    def told(c): c["tasks"]["D4"]["title"] = "Ask about " + c["suspects"][0]["name"]
    def ending_title(c): first(c).setdefault("tasks", {})["D4"] = {"title": "Something else"}
    def two_lies(c): first(c)["untrue"].pop()
    def cant_show(c): first(c)["untrue"][0]["by"] = "E26"
    def two_culprits(c): c["endings"].pop()
    def same_culprit(c): c["endings"][1]["who"] = first(c)["who"]
    def habit(c): first(c)["rooms"]["interrogation"]["suspects"]["S1"] = {"rounds": []}
    def other_puzzle(c): first(c)["tasks"]["D16"]["prompt"] = "Which gate was wide enough for a wheelbarrow?"
    def one_player(c): item(c, log)["role"] = "lead"
    ok = not check(good, 20)
    print("a good case passes: %s" % ok)
    for name, f in [(k, v) for k, v in locals().items() if callable(v) and k not in ("first", "item", "who")]:
        c = copy.deepcopy(good); f(c)
        try: found = check(c, 5)
        except (KeyError, StopIteration, ValueError, IndexError) as x: found = ["crashed: %r" % x]
        ok = ok and bool(found) and not found[0].startswith("crashed")
        print("  %-18s %s" % (name, found[0] if found else "NOT NOTICED"))
    print("SELFTEST PASS" if ok else "SELFTEST FAIL")
    return ok


if __name__ == "__main__":
    if "--selftest" in sys.argv: sys.exit(0 if selftest() else 1)
    if "--read" in sys.argv:
        want, eid = sys.argv[-2:]
        b = next(c for c in (json.load(open(f, encoding="utf-8")) for f in glob.glob(os.path.join(ROOT, "data", "cases", "case_*.json"))) if c["number"] == want)
        read(b, next(e for e in b["endings"] if e["id"] == eid))
    else: print(__doc__)
