"""P20-03, P33-18: the game (GDScript) and the validator (Python) must deal the same case from the same seed, and the
same tasks to the same team.
Usage: python3 tools/check_variants.py [godot binary]"""
import glob, json, os, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import case_variants, case_dealer

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
seeds = [0, 1, 2, 3, 17, 99, 123456, 987654321]
out = os.path.join(tempfile.mkdtemp(), "variants.json")
subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "godot", "--headless", "--path", root, "--script", "res://tools/dump_variants.gd", "--",
                out, ",".join(map(str, seeds))], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
game, bad = json.load(open(out)), []
for f in sorted(glob.glob(os.path.join(root, "data", "cases", "case_*.json"))):
    c = json.load(open(f))
    for s in seeds:
        v = case_variants.apply(c, s)
        if game["%s:%d" % (c["id"], s)] != v: bad.append("%s seed %d" % (c["id"], s))
        if c.get("endings") and s: bad += ["%s seed %d, avoiding" % (c["id"], s)] * (game["%s:%d:again" % (c["id"], s)] != case_dealer.deal(v, 4, ["D1", "D8", "J8", "D7"]))  # P34-06
        bad += ["%s seed %d, %d players" % (c["id"], s, n) for n in (2, 3, 4) if game["%s:%d:%d" % (c["id"], s, n)] != case_dealer.deal(v, n)]
print("VARIANTS DISAGREE: " + ", ".join(bad) if bad else "VARIANTS MATCH (%d dealt)" % len(game))
sys.exit(1 if bad else 0)
