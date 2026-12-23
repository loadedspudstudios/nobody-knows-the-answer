"""P32-06: a rough guess at how often a team of four solves each case, drawer by drawer.

Usage: python3 tools/case_odds.py [data/cases] [--teams 4000]

This is a MODEL, not a measurement. It plays each case thousands of times with made-up teams and the real numbers from
the files: timer, sheets of paper, waits, interruptions, which key links have an end that must be earned, how many
items are untrue, and the drawer E and F frame (the obvious answer that is wrong). How quick and how sharp people are
is a guess (the constants below), set so that drawers A to F land near their solve_target. So use it to compare cases
and to spot one that sits in the wrong drawer. For the truth, play and run tools/busy_report.py: it prints the real
win rate per drawer from the playtest log, and that is what solve_target should be judged against.

It assumes a first visit. A team that has seen a case's answer solves it every time, which is why lost cases in the
last two drawers don't print theirs.
"""
import argparse, glob, json, os, random

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ROLES = ("lead", "forensic", "intel", "field")
# --- guesses about people -------------------------------------------------------------------------------------------
READ_S = 20.0        # to read one item properly
TALK_S = 200.0       # of the case goes on talking, pinning and voting
DIG_S, JOB_S, ROOM_S = 55.0, 80.0, 130.0  # hands-on time for one minigame, one job, one room
WAIT_S = 30.0        # typical lab or warrant wait before the drawer's multiplier
GAP_S = 75.0         # between interruptions, for the whole team
LOST_S = 28.0        # what one interruption costs the person it lands on
SEE_LINK = (0.65, 0.45)    # chance to join a key link that is all on the table: lowest skill, plus this much at the top
HALF_LINK = 0.40     # chance the answer is right anyway with only part of the link
NOISE = 0.05         # each untrue item above three takes this off
THROUGH = (0.10, 0.45)  # chance that one earned item shows somebody that the obvious answer is wrong
FOOLED = 0.05        # chance to be right on a question where the frame is wrong and nobody saw through it
FRAMED_RIGHT = 0.80  # and where the frame happens to be right
STRUCK = 0.60        # of the wrong guesses that turn right once the form has one wrong answer crossed off
SURE = 0.96          # chance to be right with the link on the board


def load(folder):
    tiers = json.load(open(os.path.join(ROOT, "data", "case_tiers.json"), encoding="utf-8"))
    cases = [json.load(open(f, encoding="utf-8")) for f in sorted(glob.glob(os.path.join(folder, "case_*.json")))]
    return tiers, cases


def earners(c):
    """hidden item -> (role, seconds of hands-on work, does it make you wait)"""
    out = {}
    role_of = {e["id"]: e["role"] for e in c["evidence"]}
    for g in c["digs"]:
        for o in g["options"]:
            if o.get("unlocks"): out.setdefault(o["unlocks"], (role_of[o["unlocks"]], DIG_S, bool(o.get("delay_s"))))
    for j in c["jobs"]: out[j["unlocks"]] = (j["role"], JOB_S, False)
    for s in c["interrogation"]["suspects"].values():
        if s.get("unlocks"): out[s["unlocks"]] = (role_of[s["unlocks"]], ROOM_S, False)
    for room in ("forensics_lab", "cctv", "archive"):
        for u in (c[room].get("unlocks"), c[room].get("locker", {}).get("unlocks")):
            if u: out[u] = (role_of[u], ROOM_S, False)
    for e in c["evidence"]:  # whatever is left comes from a room or a visitor
        if e.get("hidden") and not e.get("inconclusive"): out.setdefault(e["id"], (e["role"], ROOM_S, False))
    return out


def play(c, t, how, rnd):
    skill = rnd.betavariate(2.5, 2.5)
    seconds = c["timer_seconds"] - TALK_S
    gap = GAP_S * t["gap"] * (1.5 if t["mercy"] and skill < 0.4 else 1.0)
    lost = seconds / gap / 4 * LOST_S
    pace = 0.65 + 0.7 * skill
    seen = {e["id"] for e in c["evidence"] if not e.get("hidden")}
    for r in ROLES:
        left = (seconds - lost) * pace - READ_S * sum(1 for e in c["evidence"] if e["role"] == r and not e.get("hidden"))
        todo = [i for i, h in how.items() if h[0] == r]
        rnd.shuffle(todo)
        for i in todo:
            left -= how[i][1] * rnd.uniform(0.7, 1.6) + (WAIT_S * t["wait"] * 0.5 if how[i][2] else 0.0)
            if left < 0: break
            seen.add(i)
    role_of = {e["id"]: e["role"] for e in c["evidence"]}
    held = {r: sum(1 for i in seen if role_of[i] == r) for r in ROLES}

    def shared(i):  # a sheet of paper is the sure way to show somebody; saying it out loud works for sharper teams
        return i in seen and rnd.random() < min(1.0, t["paper"] / (0.75 * held[role_of[i]]) + 0.55 * skill)

    fr = c.get("frame")
    through = fr is not None and any(i in seen and rnd.random() < THROUGH[0] + THROUGH[1] * skill for i in fr["cleared_by"])
    noise = 1.0 - NOISE * max(0, len(c["reliability"]["untrue"]) - 3)
    for q in ("who", "how", "why"):
        ends = [[shared(k["a"]), shared(k["b"])] for k in c["key_links"] if k["answers"] == q]
        if any(all(e) for e in ends) and rnd.random() < (SEE_LINK[0] + SEE_LINK[1] * skill) * noise: p = SURE
        elif fr is None or through: p = (HALF_LINK + 0.3 * (skill - 0.5) + (0.12 if any(any(e) for e in ends) else -0.1)) * noise
        else: p = FRAMED_RIGHT if fr[q] == c["solution"][q] else FOOLED
        if q in t["strike"] and p < SURE: p += (1.0 - p) * STRUCK
        if rnd.random() > p: return False
    return True


def main():
    p = argparse.ArgumentParser()
    p.add_argument("folder", nargs="?", default=os.path.join(ROOT, "data", "cases"))
    p.add_argument("--teams", type=int, default=4000)
    a = p.parse_args()
    tiers, cases = load(a.folder)
    print("A model with guessed constants, not a measurement. See the top of this file.\n")
    print(f"{'drawer':<14}{'case':<36}{'solved':>8}{'target':>8}")
    for t in tiers:
        got = []
        for c in [c for c in cases if c["difficulty"] == t["tier"]]:
            rnd = random.Random(c["id"]); how = earners(c)
            got.append(100.0 * sum(play(c, t, how, rnd) for _ in range(a.teams)) / a.teams)
            print(f"{'':<14}{c['number'] + ' ' + c['title']:<36}{got[-1]:>7.0f}%")
        if got: print(f"{t['letter'] + ' ' + t['name']:<50}{sum(got) / len(got):>7.0f}%{t['solve_target']:>7}%\n")


if __name__ == "__main__":
    main()
