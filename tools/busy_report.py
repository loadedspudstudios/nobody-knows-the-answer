"""P14-01 / P14-06: summarize the host's playtest log (one JSON line per case).

Usage: python3 tools/busy_report.py [path/to/playtest_log.jsonl]
Default path is Godot's user:// folder for this project on Windows:
  %APPDATA%/Godot/app_userdata/<project name>/playtest_log.jsonl

Prints busy % per role and party size, the longest idle gaps, and how many cases met the Phase 14 exit test
(everyone busy 80%+ of the timer, nobody idle longer than 90 s). Use it to retune Roles.PARTY_TIMER and the
role pairings at 2 and 3 players.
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


if __name__ == "__main__":
    main()
