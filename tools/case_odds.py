"""P32-06, refit in P33-21: a rough guess at how often a team solves each case, drawer by drawer.

Usage: python3 tools/case_odds.py [data/cases] [--teams 3000] [--players 4]

This is a MODEL, not a measurement. It deals each case dozens of times with the real dealer (tools/case_dealer.py) and
plays it with made-up teams and the real numbers from the files: timer, tasks per player and their level, clues that came
with the case, sheets of paper, slots on the board, waits, interruptions, how many items are untrue, and the drawer E and F
frame (the obvious answer that is wrong). A mini game needs the Lead and the manual for part of the time, and there is
only one Lead, so teammates queue for them. A wrong answer deals the table again and makes the clock run faster. How quick
and how sharp people are is a guess (the constants below), set so that drawers A to F land near their solve_target with
four players. So use it to compare cases and to spot one that sits in the wrong drawer. For the truth, play and run
tools/busy_report.py: it prints the real win rate per drawer from the playtest log, and that is what solve_target should
be judged against.

P34-13: a case with several culprits is dealt with all of them, and needs every clue of its proof. A step can be one clue.

It assumes a first visit. A team that has seen a case's answer solves it every time, which is why lost cases in the
last two drawers don't print theirs.
"""
import argparse, glob, heapq, json, os, random
import case_dealer, case_variants

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# --- guesses about people -------------------------------------------------------------------------------------------
READ_S = 20.0        # to read one item properly
TALK_S = 200.0       # of the case goes on talking, pinning and voting
GAME_S = (45.0, 60.0, 75.0)  # hands-on time for one mini game on Easy, Tricky and Brutal
SOLO_S = 40.0        # a dig nobody needs the manual for
TALK_JOB_S = 45.0    # the ordinary steps of a job, on top of its mini games
WITH_LEAD = 0.45     # how much of a mini game needs the Lead's voice
SLIP = (0.30, 0.25)  # chance of a wrong answer: at the lowest skill on Easy, plus this much on Brutal; the sharpest never slip
WAIT_S = 30.0        # typical lab or warrant wait before the drawer's multiplier
GAP_S = 75.0         # between interruptions, for the whole team
LOST_S = 28.0        # what one interruption costs the person it lands on
SEE_LINK = (0.80, 0.45)    # chance to join a key link that is all on the table: lowest skill, plus this much at the top
HALF_LINK = 0.35     # chance the answer is right anyway with only part of the link
NOISE = 0.055        # each untrue item above three takes this off
THROUGH = (0.05, 0.25)  # chance that one earned item shows somebody that the obvious answer is wrong
FOOLED = 0.05        # chance to be right on a question where the frame is wrong and nobody saw through it
FRAMED_RIGHT = 0.80  # and where the frame happens to be right
STRUCK = 0.68        # of the wrong guesses that turn right once the form has one wrong answer crossed off
SURE = 0.98          # chance to be right with the link on the board
DEALS = 30           # different deals of each case


def load(folder):
    tiers = json.load(open(os.path.join(ROOT, "data", "case_tiers.json"), encoding="utf-8"))
    cases = [json.load(open(f, encoding="utf-8")) for f in sorted(glob.glob(os.path.join(folder, "case_*.json")))]
    return tiers, cases


def sets(c, t):
    """What each player was dealt: [(gives, mini games, solo digs, ordinary job, does it make you wait)] per player."""
    tasks = case_dealer.tasks_of(c)
    digs, jobs = {g["id"]: g for g in c["digs"]}, {j["id"]: j for j in c["jobs"]}
    out = []
    for ids in c["dealt"]:
        mine = []
        for i in ids:
            games = solo = 0
            for part in tasks[i]["parts"]:
                if part in digs:
                    if digs[part].get("after_inconclusive"): games += 0.5  # the second try, now and then
                    elif digs[part]["action"] in case_dealer.SOLO: solo += 1
                    else: games += 1
            if i in jobs: games += sum(s["type"] in case_dealer.GAMES_IN_JOB for s in jobs[i]["steps"])
            wait = i in digs and any(o.get("delay_s") for o in digs[i]["options"])
            mine.append((tasks[i]["gives"], games, solo, i in jobs, wait))
        out.append(mine)
    return out


def play(c, t, dealt, rnd):
    skill = rnd.betavariate(2.5, 2.5)
    n = len(dealt)
    seconds = c["timer_seconds"] - TALK_S
    gap = GAP_S * t["gap"] * (1.5 if t["mercy"] and skill < 0.4 else 1.0)
    slow = 1.0 / ((0.65 + 0.7 * skill) * max(0.4, 1.0 - LOST_S / gap / n))
    level = sum(t["mini"]) / 2
    slip = (SLIP[0] + SLIP[1] * level) * (1.0 - skill)
    game_s = GAME_S[round(level * 2)] * slow
    slots = case_dealer.SLOTS[n]
    owner = {r: i for i, s in enumerate(slots) for r in s}
    seen = {e["id"] for e in c["evidence"] if not e.get("hidden")}
    todo = [rnd.sample(d, len(d)) for d in dealt]
    ready = [(READ_S * slow * sum(1 for e in c["evidence"] if owner[e["role"]] == i and not e.get("hidden") and not e.get("handed")), i) for i in range(n)]
    heapq.heapify(ready)
    lead_free, strikes = 0.0, 0
    while ready:  # whoever is free first takes the next task of their set
        at, who = heapq.heappop(ready)
        if at > seconds or not todo[who]: continue
        gives, games, solo, job, wait = todo[who].pop()
        at += solo * SOLO_S * slow * rnd.uniform(0.7, 1.6) + (TALK_JOB_S * slow if job else 0.0) + (WAIT_S * t["wait"] * 0.5 if wait else 0.0)
        while games > 0:
            long = min(games, 1.0) * game_s * rnd.uniform(0.7, 1.6)
            at = max(at, lead_free)
            lead_free = at + long * WITH_LEAD
            at += long
            if rnd.random() < slip:
                if strikes < 3:  # the clock runs a tenth faster for each strike
                    strikes += 1
                    seconds = at + (seconds - at) * (1.0 + 0.1 * (strikes - 1)) / (1.0 + 0.1 * strikes)
            else: games -= 1
        if at <= seconds and gives: seen.add(gives)
        heapq.heappush(ready, (at, who))
    role_of = {e["id"]: e["role"] for e in c["evidence"]}
    held = [sum(1 for i in seen if owner[role_of[i]] == p) for p in range(n)]

    def shared(i):  # a sheet of paper is the sure way to show somebody; saying it out loud works for sharper teams
        if i in c.get("hung", []): return True  # P34-13: it hangs on the board already
        return i in seen and rnd.random() < min(1.0, t["paper"] * len(slots[owner[role_of[i]]]) / (0.75 * held[owner[role_of[i]]]) + 0.55 * skill)

    fr = c.get("frame")
    through = fr is not None and any(i in seen and rnd.random() < THROUGH[0] + THROUGH[1] * skill for i in fr["cleared_by"])
    noise = 1.0 - NOISE * max(0, len(c["reliability"]["untrue"]) - 3)
    for q in ("who", "how", "why"):
        ends = [[shared(k[x]) for x in ("a", "b") if k[x]] for k in c["key_links"] if k["answers"] == q]
        if any(all(e) for e in ends) and rnd.random() < (SEE_LINK[0] + SEE_LINK[1] * skill) * noise: p = SURE
        elif fr is None or through: p = (HALF_LINK + 0.3 * (skill - 0.5) + (0.12 if any(any(e) for e in ends) else -0.1)) * noise
        else: p = FRAMED_RIGHT if fr[q] == c["solution"][q] else FOOLED
        if q in t["strike"] and p < SURE: p += (1.0 - p) * STRUCK
        if rnd.random() > p: return False
    return True


def main():
    p = argparse.ArgumentParser()
    p.add_argument("folder", nargs="?", default=os.path.join(ROOT, "data", "cases"))
    p.add_argument("--teams", type=int, default=3000)
    p.add_argument("--players", type=int, default=4, choices=(2, 3, 4))
    a = p.parse_args()
    tiers, cases = load(a.folder)
    print(f"A model with guessed constants for {a.players} players, not a measurement. See the top of this file.\n")
    print(f"{'drawer':<14}{'case':<36}{'solved':>8}{'target':>8}")
    for t in tiers:
        got = []
        for c in [c for c in cases if c["difficulty"] == t["tier"]]:
            rnd = random.Random(c["id"]); won = 0
            for seed in range(1, DEALS + 1):
                d = case_dealer.deal(case_variants.apply(c, seed), a.players); s = sets(d, t)
                won += sum(play(d, t, s, rnd) for _ in range(a.teams // DEALS))
            got.append(100.0 * won / (a.teams // DEALS * DEALS))
            print(f"{'':<14}{c['number'] + ' ' + c['title']:<36}{got[-1]:>7.0f}%")
        if got: print(f"{t['letter'] + ' ' + t['name']:<50}{sum(got) / len(got):>7.0f}%{t['solve_target']:>7}%\n")


if __name__ == "__main__":
    main()
