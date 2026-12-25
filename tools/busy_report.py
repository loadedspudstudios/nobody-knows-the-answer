"""P14-01 / P14-06: summarize the host's playtest log (one JSON line per case).

Usage: python3 tools/busy_report.py [path/to/playtest_log.jsonl]
Default path is Godot's user:// folder for this project on Windows:
  %APPDATA%/Godot/app_userdata/<project name>/playtest_log.jsonl

Prints busy % per role and party size, the longest idle gaps, and how many cases met the Phase 14 exit test
(everyone busy 80%+ of the timer, nobody idle longer than 90 s). Use it to retune Roles.PARTY_TIMER and the
role pairings at 2 and 3 players.

P32-06: also the real win rate per drawer and per case, next to the drawer's target in data/case_tiers.json. First tries
only: a team that has seen a case before would make it look easier than it is.

P33-21: also how much of its dealt set each player finished and how many strikes the team took, per drawer and party size,
to retune `tasks`, `deal` and `mini` in data/case_tiers.json. Cases logged before P33-21 don't have those numbers and are left out.

P34-13: for the cases with several culprits, how much of the proof the team had when it ended, and how often each culprit
was caught.
"""
import json, os, sys, glob
from collections import defaultdict


def default_path():
    base = os.environ.get("APPDATA") or os.path.expanduser("~/.local/share")
    hits = glob.glob(os.path.join(base, "Godot", "app_userdata", "*", "playtest_log.jsonl"))
    return hits[0] if hits else "playtest_log.jsonl"


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else default_path()
    if not os.path.exists(path):
        print(f"No playtest log at {path}. Play a case as host first.")
        return
    rows = [json.loads(l) for l in open(path, encoding="utf-8") if l.strip()]
    busy = defaultdict(list)  # (party, role) -> [busy %]
    gaps = defaultdict(list)
    passed = defaultdict(lambda: [0, 0])
    for r in rows:
        n = r.get("party_size", 0)
        passed[n][1] += 1
        passed[n][0] += 1 if r.get("exit_test") else 0
        for p in r.get("players", []):
            key = (n, "+".join(p["roles"]))
            busy[key].append(p["busy_pct"])
            gaps[key].append(p["longest_gap_s"])
    print(f"{len(rows)} cases in {path}\n")
    print(f"{'players':>7}  {'role(s)':<24} {'cases':>5} {'busy % avg':>10} {'worst':>6} {'longest gap':>11}")
    for key in sorted(busy):
        b, g = busy[key], gaps[key]
        print(f"{key[0]:>7}  {key[1]:<24} {len(b):>5} {sum(b) / len(b):>10.0f} {min(b):>6.0f} {max(g):>10.0f}s")
    print()
    for n in sorted(passed):
        ok, total = passed[n]
        print(f"{n} players: exit test met in {ok} of {total} cases")
    win_rates(rows)
    task_sets(rows)
    proofs(rows)


def proofs(rows):
    tiers, cases = files()
    had, who = defaultdict(list), defaultdict(list)
    for r in rows:
        if r.get("case") not in cases or not r.get("culprit"): continue
        had[(cases[r["case"]]["difficulty"], r["party_size"])].append(r["proof"])
        who[(cases[r["case"]]["number"], r["culprit"])].append(bool(r["solved"]))
    if not had: return
    print("\nClues of the proof the team had at the end:")
    for (tier, n), got in sorted(had.items()):
        print(f"  {tiers[tier]['letter'] + ' ' + tiers[tier]['name']:<14}{n} players  {sum(a for a, _ in got) / len(got):.1f} of {sum(b for _, b in got) / len(got):.1f}")
    print("Caught: " + ", ".join(f"{num} {name} {sum(w)} of {len(w)}" for (num, name), w in sorted(who.items())))


def task_sets(rows):
    tiers, cases = files()
    sets = defaultdict(list)  # (drawer, players, the Lead's or not) -> [(done, dealt)]
    strikes = defaultdict(list)
    for r in rows:
        if r.get("case") not in cases or "strikes" not in r: continue
        key = (cases[r["case"]]["difficulty"], r["party_size"])
        strikes[key].append(r["strikes"])
        for p in r["players"]: sets[key + ("lead" in p["roles"],)].append(p["tasks"])
    if not strikes: return
    print("\nTasks done of the tasks dealt, per player, and strikes per case:")
    print(f"  {'drawer':<14}{'players':>7}{'Lead':>14}{'others':>14}{'full sets':>11}{'strikes':>9}")
    for key in sorted(strikes):
        def avg(lead):
            got = sets[key + (lead,)]
            return f"{sum(d for d, _ in got) / len(got):.1f} of {sum(n for _, n in got) / len(got):.1f}" if got else "-"
        both = sets[key + (True,)] + sets[key + (False,)]
        full = 100 * sum(d >= n for d, n in both) / len(both)
        t = tiers[key[0]]
        print(f"  {t['letter'] + ' ' + t['name']:<14}{key[1]:>7}{avg(True):>14}{avg(False):>14}{full:>10.0f}%{sum(strikes[key]) / len(strikes[key]):>9.1f}")


def files():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")
    tiers = {t["tier"]: t for t in json.load(open(os.path.join(root, "case_tiers.json"), encoding="utf-8"))}
    return tiers, {c["id"]: c for c in (json.load(open(f, encoding="utf-8")) for f in glob.glob(os.path.join(root, "cases", "*.json")))}


def win_rates(rows):
    tiers, cases = files()
    first = {}
    for r in rows:
        if r.get("case") in cases: first.setdefault(r["case"], bool(r.get("solved")))
    print("\nSolved on the first try, against the drawer's target:")
    for n, t in tiers.items():
        got = {c: won for c, won in first.items() if cases[c]["difficulty"] == n}
        done = f"{100 * sum(got.values()) / len(got):.0f}% of {len(got)}" if got else "not played"
        print(f"  {t['letter']} {t['name']:<11} {done:>12}   target {t['solve_target']}%   " + ", ".join(f"{cases[c]['number']} {'solved' if w else 'lost'}" for c, w in sorted(got.items())))


if __name__ == "__main__":
    main()
