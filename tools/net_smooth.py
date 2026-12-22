#!/usr/bin/env python3
"""P16-09 smoothness test: what do the host and the joining players see when things move over a bad line?

    python3 tools/net_smooth.py [--ping 150] [--loss 5] [--report]

Runs a host, Bob and Carol on this machine, the clients behind the lossy UDP proxy from net_soak.py. src/dev/sync_probe.gd
walks, carries, throws, drags a card and drives a chair on a timetable, and logs where everything is on each screen every
frame on one shared clock. This script then measures, per screen:
  stalls   share of frames where a moving thing stood still (stutter), %
  jump     the biggest single-frame step beyond what its real speed explains, in metres
  delay    how far behind the real thing it runs, in ms
  gap      how far a carried or driven thing is from the hand or driver, in metres (95th percentile)
Exit code 0 = every number is within its limit (--report prints them without judging). About 35 s. Linux only.
"""
import argparse, json, math, os, shutil, statistics, subprocess, sys, tempfile, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from net_soak import Line, NOISE, ROOT

PORT = 25100


def dist(a, b):
    return math.dist(a, b)


def between(rows, a, b):
    return [r for r in rows if a <= r["t"] <= b]


def at(rows, key, t):
    """Where `key` was at time t, between two frames."""
    lo, hi = 0, len(rows) - 1
    while hi - lo > 1:
        mid = (lo + hi) // 2
        lo, hi = (mid, hi) if rows[mid]["t"] <= t else (lo, mid)
    a, b = rows[lo], rows[hi]
    w = 0 if b["t"] == a["t"] else min(1, max(0, (t - a["t"]) / (b["t"] - a["t"])))
    return [x + (y - x) * w for x, y in zip(a[key], b[key])]


def moving(rows, key, a, b, speed):
    """(stalls %, worst jump m) of something that should be moving at about `speed` the whole time."""
    rs = between(rows, a, b)
    stalls = n = 0
    jump = 0.0
    for p, q in zip(rs, rs[1:]):
        dt = q["t"] - p["t"]
        d = dist(p[key], q[key])
        n += 1
        stalls += d < 0.15 * speed * dt
        jump = max(jump, d - speed * max(dt, 1 / 60) * 1.0)
    return 100.0 * stalls / max(1, n), jump


def delay(rows, key, truth, tkey, a, b):
    """The time shift (ms) that best lines a screen up with the truth."""
    rs = between(rows, a, b)[::3]
    return min(range(0, 601, 10), key=lambda ms: sum(dist(r[key], at(truth, tkey, r["t"] - ms / 1000.0)) for r in rs))


def gap(rows, k1, k2, a, b):
    ds = sorted(dist(r[k1], r[k2]) for r in between(rows, a, b))
    return ds[int(len(ds) * 0.95)]


def first(rows, after, test):
    return next(((r["t"] - after) * 1000 for r in rows if r["t"] >= after and test(r)), 9999)


def backwards(rows, key, a, b, axis, sign):
    """How far a thrown thing travels against the throw (it was pulled back), in metres."""
    rs = between(rows, a, b)
    return sum(max(0.0, -(q[key][axis] - p[key][axis]) * sign) for p, q in zip(rs, rs[1:]))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--godot", default=shutil.which("godot") or "godot")
    ap.add_argument("--ping", type=float, default=150.0, help="round trip in ms")
    ap.add_argument("--loss", type=float, default=5.0, help="percent of packets dropped, each way")
    ap.add_argument("--port", type=int, default=PORT)
    ap.add_argument("--report", action="store_true")
    args = ap.parse_args()
    home = tempfile.mkdtemp(prefix="nkta_smooth_")
    lines = [Line(args.port + 1 + i, args.port, args.ping, args.loss) for i in range(2)]
    for l in lines:
        l.start()
    procs = []
    for i, who in enumerate(["host", "bob", "carol"]):
        cmd = [args.godot, "--headless", "--max-fps", "60", "--path", ROOT, "--", "--autotest", "--fast", "--unlock_all",
               "--sync_probe=%s/%s.json" % (home, who), "--pid=" + who, "--name=" + who.capitalize()]
        cmd += ["--host", "--port=%d" % args.port] if who == "host" else ["--join=127.0.0.1", "--port=%d" % (args.port + i)]
        log = open("%s/%s.log" % (home, who), "w")
        procs.append(subprocess.Popen(cmd, env=dict(os.environ, XDG_DATA_HOME=home), stdout=log, stderr=subprocess.STDOUT))
        time.sleep(1.0 if who == "host" else 0.0)
    end = time.monotonic() + 80
    for p in procs:
        try:
            p.wait(max(1, end - time.monotonic()))
        except subprocess.TimeoutExpired:
            p.kill()
    S, marks = {}, {}
    for who in ["host", "bob", "carol"]:
        try:
            d = json.load(open("%s/%s.json" % (home, who)))
        except OSError:
            print("SMOOTH FAIL: %s wrote nothing, see %s/%s.log" % (who, home, who))
            return 1
        S[who] = d["rows"]
        marks.update(d["marks"])
    H, B, C = S["host"], S["bob"], S["carol"]
    out = []  # (what, value, limit, unit)

    def add(what, value, limit, unit):
        out.append((what, value, limit, unit))

    def steady(what, rows, key, truth, tkey, a, b, speed, d_max):
        st, ju = moving(rows, key, a, b, speed)
        add(what + ": stalls the real one doesn't have", st - moving(truth, tkey, a, b, speed)[0], 5, "%")
        add(what + ": jump", ju, 0.10, "m")
        add(what + ": delay", delay(rows, key, truth, tkey, a, b), d_max, "ms")

    oneway = args.ping / 2
    st, ju = moving(B, "bob", 1, 4.5, 3.2)
    add("(floor) Bob's own walk on his screen: stalls", st, 100, "%")
    add("(floor) Bob's own walk on his screen: jump", ju, 100, "m")
    steady("Bob walking, host's screen", H, "bob", B, "bob", 1, 4.5, 3.2, oneway + 150)
    steady("Bob walking, Carol's screen", C, "bob", B, "bob", 1, 4.5, 3.2, args.ping + 200)
    steady("Host walking, Bob's screen", B, "host", H, "host", 1, 4.5, 3.2, oneway + 150)
    steady("Intern walking, Bob's screen", B, "npc", H, "npc", 0.8, 3.5, 1.5, oneway + 250)
    lay = at(B, "duck", marks["pickup"])
    add("Pick up, Bob's screen: time until it moves", first(B, marks["pickup"], lambda r: dist(r["duck"], lay) > 0.05), 60, "ms")
    add("Pick up, Bob's screen: time until it is in his hand", first(B, marks["pickup"], lambda r: dist(r["duck"], r["hand"]) < 0.15), 150, "ms")
    for n, rows in (("host's", H), ("Bob's", B), ("Carol's", C)):
        add("Carried duck, %s screen: gap to the hand" % n, gap(rows, "duck", "hand", 8, 9.9), 0.05, "m")
        st, ju = moving(rows, "duck", 8, 9.9, 3.2)
        add("Carried duck, %s screen: stalls" % n, st, 5, "%")
    for key, mark, axis, sign in (("duck", "throw", 0, -1), ("ball", "ball", 2, -1)):
        t = marks[mark]
        add("Throw %s, Bob's screen: time to leave his hand" % key, first(B, t, lambda r: dist(r[key], r["hand"]) > 0.3), 80, "ms")
        for n, rows in (("Bob's", B), ("Carol's", C)):
            add("Throw %s, %s screen: pulled back" % (key, n), backwards(rows, key, t, t + 0.6, axis, sign), 0.05, "m")
            past = max(q[key][axis] * sign for q in between(rows, t, t + 2)) - max(q[key][axis] * sign for q in between(H, t, t + 2.5))
            add("Throw %s, %s screen: beyond where it really went" % (key, n), past, 0.1, "m")
            add("Throw %s, %s screen: jump" % (key, n), moving(rows, key, t - 0.2, t + 1.5, 9.5)[1], 0.15, "m")
        add("Throw %s: resting place, Bob vs host" % key, min(dist(at(B, key, 23.0), at(H, key, 23.0 - i * 0.02)) for i in range(20)), 0.02, "m")  # it may still be rolling
    add("Card drag, Bob's screen: gap to his pointer", gap([r for r in B], "card", "pointer", 17.3, 19.8), 0.02, "m")
    steady("Card drag, Carol's screen", C, "card", B, "pointer", 17.6, 19.8, 1.6, args.ping + 250)
    add("Card after the drag, Carol vs host", dist(at(C, "card", 21.5), at(H, "card", 21.5)), 0.001, "m")
    add("Card after the drag, Bob vs host", dist(at(B, "card", 21.5), at(H, "card", 21.5)), 0.001, "m")
    bumps = moving(B, "bob", 21.7, 23.8, 1.0)[0]  # the driver really does stop against walls
    for n, rows in (("host's", H), ("Bob's", B), ("Carol's", C)):
        add("Racing chair, %s screen: gap to the driver" % n, gap(rows, "chair", "bob", 22, 23.8), 0.08, "m")
        add("Racing chair, %s screen: stalls beyond his own" % n, moving(rows, "chair", 21.9, 24, 1.0)[0] - bumps, 5, "%")
    bad = 0
    for what, value, limit, unit in out:
        ok = value <= limit
        bad += not ok
        print("%-4s %-62s %8.2f %-3s (limit %g)" % ("ok" if ok else "BAD", what, value, unit, limit))
    engine = [l for w in S for l in open("%s/%s.log" % (home, w)) if ("ERROR" in l or "USER WARNING" in l) and not any(n in l for n in NOISE)]
    for l in sorted(set(engine))[:8]:
        print("   " + l.rstrip()[:200])
    good = not bad and not engine
    print("SMOOTH %s: %d of %d over the limit, %d engine errors (ping %g ms, loss %g%%; data: %s)" % ("PASS" if good else "FAIL", bad, len(out), len(engine), args.ping, args.loss, home))
    return 0 if good or args.report else 1


if __name__ == "__main__":
    sys.exit(main())
