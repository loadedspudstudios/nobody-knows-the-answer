import json, re, sys, glob, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import case_variants, case_dealer, case_proof
ROLES = {"lead":"Lead Investigator","forensic":"Forensics Specialist","intel":"Intelligence Analyst","field":"Field Investigator"}
TOOLS = {"lead":["suspect_files"],"forensic":["print_compare","evidence_exam","lab_request"],
         "intel":["comms_logs","money_records","access_logs"],"field":["witness_statements","scene_photos","location_map"]}
TN = {"suspect_files":"Suspect Files","print_compare":"Print Compare","evidence_exam":"Evidence Exam","lab_request":"Lab Request",
      "comms_logs":"Comms","money_records":"Records","access_logs":"Surveillance",
      "witness_statements":"Witness Statements","scene_photos":"Scene Photos","location_map":"Location Map"}
# P3B: which minigame actions each tool offers
ACTIONS = {"suspect_files":["timeline","lie","warrant"],"print_compare":["lift"],"evidence_exam":["hotspot","death_window"],"lab_request":["labtest"],
           "comms_logs":["phone","crossref","leak"],"money_records":["crossref"],"access_logs":["crossref","getaway"],
           "witness_statements":["reinterview","faces"],"scene_photos":[],"location_map":["travel","trail"]}
ROOMS = {"interrogation", "forensics", "cctv", "archive"}  # P9-07, must match Office.SIDE_ROOMS
# P25, P26: the longer jobs (must match src/case/casework.gd and src/ui/pattern_view.gd). kind -> role, the steps it takes
JOBS = {"exam": ("forensic", ["uv", "photo", "compare"]), "compare": ("forensic", ["ripped", "compare"]), "finance": ("intel", ["pick", "money", "pick"]),
        "cctv": ("intel", ["pick", "camera", "still", "who"]), "search": ("intel", ["record", "message"]),
        "witness": ("field", ["phone", "ask", "ask", "ask"]), "scene": ("field", ["tape"]), "identify": ("field", ["fits"])}
JOB_MIX = sorted([*JOBS, "witness"])  # one of each, and two witnesses: one who saw it and one who thinks so
LOOK_SIZE = {"print": (4, 4), "casing": (3, 3), "shoe": (3, 3), "fabric": (3, 3), "hair": (4, 4), "toolmark": (2, 6), "blood": (3, 3), "dna": (3, 8)}
JOB_ICONS = {"record", "log", "mugshot", "map", "photo", "text", "post", "email"}
RECORD_TYPES = {"record", "log", "map", "message", "phone", "bank"}  # what a search may print (EvidenceType)
# P32-01: the six drawers. Same file the game reads (src/case/case_tiers.gd).
TIERS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "case_tiers.json"), encoding="utf-8"))
BURIED = {1: 0, 2: 0, 3: 0, 4: 1, 5: 2, 6: 3}  # key links with one end that has to be earned (exactly this many)
MIN_UNTRUE = {1: 3, 2: 3, 3: 3, 4: 3, 5: 4, 6: 5}
FRAME = {5: (1, 3), 6: (2, 4)}  # tier -> how many of the obvious Who / How / Why are wrong (at least), visible items behind them
def check_tier(c, cid, hidden, unlocked_by):
    """P32-03: what makes a case belong in its drawer. The last two hold a frame: an obvious answer that is wrong, with
    evidence for it from the first minute and at least two earned items that take it apart."""
    d = c.get("difficulty")
    if d not in range(1, len(TIERS) + 1): errs.append(f"{cid}: difficulty must be 1-{len(TIERS)}"); return
    t = TIERS[d - 1]; by = {e["id"]: e for e in c["evidence"]}; lo, hi = t["timer"]
    if not lo <= c["timer_seconds"] <= hi: errs.append(f"{cid}: a drawer {t['letter']} timer must be {lo}-{hi} s (is {c['timer_seconds']})")
    bur = [k for k in c["key_links"] if {k["a"], k["b"]} & hidden]
    if len(bur) != BURIED[d]: errs.append(f"{cid}: a drawer {t['letter']} case needs {BURIED[d]} key links with a hidden end (has {len(bur)})")
    for k in bur:
        if {k["a"], k["b"]} <= hidden: errs.append(f"{cid}: key link {k['a']}-{k['b']} is hidden at both ends, so nothing points at it")
        for i in {k["a"], k["b"]} & hidden:
            if i not in unlocked_by or by[i].get("inconclusive"): errs.append(f"{cid}: key link item {i} can never be earned")
    if len(c.get("reliability", {}).get("untrue", [])) < MIN_UNTRUE[d]: errs.append(f"{cid}: a drawer {t['letter']} case needs {MIN_UNTRUE[d]}+ untrue items")
    keys = {k[x] for k in c["key_links"] for x in ("a", "b")}
    for r in ROLES:
        n = sum(1 for i in keys if i in by and by[i]["role"] == r)
        if n > t["paper"]: errs.append(f"{cid}: {r} holds {n} key-link items but drawer {t['letter']} gives {t['paper']} sheets")
    fr = c.get("frame")
    if d not in FRAME:
        if fr: errs.append(f"{cid}: only drawers E and F have a frame")
        return
    if not fr: errs.append(f"{cid}: a drawer {t['letter']} case needs a frame (the obvious answer that is wrong)"); return
    wrong, need = FRAME[d]
    for q, pool in (("who", "suspects"), ("how", "methods"), ("why", "motives")):
        if fr.get(q) not in {x["id"] for x in c[pool]}: errs.append(f"{cid}: frame {q} must be one of the {pool}")
    if fr.get("who") == c["solution"]["who"]: errs.append(f"{cid}: the frame must point at an innocent")
    if sum(fr.get(q) != c["solution"][q] for q in ("who", "how", "why")) < wrong: errs.append(f"{cid}: at least {wrong} of the frame's who, how and why must be wrong")
    its, clear = fr.get("items", []), fr.get("cleared_by", [])
    if len(set(its)) < need or any(i not in by or i in hidden for i in its) or len({by[i]["role"] for i in its if i in by}) < 3: errs.append(f"{cid}: frame needs {need}+ items everybody starts with, from 3+ departments")
    if len(set(clear)) < 2 or any(i not in hidden or i not in unlocked_by or by[i].get("inconclusive") for i in clear) or len({by[i]["role"] for i in clear if i in by}) < 2: errs.append(f"{cid}: frame cleared_by needs 2+ earned items from 2+ departments")
def check_jobs(c, cid, hidden, unlocked_by):
    """P25-09: every job is short (3 choices at most, one right), belongs to its department and earns a hidden item."""
    jobs = c.get("jobs", []); by = {e["id"]: e for e in c["evidence"]}; sus = {x["id"]: x["name"] for x in c["suspects"]}
    if sorted(j.get("kind", "") for j in jobs) != JOB_MIX: errs.append(f"{cid}: needs these jobs: {JOB_MIX}"); return
    if len({j["id"] for j in jobs}) != len(jobs): errs.append(f"{cid}: duplicate job ids")
    for j in jobs:
        jid = f"{j['id']} ({j['kind']})"; role, want = JOBS[j["kind"]]
        if j.get("role") != role or j.get("tool") not in TOOLS[role]: errs.append(f"{cid}: {jid} must be a {role} job on one of their tools")
        if not 1 <= len(j.get("title", "")) <= 44: errs.append(f"{cid}: {jid} title must be 1-44 characters")
        if [s.get("type") for s in j.get("steps", [])] != want: errs.append(f"{cid}: {jid} steps must be {want}"); continue
        e = by.get(j.get("unlocks"))
        if e is None or e["id"] not in hidden or e["role"] != role: errs.append(f"{cid}: {jid} must unlock a hidden {role} item"); continue
        unlocked_by.setdefault(e["id"], []).append(j["id"])
        for k in ("a", "b"):
            if c["difficulty"] < 4 and any(p[k] == e["id"] for p in c["key_links"]): errs.append(f"{cid}: {jid} unlocks key-link item {e['id']}")
        for si, s in enumerate(j["steps"]):
            sid = f"{jid} step {si+1}"
            if s["type"] not in ("still", "ask") and not 1 <= len(s.get("prompt", "")) <= 60: errs.append(f"{cid}: {sid} prompt must be 1-60 characters")
            if s["type"] == "phone":  # P33: what they say after Phone a witness, by the tone it ended on (friendly, calm, firm)
                if len(s.get("say", [])) != 3 or any(not 1 <= len(x) <= 60 for x in s["say"]): errs.append(f"{cid}: {sid} needs 3 ways to say hello (1-60)")
            if s["type"] == "ripped" and not (1 <= len(s.get("done", "")) <= 34 and 1 <= len(s.get("reply", "")) <= 60): errs.append(f"{cid}: {sid} needs done (1-34) and reply (1-60)")
            if s["type"] == "fits":  # P33: What fits the description?, about a thing
                if len(s.get("wanted", [])) != 3 or any(not 1 <= len(t) <= 20 for t in s["wanted"]) or not 1 <= len(s.get("done", "")) <= 24 or not 1 <= len(s.get("reply", "")) <= 60: errs.append(f"{cid}: {sid} needs 3 wanted lines (1-20), done (1-24) and reply (1-60)")
            if s["type"] == "tape":  # P33: Search the scene, and what the three tapes turn up
                sp = s.get("spots", [])
                if len(sp) != 3 or any(set(x) != {"place", "label", "reply"} or not 1 <= len(x["place"]) <= 28 or not 1 <= len(x["label"]) <= 28 or not 1 <= len(x["reply"]) <= 60 for x in sp): errs.append(f"{cid}: {sid} needs 3 spots with a place (1-28), label (1-28) and reply (1-60)")
            if s["type"] in ("photo", "still", "phone", "ripped", "tape", "fits"): continue
            o = s.get("options", [])
            if len(o) != 3 or s.get("answer") not in (0, 1, 2): errs.append(f"{cid}: {sid} needs 3 options and an answer 0-2"); continue
            lab, rep = {"ask": (42, 90)}.get(s["type"], (34, 60))
            if len({x.get("label") for x in o}) != 3 or any(not 1 <= len(x.get("label", "")) <= lab or any(not 1 <= len(r) <= rep for r in x.get("replies", [x.get("reply", "")])) for x in o): errs.append(f"{cid}: {sid} options need different labels (1-{lab}) and replies (1-{rep})")
            if any(len(x.get("replies", [0] * 3)) != 3 for x in o): errs.append(f"{cid}: {sid} replies are one per tone: friendly, calm, firm")
            if any(len(x.get("sub", "")) > 16 or x.get("icon", "record") not in JOB_ICONS for x in o): errs.append(f"{cid}: {sid} option sub is 16 characters at most and icon one of {sorted(JOB_ICONS)}")
            if s["type"] == "uv" and (len({tuple(x.get("at", [])) for x in o}) != 3 or any(len(x.get("at", [])) != 3 for x in o)): errs.append(f"{cid}: {sid} spots need three different at [x,y,z]")
            if s["type"] == "compare":
                lo, hi = LOOK_SIZE.get(s.get("test"), (99, 0))
                if any(not lo <= len(x.get("look", [])) <= hi or any(not isinstance(v, int) for v in x["look"]) for x in o): errs.append(f"{cid}: {sid} needs a test from {sorted(LOOK_SIZE)} and a look of the right length on every option")
                elif len({tuple(x["look"]) for x in o}) != 3: errs.append(f"{cid}: {sid} has two references that look the same")
            if s["type"] == "who" and {x["label"] for x in o} != set(sus.values()): errs.append(f"{cid}: {sid} must offer the 3 suspects")
        if j["kind"] == "exam":
            s = j["steps"][2]; right = s["options"][s["answer"]]
            if not (j.get("model", "").startswith("PROP_Ev") and os.path.exists(os.path.join(MODELS, j["model"] + ".glb"))): errs.append(f"{cid}: {jid} has no such evidence model {j.get('model')}")
            if s["test"] != "print" or {x.get("who") for x in s["options"]} != set(sus) or any(sus.get(x.get("who")) != x["label"] for x in s["options"]): errs.append(f"{cid}: {jid} must compare prints with the 3 suspects")
            if e["tool"] != "print_compare" or e.get("matches") != right.get("who"): errs.append(f"{cid}: {jid} finds {right.get('who')}, but {e['id']} matches {e.get('matches')}")
            if not 80 <= e.get("confidence", 0) <= 99: errs.append(f"{cid}: {e['id']} needs a confidence of 80-99")
        elif j["kind"] == "witness":
            we = by.get(j.get("witness"), {})
            if j["tool"] != "witness_statements" or (e["tool"], e["kind"]) != ("witness_statements", "statement"): errs.append(f"{cid}: {jid} must end in a signed statement")
            if we.get("hidden") or we.get("tool") != "witness_statements": errs.append(f"{cid}: {jid} witness must be a statement Field has from the start")
        elif j["kind"] == "scene" and (e["tool"] != "scene_photos" or e["kind"] != "photo"): errs.append(f"{cid}: {jid} must bring back a scene photo")
        elif j["kind"] == "identify" and (e["tool"] != "scene_photos" or e.get("type") != "ident"): errs.append(f"{cid}: {jid} must print an identification report (scene_photos, type ident)")
        elif j["kind"] == "compare" and e["tool"] != "lab_request": errs.append(f"{cid}: {jid} must make a lab report")
        elif j["kind"] == "finance" and e["tool"] != "money_records": errs.append(f"{cid}: {jid} must make a financial record")
        elif j["kind"] == "search" and (e["tool"] != j["tool"] or e.get("type") not in RECORD_TYPES): errs.append(f"{cid}: {jid} must print from its own tab, with a type from {sorted(RECORD_TYPES)}")
        elif j["kind"] == "cctv":
            s, w = j["steps"][2], j["steps"][3]
            win, mo, fd = s.get("window", []), s.get("moment", []), s.get("feed", {})
            if e["tool"] != "access_logs" or e["kind"] != "photo": errs.append(f"{cid}: {jid} must make a CCTV still (access_logs, photo)")
            if len(win) != 2 or len(mo) != 2 or any(not cctv_time_ok(x) for x in win + mo) or not cctv_min(win[0]) <= cctv_min(mo[0]) < cctv_min(mo[1]) <= cctv_min(win[1]): errs.append(f"{cid}: {jid} needs a window with the moment inside it"); continue
            if not s.get("miss") or not fd.get("cam") or not fd.get("place") or fd.get("scene") not in CCTV_SCENES: errs.append(f"{cid}: {jid} tape needs a miss line, cam, place and a known scene")
            cast = c["cctv"]["cast"]; there = {t["who"] for t in fd["tracks"] if cctv_min(t["from"]) <= cctv_min(mo[1]) and cctv_min(t["to"]) >= cctv_min(mo[0])}
            who = next((k for k, v in sus.items() if v == w["options"][w["answer"]]["label"]), None)
            if any(t["who"] not in cast for t in fd["tracks"]) or there != {who}: errs.append(f"{cid}: {jid} must show only {who} while the moment lasts (shows {sorted(there)})")
            ts = e.get("timestamp", "")
            if not cctv_time_ok(ts) or not cctv_min(mo[0]) <= cctv_min(ts) <= cctv_min(mo[1]): errs.append(f"{cid}: {e['id']} timestamp must be inside the moment")
def check_reliability(c, cid, hidden, unlocked_by):
    """P27-03: what isn't true in this case, what it really was, and which other item shows it. Host only."""
    rel = c.get("reliability", {}); un, half = rel.get("untrue", []), rel.get("half", [])
    by = {e["id"]: e for e in c["evidence"]}; false_ids = [u.get("item") for u in un]
    seen = lambda i: i in by and (i not in hidden or i in unlocked_by)
    if not 3 <= len(un) <= 6: errs.append(f"{cid}: reliability needs 3-6 untrue items (has {len(un)})")
    if len(set(false_ids + half)) != len(false_ids) + len(half): errs.append(f"{cid}: reliability lists an item twice")
    for i in half:
        if i not in by: errs.append(f"{cid}: reliability half names missing item {i}")
    for u in un:
        i, b = u.get("item"), u.get("by")
        if not seen(i) or by[i]["id"] in hidden: errs.append(f"{cid}: untrue item {i} must be one its department has from the start"); continue
        if u.get("kind") not in ("lie", "mistake", "forgery"): errs.append(f"{cid}: untrue {i} kind must be lie, mistake or forgery")
        if not 1 <= len(u.get("truth", "")) <= 42: errs.append(f"{cid}: untrue {i} truth must be 1-42 characters")
        if not seen(b) or b in false_ids or b in half or by[b].get("inconclusive"): errs.append(f"{cid}: untrue {i} must be shown up by a true item the team can reach, not {b}")
        elif by[b]["role"] == by[i]["role"] and not any(w["witness"] == i and w["tell"] == b for w in c["witness_tells"]):
            errs.append(f"{cid}: untrue {i} is shown up by {b} from the same department, so nobody has to talk")
    if len({by[i]["role"] for i in false_ids if i in by}) < 2: errs.append(f"{cid}: untrue items must come from 2+ departments")
    # everything the rest of the case file already calls false has to be on the list
    want = {v["b" if v["true"] == "a" else "a"] for v in c["two_views"]} | {w["witness"] for w in c["witness_tells"]}
    for k in sorted(want - set(false_ids)): errs.append(f"{cid}: {k} is the wrong side of two views, so it belongs in reliability.untrue")
    for p in c["contradictions"]:
        if p["kind"] in ("lie", "forgery", "red_herring", "witness_conflict") and not {p["a"], p["b"]} & set(false_ids): errs.append(f"{cid}: {p['a']} and {p['b']} contradict each other, but neither is in reliability.untrue")
    # a key item may be the culprit's own lie, but never both ends
    for k in c["key_links"]:
        if k["a"] in false_ids and k["b"] in false_ids: errs.append(f"{cid}: key link {k['a']}-{k['b']} joins two untrue items")
def check_nobody_knows(c, cid):
    """P27-04: nobody can settle Who, How and Why alone. A question is settled by both ends of its key link, and Who
    also by any lie of the culprit's together with the item that shows it up."""
    by = {e["id"]: e for e in c["evidence"]}; who = c["solution"]["who"]
    ways = {q: [(k["a"], k["b"]) for k in c["key_links"] if k.get("answers") == q] for q in ("who", "how", "why")}
    ways["who"] += [(u["item"], u["by"]) for u in c.get("reliability", {}).get("untrue", []) if who in by.get(u["item"], {}).get("about", [])]
    ways["who"] += [(p["a"], p["b"]) for p in c["contradictions"] if p["kind"] == "lie" and any(who in by[x].get("about", []) for x in (p["a"], p["b"]) if x in by)]
    for n, slots in PARTY_SLOTS.items():
        if n == 2: continue  # P33-01: one player has all the evidence. What they lack is the Lead's manual
        for slot in slots:
            mine = {i for i, e in by.items() if e["role"] in slot}
            if all(any(set(w) <= mine for w in ways[q]) for q in ways): errs.append(f"{cid}: at {n} players, the {'+'.join(slot)} player can settle who, how and why alone")
def check_slots(c, cid):
    """P33-19: every item says WHO, HOW or WHY, and an end of a key link says what that link answers."""
    by = {e["id"]: e for e in c["evidence"]}
    for e in c["evidence"]:
        if e.get("slot") not in ("who", "how", "why"): errs.append(f"{cid}: {e['id']} needs slot: who, how or why")
    for i in {k[x] for k in c["key_links"] for x in ("a", "b")}:
        if by[i].get("slot") not in {k["answers"] for k in c["key_links"] if i in (k["a"], k["b"])}: errs.append(f"{cid}: {i} is part of a key link, so its slot must be what the link answers")
def check_deals(c, cid):
    """P33-20: whatever the dealer gives a team of 2, 3 or 4, nothing the case can be solved with is lost, everybody has a
    set of the right size with something to ask the Lead about, and there is enough for every slot on the board."""
    tasks = case_dealer.tasks_of(c); t = case_dealer.TIERS[c["difficulty"] - 1]
    for r, n in (("lead", 3), ("forensic", 6), ("intel", 6), ("field", 6)):
        if sum(x["role"] == r for x in tasks.values()) != n: errs.append(f"{cid}: {r} needs exactly {n} tasks to deal from")
    if t["paper"] * 4 < t["slots"] * 3 + 3: errs.append(f"{cid}: drawer {t['letter']} has too little paper for its slots and the NOT TRUE patch")
    earned = {x["gives"] for x in tasks.values() if x["gives"]}
    other = {e["id"] for e in c["evidence"] if e.get("hidden") and e["id"] not in earned and not e.get("inconclusive")}  # the rooms and the visitor
    for n, slots in case_dealer.SLOTS.items():
        d = case_dealer.deal(c, n)
        start = {e["id"] for e in d["evidence"] if not e.get("hidden")}
        got = start | {tasks[i]["gives"] for s in d["dealt"] for i in s if tasks[i]["gives"]}
        if got | other != {e["id"] for e in c["evidence"] if not e.get("inconclusive")}: errs.append(f"{cid}: at {n} players a clue is lost: {sorted({e['id'] for e in c['evidence'] if not e.get('inconclusive')} - got - other)}")
        for s, slot in zip(d["dealt"], slots):
            lo, hi = (t["lead"], t["lead"]) if "lead" in slot else t["tasks"]
            if not lo <= len(s) <= hi or len(set(s)) != len(s) or any(tasks[i]["role"] not in slot for i in s): errs.append(f"{cid}: at {n} players the {'+'.join(slot)} player gets a bad set {s}")
            if all(tasks[i]["solo"] for i in s): errs.append(f"{cid}: at {n} players the {'+'.join(slot)} player has nothing that needs the manual")
        for h in d["chains"]:
            if h["from"]["item"] not in got | other: errs.append(f"{cid}: at {n} players chain {h['id']} can never open")
        for q in ("who", "how", "why"):
            if sum(e["slot"] == q for e in d["evidence"] if e["id"] in got) < t["slots"] + 1: errs.append(f"{cid}: at {n} players there isn't enough to fill the {q} slots")
src, out = sys.argv[1], sys.argv[2]
MODELS = os.path.join(src, "..", "..", "assets", "models", "props")
# P12: CCTV feed vocabulary (must match src/ui/cctv_feed.gd)
CCTV_SCENES = {"gate", "hall", "room", "lot", "stage", "garden", "dock", "street", "stalls"}
CCTV_HATS = {"none", "cap", "paper", "hair", "glasses", "sunglasses", "tophat", "helmet"}
PALETTE_NAMES = {"beige", "mint", "coral", "mustard", "blue", "wood", "offwhite", "charcoal", "khaki", "red", "darkwood", "gold", "plant", "navy", "steel", "cream", "black", "sky", "slate", "white"}
def cctv_time_ok(t): return isinstance(t, str) and len(t) == 5 and t[2] == ":" and t[:2].isdigit() and t[3:].isdigit() and int(t[:2]) < 24 and int(t[3:]) < 60
def cctv_min(t): return int(t[:2]) * 60 + int(t[3:])
# P13: Records Archive vocabulary (must match src/case/archive.gd)
MOODS = {"micromanager", "bureaucrat", "chaos", "slacker"}
ARCHIVE_AISLES = {"financial": ("intel", "money_records"), "personnel": ("lead", "suspect_files"), "witness": ("field", "witness_statements")}
MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
def archive_shelf(date):  # "14 Oct" -> 0 (Jan-Apr, bottom), 1 (May-Aug, middle), 2 (Sep-Dec, top: needs the ladder)
    parts = date.split(" ") if isinstance(date, str) else []
    if len(parts) != 2 or not parts[0].isdigit() or not 1 <= int(parts[0]) <= 31 or parts[1] not in MONTHS: return -1
    return MONTHS.index(parts[1]) // 4
# P14-05: who holds which roles at each party size (must match Roles.slots_for in src/case/roles.gd)
PIECES = ["quote", "bag", "print", "photo", "news", "slip", "map"]
PARTY_SLOTS = {2: [("lead",), ("forensic", "intel", "field")], 3: [("lead",), ("forensic", "intel"), ("field",)], 4: [("lead",), ("forensic",), ("intel",), ("field",)]}
# P20-01: what a case of each category must hold (at least): evidence per tool, and its signature minigame.
# The last four are designed in docs/08_Later_Categories.md; their minigames don't exist yet, so no case can use them.
CATEGORY_MIX = {
    "murder": ({"lab_request": 2, "evidence_exam": 1, "money_records": 1}, "death_window"),
    "missing": ({"witness_statements": 2, "location_map": 1, "access_logs": 1}, "trail"),
    "theft": ({"scene_photos": 1, "access_logs": 2, "money_records": 1}, "getaway"),
    "espionage": ({"comms_logs": 2, "access_logs": 1, "money_records": 1}, "leak"),
    "blackmail": ({"comms_logs": 2, "money_records": 2, "evidence_exam": 1}, None),
    "heist": ({"access_logs": 2, "location_map": 1, "scene_photos": 1}, None),
    "cold_case": ({"lab_request": 2, "witness_statements": 2, "scene_photos": 1}, None),
    "serial": ({"scene_photos": 2, "print_compare": 1, "location_map": 1}, None),
}
SIGNATURES = {"trail", "getaway", "leak", "death_window"}
CHAIN_KINDS = {"identify", "alibi", "motive", "weapon", "reconstruct", "accomplice", "statement"}  # P24-06
CONDITIONS = {"muted", "short_paper", "landscape"}  # P20-06, must match CaseLibrary.CONDITIONS
SWEEP = 50  # P20-03: every case is checked as written (seed 0) and as dealt by this many seeds
def ev_role(c, eid): return next((e["role"] for e in c["evidence"] if e["id"] == eid), None)
errs = []
def dealt_cases():
    """Every case as written, then the same case dealt from each seed of the sweep."""
    for f in sorted(glob.glob(os.path.join(src,"case_*.json"))):
        base = json.load(open(f))
        before = len(errs)
        yield f, base, case_variants.apply(base, 0), base["id"]
        if len(errs) > before: continue  # fix the case itself first
        if not check_vary(base): continue
        if base.get("endings"):  # P34: more than one possible culprit
            errs.extend(case_proof.check(base, SWEEP, check_items, check_rooms, errs))
            continue
        seen = set()
        for seed in range(1, SWEEP + 1):
            c = case_variants.apply(base, seed)
            seen.add((c["variant"]["herring"], c["cctv"]["locker"]["code"], tuple(c["cctv"]["marks"])))
            yield None, base, c, f"{base['id']} (seed {seed})"
        if len({x[0] for x in seen}) < 3 or len({x[1] for x in seen}) < 25 or len({x[2] for x in seen}) < 10:
            errs.append(f"{base['id']}: {SWEEP} seeds barely change it (herrings {len({x[0] for x in seen})}, codes {len({x[1] for x in seen})}, decoys {len({x[2] for x in seen})})")
def check_vary(c):
    """P20-03: the vary block: 2+ alternative false witnesses and 2+ small details, all safe to swap in."""
    bad = len(errs); cid = c["id"]; v = c.get("vary", {})
    text = json.dumps({k: x for k, x in c.items() if k != "vary"}, ensure_ascii=False)
    if len(v.get("herrings", [])) < 2: errs.append(f"{cid}: vary needs 2+ herrings besides the false witness in the case")
    for i, h in enumerate(v.get("herrings", [])):
        if set(h) != {"witness", "tell", "interview", "view", "kind", "note", "verify", "truth"}: errs.append(f"{cid}: vary herring {i+1} needs witness, tell, interview, view, kind, note, verify and truth"); continue
        if any(k not in h[p] for p, ks in (("witness", ("title", "pin", "body", "timestamp")), ("tell", ("title", "pin", "body")), ("interview", ("title", "prompt", "options")), ("view", ("event", "note"))) for k in ks):
            errs.append(f"{cid}: vary herring {i+1} leaves part of the old false witness behind")
        elif sum(bool(o.get("tells")) for o in h["interview"]["options"]) != 1: errs.append(f"{cid}: vary herring {i+1} needs exactly one question with tells: true")
    if len(v.get("details", [])) < 2: errs.append(f"{cid}: vary needs 2+ details")
    for d in v.get("details", []):
        f, p = d.get("find", ""), d.get("pool", [])
        if not f or text.count(f) < 1: errs.append(f"{cid}: vary detail '{f}' is not in the case")
        if len(p) < 2 or f not in p or len(set(p)) != len(p): errs.append(f"{cid}: vary detail '{f}' needs a pool of 2+ different words that includes itself")
        if any(x != f and x in text for x in p): errs.append(f"{cid}: vary detail '{f}' could turn into something the case already says")
        if f.isdigit() and re.search(r"[\d:.,]%s|%s[\d:]" % (f, f), text): errs.append(f"{cid}: vary detail '{f}' is also part of a longer number")
    lk = c["cctv"]["locker"]; clue = json.dumps(next(e for e in c["evidence"] if e["id"] == lk["clue"]))
    if clue.count(lk["code"]) != 1: errs.append(f"{cid}: locker code {lk['code']} must appear exactly once on {lk['clue']}")
    if text.count(lk["code"]) != 2: errs.append(f"{cid}: locker code {lk['code']} may only appear on {lk['clue']} and in the cctv block, because it is re-rolled")
    if not re.fullmatch(r"[A-Z]+-\d\d", c["archive"]["box"]): errs.append(f"{cid}: archive box must look like PR-27")
    return len(errs) == bad
def check_items(c, cid):
    """What every item, dig and pin needs, whoever did it."""
    # P29-05: evidence models must exist, and a hotspot exam on a model needs a 3D point for every spot
    for x in c["evidence"] + c.get("digs", []):
        m = x.get("model")
        if m is None: continue
        if not m.startswith("PROP_Ev") or not os.path.exists(os.path.join(MODELS, m + ".glb")): errs.append(f"{cid}: {x['id']} has no such evidence model {m}")
        if x.get("action") == "hotspot":
            for i, o in enumerate(x["options"]):
                if not (isinstance(o.get("at"), list) and len(o["at"]) == 3): errs.append(f"{cid}: {x['id']} option {i} needs at [x,y,z] on {m}")
    # P29-13: what each item says once it is pinned: one object, a few big words and one short fact
    for e in c["evidence"]:
        pin = e.get("pin", {})
        if pin.get("piece") not in PIECES: errs.append(f"{cid}: {e['id']} pin.piece must be one of {PIECES}")
        if not 1 <= len(pin.get("big", "")) <= 20: errs.append(f"{cid}: {e['id']} pin.big must be 1-20 characters")
        if not 1 <= len(pin.get("fact", "")) <= 26: errs.append(f"{cid}: {e['id']} pin.fact must be 1-26 characters")
        if pin.get("piece") in ("bag", "photo") and not os.path.exists(os.path.join(MODELS, pin.get("prop", "") + ".glb")): errs.append(f"{cid}: {e['id']} pin.prop has no model {pin.get('prop')}")
def check_rooms(c, cid, rooms, hidden, unlocked_by):
    """The four side rooms and the visitor at the front desk."""
    # P10-06: the Interrogation Room script. One interview per case: Field (P26-03) picks 1 of 3 suspects, then 2 or 3
    # rounds of 1 of 3 questions + a stance (P33-14: Question a suspect). Each suspect has one sore question per round
    # and cracks into a hidden Field statement.
    iv = c.get("interrogation")
    if iv is not None:
        if "interrogation" not in rooms: errs.append(f"{cid}: has an interrogation script but rooms doesn't list interrogation")
        qs = iv.get("questions", [])
        if len(qs) != 3 or any(len(q) != 3 or any(not isinstance(x, str) or not x or len(x) > 60 for x in q) for q in qs):
            errs.append(f"{cid}: interrogation questions must be 3 rounds x 3 labels (1-60 chars)")
        if set(iv.get("suspects", {})) != set(sus_ids := [x["id"] for x in c["suspects"]]):
            errs.append(f"{cid}: interrogation needs a script for every suspect ({sus_ids})")
        for sid, sc in iv.get("suspects", {}).items():
            rs = sc.get("rounds", [])
            if len(rs) != 3: errs.append(f"{cid}: interrogation {sid} needs 3 rounds")
            for i, r in enumerate(rs):
                if r.get("sore") not in (0, 1, 2): errs.append(f"{cid}: interrogation {sid} round {i+1} sore must be 0-2")
                for k in ("tell", "lie", "calm"):
                    if not isinstance(r.get(k), str) or not r[k]: errs.append(f"{cid}: interrogation {sid} round {i+1} needs {k}")
            if not sc.get("crack_line"): errs.append(f"{cid}: interrogation {sid} needs a crack_line")
            ck = sc.get("crack")
            if ck not in hidden or ev_role(c, ck) != "field": errs.append(f"{cid}: interrogation {sid} cracks into {ck}, which must be a hidden Field item")
            else: unlocked_by.setdefault(ck, []).append(f"interview {sid}")
    # P11-06: the Forensics Lab sequence (microscope 1 of 3 -> UV sweep 1 of 3 -> 3 reagents in order).
    lab = c.get("forensics_lab")
    if lab is not None:
        if "forensics" not in rooms: errs.append(f"{cid}: has a forensics_lab but rooms doesn't list forensics")
        m, u, r = lab.get("microscope", {}), lab.get("uv", {}), lab.get("reagents", {})
        if not lab.get("sample") or not lab.get("readout"): errs.append(f"{cid}: forensics_lab needs sample + readout")
        if len(m.get("options", [])) != 3 or m.get("answer") not in (0, 1, 2) or not m.get("prompt"): errs.append(f"{cid}: forensics_lab microscope needs prompt, 3 options, answer 0-2")
        spots = u.get("spots", [])
        if len(spots) != 3 or u.get("answer") not in (0, 1, 2) or not u.get("prompt") or any(not sp.get("label") or not (isinstance(sp.get("pos"), list) and len(sp["pos"]) == 2 and all(0 <= v <= 1 for v in sp["pos"])) for sp in spots):
            errs.append(f"{cid}: forensics_lab uv needs prompt, 3 spots (label + pos in 0-1), answer 0-2")
        if len(r.get("options", [])) != 3 or sorted(r.get("order", [])) != [0, 1, 2] or not r.get("prompt"): errs.append(f"{cid}: forensics_lab reagents need prompt, 3 options and an order that uses each once")
        if any(len(x) > 60 for x in m.get("options", []) + r.get("options", []) + [sp.get("label", "") for sp in spots]): errs.append(f"{cid}: forensics_lab labels must be 60 chars or less")
        lu = lab.get("unlocks")
        if lu not in hidden or ev_role(c, lu) != "forensic": errs.append(f"{cid}: forensics_lab unlocks {lu}, which must be a hidden Forensic item")
        else: unlocked_by.setdefault(lu, []).append("forensics lab")
    # P12-05: the CCTV Room. Scrub 3 feeds on one timeline, mark the frame where one person is in two places at once
    # (3 candidate marks, then 1 of 3 suspects), and open the evidence locker with a code another role finds.
    cc = c.get("cctv")
    if cc is not None:
        if "cctv" not in rooms: errs.append(f"{cid}: has a cctv block but rooms doesn't list cctv")
        win = cc.get("window", [])
        if len(win) != 2 or any(not cctv_time_ok(x) for x in win) or cctv_min(win[0]) >= cctv_min(win[1]): errs.append(f"{cid}: cctv window must be [HH:MM, HH:MM], start before end")
        cast = cc.get("cast", {})
        for k, v in cast.items():
            if not v.get("look") or len(v["look"]) > 40 or v.get("color") not in PALETTE_NAMES or v.get("hat", "none") not in CCTV_HATS or v.get("shape", "person") not in ("person", "cat"):
                errs.append(f"{cid}: cctv cast {k} needs look (<=40 chars), a palette color, a known hat and shape")
        feeds = cc.get("feeds", [])
        if len(feeds) != 3: errs.append(f"{cid}: cctv needs exactly 3 feeds (the 4th screen is the gag channel)")
        for fi, fd in enumerate(feeds):
            if not fd.get("cam") or not fd.get("place") or fd.get("scene") not in CCTV_SCENES: errs.append(f"{cid}: cctv feed {fi} needs cam, place and a scene from {sorted(CCTV_SCENES)}")
            for tr in fd.get("tracks", []):
                pts = tr.get("path", [])
                if tr.get("who") not in cast or not cctv_time_ok(tr.get("from", "")) or not cctv_time_ok(tr.get("to", "")) or len(pts) < 2 or any(len(q) != 2 or not all(0 <= v <= 1 for v in q) for q in pts):
                    errs.append(f"{cid}: cctv feed {fi} has a bad track {tr}")
        marks = cc.get("marks", [])
        ans = cc.get("answer", {})
        if len(marks) != 3 or any(not cctv_time_ok(m) or not (len(win) == 2 and cctv_min(win[0]) <= cctv_min(m) <= cctv_min(win[1])) for m in marks):
            errs.append(f"{cid}: cctv needs 3 marks inside the window")
        elif ans.get("mark") not in (0, 1, 2) or ans.get("who") not in {x["id"] for x in c["suspects"]}:
            errs.append(f"{cid}: cctv answer needs mark 0-2 and a suspect id")
        else:
            for mi, m in enumerate(marks):
                seen = {}
                for fi, fd in enumerate(feeds):
                    for tr in fd.get("tracks", []):
                        if cctv_min(tr["from"]) <= cctv_min(m) <= cctv_min(tr["to"]):
                            seen.setdefault(tr["who"], set()).add(fi)
                doubles = sorted(k for k, v in seen.items() if len(v) > 1)
                if sum(len(v) for v in seen.values()) < 2: errs.append(f"{cid}: cctv mark {m} shows fewer than 2 people (decoys need something to look at)")
                if mi == ans["mark"] and doubles != [ans["who"]]: errs.append(f"{cid}: cctv answer mark {m} must show only {ans['who']} on two feeds (doubles: {doubles})")
                if mi != ans["mark"] and doubles: errs.append(f"{cid}: cctv decoy mark {m} shows {doubles} on two feeds")
        cu = cc.get("unlocks")
        if cu not in hidden or ev_role(c, cu) != "intel": errs.append(f"{cid}: cctv unlocks {cu}, which must be a hidden Intel item")
        else: unlocked_by.setdefault(cu, []).append("cctv scrub")
        lk = cc.get("locker", {})
        code, clue, lu = str(lk.get("code", "")), lk.get("clue"), lk.get("unlocks")
        if not (len(code) == 3 and code.isdigit()): errs.append(f"{cid}: cctv locker code must be 3 digits")
        ce = next((e for e in c["evidence"] if e["id"] == clue), None)
        if ce is None or ce["role"] == "intel" or ce.get("hidden") or code not in ce["body"]:
            errs.append(f"{cid}: cctv locker clue {clue} must be a visible non-Intel item whose body shows the code (the cross-role handoff)")
        if lu not in hidden or ev_role(c, lu) != "intel": errs.append(f"{cid}: cctv locker unlocks {lu}, which must be a hidden Intel item")
        else: unlocked_by.setdefault(lu, []).append("cctv locker")
    # P13: Records Archive (any role): pick the aisle, the shelf (by month) and the box (by code), all 3 printed on
    # a visible clue item of another role. The file unlocks for the holders of the aisle's role only.
    ar = c.get("archive")
    if ar:
        if "archive" not in rooms: errs.append(f"{cid}: has an archive block but rooms doesn't list archive")
        aisle, box, boxes, clue, au = ar.get("aisle"), str(ar.get("box", "")), ar.get("boxes", []), ar.get("clue"), ar.get("unlocks")
        if aisle not in ARCHIVE_AISLES: errs.append(f"{cid}: archive aisle must be one of {sorted(ARCHIVE_AISLES)}")
        if archive_shelf(ar.get("date")) < 0: errs.append(f"{cid}: archive date must look like '14 Oct'")
        if len(boxes) != 3 or len(set(boxes)) != 3 or box not in boxes or any(not isinstance(b, str) or not 2 <= len(b) <= 6 for b in boxes):
            errs.append(f"{cid}: archive needs 3 distinct short box codes including the answer")
        ae = next((e for e in c["evidence"] if e["id"] == au), None)
        if aisle in ARCHIVE_AISLES and (au not in hidden or ae is None or (ae["role"], ae["tool"]) != ARCHIVE_AISLES[aisle]):
            errs.append(f"{cid}: archive unlocks {au}, which must be a hidden {ARCHIVE_AISLES[aisle][0]} {ARCHIVE_AISLES[aisle][1]} item (the aisle's role)")
        else: unlocked_by.setdefault(au, []).append("archive")
        ce = next((e for e in c["evidence"] if e["id"] == clue), None)
        if ce is None or ce.get("hidden") or (ae is not None and ce["role"] == ae["role"]) or box not in ce["body"] or str(ar.get("date")) not in ce["body"] or str(aisle).upper() not in ce["body"]:
            errs.append(f"{cid}: archive clue {clue} must be a visible item of another role whose body shows the aisle (in capitals), date and box")
    # P19-02: a case may pin the Supervisor's mood. P19-04: the visitor who leaves a sealed statement at the front desk.
    if c.get("mood") not in (None, *MOODS): errs.append(f"{cid}: mood must be one of {sorted(MOODS)}")
    vi = c.get("visitor") or {}
    ve = next((e for e in c["evidence"] if e["id"] == vi.get("unlocks")), None)
    if ve is None or ve["id"] not in hidden or ve["role"] != vi.get("role"): errs.append(f"{cid}: visitor must unlock a hidden item of the role it names")
    elif ve["id"] in unlocked_by: errs.append(f"{cid}: visitor item {ve['id']} is also unlocked by {unlocked_by[ve['id']]}")
    else: unlocked_by.setdefault(ve["id"], []).append("visitor at the front desk")
    if not isinstance(vi.get("at"), (int, float)) or not 0.25 <= vi["at"] <= 0.6: errs.append(f"{cid}: visitor 'at' must be a share of the case between 0.25 and 0.6")
for f, base, c, cid in dealt_cases():
    for k in ("suspects","methods","motives"):
        if len(c[k]) != 3: errs.append(f"{cid}: {k} must have 3")
    ids = {e["id"] for e in c["evidence"]}
    check_items(c, cid)
    for x in c["suspects"]:
        if set(x.get("mug", {})) != {"skin", "hair", "hair_color", "hat", "face", "glasses", "top"}: errs.append(f"{cid}: suspect {x['id']} needs a mug (the face on their mugshot)")
    if len(ids) != len(c["evidence"]): errs.append(f"{cid}: duplicate evidence ids")
    s = c["solution"]
    if s["who"] not in {x["id"] for x in c["suspects"]}: errs.append(f"{cid}: bad who")
    if s["how"] not in {x["id"] for x in c["methods"]}: errs.append(f"{cid}: bad how")
    if s["why"] not in {x["id"] for x in c["motives"]}: errs.append(f"{cid}: bad why")
    for e in c["evidence"]:
        if e["tool"] not in TOOLS[e["role"]]: errs.append(f"{cid}: {e['id']} tool {e['tool']} not in role {e['role']}")
        if e["tool"]=="print_compare" and e.get("matches") not in {x["id"] for x in c["suspects"]}: errs.append(f"{cid}: {e['id']} bad match")
    for r in ROLES:
        if not any(e["role"]==r for e in c["evidence"]): errs.append(f"{cid}: role {r} has no evidence")
    for p in c["contradictions"]+c["key_links"]:
        for k in ("a","b"):
            if p[k] not in ids: errs.append(f"{cid}: link refs missing {p[k]}")
    if len(c["key_links"])!=3: errs.append(f"{cid}: need 3 key links")
    # P14-05: role balance. Each key link answers one of Who / How / Why (all three covered). Every player slot at
    # 2, 3 and 4 players holds a key-link item; at 3 and 4 players every key link crosses two players (P33-01: at 2
    # the Lead has the manual and the other player has everything else); no single role holds more than 40% of the key-link items.
    if sorted(k.get("answers", "") for k in c["key_links"]) != ["how", "who", "why"]:
        errs.append(f"{cid}: key links must answer who, how and why once each (key_links[].answers)")
    key_items = {k[x] for k in c["key_links"] for x in ("a", "b") if k[x] in ids}
    key_roles = [ev_role(c, i) for i in key_items]
    for r in ROLES:
        if key_roles and key_roles.count(r) / len(key_roles) > 0.4: errs.append(f"{cid}: role {r} holds {key_roles.count(r)} of {len(key_roles)} key-link items (max 40%)")
    for n, slots in PARTY_SLOTS.items():
        for slot in slots:
            if not any(r in slot for r in key_roles): errs.append(f"{cid}: at {n} players, the {'+'.join(slot)} player holds no key-link item")
    for k in c["key_links"]:
        ra, rb = ev_role(c, k["a"]), ev_role(c, k["b"])
        if ra == rb or {ra, rb} == {"forensic", "intel"}: errs.append(f"{cid}: key link {k['a']}-{k['b']} ({k.get('answers')}) sits with one player at 3 players")
    # P9-07: side rooms a case opens (doors stay locked otherwise during the case)
    rooms = c.get("rooms", [])
    if not isinstance(rooms, list) or any(r not in ROOMS for r in rooms) or len(set(rooms)) != len(rooms):
        errs.append(f"{cid}: rooms must be a list of distinct ids from {sorted(ROOMS)}")
    # P3B-01: hidden evidence + minigames ("digs")
    digs = c.get("digs", []); dg = {g["id"]: g for g in digs}
    if len(dg) != len(digs): errs.append(f"{cid}: duplicate dig ids")
    hidden = {e["id"] for e in c["evidence"] if e.get("hidden")}
    if len(hidden) < 3: errs.append(f"{cid}: needs 3+ hidden items (has {len(hidden)})")
    for p in c["key_links"]:
        for k in ("a","b"):
            if p[k] in hidden and c["difficulty"] < 4: errs.append(f"{cid}: key link uses hidden item {p[k]} (key links must stay reachable without minigames)")
    unlocked_by = {}
    for g in digs:
        gid = g["id"]
        if g["role"] not in TOOLS or g["tool"] not in TOOLS[g["role"]]: errs.append(f"{cid}: {gid} tool {g['tool']} not in role {g['role']}")
        if g.get("action") not in ACTIONS.get(g["tool"], []): errs.append(f"{cid}: {gid} action {g.get('action')} not allowed on {g['tool']}")
        if not 2 <= len(g["options"]) <= 3 and g["action"] != "faces": errs.append(f"{cid}: {gid} has {len(g['options'])} options (Rule of Three: 2-3)")
        if g.get("requires") and g["requires"] not in dg: errs.append(f"{cid}: {gid} requires missing dig {g['requires']}")
        for i, o in enumerate(g["options"]):
            if not o.get("label") or not o.get("reply"): errs.append(f"{cid}: {gid} option {i} needs label + reply")
            if len(o["label"]) > 60: errs.append(f"{cid}: {gid} option {i} label too long")
            if g["action"] == "hotspot" and not (isinstance(o.get("pos"), list) and len(o["pos"]) == 2): errs.append(f"{cid}: {gid} option {i} needs pos [x,y]")
            if o.get("next") and o.get("unlocks"): errs.append(f"{cid}: {gid} option {i} can't both unlock and open the next hop")
            u = o.get("unlocks")
            if u:
                if u not in hidden: errs.append(f"{cid}: {gid} unlocks {u}, which is not a hidden item")
                unlocked_by.setdefault(u, []).append(f"{gid}#{i+1}")
            # P24-04: a test that proves nothing. The option closes the minigame, so another test has to get to the same place.
            n = o.get("inconclusive")
            if n:
                if u or o.get("next"): errs.append(f"{cid}: {gid} option {i} is inconclusive, so it can't unlock anything else")
                ne = next((e for e in c["evidence"] if e["id"] == n), None)
                if ne is None or not ne.get("hidden") or not ne.get("inconclusive") or ne["role"] != g["role"]: errs.append(f"{cid}: {gid} option {i} inconclusive must name a hidden {g['role']} item marked inconclusive")
                unlocked_by.setdefault(n, []).append(f"{gid}#{i+1}")
                after = [d for d in digs if d.get("after_inconclusive") == gid]
                want_u = {x["unlocks"] for x in g["options"] if x.get("unlocks")}
                got_u = {x["unlocks"] for d in after for x in d["options"] if x.get("unlocks")}
                if len(after) != 1 or not want_u or not want_u <= got_u or any(d["role"] != g["role"] for d in after):
                    errs.append(f"{cid}: {gid} can end inconclusive, so exactly one {g['role']} minigame needs after_inconclusive {gid} and must unlock {sorted(want_u)} too")
                if any(x.get("inconclusive") or x.get("next") for d in after for x in d["options"]): errs.append(f"{cid}: the test after {gid} can't be inconclusive as well")
        # P33-05: sixteen faces, one right one. Finding it opens whatever waits for that person.
        if g["action"] == "faces" and (len(g["options"]) != 1 or not g["options"][0].get("next") or not any(j.get("after") == gid for j in c.get("jobs", []))):
            errs.append(f"{cid}: {gid} needs exactly one option, with next, and a job that comes after it")
        # P20-02: signature minigames. The deciding fact sits with somebody else, also in a team of 3.
        if g["action"] in SIGNATURES:
            if len(g["options"]) != 3 or sum(bool(o.get("unlocks")) for o in g["options"]) != 1: errs.append(f"{cid}: {gid} needs 3 options, exactly one of them right")
            if not g.get("needs"): errs.append(f"{cid}: {gid} needs a 'needs' list: which of a teammate's items hold the deciding facts")
            for nd in g.get("needs", []):
                ne = next((e for e in c["evidence"] if e["id"] == nd.get("eid")), None)
                if ne is None or ne.get("hidden") or not nd.get("text") or nd["text"] not in ne["body"]: errs.append(f"{cid}: {gid} needs {nd.get('eid')}, which must be a visible item whose body says '{nd.get('text')}'")
                elif any(ne["role"] in slot and g["role"] in slot for slot in PARTY_SLOTS[3]): errs.append(f"{cid}: {gid} needs {nd['eid']}, which the same player holds in a team of 3")
        if g["action"] == "trail":
            st = g.get("stops", [])
            if len(st) != 3 or any(not x.get("label") or len(x["label"]) > 16 or len(x.get("pos", [])) != 2 for x in st) or sorted(g.get("order", [])) != [0, 1, 2]:
                errs.append(f"{cid}: {gid} needs 3 stops (label up to 16 characters, pos) and the order they really happened in")
            spots = [x.get("pos", [0, 0]) for x in st + g["options"]]
            if any(abs(p[0] - q[0]) < 0.2 and abs(p[1] - q[1]) < 0.14 for i, p in enumerate(spots) for q in spots[:i]): errs.append(f"{cid}: {gid} has two places on top of each other on the map")
        want = {"trail": ("pos",), "getaway": ("card", "cam"), "leak": ("copy",), "death_window": ("from", "to")}.get(g["action"], ())
        for i, o in enumerate(g["options"]):
            if any(k not in o for k in want): errs.append(f"{cid}: {gid} option {i} needs {' and '.join(want)}")
            if want and len(o["label"]) > 18: errs.append(f"{cid}: {gid} option {i} label must be 18 characters or less to fit its button")
            if any(len(o.get(k, "")) > 34 for k in ("card", "cam")): errs.append(f"{cid}: {gid} option {i} card and cam must be 34 characters or less")
        if g["action"] == "leak" and len({o.get("copy") for o in g["options"]}) != 3: errs.append(f"{cid}: {gid} needs three different copies")
        if g["action"] == "death_window" and (len(g.get("clues", [])) != 3 or [x.get("icon") for x in g["clues"]] != ["temp", "watch", "meal"] or any(len(x["big"]) > 24 or len(x["fact"]) > 36 for x in g["clues"])):
            errs.append(f"{cid}: {gid} needs clues temp, watch and meal, each with a big (24) and a fact (36)")
    # P20-01: the category stamp decides the minimum evidence mix and the signature minigame
    cat = c.get("category")
    if cat not in CATEGORY_MIX: errs.append(f"{cid}: category must be one of {sorted(CATEGORY_MIX)}")
    else:
        mix, sig = CATEGORY_MIX[cat]
        for t, n in mix.items():
            have = sum(1 for e in c["evidence"] if e["tool"] == t)
            if have < n: errs.append(f"{cid}: a {cat} case needs {n}+ {TN[t]} items (has {have})")
        if sig is None: errs.append(f"{cid}: {cat} cases have no signature minigame yet (docs/08_Later_Categories.md)")
        elif sum(1 for g in digs if g["action"] == sig) != 1: errs.append(f"{cid}: a {cat} case needs exactly one {sig} minigame")
        if any(g["action"] in SIGNATURES - {sig} for g in digs): errs.append(f"{cid}: has another category's signature minigame")
    # P20-06: special conditions
    cond = c.get("condition", "")
    if cond and cond not in CONDITIONS: errs.append(f"{cid}: condition must be one of {sorted(CONDITIONS)}")
    if cond == "short_paper" and max(key_roles.count(r) for r in ROLES) > 2: errs.append(f"{cid}: one role holds more than 2 key-link items, but there are only 2 sheets each")
    # P20-05: nothing left over from the template
    if "TODO" in json.dumps(c): errs.append(f"{cid}: still has {json.dumps(c).count('TODO')} TODOs")
    check_rooms(c, cid, rooms, hidden, unlocked_by)
    check_jobs(c, cid, hidden, unlocked_by)
    check_slots(c, cid)
    if len(errs) == 0: check_deals(c, cid)
    jb = {j["id"]: j for j in c.get("jobs", [])}
    for h in hidden:
        if h not in unlocked_by: errs.append(f"{cid}: hidden item {h} can never be unlocked")
    # P24-06: chains. Pinning one department's item opens a task for another department, and only then.
    chains = c.get("chains", [])
    if len(chains) < 3: errs.append(f"{cid}: needs 3+ evidence chains (has {len(chains)})")
    if len({h.get("id") for h in chains}) != len(chains): errs.append(f"{cid}: duplicate chain ids")
    ev_by = {e["id"]: e for e in c["evidence"]}
    for h in chains:
        hid, hf, ht = h.get("id", "?"), h.get("from", {}), h.get("to", {})
        he, hg = ev_by.get(hf.get("item")), dg.get(ht.get("dig"))
        if h.get("kind") not in CHAIN_KINDS: errs.append(f"{cid}: chain {hid} kind must be one of {sorted(CHAIN_KINDS)}")
        if he is None or he["role"] != hf.get("role"): errs.append(f"{cid}: chain {hid} must start from an item its department holds"); continue
        if hg is None or hg["role"] != ht.get("role"): errs.append(f"{cid}: chain {hid} must open a minigame of the department it names"); continue
        if any(hf["role"] in slot and ht["role"] in slot for slot in PARTY_SLOTS[3]): errs.append(f"{cid}: chain {hid} stays with one player in a team of 3")
        if h.get("result") not in [o.get("unlocks") for o in hg["options"]]: errs.append(f"{cid}: chain {hid} result {h.get('result')} is not what {hg['id']} unlocks")
        if h.get("result") in key_items: errs.append(f"{cid}: chain {hid} result is a key-link item")
        # the waiting player reads "ask" before anything is pinned, so it can only say what kind of task it is
        ask = h.get("ask", "")
        if not 1 <= len(ask) <= 40: errs.append(f"{cid}: chain {hid} ask must be 1-40 characters")
        if re.search(r"\d", ask) or any(w.lower() in ask.lower() for x in c["suspects"] for w in x["name"].split() if len(w) > 3): errs.append(f"{cid}: chain {hid} ask must not name anybody or give a number")
    if {h.get("from", {}).get("role") for h in chains} != set(ROLES): errs.append(f"{cid}: every department must start at least one chain")
    openers = {g["id"]: [h.get("id") for h in chains if h.get("to", {}).get("dig") == g["id"]] + [x for x in (g.get("requires"), g.get("after_inconclusive")) if x] for g in digs}
    for gid, by in openers.items():
        if len(by) > 1: errs.append(f"{cid}: {gid} is opened by {by}; pick one")
        if dg[gid].get("after_inconclusive") and not any(o.get("inconclusive") for o in dg.get(dg[gid]["after_inconclusive"], {"options": []})["options"]): errs.append(f"{cid}: {gid} follows {dg[gid]['after_inconclusive']}, which is never inconclusive")
    # every dig reachable: play the case forward until nothing new opens
    got, opened, solved = {e for e in ids if e not in hidden}, set(), set()
    got |= {h for h, by in unlocked_by.items() if any("#" not in x for x in by)}  # rooms, visitor, interviews
    while True:
        now = {g["id"] for g in digs if not openers[g["id"]] or (g.get("requires") in solved) or (g.get("after_inconclusive") in opened)
               or any(h.get("to", {}).get("dig") == g["id"] and h.get("from", {}).get("item") in got for h in chains)}
        if now == opened: break
        opened = now
        for g in digs:
            if g["id"] in opened:
                if any(o.get("unlocks") or o.get("next") for o in g["options"]): solved.add(g["id"])
                got |= {o[k] for o in g["options"] for k in ("unlocks", "inconclusive") if o.get(k)}
    for g in digs:
        if g["id"] not in opened: errs.append(f"{cid}: {g['id']} is unreachable")
    for h in sorted(hidden - got): errs.append(f"{cid}: hidden item {h} can't be reached")
    # P24-05: named follow-ups on an item: up to 3, for the holder of the item only
    for e in c["evidence"]:
        lf = e.get("leads_from", [])
        if len(lf) > 3: errs.append(f"{cid}: {e['id']} has {len(lf)} leads_from (max 3)")
        for q in lf:
            if "job" in q:  # P25
                if q["job"] not in jb or jb[q["job"]]["role"] != e["role"]: errs.append(f"{cid}: {e['id']} leads to {q['job']}, which is not a job of its own department")
                elif any(o["label"].lower() in q.get("text", "").lower() for o in jb[q["job"]]["steps"][0].get("options", [])): errs.append(f"{cid}: {e['id']} leads_from gives away an answer in {q['job']}")
                if not 1 <= len(q.get("text", "")) <= 48: errs.append(f"{cid}: {e['id']} leads_from text must be 1-48 characters")
            elif "dig" in q:
                if q["dig"] not in dg or dg[q["dig"]]["role"] != e["role"]: errs.append(f"{cid}: {e['id']} leads to {q['dig']}, which is not a minigame of its own department")
                elif openers[q["dig"]]: errs.append(f"{cid}: {e['id']} leads to {q['dig']}, which is not open from the start")
                elif any(o["label"].lower() in q.get("text", "").lower() for o in dg[q["dig"]]["options"]): errs.append(f"{cid}: {e['id']} leads_from gives away an answer in {q['dig']}")
                if not 1 <= len(q.get("text", "")) <= 48: errs.append(f"{cid}: {e['id']} leads_from text must be 1-48 characters")
            elif "ask" in q:
                who = next((x["name"] for x in c["suspects"] if x["id"] == q.get("who")), None)
                if q["ask"] not in ROLES or q["ask"] == e["role"] or q.get("kind") not in (0, 1, 2): errs.append(f"{cid}: {e['id']} leads_from ask needs another role and a kind 0-2")
                if who is None or not any(w in e["title"] + e["body"] for w in who.split() if len(w) > 2): errs.append(f"{cid}: {e['id']} leads_from asks about {q.get('who')}, who isn't on that item")
            else: errs.append(f"{cid}: {e['id']} leads_from needs a dig, a job or an ask")
    for r in ROLES:
        if not any(e["role"] == r and e.get("leads_from") for e in c["evidence"]): errs.append(f"{cid}: role {r} has no item with leads_from")
    for r in ROLES:
        if not any(g["role"]==r for g in digs): errs.append(f"{cid}: role {r} has no minigame")
    if len(c["handoffs"])<3: errs.append(f"{cid}: need >=3 handoffs")
    # P15-04: Same Event, Two Views. Two roles get different accounts of one event; one side is right ("true") and a
    # third item explains the other (a lie or a mistake). Host-only, like contradictions. 2 pairs per case.
    reachable = lambda eid: eid in ids and (eid not in hidden or eid in unlocked_by)
    tv = c.get("two_views", [])
    if len(tv) != 2: errs.append(f"{cid}: needs exactly 2 two_views pairs (has {len(tv)})")
    for v in tv:
        vid = v.get("id", "?")
        if not v.get("event") or not v.get("note"): errs.append(f"{cid}: two_views {vid} needs event + note")
        if v.get("a") not in ids or v.get("b") not in ids: errs.append(f"{cid}: two_views {vid} refs a missing item"); continue
        if ev_role(c, v["a"]) == ev_role(c, v["b"]): errs.append(f"{cid}: two_views {vid} sides both reach {ev_role(c, v['a'])} (each side must reach a different role)")
        if v.get("true") not in ("a", "b"): errs.append(f"{cid}: two_views {vid} true must be 'a' or 'b'")
        for k in ("a", "b"):
            if not reachable(v[k]): errs.append(f"{cid}: two_views {vid} side {v[k]} can never be seen")
        ex = v.get("explains")
        if ex in (v["a"], v["b"]) or not reachable(ex): errs.append(f"{cid}: two_views {vid} explaining item {ex} must be a third item that exists and can be reached")
    # P15-05: unreliable witnesses. A visible Field witness statement with a reliability tell (a hidden Field item)
    # that the interview with them uncovers; the witness is the wrong side of a two_views pair.
    wt = c.get("witness_tells", [])
    if len(wt) < 1: errs.append(f"{cid}: needs at least 1 witness_tells entry")
    for w in wt:
        we = next((e for e in c["evidence"] if e["id"] == w.get("witness")), None)
        if we is None or we.get("hidden") or (we["role"], we["tool"]) != ("field", "witness_statements"): errs.append(f"{cid}: witness_tells witness {w.get('witness')} must be a visible Field witness statement"); continue
        te = next((e for e in c["evidence"] if e["id"] == w.get("tell")), None)
        if te is None or not te.get("hidden") or te["role"] != "field": errs.append(f"{cid}: witness_tells tell {w.get('tell')} must be a hidden Field item")
        wj = jb.get(w.get("job"), {})
        if (wj.get("kind"), wj.get("witness"), wj.get("unlocks")) != ("witness", w["witness"], w.get("tell")): errs.append(f"{cid}: witness_tells job {w.get('job')} must be the interview with {w['witness']} and unlock {w.get('tell')}")
        if not w.get("kind") or not w.get("note"): errs.append(f"{cid}: witness_tells {w['witness']} needs kind + note")
        if not any(v.get(v.get("true") == "a" and "b" or "a") == w["witness"] and v.get("explains") == w.get("tell") for v in tv):
            errs.append(f"{cid}: witness {w['witness']} must be the wrong side of a two_views pair explained by its tell")
    # P15-02: who can double-check an item marked Doubtful (falls back to the item's own role and tool).
    vfy = c.get("verifies", {})
    for eid, v in vfy.items():
        if eid not in ids: errs.append(f"{cid}: verifies names missing item {eid}")
        if v.get("role") not in TOOLS or v.get("tool") not in TOOLS[v["role"]]: errs.append(f"{cid}: verifies {eid} needs a role and one of its tools")
        if not v.get("text") or len(v["text"]) > 80: errs.append(f"{cid}: verifies {eid} text must be 1-80 chars")
    for v in tv:
        for k in ("a", "b"):
            if v.get(k) in ids and v[k] not in vfy: errs.append(f"{cid}: two_views {v.get('id')} side {v[k]} needs a verifies entry")
    check_reliability(c, cid, hidden, unlocked_by)
    check_tier(c, cid, hidden, unlocked_by)
    check_nobody_knows(c, cid)
    if f is None: continue  # a dealt variant: checked, no sheet
    # write sheets
    sus = {x["id"]:x for x in c["suspects"]}; ev = {e["id"]:e for e in c["evidence"]}
    L = [f"# Case {c['number']}: {c['title']}", "",
         f"**Category:** {c.get('category', '?').replace('_', ' ')} · **Type:** {c['type']} · **Difficulty:** {'★'*c['difficulty']}{'☆'*(len(TIERS)-c['difficulty'])} ({TIERS[c['difficulty']-1]['letter']}, {TIERS[c['difficulty']-1]['name'].lower()}) · **Est.:** {c['est_minutes']} min · **Timer:** {c['timer_seconds']//60}:{c['timer_seconds']%60:02d} · **Special:** {c['special_condition']} · **Unlock:** {c['unlock_reputation']} rep", "",
         "## Briefing (everyone sees this)", "", c["briefing"]["summary"], "",
         f"- **Victim:** {c['briefing']['victim']}", f"- **Location:** {c['briefing']['location']}", f"- **Time window:** {c['briefing']['time_window']}", "",
         "### Suspects (free pre-printed mugshots)", "", "| | Name | Occupation | ID | Look |", "|---|---|---|---|---|"]
    for x in c["suspects"]: L.append(f"| {x['id']} | {x['name']} | {x['occupation']} | {x['id_tag']} | {x['look']} |")
    import random
    rng = random.Random(cid)  # deterministic shuffle so the answer isn't always first
    ws, hs, ys = [x["name"] for x in c["suspects"]], [x["label"] for x in c["methods"]], [x["label"] for x in c["motives"]]
    for lst in (ws, hs, ys): rng.shuffle(lst)
    L += ["", "### Accusation options (each column is a separate pick; order is shuffled)", "", "| Who | How | Why |", "|---|---|---|"]
    for i in range(3): L.append(f"| {ws[i]} | {hs[i]} | {ys[i]} |")
    for r, rn in ROLES.items():
        L += ["", f"## {rn} (private)", ""]
        for t in TOOLS[r]:
            items = [e for e in c["evidence"] if e["role"]==r and e["tool"]==t]
            if not items: continue
            L.append(f"**{TN[t]}**"); L.append("")
            for e in items:
                ts = f" · {e['timestamp']}" if e.get("timestamp") else ""
                extra = f" · lab result arrives after {e['delay_s']}s" if e.get("delay_s") else ""
                hid = f" · *hidden until unlocked by {', '.join(unlocked_by.get(e['id'], ['?']))}*" if e.get("hidden") else ""
                L.append(f"- **[{e['id']}] {e['title']}**{ts}{extra}{hid}  ")
                L.append("  " + e["body"].replace("\n","  \n  "))
                if e.get("leads_from"): L.append("  *Leads once packed: " + "; ".join(q["text"] + f" ({q.get('dig') or q['job']})" if "ask" not in q else f"ask the {ROLES[q['ask']]} about {sus[q['who']]['name']}" for q in e["leads_from"]) + "*")
                if e.get("matches"): L.append(f"  *Print Compare answer (shown to Forensic only after they pick): matches {sus[e['matches']]['name']}.*")
            L.append("")
        if r=="lead": L += ["**Theory Cards** and **Accusation Form** are tools, not evidence.", ""]
        mine = [g for g in digs if g["role"]==r]
        if mine:
            L += ["**Minigames** (one pick at a time; ✔ unlocks hidden evidence)", ""]
            for g in mine:
                req = f" · opens after {g['requires']} is solved" if g.get("requires") else ""
                if g.get("after_inconclusive"): req = f" · opens when {g['after_inconclusive']} comes back inconclusive"
                for h in chains:
                    if h["to"]["dig"] == g["id"]: req = f" · opens when {ROLES[h['from']['role']]} pins {h['from']['item']}"
                L.append(f"- **[{g['id']}] {g['title']}** ({g['action']}, {TN[g['tool']]}){req}  ")
                if g.get("prompt"): L.append(f"  _{g['prompt']}_  ")
                if g.get("stops"): L.append("  Sightings in order: " + " → ".join(g["stops"][i]["label"] for i in g["order"]) + "  ")
                for x in g.get("clues", []): L.append(f"  {x['big']} ({x['fact']})  ")
                if g.get("needs"): L.append("  Decided by: " + "; ".join(f"{n['eid']} \"{n['text']}\" ({ROLES[ev[n['eid']]['role']]})" for n in g["needs"]) + "  ")
                for o in g["options"]:
                    if o.get("next"): mark = " ✔ → next hop"
                    elif o.get("inconclusive"): mark = f" → inconclusive, {o['inconclusive']}"
                    elif o.get("unlocks"): mark = f" ✔ → {o['unlocks']}" + (f" after {o['delay_s']}s" if o.get("delay_s") else "")
                    else: mark = f" (locks {o['retry_s']}s)" if o.get("retry_s") else ""
                    shown = " · ".join(str(o[k]) for k in ("card", "cam", "copy") if k in o)
                    L.append(f"  - {o['label']}{mark}{' [' + shown + ']' if shown else ''}: \"{o['reply']}\"  ")
            L.append("")
        for j in c.get("jobs", []):  # P25
            if j["role"] != r: continue
            where = "exam table in the Forensics Lab" if j["kind"] == "exam" else TN[j["tool"]]
            L.append(f"- **[{j['id']}] {j['title']}** ({j['kind']}, {where}) → {j['unlocks']} ({ev[j['unlocks']]['title']})  ")
            for sp in j["steps"]:
                if sp["type"] == "phone": L.append("  - Phone a witness (mini game), then 3 questions. Needs 2 good ones and the last one. SURE with all 3 good and nobody hung up on  ")
                elif sp["type"] == "fits": L.append(f"  - {sp['prompt']} What fits the description? (mini game) finds **{sp['done']}**: {', '.join(sp['wanted'])}  ")
                elif sp["type"] == "tape": L.append("  - Search the scene (mini game) finds " + "; ".join(f"{x['place']}: {x['label']} (\"{x['reply']}\")" for x in sp["spots"]) + "  ")
                elif sp["type"] == "photo": L.append("  - Photograph it dead centre (a sloppy shot is INCONCLUSIVE; take another)  ")
                elif sp["type"] == "ripped": L.append(f"  - {sp['prompt']} Put it back together (mini game)  ")
                elif sp["type"] == "still": L.append(f"  - Tape {sp['window'][0]}-{sp['window'][1]}, {sp['feed']['place']}: capture between {sp['moment'][0]} and {sp['moment'][1]}  ")
                else: L.append(f"  - {sp.get('place', sp.get('prompt', 'Ask:'))} " + " / ".join((f"**{o['label']}** ✔" if i == sp["answer"] else o["label"]) + f" (\"{o.get('reply') or o['replies'][1]}\")" for i, o in enumerate(sp["options"])) + "  ")
            L.append("")
    iv = c.get("interrogation")
    if iv:
        L += ["## Interrogation Room (Field interviews 1 of 3 suspects; the Lead behind the glass sees their nerves)", "",
              "Ask the sore question the way the chart in the manual says: once in 2 rounds (easy) or twice in 3 (tricky, brutal) and they crack. "
              "In brutal drawers they want a lawyer after 2 mistakes.", ""]
        for sid, sc in iv["suspects"].items():
            L.append(f"**{sus[sid]['name']}** · cracks → {sc['crack']} ({ev[sc['crack']]['title']}): \"{sc['crack_line']}\"  ")
            for i, r in enumerate(sc["rounds"]):
                L.append(f"- Round {i+1}: sore = \"{iv['questions'][i][r['sore']]}\" · why: _{r['tell']}_  ")
                L.append(f"  lie: \"{r['lie']}\" · calm: \"{r['calm']}\"  ")
            L.append("")
    lab = c.get("forensics_lab")
    if lab:
        m, u, r = lab["microscope"], lab["uv"], lab["reagents"]
        L += ["## Forensics Lab (Forensic runs one sample per case; wrong pick locks 10 s, wrong reagent order foams over for 20 s)", "",
              f"**Sample:** {lab['sample']} · unlocks → {lab['unlocks']} ({ev[lab['unlocks']]['title']}) · monitor: Match 87.4% · {lab['readout']}  ",
              f"1. Microscope: _{m['prompt']}_ " + " / ".join(("**%s** ✔" % o) if i == m["answer"] else o for i, o in enumerate(m["options"])) + "  ",
              f"2. UV sweep: _{u['prompt']}_ " + " / ".join(("**%s** ✔" % sp["label"]) if i == u["answer"] else sp["label"] for i, sp in enumerate(u["spots"])) + "  ",
              f"3. Reagents: _{r['prompt']}_ Order: " + " → ".join(r["options"][i] for i in r["order"]), ""]
    cc = c.get("cctv")
    if cc:
        a = cc["answer"]
        L += ["## CCTV Room (Intel scrubs 3 feeds, marks the frame, names who is in two places; wrong guess locks 10 s)", "",
              f"**Window:** {cc['window'][0]} to {cc['window'][1]} · marks: " + " / ".join(("**%s** ✔" % m) if i == a["mark"] else m for i, m in enumerate(cc["marks"]))
              + f" · in two places: **{sus[a['who']]['name']}** · unlocks → {cc['unlocks']} ({ev[cc['unlocks']]['title']})  "]
        for fd in cc["feeds"]:
            L.append(f"- {fd['cam']} {fd['place']} ({fd['scene']}): " + "; ".join(f"{cc['cast'][t['who']]['look']} {t['from']}-{t['to']}" for t in fd["tracks"]) + "  ")
        lk = cc["locker"]
        L += [f"- Evidence locker: code **{lk['code']}**, printed on {lk['clue']} ({ev[lk['clue']]['title']}, {ROLES[ev[lk['clue']]['role']]}) · unlocks → {lk['unlocks']} ({ev[lk['unlocks']]['title']})", ""]
    ar = c.get("archive")
    if ar:
        shelf = ["bottom (Jan to Apr)", "middle (May to Aug)", "top (Sep to Dec, needs the ladder)"][archive_shelf(ar["date"])]
        L += ["## Records Archive (any role cranks open an aisle, picks a shelf, then a box; wrong box locks 3 s, 1 in 3 wrong boxes is a misfiled gag)", "",
              f"**Clue:** {ar['clue']} ({ev[ar['clue']]['title']}, {ROLES[ev[ar['clue']]['role']]}) · aisle **{ar['aisle'].title()}** · filed {ar['date']} → shelf **{shelf}** · boxes: "
              + " / ".join(("**%s** ✔" % b) if b == ar["box"] else b for b in ar["boxes"]) + f" · unlocks → {ar['unlocks']} ({ev[ar['unlocks']]['title']})", ""]
    L += ["## Phone tip-offs (whoever answers hears one)", ""] + [f"- \"{t}\"" for t in c["phone_tips"]]
    L += ["", "---", "", "## GM answer key (do not show players)", "",
          f"**Solution:** {sus[s['who']]['name']} · {next(m['label'] for m in c['methods'] if m['id']==s['how'])} · {next(m['label'] for m in c['motives'] if m['id']==s['why'])}", "", s["explanation"], "",
          "**Contradictions** (nobody is told: the team says so with red twine)", "", "| Items | Kind | Note |", "|---|---|---|"]
    for p in c["contradictions"]: L.append(f"| {p['a']} ↔ {p['b']} | {p['kind']} | {p['note']} |")
    L += ["", "**Same Event, Two Views (host only; strung together they flag ?!)**", ""]
    for v in c.get("two_views", []):
        right = v[v["true"]]; wrong = v["b" if v["true"] == "a" else "a"]
        L.append(f"- **{v['id']}: {v['event']}** {wrong} ({ev[wrong]['title']}, {ROLES[ev[wrong]['role']]}) vs {right} ({ev[right]['title']}, {ROLES[ev[right]['role']]}): **{right} is right**, explained by {v['explains']} ({ev[v['explains']]['title']}). {v['note']}")
    L += ["", "**Unreliable witnesses**", ""] + [f"- {w['witness']} ({ev[w['witness']]['title']}): tell {w['tell']} via {w['job']} ({w['kind']}). {w['note']}" for w in c.get("witness_tells", [])]
    L += ["", "**Doubtful mark → verification lead**", ""] + [f"- {k} ({ev[k]['title']}) → {ROLES[v['role']]}: {v['text']}" for k, v in c.get("verifies", {}).items()]
    rel = c["reliability"]
    L += ["", "**Not true** (P27-03: what belongs in the NOT TRUE corner of the board, 5 points each up to 10)", ""]
    L += [f"- {u['item']} ({ev[u['item']]['title']}, {ROLES[ev[u['item']]['role']]}), {u['kind']}: {u['truth']}. Shown by {u['by']} ({ev[u['by']]['title']})" for u in rel["untrue"]]
    if rel["half"]: L.append("- Half true, so no points either way: " + "; ".join(f"{i} ({ev[i]['title']})" for i in rel["half"]))
    fr = c.get("frame")
    if fr:
        lab_of = lambda pool, i: next(x.get("name") or x["label"] for x in c[pool] if x["id"] == i)
        L += ["", "**The frame** (P32-03: the answer everything points at on the first minute, and it is wrong)", "",
              f"- {lab_of('suspects', fr['who'])} · {lab_of('methods', fr['how'])} · {lab_of('motives', fr['why'])}. Built from " + ", ".join(f"{i} ({ev[i]['title']})" for i in fr["items"]),
              "- Taken apart by " + ", ".join(f"{i} ({ev[i]['title']}, {ROLES[ev[i]['role']]})" for i in fr["cleared_by"]) + f". {fr['note']}"]
    L += ["", "**Key links (score bonus)**", ""] + [f"- **{p.get('answers', '?').upper()}:** {p['a']} ({ev[p['a']]['title']}, {ROLES[ev[p['a']]['role']]}) —{p['type']}→ {p['b']} ({ev[p['b']]['title']}, {ROLES[ev[p['b']]['role']]})" for p in c["key_links"]]
    if base.get("endings"): L += case_proof.sheet(base)
    L += ["", "**Designed handoffs (information that only makes sense when two roles talk)**", ""] + [f"- {ROLES[h['from']]} → {ROLES[h['to']]}: {h['clue']}" for h in c["handoffs"]]
    v = base.get("vary", {})
    L += ["", "**Evidence chains** (pinning the first item opens the task; the other department sees only the kind of task until then)", ""]
    L += [f"- {ROLES[h['from']['role']]} pins {h['from']['item']} ({ev[h['from']['item']]['title']}) → {ROLES[h['to']['role']]} gets {h['to']['dig']} ({dg[h['to']['dig']]['title']}) → {h['result']} · {h['kind']}, waiting card: \"{h['ask']}\"" for h in chains]
    L += ["", "**Every replay is dealt again** (P20-03): locker code, Archive box, CCTV decoys, suspect order and minigame options, plus:", ""]
    L += [f"- False witness, 1 of {len(v.get('herrings', [])) + 1}: {ev[c['witness_tells'][0]['witness']]['title'].replace('Witness: ', '')}; " + "; ".join(h["witness"]["title"].replace("Witness: ", "") + f" (\"{h['tell']['pin']['big']}\")" for h in v.get("herrings", []))]
    L += [f"- \"{d['find']}\" becomes one of: {', '.join(d['pool'])}" for d in v.get("details", [])]
    open(os.path.join(out, os.path.basename(f).replace(".json",".md")),"w").write("\n".join(L)+"\n")
# a problem in many deals of one case is one problem
seen = {}
for e in errs:
    k = re.sub(r" \(seed (\d+)\)", "", e)
    seen.setdefault(k, []).extend(re.findall(r" \(seed (\d+)\)", e))
for k, seeds in seen.items(): print(k + (f"   [{len(seeds)} of {SWEEP} deals, first seed {seeds[0]}]" if seeds else ""))
if not errs: print(f"ALL CASES VALID (each one as written and dealt {SWEEP} ways)")
sys.exit(1 if errs else 0)
