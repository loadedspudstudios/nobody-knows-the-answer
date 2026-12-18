import json, sys, glob, os
ROLES = {"lead":"Lead Investigator","forensic":"Forensic Analyst","intel":"Intelligence Analyst","field":"Field Investigator"}
TOOLS = {"lead":["suspect_files"],"forensic":["print_compare","evidence_exam","lab_request"],
         "intel":["comms_logs","money_records","access_logs"],"field":["witness_statements","scene_photos","location_map"]}
TN = {"suspect_files":"Suspect Files","print_compare":"Print Compare","evidence_exam":"Evidence Exam","lab_request":"Lab Request",
      "comms_logs":"Phone and Email Logs","money_records":"Bank and Purchase Records","access_logs":"Camera and Keycard Logs",
      "witness_statements":"Witness Statements","scene_photos":"Scene Photos","location_map":"Location Map"}
src, out = sys.argv[1], sys.argv[2]
errs = []
for f in sorted(glob.glob(os.path.join(src,"case_*.json"))):
    c = json.load(open(f)); cid = c["id"]
    for k in ("suspects","methods","motives"):
        if len(c[k]) != 3: errs.append(f"{cid}: {k} must have 3")
    ids = {e["id"] for e in c["evidence"]}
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
    if len(c["handoffs"])<3: errs.append(f"{cid}: need >=3 handoffs")
    # write sheets
    sus = {x["id"]:x for x in c["suspects"]}; ev = {e["id"]:e for e in c["evidence"]}
    L = [f"# Case {c['number']}: {c['title']}", "",
         f"**Type:** {c['type']} · **Difficulty:** {'★'*c['difficulty']}{'☆'*(3-c['difficulty'])} · **Est.:** {c['est_minutes']} min · **Timer:** {c['timer_seconds']//60}:{c['timer_seconds']%60:02d} · **Special:** {c['special_condition']} · **Unlock:** {c['unlock_reputation']} rep", "",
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
                L.append(f"- **[{e['id']}] {e['title']}**{ts}{extra}  ")
                L.append("  " + e["body"].replace("\n","  \n  "))
                if e.get("matches"): L.append(f"  *Print Compare answer (shown to Forensic only after they pick): matches {sus[e['matches']]['name']}.*")
            L.append("")
        if r=="lead": L += ["**Theory Cards** and **Accusation Form** are tools, not evidence.", ""]
    L += ["## Phone tip-offs (whoever answers hears one)", ""] + [f"- \"{t}\"" for t in c["phone_tips"]]
    L += ["", "---", "", "## GM answer key (do not show players)", "",
          f"**Solution:** {sus[s['who']]['name']} · {next(m['label'] for m in c['methods'] if m['id']==s['how'])} · {next(m['label'] for m in c['motives'] if m['id']==s['why'])}", "", s["explanation"], "",
          "**Contradictions the board will flag**", "", "| Items | Kind | Note |", "|---|---|---|"]
    for p in c["contradictions"]: L.append(f"| {p['a']} ↔ {p['b']} | {p['kind']} | {p['note']} |")
    L += ["", "**Key links (score bonus)**", ""] + [f"- {p['a']} ({ev[p['a']]['title']}) —{p['type']}→ {p['b']} ({ev[p['b']]['title']})" for p in c["key_links"]]
    L += ["", "**Designed handoffs (information that only makes sense when two roles talk)**", ""] + [f"- {ROLES[h['from']]} → {ROLES[h['to']]}: {h['clue']}" for h in c["handoffs"]]
    open(os.path.join(out, os.path.basename(f).replace(".json",".md")),"w").write("\n".join(L)+"\n")
print("\n".join(errs) if errs else "ALL CASES VALID")
