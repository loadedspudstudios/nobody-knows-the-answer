"""P20-05: start a new case from the template.

    python3 tools/new_case.py "Death of a Snowman" murder
    python3 tools/new_case.py "The Soup Files" espionage --condition landscape --difficulty 2 --unlock 10

Writes data/case_drafts/case_NN_<title>.json: a complete, playable structure for that category, with a TODO wherever you
have words to write. Drafts are never loaded by the game. The checklist is in docs/CASES_README.md.

    python3 tools/new_case.py --check     validates every draft (a finished one has nothing left to list)
    python3 tools/new_case.py --publish   moves the finished drafts into data/cases and writes their case sheets
    python3 tools/new_case.py --selftest  proves the template itself is sound for every category
"""
import argparse, glob, json, os, re, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CASES = os.path.join(ROOT, "data", "cases")
DRAFTS = os.path.join(ROOT, "data", "case_drafts")
SHEETS = os.path.join(ROOT, "docs", "case_sheets")
CONDITIONS = {"muted": "One of you has lost their voice", "short_paper": "Two sheets of paper each", "landscape": "The printer only prints sideways"}
TYPES = {"murder": "Murder", "missing": "Missing person", "theft": "Theft", "espionage": "Corporate espionage"}


def template():
    with open(os.path.join(ROOT, "tools", "case_template.json"), encoding="utf-8") as f:
        return json.load(f)


def build(t, number, title, category, condition="", difficulty=1, unlock=0):
    c = json.loads(json.dumps(t["case"]))
    sig = t["signatures"][category]
    c.update(id=f"case_{number:02d}", number=f"{number:03d}", title=title, type=TYPES[category], category=category, difficulty=difficulty, unlock_reputation=unlock)
    if condition:
        c["special_condition"] = CONDITIONS[condition]
        c["condition"] = condition
    c["evidence"].append(sig["evidence"])
    c["digs"].append(sig["dig"])
    add_chains(c, sig["dig"])
    return c


# P24: what a teammate's pin opens, per department: (tool, action, wait for a wrong answer, kind, pin piece, waiting card)
CHAIN_TASKS = {
    "lead": ("suspect_files", "interview", 20, "statement", "quote", "One more question for a suspect"),
    "forensic": ("lab_request", "labtest", 30, "record", "bag", "A second sample to test"),
    "intel": ("access_logs", "crossref", 15, "match", "slip", "Two records to compare"),
    "field": ("witness_statements", "reinterview", 20, "statement", "quote", "One more witness question"),
}
CHAIN_FROM = {"lead": "E03", "forensic": "E10", "intel": "E08", "field": "E13"}
CHAIN_WAIT = {"death_window": "The time of death", "trail": "The trail of sightings", "getaway": "The way out", "leak": "Three copies of one secret"}


def add_chains(c, sig):
    """P24-04..06: four evidence chains (each department starts one), the inconclusive lift with its second test, and
    the follow-up leads. The first chain is the signature minigame: pinning the item it `needs` opens it."""
    first = next(e for e in c["evidence"] if e["id"] == sig["needs"][0]["eid"])
    chains = [{"id": "C1", "kind": "reconstruct", "from": {"role": first["role"], "item": first["id"]}, "to": {"role": sig["role"], "dig": sig["id"]},
               "ask": CHAIN_WAIT[sig["action"]], "result": next(o["unlocks"] for o in sig["options"] if o.get("unlocks"))}]
    # everybody starts one, and it always goes to the other side of a team of 2
    to = {"field->intel": {"lead": "forensic", "forensic": "field", "intel": "lead"}, "field->forensic": {"lead": "intel", "forensic": "field", "intel": "lead"},
          "intel->field": {"field": "intel", "lead": "forensic", "forensic": "lead"}}[f"{first['role']}->{sig['role']}"]
    n = int(c["evidence"][-1]["id"][1:])
    for i, (a, b) in enumerate(to.items()):
        tool, action, wait, kind, piece, ask = CHAIN_TASKS[b]
        eid, did = f"E{n + 1 + i}", f"D{17 + i}"
        pin = {"piece": piece, "big": "TODO BIG WORDS", "fact": "TODO one short fact"}
        if piece == "bag":
            pin["prop"] = "PROP_EvSample"
        c["evidence"].append({"id": eid, "role": b, "tool": tool, "kind": kind, "title": f"TODO title {eid}", "pin": pin, "hidden": True, "body": "TODO what the teammate's pin made it possible to find out"})
        right = {"label": "TODO choice A (right)", "reply": "TODO reply", "unlocks": eid}
        if action == "labtest":
            right["delay_s"] = 45
        if action == "crossref":
            right["print"] = True
        c["digs"].append({"id": did, "role": b, "tool": tool, "action": action, "title": f"TODO what {CHAIN_FROM[a]} makes them ask", "prompt": "TODO one line",
                          "options": [right] + [{"label": f"TODO choice {x}", "reply": "TODO reply", "retry_s": wait} for x in "BC"]})
        chains.append({"id": f"C{i + 2}", "kind": "statement", "from": {"role": a, "item": CHAIN_FROM[a]}, "to": {"role": b, "dig": did}, "ask": ask, "result": eid})
    eid = f"E{n + 4}"
    lift = next(g for g in c["digs"] if g["action"] == "lift")
    smudge = next(o for o in lift["options"] if o.get("retry_s"))
    del smudge["retry_s"]
    smudge["inconclusive"] = eid
    c["evidence"].append({"id": eid, "role": "forensic", "tool": "lab_request", "kind": "record", "inconclusive": True, "title": "TODO the smudged lift", "pin": {"piece": "print", "big": "INCONCLUSIVE", "fact": "TODO why it's no use"}, "hidden": True, "body": "TODO what covered the print"})
    c["digs"].append({"id": "D20", "role": "forensic", "tool": "lab_request", "action": "labtest", "title": "TODO how to rescue the smudged lift", "prompt": "TODO one line", "after_inconclusive": lift["id"],
                      "options": [{"label": "TODO choice A (right)", "reply": "TODO reply", "unlocks": next(o["unlocks"] for o in lift["options"] if o.get("unlocks")), "delay_s": 30}] + [{"label": f"TODO choice {x}", "reply": "TODO reply", "retry_s": 20} for x in "BC"]})
    c["chains"] = chains
    for eid, dig in {"E03": "D1", "E09": "D5", "E10": "D6", "E04": "D8", "E08": "D9", "E12": "D12", "E13": "D13", "E14": "D14"}.items():
        next(e for e in c["evidence"] if e["id"] == eid)["leads_from"] = [{"dig": dig, "text": "TODO where to look next"}]


def dump(x, ind=0):
    """Readable JSON: short things on one line, long ones opened up."""
    flat = json.dumps(x, ensure_ascii=False)
    pad = "  " * ind
    if len(flat) <= 150 or not isinstance(x, (dict, list)):
        return flat
    if isinstance(x, dict):
        return "{\n" + ",\n".join(f"{pad}  {json.dumps(k)}: {dump(v, ind + 1)}" for k, v in x.items()) + f"\n{pad}}}"
    return "[\n" + ",\n".join(f"{pad}  {dump(v, ind + 1)}" for v in x) + f"\n{pad}]"


def number_of(path):
    return int(re.search(r"case_(\d+)", os.path.basename(path)).group(1))


def next_number():
    used = [number_of(p) for d in (CASES, DRAFTS) for p in glob.glob(os.path.join(d, "case_*.json"))]
    return max(used, default=0) + 1


def validate(folder, sheets):
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "validate_cases.py"), folder, sheets], capture_output=True, text=True)
    return r.returncode, (r.stdout + r.stderr).strip()


def todos(x, at=""):
    if isinstance(x, dict):
        return [t for k, v in x.items() for t in todos(v, f"{at}.{k}" if at else k)]
    if isinstance(x, list):
        return [t for i, v in enumerate(x) for t in todos(v, f"{at}[{v['id'] if isinstance(v, dict) and 'id' in v else i}]")]
    return [f"{at}: {x}"] if isinstance(x, str) and "TODO" in x else []


def check(path):
    """(problems, first few TODOs) of one draft."""
    with tempfile.TemporaryDirectory(dir=os.path.join(ROOT, "data")) as tmp:  # beside data/cases, so the model paths work
        shutil.copy(path, tmp)
        code, text = validate(tmp, tmp)
    with open(path, encoding="utf-8") as f:
        left = todos(json.load(f))
    return ([] if code == 0 else text.splitlines()), left


def selftest():
    """The template with every TODO filled in must be a valid case, in every category and condition."""
    t = template()
    bad = 0
    for category in t["signatures"]:
        for condition in [""] + list(CONDITIONS):
            c = json.loads(json.dumps(build(t, 99, "Self test", category, condition)).replace("TODO", "DONE"))
            with tempfile.TemporaryDirectory(dir=os.path.join(ROOT, "data")) as tmp:
                with open(os.path.join(tmp, "case_99.json"), "w", encoding="utf-8") as f:
                    json.dump(c, f)
                code, text = validate(tmp, tmp)
            if code:
                bad += 1
                print(f"{category} {condition}:\n{text}")
    print("TEMPLATE FAILED" if bad else "TEMPLATE OK (4 categories, with and without each condition)")
    return bad


def main():
    p = argparse.ArgumentParser(description="Start a new case from the template.")
    p.add_argument("title", nargs="?")
    p.add_argument("category", nargs="?", choices=sorted(TYPES))
    p.add_argument("--condition", default="", choices=["", *CONDITIONS])
    p.add_argument("--difficulty", type=int, default=1, choices=[1, 2, 3])
    p.add_argument("--unlock", type=int, default=0, help="reputation needed (0, 10 or 20)")
    p.add_argument("--check", action="store_true")
    p.add_argument("--publish", action="store_true")
    p.add_argument("--selftest", action="store_true")
    a = p.parse_args()
    if a.selftest:
        return 1 if selftest() else 0
    if a.check or a.publish:
        drafts = sorted(glob.glob(os.path.join(DRAFTS, "case_*.json")))
        if not drafts:
            print("No drafts in data/case_drafts.")
        waiting = 0
        for path in drafts:
            problems, left = check(path)
            name = os.path.basename(path)
            if not problems:
                if a.publish:
                    to = os.path.join(CASES, name)
                    if os.path.exists(to):
                        print(f"{name}: data/cases already has a file with this name, so it stays a draft")
                        waiting += 1
                        continue
                    shutil.move(path, to)
                    print(f"{name}: published")
                else:
                    print(f"{name}: READY")
                continue
            waiting += 1
            print(f"{name}: {len(left)} TODOs left")
            print("\n".join("  " + x for x in left[:12] + (["..."] if len(left) > 12 else [])))
            print("\n".join("  ! " + x for x in problems if "TODOs" not in x))
        if a.publish:
            code, text = validate(CASES, SHEETS)
            print(text)
            return code
        return 1 if waiting else 0
    if not a.title or not a.category:
        p.error("give a title and a category")
    os.makedirs(DRAFTS, exist_ok=True)
    open(os.path.join(DRAFTS, ".gdignore"), "a").close()
    n = next_number()
    slug = re.sub(r"[^a-z0-9]+", "_", a.title.lower()).strip("_")[:28].strip("_")
    path = os.path.join(DRAFTS, f"case_{n:02d}_{slug or 'untitled'}.json")
    c = build(template(), n, a.title, a.category, a.condition, a.difficulty, a.unlock)
    with open(path, "w", encoding="utf-8") as f:
        f.write(dump(c) + "\n")
    print(f"{os.path.relpath(path, ROOT)}: {len(todos(c))} TODOs to write.\nCheck it any time: python3 tools/new_case.py --check\nHow to: docs/CASES_README.md")
    return 0


if __name__ == "__main__":
    sys.exit(main())
