"""P34-05, P34-06: the Python twin of src/case/case_endings.gd: who did it this time, and which mini game earns which clue.
Change both together; tools/check_variants.py compares them."""
import copy

SALT = 0x2F6E2B1
ROOMS = ["interrogation", "forensics_lab", "cctv", "archive", "visitor", "phone_tips"]
QUESTIONS = ["who", "how", "why"]
PLAYED = {"compare", "uv", "ripped", "money", "camera", "record", "message", "phone", "tape", "fits"}  # MiniGames.STEP_KIND


def pick(base, seed):
    from case_variants import Roll
    return Roll(seed ^ SALT).pick(len(base["endings"]))


def lay(base, over):
    if not (isinstance(base, dict) and isinstance(over, dict)): return over
    out = dict(base)
    for k, v in over.items(): out[k] = lay(out[k], v) if k in out else v
    return out


def compose(base, ending):
    c, e = copy.deepcopy(base), copy.deepcopy(ending)
    c.pop("endings"); shared = c.pop("shared")
    c["evidence"] = [x for x in c["evidence"] if x["id"] in shared] + e["evidence"]
    c["solution"] = {k: e[k] for k in ("who", "how", "why", "explanation")}
    c["key_links"] = [{"a": s["a"], "b": s.get("b", ""), "type": s.get("twine", ""), "answers": q} for q in QUESTIONS for s in e["proof"][q]]
    c["reliability"] = {"untrue": e["untrue"], "half": e.get("half", [])}
    c["contradictions"], c["chains"], c["handoffs"] = [], [], []
    tell = c["witness_tells"][0]["tell"]
    c["two_views"] = [v for v in c["two_views"] if v["explains"] == tell]
    for k in ROOMS:
        if k in e["rooms"]: c[k] = lay(c[k], e["rooms"][k])
    c["tasks"] = lay(c["tasks"], e.get("tasks", {}))
    c["first_on_board"], c["ending"] = e["first_on_board"], e["id"]
    return c


def needed(c):
    out = []
    for k in c["key_links"]:
        for x in ("a", "b"):
            if k[x] != "" and k[x] not in out: out.append(k[x])
    return out


def way_for(ways, taken, avoid, r):
    order = [ways[i] for i in r.order(len(ways))]
    for fresh in (True, False):
        for w in order:
            if w not in taken and not (fresh and w in avoid): return w
    return ""


def deal(base, team, avoid=()):
    from case_variants import Roll
    import case_dealer
    c = copy.deepcopy(base)
    t = case_dealer.TIERS[min(max(c["difficulty"], 1), len(case_dealer.TIERS)) - 1]
    many = min(max(team, 2), 4)
    r = Roll(c["variant"]["seed"] + 7919 * team)
    by = {e["id"]: e for e in c["evidence"]}
    must, hung, tasks, taken, dealt = needed(c), c["first_on_board"][:4 - many], case_dealer.tasks_of(c), {}, []
    free = lambda i: any(w not in taken for w in by[i]["ways"])
    for slot in case_dealer.SLOTS[many]:
        mine = []
        here = lambda i: by[i]["role"] in slot and "ways" in by[i] and i not in hung
        earn = [i for i in must if here(i)]
        for n in range(1, 9):
            for i in earn:
                if len(by[i]["ways"]) == n:
                    way = way_for(by[i]["ways"], taken, avoid, r)
                    if way: taken[way] = i; mine.append(way)
        most = t["lead_deal"] if "lead" in slot else t["deal"][str(many)]
        want = max(most[0] + r.pick(most[1] - most[0] + 1), len(mine))
        rest = [i for i in by if here(i) and i not in must]
        rest = [rest[i] for i in r.order(len(rest))]
        turn = [slot[i] for i in r.order(len(slot))]
        while len(mine) < want:
            best, least = "", 99
            for role in turn:
                has = sum(tasks[i]["role"] == role for i in mine)
                if has < least and any(by[i]["role"] == role and free(i) for i in rest): best, least = role, has
            if not best: break
            i = next(i for i in rest if by[i]["role"] == best and free(i))
            way = way_for(by[i]["ways"], taken, avoid, r)
            taken[way] = i; mine.append(way); rest.remove(i)
        dealt.append(mine)
    build(c, tasks, taken, by, hung)
    if t["short"]: case_dealer.shorten(c, r)
    c["dealt"], c["earns"] = dealt, taken
    return c


def build(c, tasks, taken, by, hung):
    parts = {p for i in taken for p in tasks[i]["parts"]}
    c["digs"] = [g for g in c["digs"] if g["id"] in parts and not g.get("after_inconclusive")]
    c["jobs"] = [j for j in c["jobs"] if j["id"] in parts]
    for g in c["digs"]:
        if g["id"] in taken: ready_dig(g, c["tasks"].get(g["id"], {}), by[taken[g["id"]]])
    for j in c["jobs"]:
        if taken[j["id"]] != c["witness_tells"][0]["tell"]: ready_job(j, c["tasks"].get(j["id"], {}), by[taken[j["id"]]])
    c["evidence"] = [e for e in c["evidence"] if "ways" not in e or e["id"] in taken.values() or e["id"] in hung]
    for e in c["evidence"]:
        e.pop("ways", None)
        if e["id"] in hung: e["hidden"], e["handed"] = False, True
        if "leads_from" in e: e["leads_from"] = [f for f in e["leads_from"] if not ("dig" in f or "job" in f)]
    del c["tasks"], c["first_on_board"]
    c["hung"] = hung


def found(e): return "New in your case file: %s." % e["title"]


def ready_dig(g, now, e):
    for k in ("single", "repeat", "requires"): g.pop(k, None)
    g.update(copy.deepcopy(now))
    if "options" in now:
        for o in g["options"]:
            if o.pop("right", False): o["unlocks"] = e["id"]
    else: g["options"] = [{"label": g["title"], "reply": found(e), "unlocks": e["id"]}]


def ready_job(j, now, e):
    j["title"], j["unlocks"] = now.get("title", j["title"]), e["id"]
    j.pop("witness", None)
    if j["kind"] != "exam": j["steps"] = [s for s in j["steps"] if s["type"] in PLAYED]
    for s in j["steps"]:
        if s["type"] in ("photo", "uv"): continue
        if s["type"] == "tape": s["spots"] = now["spots"]
        elif s["type"] == "phone": s["say"] = now["say"]
        else:
            for k in ("options", "answer", "wanted"): s.pop(k, None)
            s["done"], s["reply"] = "Done", found(e)
