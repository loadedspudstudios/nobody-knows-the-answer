#!/usr/bin/env python3
"""P16-07 network soak test: 1 host + 3 clients on this machine, every client behind a bad line.

    python3 tools/net_soak.py [--godot PATH] [--only reconnect|crash] [--ping 150] [--loss 5]

Each client talks to the host through a UDP proxy that delays every packet (ping/2 each way, plus jitter) and drops
some of them. The host process runs src/dev/soak_test.gd and prints "SOAK <verb> <who>" when it wants something done to
a process: cut (kill -9), back (start again), pull / plug (dead line, process alive), stranger (someone new knocks),
crash (kill the host and start it again with --resume). Both parts run at the same time, on their own ports and their
own user:// folders. Exit code 0 = PASS. Linux only.
"""
import argparse, heapq, os, random, re, selectors, shutil, socket, subprocess, sys, tempfile, threading, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


# Engine messages that mean nothing here: the dummy renderer has no materials; a player sync (sent again 50 ms later)
# overtook the end of the handshake; two players hung up in the same frame; the process was told to quit.
NOISE = ("material\" is null", "SYS_COMMAND_AUTH", "max channels: 0", "still in use at exit")


class Line(threading.Thread):
    """One client's connection: listens on `port`, forwards to the host, late and leaky in both directions."""

    def __init__(self, port, host_port, ping_ms, loss):
        super().__init__(daemon=True)
        self.host, self.delay, self.loss = ("127.0.0.1", host_port), ping_ms / 2000.0, loss / 100.0
        self.dead = False
        self.sent = self.lost = 0
        self.front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.front.bind(("127.0.0.1", port))
        self.sel = selectors.DefaultSelector()
        self.sel.register(self.front, selectors.EVENT_READ, None)
        self.back = {}  # client address -> socket towards the host

    def run(self):
        queue, n, rng = [], 0, random.Random(16)
        while True:
            wait = max(0.0, queue[0][0] - time.monotonic()) if queue else 0.05
            for key, _ in self.sel.select(min(wait, 0.05)):
                try:
                    data, addr = key.fileobj.recvfrom(65535)
                except OSError:
                    continue  # the other side is gone for now (ICMP refused)
                if key.data is None:
                    if addr not in self.back:
                        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                        s.bind(("127.0.0.1", 0))
                        self.back[addr] = s
                        self.sel.register(s, selectors.EVENT_READ, addr)
                    out, to = self.back[addr], self.host
                else:
                    out, to = self.front, key.data
                self.sent += 1
                if self.dead or rng.random() < self.loss:
                    self.lost += 1
                    continue
                n += 1
                heapq.heappush(queue, (time.monotonic() + self.delay * rng.uniform(0.9, 1.2), n, out, data, to))
            while queue and queue[0][0] <= time.monotonic():
                _, _, out, data, to = heapq.heappop(queue)
                try:
                    out.sendto(data, to)
                except OSError:
                    pass


def run_part(part, args, base, results):
    home = tempfile.mkdtemp(prefix="nkta_soak_%s_" % part)
    env = dict(os.environ, XDG_DATA_HOME=home)
    names = ["bob", "carol", "dave", "mallory"]
    lines = {n: Line(base + 1 + i, base, args.ping, args.loss) for i, n in enumerate(names)}
    for l in lines.values():
        l.start()
    procs, told = {}, {n: [] for n in names}

    def launch(who, *extra):
        cmd = [args.godot, "--headless", "--max-fps", "60", "--path", ROOT, "--", "--autotest", "--fast", "--unlock_all", "--soak=" + part, "--pid=" + who, "--name=" + who.capitalize()]
        cmd += ["--host", "--port=%d" % base] if who == "host" else ["--join=127.0.0.1", "--port=%d" % (base + 1 + names.index(who))]
        p = subprocess.Popen(cmd + list(extra), env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
        procs[who] = p
        return p

    def listen(who, p, log):
        for line in p.stdout:
            log.write("%s| %s" % (who, line))
            if line.startswith("SOAKCLIENT"):
                told[who].append(line.split("out: ", 1)[1].strip())

    log = open(os.path.join(args.logs, "soak_%s.log" % part), "w")

    def client(who):
        threading.Thread(target=listen, args=(who, launch(who), log), daemon=True).start()

    ok = False
    host = launch("host")
    time.sleep(1.0)
    for n in names[:3]:
        client(n)
    while True:
        line = host.stdout.readline()
        if not line:
            break
        log.write("host| " + line)
        log.flush()
        if "SOAK" in line:
            print("%-9s %s" % (part, line.rstrip()), flush=True)
        m = re.search(r"SOAK (cut|back|pull|plug|stranger|crash) (\w+)", line)
        if m:
            verb, who = m.groups()
            if verb == "cut":
                procs[who].kill()
            elif verb in ("back", "stranger"):
                client(who)
            elif verb in ("pull", "plug"):
                lines[who].dead = verb == "pull"
            elif verb == "crash":
                host.kill()
                host.wait()
                time.sleep(1.0)
                host = launch("host", "--resume")
        if line.startswith("SOAKRESULT"):
            ok = " PASS " in line
    time.sleep(0.5)
    for p in procs.values():
        if p.poll() is None:
            p.kill()
    if part == "reconnect":
        for who, want in (("mallory", "full"), ("dave", "removed")):
            good = bool(told[who]) and all(want in t for t in told[who])
            print("%-9s SOAK check %s_was_told_why: %s %s" % (part, who, good, told[who]))
            ok = ok and good
    log.close()
    engine = [l for l in open(log.name) if re.search(r"ERROR|USER WARNING", l) and not any(n in l for n in NOISE)]
    ok = ok and not engine
    results[part] = (ok, sum(l.sent for l in lines.values()), sum(l.lost for l in lines.values()), engine)
    shutil.rmtree(home, ignore_errors=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--godot", default=shutil.which("godot") or "godot")
    ap.add_argument("--only", choices=["reconnect", "crash"])
    ap.add_argument("--ping", type=float, default=150.0, help="round trip in ms")
    ap.add_argument("--loss", type=float, default=5.0, help="percent of packets dropped, each way")
    ap.add_argument("--logs", default=tempfile.gettempdir())
    args = ap.parse_args()
    parts = [args.only] if args.only else ["reconnect", "crash"]
    results = {}
    threads = [threading.Thread(target=run_part, args=(p, args, 25000 + i * 20, results)) for i, p in enumerate(parts)]
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    for p in parts:
        ok, sent, lost, engine = results[p]
        print("%s: %s, %d packets, %d lost on purpose, %d engine errors (log: %s/soak_%s.log)" % (p, "PASS" if ok else "FAIL", sent, lost, len(engine), args.logs, p))
        for l in sorted(set(engine))[:8]:
            print("   " + l.rstrip()[:200])
    good = all(r[0] for r in results.values())
    print("NETWORK SOAK %s" % ("PASS" if good else "FAIL"))
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main())
