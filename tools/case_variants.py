"""P20-03: the Python twin of src/case/case_variation.gd. Same seed in, same case out.
Change both together; tools/check_variants.py compares them. The validator uses this to sweep 50 seeds per case."""
import copy
import case_endings

ROLES = ["lead", "forensic", "intel", "field"]
DECOY_GAP_MIN = 6
FIXED_ORDER = ("lift", "death_window")


class Roll:
    def __init__(self, seed):
        self.state = seed & 0x7fffffff
        for _ in range(3): self.pick(2)

    def pick(self, n):
        self.state = (self.state * 1103515245 + 12345) & 0x7fffffff
        return (self.state >> 8) % n

    def order(self, n):
        a = list(range(n))
        for i in range(n - 1, 0, -1):
            j = self.pick(i + 1)
            a[i], a[j] = a[j], a[i]
        return a


def mins(t): return int(t[:2]) * 60 + int(t[3:])
def clock(m): return "%02d:%02d" % (m // 60 % 24, m % 60)
def dealt(lst, order): return [lst[i] for i in order]


def swap(x, find, put):
    if isinstance(x, str): return x.replace(find, put)
    if isinstance(x, list): return [swap(y, find, put) for y in x]
    if isinstance(x, dict): return {k: swap(v, find, put) for k, v in x.items()}
    return x


def herring(c, h):
    h = copy.deepcopy(h); w = c["witness_tells"][0]
    for e in c["evidence"]:
        if e["id"] == w["witness"]: e.update(h["witness"])
        elif e["id"] == w["tell"]: e.update(h["tell"])
    for j in c["jobs"]:  # P26: they are one of the Field department's interviews
        if j["id"] == w["job"]:
            say, ask = j["steps"][0], j["steps"][-1]
            j["title"], say["prompt"] = h["interview"]["title"], h["interview"]["prompt"]
            ask["answer"] = [bool(o.get("tells")) for o in h["interview"]["options"]].index(True)
            ask["options"] = [{"label": o["label"], "reply": o["reply"]} for o in h["interview"]["options"]]
    for v in c["two_views"]:
        if v["explains"] == w["tell"]: v.update(h["view"])
    c["verifies"][w["witness"]]["text"] = h["verify"]
    w["kind"], w["note"] = h["kind"], h["note"]
    for u in c["reliability"]["untrue"]:  # P27-03
        if u["item"] == w["witness"]: u["truth"] = h["truth"]


def decoy_ok(cc, t):
    seen = set()
    for fd in cc["feeds"]:
        here = {tr["who"] for tr in fd["tracks"] if mins(tr["from"]) <= t <= mins(tr["to"])}
        if here & seen: return False
        seen |= here
    return len(seen) >= 2


def apply(base, seed, ending=None):
    """`ending`: for the validator, to look at one culprit without waiting for a seed that picks them."""
    c = copy.deepcopy(base)
    vary = c.pop("vary", {})
    c["variant"] = {"seed": seed, "herring": 0}
    if c.get("condition") == "muted": c["muted_role"] = "field"
    if seed == 0:
        for k in ("endings", "shared", "tasks"): c.pop(k, None)
        return c
    if base.get("endings"): c = case_endings.compose(c, base["endings"][case_endings.pick(base, seed) if ending is None else ending])  # P34-05
    r = Roll(seed)
    pool = vary.get("herrings", [])
    h = r.pick(len(pool) + 1)
    c["variant"]["herring"] = h
    if h > 0: herring(c, pool[h - 1])
    for d in vary.get("details", []):
        c = swap(c, d["find"], d["pool"][r.pick(len(d["pool"]))])
    # locker code
    lk = c["cctv"]["locker"]
    code = str(100 + r.pick(900))
    c["evidence"] = [swap(e, lk["code"], code) if e["id"] == lk["clue"] else e for e in c["evidence"]]
    lk["code"] = code
    # Archive box
    old = c["archive"]["box"]; prefix = old.split("-")[0]; nums = []
    while len(nums) < 3:
        n = 2 + r.pick(97)
        if n not in nums: nums.append(n)
    c = swap(c, old, "%s-%02d" % (prefix, nums[0]))
    c["archive"]["boxes"] = ["%s-%02d" % (prefix, n) for n in sorted(nums)]
    # CCTV decoys
    cc = c["cctv"]; real = mins(cc["marks"][cc["answer"]["mark"]]); times = [real]
    while len(times) < 3:
        free = [t for t in range(mins(cc["window"][0]) + 2, mins(cc["window"][1]) - 1)
                if all(abs(o - t) >= DECOY_GAP_MIN for o in times) and decoy_ok(cc, t)]
        if not free: break
        times.append(free[r.pick(len(free))])
    if len(times) == 3:
        times.sort()
        cc["marks"] = [clock(t) for t in times]
        cc["answer"]["mark"] = times.index(real)
    cc["feeds"] = dealt(cc["feeds"], r.order(3))
    # minigame options
    for g in c["digs"]:
        if g["action"] in FIXED_ORDER: continue
        g["options"] = dealt(g["options"], r.order(len(g["options"])))
        if "stops" in g:
            o = r.order(3)
            g["stops"] = dealt(g["stops"], o)
            g["order"] = [o.index(i) for i in g["order"]]
    # Forensics Lab trays
    lab = c["forensics_lab"]
    o = r.order(3); m = lab["microscope"]; m["options"] = dealt(m["options"], o); m["answer"] = o.index(m["answer"])
    o = r.order(3); u = lab["uv"]; u["spots"] = dealt(u["spots"], o); u["answer"] = o.index(u["answer"])
    o = r.order(3); x = lab["reagents"]; x["options"] = dealt(x["options"], o); x["order"] = [o.index(i) for i in x["order"]]
    c["suspects"] = dealt(c["suspects"], r.order(len(c["suspects"])))
    if "muted_role" in c: c["muted_role"] = ROLES[r.pick(4)]
    # P25: lab and records jobs. Last, so a seed still deals the rest of the case the way it did before
    for j in c.get("jobs", []):
        for s in j["steps"]:
            if "options" in s: o = r.order(3); s["options"] = dealt(s["options"], o); s["answer"] = o.index(s["answer"])
    return c
