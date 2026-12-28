# Development Phases and Tasks

Version 1.0 · 2026-12-24 · Case Depth added: Phases 34 to 39, one per case drawer

Version 0.9 · 2026-12-23 · Phase 32 built: six case drawers from easy to unsolvable, and eight new cases

Version 0.8 · 2026-12-22 · Phase 31 built: a female body, more clothes, hair and skin tones, ridiculous hats, and a comic intro you make yourself

Version 0.7 · 2026-12-22 · Phase 29 built: evidence, case files and computers restyled after Josh's ReStory reference

Version 0.6 · 2026-12-21 · Phase 19 built: an adaptive distraction Director, four Supervisor moods, new interruptions and four office characters

Version 0.5 · 2026-12-21 · Phase 18 built: the Break Room, bigger role rooms, the office rearranged (P18-12 to P18-16)

Version 0.4 · 2026-12-21 · Role-based evidence phases (24 to 27) and the C11 murder weapon library added

Version 0.3 · 2026-12-20 · Steam review research phases (14 to 21) added; polish and Steam moved to the end

Each phase ends with something **playable** and a clear exit test. Task ids (P2-04) are meant to become GitHub issues. Owner: **C** = Claude Code, **J** = Josh, **C+J** = Claude builds, Josh reviews or tests. Size: S (under half a day of agent work), M (about a day), L (several days).

**Status marks:** ✅ done · 🟡 built by Claude, waiting on Josh's test, review or a remaining part · no mark: not started (updated 2026-12-20).

Order rationale: networking and the session state machine come first because everything else replicates through them. The board comes after the basic investigation loop so it is built against real case data. Art comes late, on top of working greybox.

**Order of work (2026-12-21).** Phase numbers are ids, not the order. Build in this order:

| Step | Phases | Status |
|---|---|---|
| 1 | 0 to 6: setup, sandbox, lobby loop, investigation, minigames, board, distractions, art and audio | Built; Josh's playtests open |
| 2 | 9 to 13: side rooms | 9 to 13 built; Josh's playtests open |
| 3 | **14 to 21: player research phases** (`docs/05_Player_Research_Steam_Reviews.md`) | 14 to 19 built; 20 and 21 not started; Josh's playtests open |
| 4 | **24 to 27: role-based evidence** (design section 18: the evidence chain, the four departments, the six-section board) | Not started |
| 5 | **31: character expansion** (female body, skin tones, hats, comic intros) | Built out of order at Josh's request; Josh's playtest open |
| 6 | **28: social behavior** (emotes, custom stickers, claimed desk items) | Built; Josh's playtest open |
| 6b | **32: six case drawers** (18 cases, easy to unsolvable) | Built at Josh's request; Josh's playtest open |
| 6c | 33: role mini games and the Lead's manual | Built; Josh's playtests open |
| 6d | **34 to 39: Case Depth** (2 or 3 culprits per case, deeper proof per drawer; one phase per drawer, Easy first) | Designed, not started |
| 7 | 7: external playtest of the full game | Not started |
| 8 | 22: final polish | Not started |
| 9 | 23: Steam (was Phase 8) | Not started |
| After launch | C1 to C11 content roadmap (C11: 30-piece murder weapon library) (some items pulled forward into 14 to 21; C9 art detail can run alongside any step before 22) | |

**Next to build: Phase 36, Case Depth for the Tricky drawer** (`docs/10_Case_Depth.md`, asked for by Josh 2026-12-24). Phases 34 and 35, Easy and Medium, are built and wait for a playtest. Phases 34 to 39 come before step 7, because they change what every case asks of a team.

---

## Phase 0: Pre-production and setup

**Exit test:** repo builds an empty Godot project, Claude Code can run it through Godot MCP, Blender MCP produces and exports one prop, and all 5 cases survived one paper playtest.

| ID | Task | Owner | Size |
|---|---|---|---|
| P0-01 ✅ | ~~Answer the open questions doc~~ Done 2026-12-17 | J | S |
| P0-02 🟡 | ~~Install Godot 4.7.2~~ (done), Blender, Blender Lab MCP add-on, Git + LFS, Node (pipeline doc section 2) | J | S |
| P0-03 ✅ | Create private GitHub repo and attach it to the project | C | S |
| P0-04 ✅ | Scaffold repo layout, `.gitattributes` (LFS), `.gitignore`, `CLAUDE.md`, copy docs | C | S |
| P0-05 | Add Godot MCP to Claude Code and verify run + error capture | C+J | S |
| P0-06 | Install GUT; add first test that runs `validate_cases` logic in GDScript | C | S |
| P0-07 ✅ | ~~Write `art/scripts/nkta_helpers.py`~~ Done (16-swatch palette) | C | S |
| P0-08 ✅ | ~~Blender MCP smoke test~~ Done 2026-12-18: character built live in Josh's Blender 5.3 via MCP. (Godot import check pending Godot install) | C+J | S |
| P0-09 | Paper playtest cases 001 to 005 with 3 to 4 friends; log stuck points | J | M |
| P0-10 | Fix case logic from paper playtest notes; re-validate | C | S |
| P0-11 ✅ | Model pipeline v2 (docs/06_Model_Pipeline.md): plan, blockout, detail, optimize + validate, in-game render; microscope rebuilt as the first model | C | S |

## Phase 1: Networked office sandbox

_Status 2026-12-18: all tasks built; 4-player headless autotest passes. Waiting on Josh's hands-on test and a 150 ms latency check._

**Exit test:** 4 instances join one host by IP, walk around a greybox office, pick up and throw props, sit in chairs, and see each other do it smoothly at 150 ms simulated latency.

| ID | Task | Owner | Size |
|---|---|---|---|
| P1-01 ✅ | `NetworkSession` autoload: host/join via ENet, peer list, player names, disconnect handling | C | M |
| P1-02 ✅ | Main menu (minimal): Host, Join (IP field), Name, Quit. Three buttons + a field | C | S |
| P1-03 ✅ | Session state machine on host (`LOBBY, VOTE, REVEAL, BRIEFING, INVESTIGATION, RESULTS`), replicated enum, state-change signals | C | M |
| P1-04 ✅ | Greybox office scene at final dimensions with all stations, island, board wall, Supervisor's office | C | M |
| P1-05 ✅ | First-person character controller (was third-person, switched after playtest): walk, run, camera, collision, interact raycast with prompt | C | M |
| P1-06 ✅ | Player replication: MultiplayerSynchronizer for transform + anim state, interpolation | C | M |
| P1-07 ✅ | Interaction framework: `Interactable` base class (prompt text, can_interact, host-validated use) | C | M |
| P1-08 ✅ | Carry system: one item in hand, pick up, drop, throw with physics; host-owned physics props | C | M |
| P1-09 ✅ | Sit in chair / at station (camera snap) | C | S |
| P1-10 ✅ | Ping (Tab): replicated pointing arrow | C | S |
| P1-11 ✅ | 4-instance local test config + latency sim checklist | C | S |

## Phase 2: Lobby loop (customize, pick case, vote, reveal)

**Exit test:** players customize at the mirror, one picks a folder and proposes, all vote Accept, the mugshot reveal plays with correct names and outfits, a stub "investigation" runs 30 s, results show, everyone is back in the lobby and the case appears on the Case Wall.

_Status 2026-12-18: P2-01 to P2-12 built in a first pass (greybox UI, placeholder animation). 2, 3 and 4-player headless loop test passes. Simplified for now: folder UI opens on E instead of pick up, stamp/trombone sounds and the folder-to-wall flight wait for audio and polish, reveal poses are 3 static poses. P2-13 is Josh's playtest. P2-14 voice built with the TwoVoIP Opus addon (Josh's pick); the relay is tested headless, and real mics need Josh's test._

| ID | Task | Owner | Size |
|---|---|---|---|
| P2-01 ✅ | Scripted low-poly character: `CHAR_Base` + simple armature + 3 hats, 3 outfits, 3 accessories as swappable meshes (Blender Python) | C | M |
| P2-02 ✅ | Customization data model + replication + local persistence (`user://profile.json`) | C | S |
| P2-03 ✅ | Wardrobe mirror interaction: camera swing, 3 categories × 3 items, skin tone, hair color; locked outside LOBBY | C | M |
| P2-04 ✅ | Case loader: read `data/cases/*.json`, expose folder summaries to all, full case host-only | C | M |
| P2-05 ✅ | Central island with 5 physical folders; pick up opens folder UI (name, stars, time, type, special, lock) | C | M |
| P2-06 ✅ | Propose + vote: stamp animation, Accept/Decline prompt for all, unanimous rule, 30 s timeout, sad trombone | C | M |
| P2-07 ✅ | Reputation store (host saves `user://agency.json`), locked folders, dev `unlock_all` | C | S |
| P2-08 ✅ | Role claiming at desks in the lobby (name tags), random tie-break, combined roles for 2/3 players, 15 s switch window in briefing, rank + tagline pools | C | M |
| P2-09 ✅ | Mugshot reveal: off-screen reveal stage, per-player camera shot, halftone + action-line shader, bold text, 3 random reveal anims (placeholders), group panel, hold-to-skip rule | C | L |
| P2-10 ✅ | Briefing overlay (animated case document, 20 s) + role swap window | C | M |
| P2-11 ✅ | Results overlay stub + return to LOBBY, folder flies to Case Wall | C | M |
| P2-12 ✅ | Case Wall: frames from `agency.json` (number, title, stamp, names, score) | C | S |
| P2-13 | Playtest the loop 3 times in a row without restarting | J | S |
| P2-14 🟡 | Proximity voice v1: mic capture, Opus encode, host relay, `AudioStreamPlayer3D` on heads, 4 m to 18 m falloff, push-to-talk option | C | L |

## Phase 3: Investigation core (stations, printer, accusation)

**Exit test:** with 2, 3 and 4 players, each player sees only their role's evidence, can print findings (paper budget enforced), carry sheets, and the Lead can submit an accusation that scores correctly and archives the case. Case 001 is solvable by voice alone.

_Status 2026-12-18: P3-01 to P3-13 built in a first pass (greybox UI). 2, 3 and 4-player headless loop test passes, including privacy checks. Simplified for now: photos are labelled placeholders; board key links score 0 until Phase 4; the accusation hold uses the mouse button on the form instead of E. P3-14 is Josh's playtest._

| ID | Task | Owner | Size |
|---|---|---|---|
| P3-01 ✅ | Private evidence distribution: host sends each peer only its roles' items via targeted RPC. Test that clients never hold other roles' data or the solution | C | M |
| P3-02 ✅ | Workstation UI shell: 3 tool tabs, document viewer, Print button, paper budget counter | C | M |
| P3-03 ✅ | Lead tools: Suspect Files viewer, Theory Card writer (prints free), Accusation Form (3 × 3 shuffled, one shot, hold-to-confirm, "FINAL ANSWER?" banner for all) | C | M |
| P3-04 ✅ | Forensic tools: Print Compare mini-game (pick 1 of 3 cards, then reveal), Evidence Exam viewer with zoom, Lab Request with 45 s timer and auto-print | C | L |
| P3-05 ✅ | Intel tools: three log/record viewers with search highlight | C | M |
| P3-06 ✅ | Field tools: witness statements, scene photo viewer with zoom, location map | C | M |
| P3-07 ✅ | Document generator: render an evidence item to a paper texture (title, excerpt, photo placeholder, timestamp) | C | M |
| P3-08 ✅ | Printer: host queue, print time 3 s per page, sheets eject as physical carryable items | C | M |
| P3-09 ✅ | Briefing freebies: victim card, 3 suspect mugshots, location card spawn on island | C | S |
| P3-10 ✅ | Investigation timer (host-authoritative), HUD, timeout → Case Failed | C | S |
| P3-11 ✅ | Scoring + reputation per design section 11 (win needs Who + How + Why); results screen shows which of the three were right, key links found/missed, Gold Badge at 90+ | C | M |
| P3-12 ✅ | Newspaper headline transition | C | S |
| P3-13 ✅ | Wardrobe lock + "No changing during work hours!" line | C | S |
| P3-14 | Playtest cases 001 and 002 in greybox with 2 and 4 players | J | S |

## Phase 3.5: Role depth and data-gathering minigames

Added 2026-12-18 at Josh's request. Phase 3 gives each role three tools that mostly *display* evidence. This phase makes each tool something you *do* to dig the data out, so every role is actively collecting what the team needs for Who, How and Why. Every minigame keeps the Rule of Three: at most 3 choices per step.

**Gap check: what the team must learn, and who digs it out**

| The team needs | Today | Gap this phase closes |
|---|---|---|
| Who was where, when (alibis) | Statements (Lead), logs (Intel), witnesses (Field) | No way to *test* an alibi. Added: map travel-time check (Field), log cross-reference (Intel) |
| Who touched what (physical links) | Print Compare, Evidence Exam (Forensic) | Exam is just text. Added: find the hidden detail in a photo; choose the right lab test |
| How it was done (method) | Scene photos, lab results | Nothing forces a decision. Added: lab test choice, scene photo enhance |
| Why (motive) | Money records (Intel), statements | Motive is often only implied. Added: follow-the-money trace, Lead's suspect interview |
| When (timeline) | Timestamps scattered across roles | Nothing assembles them. Board timeline zone arrives in Phase 4; Intel cross-reference produces timestamped "match" cards for it |

_Status 2026-12-18: P3B-01 to P3B-14 built in a first pass (greybox UI). One generic minigame engine ("digs") drives all eleven minigames: each is up to 3 options, a wrong pick can lock it for a few seconds, the right pick unlocks a hidden item (optionally after a delay, optionally auto-printed), and money trails open their next hop. All 6 cases have 14 minigames and 9 hidden items each. Simplified for now: photos are labelled placeholders with clickable spots; the alibi travel check picks 1 of 3 routes instead of dropping pins; "follow the money" is 2 hops, not 3. P3B-15 is Josh's playtest._

**Case data change (P3B-01).** Evidence items can be `hidden` and carry an `unlock` rule (which tool, which choice). Hidden items never leave the host until a player earns them; then they arrive like any other item. Each case gets 3 to 5 hidden items so minigames always pay off with real data.

| ID | Task | Owner | Size |
|---|---|---|---|
| P3B-01 ✅ | Case schema: `hidden` + `unlock {tool, action, choice}` on evidence; validator rules (every hidden item reachable, every case has 3+, no hidden item needed for a key link unless unlockable by 2 roles) | C | M |
| P3B-02 ✅ | **Lead: Suspect Interview.** Pick a suspect, then 1 of 3 questions per round, 3 rounds. Answers come from case data; a "pressure" question can reveal a lie (unlocks a hidden statement) | C | M |
| P3B-03 ✅ | **Lead: Warrant Request.** Pick 1 of 3 sealed records to request (bank, phone, keycard); it unlocks for Intel after 30 s. Lead decides what Intel gets to see | C | S |
| P3B-04 ✅ | **Forensic: Lift the Print.** Dust a surface (brush drag), choose the best of 3 partial lifts; only the clean lift can be compared | C | M |
| P3B-05 ✅ | **Forensic: Evidence Exam hotspots.** Zoom and click to find 1 hidden detail per photo (3 candidate hotspots, 1 real); finding it unlocks a detail note | C | M |
| P3B-06 ✅ | **Forensic: Lab test choice.** Each sample offers 3 tests (residue, fibers, blood/DNA); only the right one returns the useful result, a wrong one costs the 45 s | C | S |
| P3B-07 ✅ | **Intel: Cross-reference.** Select one entry in two different logs; if badge, phone number or time match, the station prints a free "MATCH" card with the timestamp (feeds the Timeline zone) | C | M |
| P3B-08 ✅ | **Intel: Follow the money.** Trace a payment up to 3 hops (pick 1 of 3 linked transactions each hop); the end of the trail unlocks the motive record | C | M |
| P3B-09 ✅ | **Intel: Phone trace.** Dial a number from the call log; plays the case's `phone_tips` voicemail or a joke recording | C | S |
| P3B-10 ✅ | **Field: Re-interview a witness.** Pick 1 of 3 follow-up questions; one unlocks a hidden detail, one wastes 20 s, one is a joke | C | M |
| P3B-11 ✅ | **Field: Scene photo enhance.** "Enhance!" 3 times on a region (classic TV gag); the last step reveals a hidden detail or a pixelated pigeon | C | S |
| P3B-12 ✅ | **Field: Alibi travel check.** Drop 2 pins on the location map and a time window; the map says "possible / impossible" for walking, driving, bike | C | M |
| P3B-13 ✅ | Retrofit cases 001 to 006 with hidden items and unlock rules; re-run validator and paper playtest one case | C+J | M |
| P3B-14 ✅ | Autotest: hidden items never reach clients early; each minigame unlocks exactly its item; Rule of Three check on all choices | C | S |
| P3B-15 | Playtest: does every role feel busy for the whole timer? Note idle stretches per role | J | S |

**Later, with the side rooms (Phases 9 to 13).** Each future room is a bigger version of a role's minigame. They plug into the same unlock rules, so no case format change is needed.

| Room (side door) | Role | Minigame |
|---|---|---|
| Interrogation Room (west) | Lead (+ one helper behind the glass) | Live suspect interview with a "good cop / bad cop / silent" stance choice per question; stress meter reveals lies |
| Forensics Lab (west) | Forensic | Microscope comparison, UV light sweep for hidden stains, chemical test sequencing |
| CCTV Room (east) | Intel | Scrub 3 camera feeds on a shared timeline, spot the person who appears in two places |
| Records Archive (east) | Records Clerk (role 5) | Find the right folder by date and code in sliding filing cabinets |

## Phase 4: The Investigation Board

_Status 2026-12-18: P4-01 to P4-12 built in a first pass. One host-owned board list with versioned move deltas and a full sync for late joiners; close-up camera with pan/zoom and colored hand cursors; pin with a squash-and-tack "thunk" (sound waits for P6 audio); drag from a tack to run string (3-option pick); sticky notes on items, strings or as free cards; ruler snapping in the Timeline zone; host-only "?!" contradiction check (off for 3-star cases); Lead-only theory stamps with ▲/▼ string counts; 5 points per key link; snapshot on the results paper and as a Case Wall thumbnail; everything falls off on return to the office, and the lobby board is a doodle board. 2, 3 and 4-player autotests pass, including all clients editing the same items at once and ending with identical boards. Simplified for now: the string pick is a 3-button popup rather than a radial; hand cursors are emoji placeholders. P4-13 is Josh's playtest._

**Exit test:** a 4-player team builds a board with 15+ items and 10+ strings without desync; contradictions flag correctly for every pair in cases 001 to 005; the board snapshot appears on results and on the Case Wall.

| ID | Task | Owner | Size |
|---|---|---|---|
| P4-01 ✅ | Board data model on host: items (id, evidence ref, position, zone), strings (a, b, type), notes; delta RPCs + late-join full sync | C | M |
| P4-02 ✅ | Board close-up camera mode, per-player colored hand cursors (replicated) | C | M |
| P4-03 ✅ | Place + auto-tack with "thunk" (sound + squash anim), drag to rearrange, right-click unpin to hand | C | M |
| P4-04 ✅ | String tool: drag item to item, 3-option radial (Supports / Contradicts / Linked), sagging rope mesh with tacks | C | L |
| P4-05 ✅ | Sticky notes on items and strings (60-char text, replicated) | C | S |
| P4-06 ✅ | Zones + time ruler from case `timeline`; timestamp snapping in Timeline zone | C | M |
| P4-07 ✅ | Contradiction check on host: any string between a listed pair → "?!" glow for everyone (never reveals which side lies). Disabled for 3-star cases _(taken off the board again in P29-13)_ | C | S |
| P4-08 ✅ | Theory cards: pin, strings count as support/contradict, Lead's rubber stamp with 3 statuses _(taken off the board again in P29-13)_ | C | M |
| P4-09 ✅ | Key-link scoring hook | C | S |
| P4-10 ✅ | Board snapshot (SubViewport render) for results + Case Wall frame thumbnail | C | M |
| P4-11 ✅ | Board clear animation on return to lobby; lobby "doodle mode" board that resets | C | S |
| P4-12 ✅ | Concurrency tests: 4 players dragging/stringing the same items at once | C | S |
| P4-13 | Playtest cases 003 and 004; judge board feel (is it fun to pin and string?) | J | S |

## Phase 5: Distractions and a living office

**Exit test:** in a 15-minute case, each player gets 2 to 4 individual distractions and the team gets one Fire Drill; playtesters describe at least one "chaos story" moment.

| ID | Task | Owner | Size |
|---|---|---|---|
| P5-01 ✅ | Distraction director on host: cadence 60 to 120 s, per-player cooldown 60 s, team event at 60% of timer | C | M |
| P5-02 ✅ | Printer Jam: red light, blocked queue, open panel + mash E 3 s, second player halves it | C | M |
| P5-03 ✅ | Ringing Phone: ring + voice muffling near the phone, Supervisor names a player, answer → private tip-off audio/text (1 in 3) or joke call | C | M |
| P5-04 ✅ | Fire Drill: alarm, sprinkler particles, 20 s to reach assembly point, stations locked 25 s, paper penalty | C | M |
| P5-05 ✅ | Coffee machine: 5 s brew, "Caffeinated" 3 min (instant jam fix, +10% speed), steam VFX | C | S |
| P5-06 ✅ | Supervisor intercom: speaker prop, barks for paper budget, phone, fire drill; locked office door gag | C | S |
| P5-07 ✅ | Lobby fun pass: throwables sounds, chair spin, prank phone, silly cover-page print | C | S |
| P5-08 | Playtest case 005 (hardest) with full distractions | J | S |
| P5-09 ✅ | Office ghosts for late joiners: ghost spawn during investigation, hear-only voice, no evidence data, Possess / Rattle / Flicker with cooldowns, become a player on return to lobby | C | M |

_Status 2026-12-19: P5-01 to P5-07 and P5-09 built in a first pass. The host-side director fires one individual distraction (Printer Jam or Ringing Phone) every 60 to 120 s at whoever has had the fewest, never the same player within 60 s and never more than 4 per player; it hurries to 60 s gaps when someone still owes their 2, and fires the team Fire Drill at 60% of the case timer. A simulated 15-minute case for 2, 3 and 4 players (20 seeds each) always gives every player 2 to 4 distractions and exactly one drill. Printer Jam blocks the print queue until someone mashes E (6 presses solo, 4 with a helper, 1 if caffeinated). The phone mutes voices by 14 dB within 3.5 m while it rings; only the answerer hears the call (a case tip-off 1 time in 3, otherwise a joke). The Fire Drill sounds an alarm, rains sprinkler particles, gives 20 s to reach the green assembly point by the EXIT sign, locks stations for 25 s, and takes one sheet of paper from each player who didn't make it. Coffee: 5 s brew with steam, then 3 min of instant jam fixes and +10% speed. The Supervisor's intercom (speaker on the north wall) barks about jams, the phone, the drill and the paper budget; knocking on the locked door gets a bark too. Lobby: thrown props thunk, R spins your office chair, the phone gets prank replies, the printer prints silly cover pages. Office ghosts: anyone who joins after roles are handed out is see-through, walks through people, is heard by nobody (hears everyone), never receives evidence, printed sheets or board contents, and can Possess a prop (E, 10 s), Rattle furniture (R, 15 s) or Flicker a lamp (F, 30 s); they become normal players back in the lobby. 2 and 3-player autotests with a mid-case ghost joiner and the 4-player autotest pass. Simplified for now: sounds are synthesized placeholders; the jam is mashed at the printer itself (no panel animation yet); the tip-off is text only (voice lines wait for P6). P5-08 is Josh's playtest._

## Phase 6: Art and audio

**Exit test:** the slice looks like the target art style in every room and screen, sounds like an office comedy, and runs at 60 fps at 1080p on a GTX 1060-class GPU. (Steam moved out to its own phase, Josh 2026-12-19; now Phase 23 at the very end.)

| ID | Task | Owner | Size |
|---|---|---|---|
| P6-01 ✅ | Toon shader (2-band + rim) and inverted-hull outline material | C | M |
| P6-02 ✅ | Generate all slice props with Blender MCP (pipeline section 6), review contact sheets | C+J | L |
| P6-03 | Character polish pass on the scripted mockup: silhouette, weights, face decals | J | M |
| P6-04 | Cosmetics on final rig: 3 hats, 3 outfits, 3 accessories | C+J | M |
| P6-05 🟡 | Animation set: Claude scripts first-pass clips, Josh polishes key ones (pipeline section 7) | C+J | L |
| P6-06 ✅ | Office lighting, set dressing, comedic details (motivational posters, sad plant, label maker chaos) | C+J | M |
| P6-07 🟡 | Reveal sequence final: real anims, SFX stingers, typography | C | M |
| P6-08 ✅ | Audio: SFX set (thunk, string twang, stamp, printer, phone, alarm), lobby music loop, investigation tension loop | C+J | M |
| P6-11 🟡 | Performance pass: profile, batch, occlusion, target met | C | M |
| P6-12 ✅ | Flat cartoon style pass from `art/reference_art/`: tight outline that never floats off hard edges, shared runtime palette, warm key + cool fill lighting, SSAO, glow, two-tone walls | C | M |
| P6-13 ✅ | Board dressing pass from the corkboard concept (art list B14) | C+J | M |

_Status 2026-12-19 (first PR): P6-01 toon look (Godot toon diffuse, rim, inverted-hull outline overlay) on every prop, fixture and character; P6-02 25 slice props scripted with `nkta_helpers.py` and built headless with Blender 5.3 (contact sheet in the art list); P6-06 the office uses them, with carpet, cream walls, baseboards, ceiling panel lights, warmer lighting, desk lamps, the logo wall with the gold crest, filing cabinets, a waiting area, plants (one sad), motivational posters, the red wall countdown clock and label maker chaos. Audio, the reveal pass, animation clips and the performance pass follow in the next PRs._

_Status 2026-12-19 (second PR): P6-08 audio. `tools/make_audio.py` synthesizes every sound deterministically (numpy + ffmpeg) into `assets/audio/sfx/*.wav` and two seamless loops into `assets/audio/music/*.ogg`: office muzak for the lobby and vote (92 bpm, electric piano, walking bass, vibes) and a ticking D-minor tension loop for briefing and investigation. An `Audio` autoload builds Music and SFX buses, crossfades the loops by session state and keeps the reveal and results quiet so the stingers land. New hooks: board pin thunk, string twang, theory stamp, sticky note, paper off the board, a printer whirr for every page, vote blips, a stinger when the accusation hold starts, the solved fanfare and the sad trombone on the results, and a click on every button. Any file can be swapped for a recorded one with the same name. P6-07 reveal final: a turning starburst behind each agent, the name in big yellow outlined type, the tagline on a slanted red banner, a rising stinger per agent and a fanfare on the group shot. Still to come: real pose animations in the reveal (with P6-05), the jam panel animation, Supervisor voice lines._

_Status 2026-12-19 (P6-11 PR): performance pass. `--perf_report` prints draw calls, objects and primitives from 4 camera spots plus light counts. `PerfBudget` (src/render/perf_budget.gd) runs once after the office is built: small static clutter (under 0.45 m: keyboards, desk toys, tape labels, name plates) casts no shadow and is hidden past 11 m, and small Label3D text is hidden past 11 m. Players, pick-up props, printed sheets and the board are never touched. The sun uses 2 shadow splits over 24 m instead of 4. Only the sun casts shadows; the 6 ceiling lamps and 4 desk lamps don't. Measured headless (OpenGL, llvmpipe, so the fps there means nothing): desk view 715 → 237 draw calls and 106k → 37k primitives, overview 507 → 384 draw calls. Josh's GPU check (fps on his PC with `--perf_report`, 4 players) is the remaining part of P6-11._

_Status 2026-12-19 (P6-12 PR): style pass against Josh's reference art (`art/reference_art/`, rules in `docs/04_Art_Remodel_List.md`). The outline looked detached because low-poly meshes have split normals at every hard edge, so the inverted hull broke into separate shells pushed 12 mm off each face. `Toon.outline()` now gives each mesh a cached copy with a welded, corner-corrected hull direction (CUSTOM0) and its rest normal (CUSTOM1); the shader turns that direction with the skinned normal (so animated characters stay outlined) and sizes the line in screen pixels (about 2 px at 1080p, thinner far away). Every glb's embedded 24×1 palette strip is swapped at runtime for one uncompressed strip built from `Palette`; the imported strips were VRAM-compressed in 4×4 blocks, which smeared neighbouring swatches together and turned the desks, chairs and coffee machine near-black on Forward+. Lighting: warm key + cool lavender fill, softer shadows, SSAO, glow on the ceiling panels, and only floor-standing things cast shadows. Walls are two-tone with a slate wainscot. Palette: softer charcoal and black, blue-grey carpet, greige walls, lighter dark wood (Blender palette synced; the glbs don't need a rebuild because the runtime strip wins)._

_Status 2026-12-19 (P6-13): board dressing from the corkboard concept (`src/office/board_dressing.gd`). On the cork, behind the pin layer so pinned sheets always draw on top: red tacks on the header cards, a "CASE #___" sticky that follows the public briefing, a pinned city map with a red X, a "MOTIVE?" sticky, a "THEORY: WHO? HOW? WHY?" card and stray tacks. Under the board a marker tray. At the board's west end a credenza with a folder stack (CASE FILES / ARCHIVE / CLOSED CASES), a red LED desk clock that runs the case timer, the Nobody Knows mug, a magnifying glass and a pen cup. Six new Blender props (art list B14). Suspect portrait cards from the concept are left out on purpose: pinning suspects for free would change what the team has to dig up._

## Phases 9 to 13: Side rooms (one phase per room)

Added 2026-12-19 at Josh's request, built from the room references in `art/reference_art/`. Each room sits behind one of the office's locked side doors and turns one role's minigame into a place you walk into. Phase 9 builds what every room shares; Phases 10 to 13 can then go in any order (suggested: Interrogation first, it has the most comedy). Every room keeps the Rule of Three and the host-authority rules: evidence on a room's screens is only sent to the player holding that room's role, and everyone else in the room sees a "busy" screen.

### Phase 9: Side room groundwork

**Exit test:** 4 players can walk from the office through each side door into an empty, lit room shell and back, no fps drop in the office, and rooms open or stay locked per case.

| ID | Task | Owner | Size |
|---|---|---|---|
| P9-01 ✅ | Doors become doorways: a 6 × 5 m room shell behind each side door in the same scene (no loading screen); door opens with E; host decides which rooms a case unlocks (case JSON `rooms`) | C | M |
| P9-02 ✅ | Shared room kit in Blender (art list B13): shelving, archive boxes, wainscot panel, checker vinyl floor, ceiling panel, dome camera, Nobody Knows mug, crest poster, EVIDENCE folder, evidence tent, desk lamp, plant | C+J | L |
| P9-03 ✅ | Room lighting rig from the references: dim cool ambient, one warm hero lamp, screens as the brightest thing; office light spills through the open door | C | S |
| P9-04 ✅ | Room privacy: a room screen shows data only on the role holder's client; host-side checks + autotest that nobody else (and no ghost) receives it | C | M |
| P9-05 ✅ | Room audio: muffled office music through the wall, door open/close, room tone per room | C | S |
| P9-06 ✅ | Perf: rooms hidden while their door is shut and nobody is inside; each room under 150 draw calls | C | S |
| P9-07 🟡 | Case schema: `room_digs` reuse the Phase 3.5 dig engine (2-3 options, unlock rules); validator checks every room dig unlocks something reachable | C | M |

_Status 2026-12-19 (first PR): P9-01 to P9-06 built, P9-07 started. The four side doors are real doorways (`SideRoom` + `SideDoor` in `src/office/`): host-authoritative swinging doors with a creak and a thud, synced to late joiners. Lobby: anyone can open them. During a case only rooms in the case JSON's `rooms` list open (none yet, so they shut and lock at the briefing); you can always open a door from inside. Each room is a 6 × 5 m shell with lavender-grey walls over a slate wainscot, a checker vinyl floor, a ceiling panel, a warm hero lamp and a cool fill, plus the shared kit (12 new Blender props, art list B13): steel shelves of archive boxes, a dome camera, a crest poster, a plant, the metal table with an evidence folder, mug and numbered tent, a pendant lamp in Interrogation, and a "PARDON OUR DUST" sawhorse until each room's own phase. Music goes muffled while you're inside a room. Room dressing is hidden while its door is shut and you're outside. `SideRoom.host_viewers()` is the privacy gate every room screen must use (role holders only, never ghosts). Thrown props stay in a room instead of being rescued back to the office. The validator checks `rooms`; `room_digs` comes with the first room that has a minigame (P10). Autotest: rooms built, door opens in the lobby, a prop in a room isn't rescued, a roomless case locks every room, and room viewers are role holders only._

### Phase 10: Interrogation Room (west door, Lead)

Reference: `Interrogation Room Evidence Setup.png`. Metal table under a hanging lamp, camcorder on a tripod, a one-way mirror with an ON AIR light, height chart on the wall.

**Exit test:** the Lead can interview one suspect per case in the room, a teammate behind the glass helps spot the lie, and it unlocks a hidden statement in at least 4 of the 6 cases.

| ID | Task | Owner | Size |
|---|---|---|---|
| P10-01 ✅ | Room set (art list B01) built, dressed and lit to match the reference | C+J | L |
| P10-02 ✅ | Suspect stand-in: a character from the case's suspects sits across the table (mugshot cosmetics, talk and fidget clips) | C | M |
| P10-03 ✅ | Live interview: 3 rounds, each a stance choice (good cop / bad cop / silent) then 1 of 3 questions; a stress meter rises on lies | C | M |
| P10-04 ✅ | Behind the glass: a second player in the observation side sees the suspect's tells (only on their client) and can tap the glass to warn the Lead | C | M |
| P10-05 ✅ | Camcorder records the interview; the Lead can print one transcript page (counts against the paper budget) | C | S |
| P10-06 ✅ | Interview scripts for cases 01 to 06 + validator rules | C+J | M |
| P10-07 🟡 | Autotest: stance/question flow, privacy of tells, unlocks; Josh playtest | C+J | S |

_Status 2026-12-19 (first PR): P10-01 to P10-06 built, P10-07 autotest done; Josh's playtest is open. Every case now opens the Interrogation Room (`rooms: ["interrogation"]`). **Room set:** Interrogation Room B gets the metal table under the dome pendant lamp with a hard pool of light, two padded metal chairs, a camcorder on a tripod with a REC light aimed at the suspect, a mugshot height chart behind them, handcuffs, a tape recorder, a folder and photo prints on the table, an "INTERROGATION ROOM B" door sign and an ON AIR box outside that lights up during an interview (7 new Blender props, art list B01). The sawhorse is gone. **One-way window:** a 1.3 × 1.1 m window cut into the office's west wall next to the door: a mirror from inside the room, dark tinted glass from the office. The room shows through it even with the door shut. The NW floor plant moved out of the way. **Interview (`Interrogation`, host-authoritative):** the Lead uses the table and picks 1 of 3 suspects (one interview per case). Then 3 rounds of stance (good cop / bad cop / say nothing) and 1 of 3 questions. Each suspect has one sore question per round. Hitting it adds stress (good +1, silent +2, bad +3); any other question adds 1 only for bad cop. Stress 7 = lawyer, interview over. Stress 4 to 6 after round 3 = crack, which unlocks a hidden Lead statement through the normal unlock path. The culprit cracks into the existing "(cracked)" interview; each innocent cracks into a new "(rattled)" statement with a true admission and a pointer (12 new hidden items). So every case can unlock a hidden statement, whoever the Lead picks. **Behind the glass:** any teammate with a role (not the Lead, never a ghost) standing at the window gets the round's tell, which points at the sore question, and the stress meter, on their client only. The suspect fidgets harder on their screen as stress rises. [E] on the glass knocks, and only the Lead hears it. **Transcript:** after the interview the Lead can print the camcorder transcript once, for 1 paper. **Validator:** checks the script shape (3 × 3 questions, a script per suspect, sore 0 to 2, tell, lie, calm, crack line) and that each crack is a hidden Lead item; cracks count as unlockers. Case sheets list the full script for the GM. **Autotest:** room open for the case, only the Lead can open the interview, stand-in seated, crack unlocks the hidden statement and reaches the Lead, one interview per case, tells reach only teammates at the glass, the glass tap reaches the Lead, transcript costs one paper once; clients check they never get the Lead's view and only get the observer view at the glass._

### Phase 11: Forensics Lab (west door, Forensic)

Reference: `Forensics Lab_ Fingerprint Analysis.png`. Lab bench with microscopes and test tubes, a fingerprint-match wall monitor, a DNA analyser with a blue glow, biohazard bin, lab coat on a hook.

**Exit test:** the Forensic can run a full lab sequence on one sample per case and the result is visible only to them until printed.

| ID | Task | Owner | Size |
|---|---|---|---|
| P11-01 ✅ | Room set (art list B02) built, dressed and lit to match the reference | C+J | L |
| P11-02 ✅ | Microscope compare: pick the matching sample out of 3 under the lens | C | M |
| P11-03 ✅ | UV sweep: drag a UV lamp over an evidence item to find the hidden stain (1 real, 2 decoys) | C | M |
| P11-04 ✅ | Chemical sequencing: put 3 reagents in the right order; a wrong order foams over (comic SFX, 20 s cleanup) | C | M |
| P11-05 ✅ | Fingerprint wall monitor: animated "Match 87.4%" readout on the Forensic's client, "ANALYZING..." for everyone else | C | S |
| P11-06 🟡 | Lab content for cases 01 to 06; autotest; Josh playtest | C+J | M |

_Status 2026-12-20 (first PR): P11-01 to P11-05 built, P11-06 content and autotest done; Josh's playtest is open. Every case now opens the Forensics Lab too (`rooms: ["interrogation", "forensics"]`). **Room set:** a lab bench island with a microscope, test tubes, reagent bottles, a laptop, an instrument tray, a mug and an evidence folder. A counter under the fingerprint wall monitor holds the DNA analyser (with a blue glow), a second microscope and test tubes. Also a lab stool, a lab coat on a hook by the door, a yellow biohazard bin, a joke skull on the shelf, and "ANALYZE. IDENTIFY. CONNECT." under the lab's name (12 new Blender props, art list B02). The sawhorse is gone. **Lab sequence (`ForensicsLab`, host-authoritative):** one sample per case, run at the bench by the Forensic. (1) Microscope: pick the matching reference out of 3. (2) UV sweep: drag a UV lamp over the item; stains light up and show what they are; click the one that matters (1 real, 2 decoys). (3) Reagents: click 3 in order; a hint in the prompt gives the rules. A wrong pick locks the step for 10 s. A wrong reagent order foams over on the bench for everyone to see and hear, then locks for 20 s. Finishing unlocks a new hidden Forensic "Lab sequence" item (6 new items). It reaches only Forensic holders and prints like any other item. **Wall monitor:** the Forensic's client shows the step, then "Match 87.4% · PIE TENT TARP · Pending print". Everyone else sees "ANALYZING..." or "STANDBY". Answers never leave the host; the lab screen goes only to `SideRoom.host_viewers()`. **Validator:** checks the `forensics_lab` shape (3 options, 3 UV spots with positions, an order that uses each reagent once) and that it unlocks a hidden Forensic item. Case sheets list the full sequence. **Autotest:** lab open for the case, a non-Forensic is ignored, a wrong pick locks, a wrong order foams, the finish unlocks for Forensic holders only, the lab screen only goes to the Forensic, one sample per case; clients check that only the Forensic gets the screen and sees the readout._

### Phase 12: CCTV Room (east door, Intel)

Reference: `CCTV Evidence Review Room.png`. A 2 × 2 monitor wall, console desk, evidence locker with a keypad, evidence table with a bagged item and an evidence bag.

**Exit test:** the Intel player can scrub the feeds and catch the person who appears in two places in at least 4 of the 6 cases.

| ID | Task | Owner | Size |
|---|---|---|---|
| P12-01 ✅ | Room set (art list B03) built, dressed and lit to match the reference | C+J | L |
| P12-02 ✅ | Feed footage: 3 looping low-poly camera views per case rendered from the office kit (the 4th screen is a gag channel: the same pigeon, a screensaver, static) | C+J | L |
| P12-03 ✅ | Scrub minigame: one shared timeline slider for 3 feeds; mark the frame where a person is in two places at once (3 candidate marks per case) | C | M |
| P12-04 ✅ | Evidence locker: keypad code is found by another role (cross-role handoff, printed on a sheet); opening it unlocks a hidden item | C | M |
| P12-05 🟡 | CCTV content for cases 01 to 06; autotest; Josh playtest | C+J | M |

_Status 2026-12-20 (first PR): P12-01 to P12-04 built, P12-05 content and autotest done; Josh's playtest is open. Every case now opens the CCTV Room too (`rooms: ["interrogation", "forensics", "cctv"]`). **Room set:** a 2 × 2 monitor wall under "CCTV REVIEW" over a console desk with a keyboard, jog panel, two speakers, a desk lamp, a mug and a swivel chair; a "REVIEW. ANALYZE. FIND THE TRUTH." poster; an evidence locker whose right door swings open and carries the keypad; an evidence table with a paper evidence bag, a bagged (toy) pistol, a camera, tape and a numbered tent; a waste bin (11 new Blender props, art list B03). The Archive shares this room's +Z wall (P13 removed the 0.2 m overlap), so the monitor wall sits on it. **Feeds (P12-02):** each case has 3 cameras drawn flat in 2D in the office palette, washed to security-camera blue-grey: a place (gate, hall, room, lot, stage, garden, dock, street, stalls) and low-poly people walking their tracks, each tagged with how they look ("apron, paper hat"). The 4th screen is the gag channel: the same pigeon, a bouncing NOBODY KNOWS screensaver, static, in turn. The wall shows the feeds only on the Intel's client (looping the tape while nobody scrubs); everyone else sees INTEL EYES ONLY. **Scrub (P12-03, `Cctv`, host-authoritative):** at the console the Intel drags one timeline across all 3 feeds (or presses Play), snaps "Mark this frame" to one of 3 ▲ marks, then names who is in two places (1 of 3 suspects, with their look). Right unlocks a new hidden Intel "CCTV" item; wrong locks the tape for 10 s. The doubles: a cardboard standee, a looped lobby clip, a sweater on a hat stand, a mannequin backup singer, a wax figure, a little sister in a giant helmet. **Locker (P12-04):** 3-digit keypad (Rule of Three). The code is printed on one Field or Forensic item per case, so it has to be read out or printed. Right code swings the door open for everyone and unlocks a second hidden Intel item; wrong code buzzes, flashes red and locks for 5 s. Answers and codes never leave the host; footage and the keypad go only to `SideRoom.host_viewers()`. **Validator:** checks the `cctv` shape (window, cast looks and colours, 3 feeds with known scenes, tracks inside 0-1, 3 marks inside the window), that the answer mark shows only the answer suspect on two feeds and no decoy mark shows anyone twice, that each mark shows at least 2 people, and that the locker code is on a visible non-Intel item. Case sheets list the feeds, marks and code. **Autotest:** room open for the case, a non-Intel is ignored, a wrong mark and a wrong person both lock, a wrong code locks, both unlocks reach Intel holders only, footage only goes to the Intel; clients check only the Intel gets footage or the keypad, the Intel sees the match, and everyone sees the locker open._

### Phase 13: Records Archive (east door, Records Clerk)

Reference: `Records Archive Room.png`. Tall steel shelves of labelled archive boxes, a rolling ladder, filing cabinets and a reading desk with an arm lamp.

**Exit test:** a player can find the right file by date and code inside the 15-minute timer, and misfiling is funny, not frustrating.

| ID | Task | Owner | Size |
|---|---|---|---|
| P13-01 ✅ | **[J]** Decide who uses the Archive before role 5 exists (C2): any role, or only whoever has the fewest tools. **Josh, 2026-12-20: any role** (not one at a time) | J | S |
| P13-02 🟡 | Room set (art list B04) built, dressed and lit to match the reference | C+J | L |
| P13-03 ✅ | Find-the-file: 3 aisles (Financial, Personnel, Witness); pick the aisle, then the shelf, then the box (3 options each step), guided by a date and a code from case data | C | M |
| P13-04 ✅ | Rolling ladder: climb to the top shelf; sliding cabinets you can get stuck behind for 3 s (comedy, not a fail) | C | S |
| P13-05 ✅ | Misfiled gag: 1 in 3 boxes holds something silly (a sandwich, the Supervisor's fan mail) | C | S |
| P13-06 🟡 | Archive content for cases 01 to 06; autotest; Josh playtest | C+J | M |

_Status 2026-12-20 (first PR): P13-01 answered (any role), P13-03 to P13-05 built, P13-02 built and waiting on Josh's art pass, P13-06 content and autotest done; Josh's playtest is open. Every case now opens the Archive too (`rooms: [..., "archive"]`). **Room set (P13-02, art list B04):** 4 carriages of mobile shelving loaded with archive boxes run from the door side to the far wall, with red crank wheels facing the door, end tags (FINANCIAL →, PERSONNEL →, WITNESS →, CASE FILES), aisle headers and SEP - DEC / MAY - AUG / JAN - APR shelf labels inside each aisle, floor rails, a rolling library ladder, 3 filing cabinets, a box cart, a reading desk with an arm lamp, wire file basket, pen cup, mug, folders and a chair, the "RECORD ARCHIVES / Preserve. Protect. Solve." crest poster, a strip light and the shared room kit (4 new Blender props: PROP_MobileShelf, PROP_RollingLadder, PROP_BoxCart, PROP_WireBasket). The Archive now shares the CCTV room's wall instead of poking 0.2 m into it. **Find-the-file (P13-03, `Archive`, host-authoritative):** any role holder (never a ghost) uses the stacks to open the search screen: 1) crank open 1 of 3 aisles, 2) pick 1 of 3 shelves by the month the file was filed (Jan-Apr bottom, May-Aug middle, Sep-Dec top), 3) open 1 of 3 boxes by code. The aisle, date and code are printed on a visible item of another role, so someone has to read them out. The right box unlocks the case's hidden Archive file for the holders of the aisle's role only (Financial to the Intel, Personnel to the Lead, Witness to the Field), stamps FILE FOUND on the reading desk for everyone, and tells the finder where it went. A wrong box locks the stacks for 3 s. **Ladder and cabinets (P13-04):** the stacks are mobile shelving, so one aisle is open at a time, for everyone. Cranking a different aisle open while someone stands in the old one squeezes them in a half-shut aisle for 3 s (camera wobble, "SQUISHED!" toast), then pops them out at the aisle mouth. The top shelf only works from the rolling ladder, which always rolls to the open aisle; its one rider rides along. In the lobby, using the stacks just cranks them. **Misfiled gag (P13-05):** 1 in 3 wrong boxes (fixed per case) holds something silly: a warm half sandwich, the Supervisor's fan mail (he comes on the intercom about it), a duck in a trench coat, 37 left socks, a "World's Okayest Detective" trophy, a photo of the same box. The others hold dull paperwork. **Content (P13-06):** one Archive file per case, 2 per aisle, 3 on the top shelf (cases 001, 004 and 006). **Validator:** checks the `archive` shape (aisle, a "14 Oct" style date, 3 distinct box codes including the answer), that the file is a hidden item of the aisle's role and tool, and that the clue is a visible item of another role showing the aisle in capitals, the date and the code. Case sheets list the clue, shelf and boxes. **Autotest:** room open for the case, any role can search (a non-file role is shown the screen), cranking squeezes someone and lets go after 3 s, the top shelf needs the ladder, a wrong box locks, the file reaches only the aisle's role, misfiled gags exist, the ladder lets you down, the screen only ever goes to role holders, a ghost never gets it; clients check the screen never carries the answer and everyone sees the file found._

---

## Phases 14 to 21: Player research phases (before playtest, polish and Steam)

Added 2026-12-20 from Josh's Steam review research on Scam Line and Dale & Dawson Stationery Supplies. The full write-up, with what players liked, what they hated and how each point maps to a task, is in `docs/05_Player_Research_Steam_Reviews.md`. These phases come **before** the external playtest (Phase 7), the final polish (Phase 22) and Steam (Phase 23), so the playtest judges the improved game.

Rules these phases lock in (section 3 of the research doc): nobody sits idle; no busywork, every task can change what the team believes; voice-first, never voice-only; the board records and never solves; the office is not a waiting room; friend groups first; variety by mechanics, not names. The old rules still win: Rule of Three for every player choice, host authority (solution and contradiction pairs never leave the host, ghosts get no evidence), Who + How + Why in one accusation, the Supervisor is heard and never seen.

The order follows the research's priority list: investigation gameplay, networking, asymmetric information and the board, then the office, distractions, case variety and progression.

### Phase 14: Nobody sits idle (active investigation tasks)

From research R1 and Scam Line's "odd player out" complaint. Asymmetric information has a built-in idle risk: one role finishes and waits while the Lead works the board. This phase measures idle time and fills it only with work that changes the case.

**Exit test:** in a 4-player and a 3-player run of cases 001 to 003, the host log shows every player busy (a meaningful action in the last 45 s, or inside a dig, room task or the board) for 80%+ of the timer, and no player has a gap over 90 s.

| ID | Task | Owner | Size |
|---|---|---|---|
| P14-01 ✅ | Activity telemetry on host: log each player's meaningful actions (dig, print, pin, string, mark, room action, request answered) and idle stretches over 45 s; busy % per role and party size written to the playtest log (feeds P7-03) | C | M |
| P14-02 ✅ | Follow-up leads: a player with nothing open for 60 s gets a lead card at their station, drawn from case data (an untried dig of theirs, a verification job from a Doubtful board mark, a waiting request). Every lead points at something that can change the board; none is filler. Max 3 open leads per player | C | M |
| P14-03 ✅ | Request slips: from any station, pick a role (the other roles), 1 of 3 kinds (Where was someone? / Who touched something? / Why would someone?) and a subject (suspect or board item). The target station's request lamp lights and the slip shows on screen; answering it (print or tick "nothing here") credits both players. Works with no microphone | C | M |
| P14-04 ✅ | Assist actions: a second player can help another's dig or room task (hold the UV lamp, read out numbers, steady the ladder) to make it faster; no task ever *needs* two players. Built on the printer-jam helper pattern | C | M |
| P14-05 ✅ | Role balance check in the validator: every role (and every combined role at 2 and 3 players) holds at least one item on a key link for each of Who, How and Why, and no single role holds more than 40% of key-link items. Fix cases 001 to 006 where it fails | C | M |
| P14-06 🟡 | Party-size pass: use P14-01 data to rebalance combined roles at 2 and 3 players (which roles pair up, timer, paper budget); ghosts get a ghost-only goal ("haunt bingo": 3 pranks per case) so a late joiner isn't bored, still with no evidence data | C | S |
| P14-07 ✅ | Autotest: leads and request slips reach only their target, never carry hidden or solution data; telemetry runs at 2, 3 and 4 players | C | S |
| P14-08 | Playtest: re-ask P3B-15 ("does every role feel busy?") with the telemetry on | J | S |

_Status 2026-12-21 (first PR): P14-01 to P14-05 and P14-07 built; P14-06 built with starting values and waiting on playtest data; P14-08 is Josh's playtest. **Telemetry (P14-01, `Activity`, host only):** every meaningful action is counted per player (dig, print, compare, lab, theory, accuse, pin, string, note, mark, arrange, room action, request sent or answered, assist). A player is busy while they did one in the last 45 s, or while they have a station, room screen or the board close-up open, or watch the interview through the glass (clients report open screens; telemetry only). Idle stretches over 45 s are logged. At the end of every case the host prints `[activity] ...` with busy %, longest gap and actions per player, and appends one JSON line to `user://playtest_log.jsonl` (busy % per role and party size, exit test met or not; feeds P7-03). `python3 tools/busy_report.py` summarizes the log. **Leads (P14-02, `Leads`):** a role holder with nothing open and nothing done for 60 s gets a lead at their station (and on a small card at the right of the screen): a request slip waiting for them, an item they earned but haven't printed, a dig of theirs they haven't tried (one per tool first, for variety), or a side-room task for their role nobody has finished (interview, lab sample, CCTV scrub, locker, Archive file). Every lead is built from data that player already holds. Max 3; a lead disappears once it's done or no longer possible; "Go" jumps to the tool, "Dismiss" drops it. `host_add_verify_lead()` is the hook P15-02 uses for Doubtful marks. **Request slips (P14-03):** the station has a second row under the three tools: "Leads · Slips" and "Send a request slip". A slip picks a station held by someone else (the other 3 at 4 players), 1 of 3 kinds, and a subject: 1 of 3 suspects, or (toggle) 1 of the last 3 evidence sheets pinned on the board. The target's red request lamp on top of their monitor lights (lamp state is public, the slip isn't), their prompt reads "📨 1 request slip", and the slip shows on their screen. They answer by printing the item they last looked at (1 sheet, footer "for Bob") or ticking "nothing here" (free); both players are credited and the sender gets a toast. Max 3 waiting per station. **Assists (P14-04, `Assist`):** standing at a teammate's station while they work: "[E] Read out numbers for Bob"; at the lab bench: "Hold the UV lamp"; at the CCTV console: "Read out timestamps"; at the Archive ladder while someone is up it: "Steady the ladder". While the helper stays within 3 m, that task's wrong-pick locks and dig delays are halved. Helpers get a toast and the speed-up, never the task's data; ghosts can't help; tapping the interview glass also counts as an assist. **Role balance (P14-05):** each key link now says which question it answers (`answers`: who, how, why). The validator checks Who, How and Why are each covered, every player slot at 2, 3 and 4 players holds a key-link item, every key link crosses both players at 2 players (so each holds an item on the Who, How and Why links), and no role holds more than 40% of key-link items. All 6 cases failed it (forensic or intel held most links, field often none); their key links were re-picked from existing visible evidence, keeping the autotest's case 001 and 006 links. Read literally ("every role holds an item on each of Who, How and Why") the rule can't be met with 3 two-item links and 4 roles, so the 2-player crossing rule carries that part. **Party size and ghosts (P14-06):** `Roles.PARTY_TIMER` gives 2-player cases 15% more time and 3-player cases 5% more (starting values, to retune from the log); pairings and paper are unchanged until there's data. Office ghosts get a haunt bingo card: 3 pranks, one per power (rattle a named desk, a chair or the printer; possess something, or something near the board; flicker a lamp). Completing it gets a BINGO toast and a Supervisor bark. The card is text only, no evidence data. **Autotest (P14-07):** telemetry report at 2, 3 and 4 players; telemetry counts actions; an idle player gets a lead; leads cap at 3; strangers, bad kinds and bad subjects can't send slips; a slip reaches only the target role's holders and lights its lamp; the wrong role can't answer; answering credits both and clears the lamp; answering by print spends 1 sheet and labels the footer; no lead or slip carries the solution, a contradiction pair, an unearned item or another role's dig; an assist halves the waits and stops when the two walk apart; ghosts get no leads or slips and a bingo card with no case data; clients check every lead and slip they get is their own, and the ghost checks its card and its flicker square. Screenshots: `--p14_shots` (solo host, with `--fast`)._

### Phase 15: The board as the deduction system

From research R2 and Scam Line's "you can't trust what you hear". The board already pins, strings, notes, flags "?!" and scores key links (Phase 4). This phase makes it the place where the team's *beliefs* live: who found what, what is trusted, and what they are about to accuse. The game still never draws a connection for the players.

**Exit test:** a 4-player team can tell from the board alone who found each item, which items are trusted or thrown out, and what their WHO / HOW / WHY theory is; every case has 2 Same Event, Two Views pairs and at least 1 unreliable witness, and playtesters argue about at least one of them.

| ID | Task | Owner | Size |
|---|---|---|---|
| P15-01 ✅ | Attribution: every pinned sheet, sticky and string shows `SUBMITTED BY: NAME` in the player's cursor colour; printed sheets carry "printed by" in the footer; replicated with board deltas and the late-join full sync _(taken off the board again in P29-13)_ | C | S |
| P15-02 ✅ | Evidence marks (Rule of Three): Verified / Doubtful / Disproven rubber stamps, unmarked = not checked. Each mark shows who stamped it; Disproven adds a red cross and greys its strings; a Doubtful mark creates a verification lead (P14-02) for a role that can check it (case data `verifies`) _(taken off the board again in P29-13)_ | C | M |
| P15-03 ✅ | Theory slots WHO / HOW / WHY under the Theories header: pin theory cards or evidence into each slot. The accusation form shows the slots' contents as a reminder only: no auto-fill, no correctness hint, options still shuffled | C | M |
| P15-04 ✅ | Same Event, Two Views: case schema `two_views` pairs, where two roles get different accounts of one event (Field's witness: "red coat"; Intel's CCTV: "blue coat"). One is right, one is a lie or a mistake that a third item explains. Pairs are host-only like contradiction pairs. Validator: each side reaches a different role, the explaining item exists and is reachable. 2 pairs per case | C | M |
| P15-05 ✅ | Unreliable witnesses: witness reliability tells (wasn't wearing glasses, was asleep, owes the suspect money) that a dig can uncover; at least 1 per case; content for cases 001 to 006 | C | M |
| P15-06 ✅ | Pocket notebook (N): private notes in a small HUD notebook; "Post to board" turns a line into a sticky with attribution. Covers the research's "shared notes" without a 4th station tab | C | S |
| P15-07 ✅ | Board history and undo: a short "who did what" strip at the board edge, undo for your own last action, host-validated _(taken off the board again in P29-13)_ | C | S |
| P15-08 ✅ | Readability: colour-blind-safe string colours with a pattern per type, "find on board" highlight from a station, mark icons readable at 3 m | C | S |
| P15-09 ✅ | Content pass: add `two_views`, witness tells and `verifies` to cases 001 to 006; case sheets updated; validator | C | M |
| P15-10 ✅ | Autotest: attribution and marks stay in sync at 4 players editing at once; no client receives `two_views` pairing or the solution | C | S |
| P15-11 | Playtest: does the team trust the board? Is Two Views fun or confusing? | J | S |

_Status 2026-12-21 (first PR): P15-01 to P15-10 built; P15-11 is Josh's playtest. **Attribution (P15-01):** every pinned sheet shows `SUBMITTED BY: NAME` under it, every sticky shows `BY NAME`, every string carries a small tag with its type glyph and the name, all in that player's cursor colour. The name and colour are stored in the board entry when it is made, so they replicate with the deltas and the late-join full sync and survive the player leaving. Printed sheets (findings, slip answers, theory cards) carry `PRINTED BY NAME` in the footer. **Marks (P15-02):** on the board, 1 / 2 / 3 stamp an evidence sheet Verified / Doubtful / Disproven (the same key again takes it off; unmarked means nobody checked it); anyone on the case can mark, theory cards keep their Lead-only Open / Supported / Disproven stamps on the same keys. The stamp shows who marked it. Disproven greys the paper, adds a red cross and greys and thins every string on it. The first Doubtful mark on an item sends a verification lead (P14-02) to the holder of the role named in the case's host-only `verifies` map (default: the item's own role and tool). **Slots (P15-03):** three dashed red frames, WHO? HOW? WHY?, along the bottom of the EVIDENCE zone; anything dropped in counts. The accusation form shows each slot's contents above its row as a grey reminder line only: nothing is pre-picked and the options stay shuffled. **Two Views (P15-04/05/09):** every case has 2 `two_views` pairs and 1 `witness_tells` entry, host-only like contradictions; strung together, a pair flags ?! on 1 and 2-star cases without saying which side is right. Pair V1 reuses an existing cross-role clash (a suspect's statement vs a record or witness) and names the item that explains it. Pair V2 is new in every case: a visible Field witness (Darla the funnel cake vendor, Mr. Fenwick next door, tipsy Bunny Ashcombe, eyes-closed Brenda, dozing Captain Hal, contact-less Mr. Delgado) contradicts a true Intel or Forensic record, and a new Field re-interview (D15) uncovers the reliability tell as a hidden follow-up statement. The validator checks 2 pairs per case, sides reaching different roles, a reachable third explaining item, the witness being the wrong side of a pair explained by its tell, the dig unlocking it, and a `verifies` entry for every pair side; case sheets list all of it in the GM key. **Notebook (P15-06):** N during a case opens a private pocket notebook (lines stay on your machine); "Post to board" puts a line up as an attributed sticky in a free spot of the EVIDENCE zone. **History and undo (P15-07):** the board close-up shows the last 6 actions in a strip at the left edge, in each player's colour; U (or Ctrl+Z) undoes your own last action (pin, move, string, retype, cut, note, mark, stamp), refused by the host if anyone changed that thing since. **Readability (P15-08):** Okabe-Ito colours (supports vermillion, contradicts blue, linked white) plus a pattern per type (solid, zig-zag, dashed) and a glyph on the tag (+, vs, =); marks use 44 pt outlined text (about 9 cm tall, readable at 3 m); a station's evidence viewer says whether an item is pinned, by whom and how it is marked, and "📌 Find on board" bounces a yellow arrow over it for 10 s. **Autotest (P15-10):** host checks on case 001 for attribution, printed-by, marks, the Doubtful lead, two_views flag and secrecy, slots, undo (including refusal after someone else's move), the history cap and notebook posts; on case 006 every client marks the same sheet and posts a notebook line at once, then all boards must hash the same (now including names and marks) and carry attribution and no two_views data. Passes at 2, 3 and 4 players and with a ghost. Screenshots: `--p15_shots --fast` (solo host). Simplified for now: stamps, slot frames and tags are drawn in code (art list B25); the history strip lives in the close-up UI rather than on the cork itself._

### Phase 16: Sessions that survive bad connections

From research R6 and Scam Line's Steam Deck disconnect reviews. Everything here works on today's IP transport, so it is in place before Steam (Phase 23) swaps the transport underneath.

**Exit test:** a client killed mid-case rejoins within 2 minutes and gets their role, unlocked evidence and board view back; a host crash mid-case can be resumed with the same team and the same time left; the host can kick, ban and lock the lobby; 3 cases back to back at 150 ms latency and 5% packet loss end without desync.

| ID | Task | Owner | Size |
|---|---|---|---|
| P16-01 ✅ | Player identity: a persistent random player id in `user://profile.json`, sent on join, so a returning player is recognised over IP (and later mapped to the Steam id) | C | S |
| P16-02 ✅ | Reconnect to role: a dropped player's role slot is held for 3 minutes; on rejoin they get their role, every item they had unlocked, open leads and requests, and a board full sync, not ghost status. Their carried sheet drops at their desk. If they don't return, the host can hand the role to a teammate (combined-role rules; that teammate then receives that role's evidence) | C | L |
| P16-03 ✅ | Drop handling: "X lost connection" toast and intercom bark, seat and carried item freed, the host can pause the case timer while someone reconnects (once per case, up to 2 minutes) | C | S |
| P16-04 ✅ | Host crash resume: the host writes an in-progress case snapshot every 30 s (`user://resume.json`: case, time left, unlocks, board, prints, scores). On relaunch the host is offered "Resume case 004 (11:20 left)" and the team rejoins into their roles. No mid-case host migration: moving the case to a player's machine would hand them the solution | C | M |
| P16-05 ✅ | Host controls: player list in the host's Esc menu with kick, ban (for the session), lock lobby, max players, optional lobby password for IP joins; a kicked or banned player can't rejoin that session | C | M |
| P16-06 ✅ | Smoother joins: joining during vote, reveal or results waits in the office instead of popping in mid-animation; mid-case joiners stay office ghosts | C | S |
| P16-07 ✅ | Network soak autotest: forced disconnect + rejoin mid-case, host crash + resume, 3 cases back to back, 150 ms + 5% loss; checks privacy (a rejoiner gets only their role's data) | C | M |
| P16-08 | Playtest: pull a network cable mid-case on purpose | J | S |
| P16-09 ✅ | Smooth objects over the network: other players, carried and thrown items, racing chairs, office characters and board cards move steadily on every screen; your own grabs, throws, put-downs and card drags show at once. Measured by `python3 tools/net_smooth.py` | C | M |

**Built (P16-01 to P16-07).** The exit test runs as `python3 tools/net_soak.py`. Choices worth knowing:
- The host checks a player's id, version and password during the connection handshake, so nobody receives game data before being let in. Player ids are never shown or sent to other players.
- Kick and ban both last until the host closes the office. Ban also blocks the address.
- Pausing stops only the case clock; people can keep working. It restarts by itself when everyone is back.
- A role can be handed over once its 3 minutes are up, or right away after a kick. If the original player turns up later, they are an office ghost until the lobby.
- A resumed case keeps its clock stopped until the whole team is back, or until the host starts it.

**Built (P16-09).** How movement travels now (`src/net/net_smooth.gd`):
- Updates carry the sender's clock and are played back 0.07 to 0.17 s late, depending on the line, so there is always a next one to glide to.
- Something in a hand is never sent. It follows the holder's hand on every screen.
- Your own grab, throw or put-down shows at once as a guess, and the host's answer takes over. If somebody else was faster, the thing goes to them.
- The host still decides everything, and checks reach against the newest position it has, not the smoothed one.

### Phase 17: Voice, comms and settings you can rely on

From Scam Line's audio and performance complaints and the research's top takeaway: never depend on perfect communication. Voice is the preferred way to play, never the only one. Already built: proximity Opus voice (TwoVoIP) with 3 modes on M (open mic, push-to-talk on V, muted) and the WebRTC denoise conditioner.

**Exit test:** a new player can pick their mic, test it, set push-to-talk and turn one loud friend down in under a minute; a player with no mic can follow and help a whole case; the game idles under 30 fps and light GPU use when the window is in the background.

| ID | Task | Owner | Size |
|---|---|---|---|
| P17-01 ✅ | Settings menu shell (Esc and main menu): Audio, Voice, Video, Controls tabs, saved to `user://settings.json`, applied live | C | M |
| P17-02 ✅ | Voice settings: input and output device pick, mic test with level meter and "hear yourself" loopback, voice mode (open mic / push-to-talk / toggle), sensitivity threshold, noise suppression level (TwoVoIP's WebRTC conditioner) | C | M |
| P17-03 ✅ | Per-player volume and mute in the player list; settings remembered per player id (P16-01) | C | S |
| P17-04 ✅ | Speaking indicators: a small icon over talking heads and in the player list; "can't hear you" flag a teammate can raise on someone | C | S |
| P17-05 ✅ | Quick comms: a 3-option comms wheel (Need help here / Found something! / Check the board) next to the existing ping; shows as a speech bubble and a chat-log line | C | S |
| P17-06 ✅ | Typed chat (Enter) as a fallback: global, short lines, shown in a fading chat log and as speech bubbles; off for ghosts during a case (they must not leak to the living) | C | S |
| P17-07 ✅ | Video and performance settings: frame cap (30 / 60 / uncapped), vsync, background throttle when unfocused (low frame cap + low processor mode), quality presets (Low / Medium / High), render scale; meets the research's GPU complaint | C | M |
| P17-08 ✅ | Audio mix: master, music, SFX, voice sliders; music ducks under voice | C | S |
| P17-09 | Playtest: one player plays a full case with no microphone | J | S |

**Built (P17-01 to P17-08).** Choices worth knowing:
- The microphone was never switched on before this phase (Godot's `audio/driver/enable_input` was off), and push-to-talk could not open the mic. Both are fixed and were checked with a virtual microphone.
- Talk modes are open mic, hold V, or V switches it on and off. M is now a plain mute.
- Volume and mute per player are remembered under a one-way hash of the player id, because the id itself must stay secret.
- Quick calls are on C (hold, flick, let go, or 1 to 3). "Need help here" also pings where you're looking.
- Chat works from the station screens too. Ghosts can read it during a case but not write, the same rule as voice.
- "I can't hear them" tells that player to check their mic and clears itself after a minute.
- The Esc menu is now Resume, Settings, Leave. Leaving and quitting are one step further in.
- Key rebinding is not part of this phase; the Controls tab lists the keys, mouse speed and an up/down flip.

### Phase 18: An office worth hanging out in

From research R3 and Dale & Dawson's "downtime" complaint: the office is not a waiting room. Activities are lobby-only: they lock during INVESTIGATION like the wardrobe ("No darts during work hours!"), while throwing things stays allowed. Every activity works solo, so the first player in has something to do while friends join. Each step keeps the Rule of Three.

**Exit test:** in a 20-minute lobby with 4 players and no case picked, every player tries at least 3 activities and the high-score board has an entry from each; nothing from an activity reaches or changes a case.

| ID | Task | Owner | Size |
|---|---|---|---|
| P18-01 ✅ | Activity framework: lobby-only activity base (start, score, end, lock in INVESTIGATION), high-score board on the wall saved in the host's `agency.json` | C | M |
| P18-02 ✅ | Paper basketball: crumple a misprint from the recycling box, 3 bins at 3 distances, streak counter, "nothing but net" bark | C | S |
| P18-03 ✅ | Photocopier selfie: sit on the copier, pick 1 of 3 poses, it prints a halftone copy of your character (SubViewport) you can carry and pin on the doodle board | C | M |
| P18-04 ✅ | Office chair racing: taped course on the carpet, 3 laps, 2 to 4 players, lap times on the high-score board | C | M |
| P18-05 ✅ | Paper airplanes: fold 1 of 3 designs (dart, glider, "the brick"), throw, longest flight record, bonk bark on a head hit | C | S |
| P18-06 ✅ | Darts: dartboard in the break area, 3 darts per turn, simple 301 for 1 to 4 players | C | S |
| P18-07 ✅ | Coffee orders: the Supervisor orders ever sillier drinks over the intercom; make it at the machine in 3 steps (cup, brew, extra); streak count | C | S |
| P18-08 ✅ | Filing challenge: 2 players sort falling sheets into 3 cabinets in 45 s, co-op or versus | C | S |
| P18-09 ✅ | Break area: a couch, vending machine (random snack drop) and water cooler chat spot as a hangout; new props in art list B23 | C+J | M |
| P18-10 | Playtest: a lobby session with no case for 15 minutes | J | S |
| P18-11 ✅ | Bigger role rooms (Josh, 2026-12-21): the four side rooms grow by half, from 30 m² to 45 m² (7.5 × 6 m), to leave space for later phases | C | S |
| P18-12 ✅ | The Lead works at the central island (Josh, 2026-12-21): the role is claimed there, and the Lead has no desk | C | S |
| P18-13 ✅ | Case drawers in the island: Cases A (Easy), B (Harder), C (Hardest), one per difficulty, with sticky notes; the folders lie inside | C | S |
| P18-14 ✅ | Every desk by its own room: Forensics takes the old Lead desk by the lab, Intelligence sits by CCTV, Field by Interrogation | C | S |
| P18-15 ✅ | A free fifth desk for a fifth player, with an "Out for lunch" placard for now | C | S |
| P18-16 ✅ | Supervisor's office: desk, chair, intercom, mug and blinds that react to the office | C | M |

**Built (P18-01 to P18-09, P18-11).** Choices worth knowing:
- The Break Room is a new 14 × 10 m room behind the south wall, next to the coffee machine. It holds every activity, and it is locked while a case is on (`src/office/break_room.gd`, activities in `src/break/`).
- When a case starts, every toy goes back in its box, open games end and photocopies are thrown away. Activities never read or write case data.
- The whiteboard shows the top 3 of each activity and who tried how many tonight. Scores belong to the player (the public id tag), not the name, and are kept in the host's `agency.json`.
- Every activity works alone: races become time trials, filing has a solo mode, darts counts how few darts you need.
- Darts ends at zero or below, with no exact finish needed. Races count a lap only when all 12 parts of the track are driven inside the tape, so cutting through the lounge doesn't work.
- The office coffee machine is unchanged (it still gives the in-case buff). The Supervisor's orders are made at the Break Room's own coffee bar.
- The waiting-area armchairs moved from the office into the Break Room lounge.

**Built (P18-12 to P18-16).** Choices worth knowing:
- A drawer opens for everyone, only in the lobby, and shuts by itself when a case starts. It is sorted by the case's `difficulty` (1 to 3) and holds up to 6 folders.
- The fifth desk has no role: its computer is off, and anyone can sit there.
- The blinds are shut most of the time. They open while the phone rings (and 3 s after) and in the last minute of a case; a few slats part on a knock, during a printer jam, and at random every 35 to 80 s; they stay shut during a fire drill. The host decides, so everyone sees the same (`src/office/supervisor_room.gd`).
- The Supervisor stays unseen: his chair always has its back to the glass. P19-03 can drive the same blinds.

### Phase 19: The Director and the office's personalities

From research R5, section 7B and Dale & Dawson's environmental comedy. Already built: the host distraction director (Phase 5) with fair spacing, one Fire Drill, the coffee buff, the Supervisor intercom and office ghosts. This phase makes it adaptive, gives it moods and fills the office with recurring characters. The Supervisor stays an unseen voice.

**Exit test:** a struggling team (few unlocks at half time) sees clearly fewer interruptions than a cruising team in the simulated 15-minute case; each Supervisor mood feels different in playtest; players can name at least two NPCs after one session.

| ID | Task | Owner | Size |
|---|---|---|---|
| P19-01 ✅ | Adaptive pacing: the Director scores progress (unlocks, key links pinned, theory slots filled) against time left, idle players and open distractions. Quiet first 3 minutes; ramps after; backs off when the team is struggling; never more than 1 open distraction per player and 1 team event at a time; idle players are preferred targets. Simulation test for 2, 3, 4 players | C | M |
| P19-02 ✅ | Supervisor moods (one per case, on the briefing; a case can pin one): Micromanager (status demands), Bureaucrat (forms), Chaos Coordinator (more team events), Slacker (fewer, pointless distractions) | C | M |
| P19-03 ✅ | Status update demand: the intercom asks for an update; the Lead answers at the intercom with 1 of 3 replies; a convincing one buys quiet, a bad one brings a 3-box Bureaucrat form. The Supervisor's blinds may snap open and shut; he is never seen | C | S |
| P19-04 ✅ | Recurring NPCs (simple wander + interaction, art list B24): Janitor (mop cart; may return a dropped sheet or remark that a dig is untried, never new data), Receptionist (front desk voice, routes calls, "visitor" drop-offs of a sealed statement = a hidden item via case data), IT Technician (fixes the computer crash, faster with coffee), The Intern Who Knows Nothing (useless advice, never about the solution) | C+J | L |
| P19-05 ✅ | New interruptions pulled forward from C3: computer crash (hold E to reboot or fetch IT), power cut (team event: screens off, torches on, 20 s), surprise delivery (parcel blocks a desk), coffee spill (slip zone, mop it up), evidence spill (bumping the sheet tray scatters sheets) | C | M |
| P19-06 🟡 | NPC and Supervisor voice line sets (placeholder text-to-bark, recorded lines in Phase 22) | C+J | S |
| P19-07 ✅ | Autotest: NPC hand-offs send nothing to ghosts or wrong roles; Director caps hold | C | S |
| P19-08 | Playtest: one case per Supervisor mood | J | S |
| P19-09 ✅ | Cat and mouse chase (Josh, 2026-12-22): the office's resident mouse makes a run for it and the resident cat goes after it, across the floor and over the desks, moving papers around. A team event; anyone can grab the cat to end it | C | M |

**Built (P19-01 to P19-07).** Choices worth knowing:
- The Director's rules are plain functions in `src/case/pacing.gd`, used by both the live game and the simulated cases. In a simulated 15-minute case with four players, a team that falls behind gets about 2 individual interruptions in the second half; a cruising team gets about 7 (about 1 and 5 with two players). At most 5 per player per case.
- Quiet time is the first 3 minutes, or the first quarter of a very short case. Nothing new starts in the last 45 seconds.
- Moods come out of a shuffled bag, so four cases in a row show all four. Case 006 pins the Micromanager. `--mood=slacker` (or `micromanager`, `bureaucrat`, `chaos`) forces one for a playtest.
- Each mood likes one kind of answer (numbers, procedure, drama or brevity) and can't stand another. The three replies always hold the one he likes and the one he hates. The briefing blurb hints at it.
- A good status update buys 90 seconds of quiet. A bad one, or none, puts a form on the Lead: three boxes at the front desk, and no printing for the Lead until it's filed (or 75 seconds pass). Any teammate may fill it in.
- The visitor's envelope is a new hidden Field statement in each of the six cases. It clears an innocent suspect and never names the culprit.
- Evidence spill: the printer now has an out tray. Running past it scatters what's lying there; walking doesn't.
- The Janitor's remark about an untried minigame goes only to a player who already has that minigame.
- The cat (Deadline) sleeps on the filing cabinets and the mouse (Crumbs) lives in a hole under the board. A chase takes 12 to 16 seconds and always crosses the island plus two random desks, never one with a parcel on it. It takes turns with the Fire Drill and the power cut, so there is still only one team event at a time.
- The cat knocks real printed sheets (and mugs) off its path, and they never leave the office; the Janitor brings paper left on the floor back to the island. The blank sheets that fly up at each desk are only for show. Pinned and held papers are safe.
- The host plans both routes once and every player's game plays them back, so the chase carries no case data and almost no network traffic (`src/case/cat_chase.gd`).
- Recorded lines (Phase 22) drop in as `assets/audio/voice/<who>_<set>_<number>.ogg`; until then each character mumbles at their own pitch.

### Phase 20: Case variety and replay

From research R4 and both games' repetition complaints. Variety comes from **how a case plays**, not new names. Our cases stay comedic. The accusation stays Who + How + Why for every category.

**Exit test:** 4 categories each have a working signature mechanic and a case; replaying the same case twice changes red herrings, codes and decoys; a new case goes from template to validated in one working day with the authoring kit.

| ID | Task | Owner | Size |
|---|---|---|---|
| P20-01 ✅ | Case `category` in schema and folder UI (category stamp): Murder (comedic), Missing person/pet, Theft, Corporate espionage, Blackmail, Heist, Cold case, Serial; tag cases 001 to 006; validator knows each category's required evidence mix | C | S |
| P20-02 ✅ | Signature mechanic per category, first four: Missing (last-seen trail: order 3 sightings, pick where they went), Espionage (leak trace: 3 copies of a memo, find the tell-tale typo), Theft (getaway route: 1 of 3 exits checked against keycards and CCTV), Murder (time-of-death window: 1 of 3). Each plugs into the dig engine and unlock rules | C | L |
| P20-03 ✅ | Per-run variation ("C6 lite"): each run re-rolls red herrings from a pool, the locker code, CCTV decoy order, suspect order and small suspect details; culprit fixed. The validator sweeps 50 seeds per case | C | M |
| P20-04 ✅ | Cases 007 to 010, one per new mechanic (themes from C1) | C+J | L |
| P20-05 ✅ | Case authoring kit: `tools/new_case.py` scaffold, template JSON + case sheet, authoring checklist in `docs/CASES_README.md`; target one new case per month after launch | C | M |
| P20-06 ✅ | Special conditions, first 3 from the C1 library (one role muted, paper budget of 2, "the printer only prints in landscape"), shown on the folder | C | S |
| P20-07 ✅ | Later categories (Blackmail, Heist, Cold case, Serial) designed on paper with their mechanics, for C1 | C | S |
| P20-08 | Playtest: one case per new category, one replayed case | J | S |

**How it was built (P20-01 to P20-07):**

- New cases: 007 The Button Job (theft, a museum), 008 Twelve Minus One Penguins (missing, a zoo), 009 The Sauce Must Not Leave (espionage, food trucks), 010 Murder at the Talent Show (murder, a cruise ship). Themes and jokes are Claude's, for Josh to judge.
- The special conditions sit on 008 (lost voice), 009 (paper shortage) and 010 (sideways printer). A lost voice never hits a solo player.
- Each signature minigame lives on one role's computer, and the deciding fact always belongs to a teammate across the 2-player split.
- The host deals each run from a seed (`src/case/case_variation.gd`). It remembers the last one per case, so a replay always has another false witness and another locker code. Clients never learn the seed.
- `tools/case_variants.py` deals the same way for the validator; `tools/check_variants.py` fails if the two ever differ.
- `python3 tools/new_case.py "Title" murder` starts a case. Drafts live in `data/case_drafts` and never load in the game.
- The later categories are in docs/08_Later_Categories.md, with a suggested order: Blackmail, Heist, Cold case, Serial.

### Phase 21: Archive, titles and cosmetics

From research section 7A and 7C and Dale & Dawson's customization praise. Gives players a reason to come back to *this* agency.

**Exit test:** after 5 cases the Case Wall tells their story (including the worst mistake), every player has earned at least one title, and at least one cosmetic has been unlocked and worn.

| ID | Task | Owner | Size |
|---|---|---|---|
| P21-01 ✅ | Case Archive records: every case (solved or failed) stores number, title, category, players and roles, time taken, score, the accusation made, a "worst mistake" line ("FAILED. Incorrectly accused the mayor's wife."), board snapshot, and a team photo taken on the results screen | C | M |
| P21-02 ✅ | Read the wall: walk up to any Case Wall frame and open its record; an archive binder holds older cases when the wall is full; ties into the Records Archive room when it exists | C | S |
| P21-03 ✅ | Player titles: the host computes per-case stats (prints, pins, strings, marks, digs, coffees, wrong accusations); titles like The Human Filing Cabinet, Timeline Terrorist, Chief of Misidentification are earned, shown as the reveal tagline and on the Case Wall, saved in each player's profile | C | M |
| P21-04 ✅ | Cosmetic unlocks from agency reputation and titles; locked items show their unlock rule | C | S |
| P21-05 ✅ | Wardrobe expansion (pulls from C4): pants, shoes, glasses, ties and lanyards; more items per category if Josh agrees (open question Q20); models in art list B06 | C+J | L |
| P21-06 ✅ | Office growth, first 3 unlocks from C5 (kitchenette, bigger board panel, trophy shelf), visible next lobby | C+J | M |
| P21-07 | Playtest: 5 cases in one session, then look at the wall together | J | S |

**How it was built (P21-01 to P21-06):**

- A record is filed the moment a case ends (`Agency.record`, `src/case/case_records.gd`), solved or failed. Old `agency.json` files get record numbers and keep working; they just have no photo.
- The results paper has two pages. Page one is the front page as before. [Space] turns to page two: the worst mistake as the headline, the team photo, titles handed out, and what they opened. Everyone picks one of three poses for the photo. A second [Space] goes back to the office.
- The team photo is never sent. The record keeps what everyone wore and how they stood, and each machine takes the photo again (`TeamPhoto`).
- Cases can be replayed, so the accusation and the board picture of an old case are **sealed** for anybody who wasn't on that team. The host decides this for each reader. The wall shows only the photo, titles, score and worst mistake.
- The Case Wall shows the last five cases. The binder beside it, and a second one in the Records Archive, list the last 200. Both can be read between cases only.
- 14 titles (`src/case/titles.gd`). A case gives a player at most one, and each title goes to one player per case, new ones first. The first case that earns somebody nothing makes them "Technically Present", so everyone has a title after one case. The newest one is worn straight away; the wardrobe changes it. Worn titles replace the role tagline in the reveal. Board marks were removed in Phase 29, so nothing counts them.
- Clothes (`src/player/closet.gd`): 6 kinds with 6 choices each. The first three are always free; the rest need reputation (5 to 60) or a title. Your best agency counts, so clothes you unlocked come with you to a friend's office. The host checks every change.
- Office growth (`src/office/office_growth.gd`): trophy shelf at 10 reputation (one cup per gold badge, up to 10), kitchenette at 20, bigger board at 35 (1.8 m more cork at the west end, "Loose ends"). Things only appear between cases.
- Pictures: [archive](img/p21_archive.jpg), [clothes](img/p21_clothes.jpg), [models with their plans](img/p21_models.jpg). To take them: `-- --host --screenshot=/tmp/x --p21_shots`. Checks: `src/dev/p21_test.gd` inside the autotest.

## Phases 24 to 27: Role-based evidence (the identity of Nobody Knows)

Added 2026-12-21 from Josh's role-based evidence design (`01_Vertical_Slice_Design.md` section 18). These phases make every role physically discover, process, package and carry its evidence to the board, so the board is the only place the whole truth exists. They come after Phases 16 to 21 and **before** the external playtest (Phase 7), so testers judge the game with its full identity. The old rules still win: Rule of Three for every choice, host authority (solutions, contradiction pairs, chains and reliability grades never leave the host, ghosts get no evidence), one Who + How + Why accusation.

### Phase 24: The evidence chain

Every department's evidence goes through one chain: receive, discover, capture, process, package, carry, pin, connect, judge (design 18.2).

**Exit test:** in a 4-player run of case 001, every key-link item needs at least one action beyond reading it on a screen before it can reach the board; every pinned item shows its evidence number and origin label; every case has 3+ cross-department chains, and each department starts at least one.

| ID | Task | Owner | Size |
|---|---|---|---|
| P24-01 ✅ | Evidence numbers and origin labels: the host assigns `EVIDENCE #NNN` when an item is first packaged; the label shows type, discovered by (department), processed by (player), source, result, confidence and status (live from marks). Replicated with board deltas and the late-join sync | C | M |
| P24-02 🟡 | Physical item types: the 15 looks in design 18.3 (photo, bag, fingerprint card, lab report with coloured header, statement, transcript, CCTV still, green-bar financial report, dot-matrix phone log, folded map, timeline strip, suspect profile, sticky, theory card, red X card) as document-generator templates, readable at 3 m. Models in art list B27 | C+J | M |
| P24-03 ✅ | Packaging: a label printer in each department; physical samples go into a clear evidence bag with their report and photo as **one** carried item; bags are free, report pages still use the paper budget | C | M |
| P24-04 ✅ | Inconclusive results: case data `inconclusive` on a dig or lab outcome, with a follow-up (better sample, re-run, or a request to another role). Prints INCONCLUSIVE and opens a lead. Validator: never the only path to a key link without a follow-up; never random | C | M |
| P24-05 ✅ | Result-driven leads: case data `leads_from` on items, so finishing one offers up to 3 named follow-ups through the Phase 14 lead system (design 18.7) | C | S |
| P24-06 ✅ | Cross-department chains: case schema `chains` (first role's item unlocks the second role's dig), the finished item credits both departments; the 6 chain kinds in design 18.6. Validator: 3+ chains per case, each department starts one; content for cases 001 to 006 | C | L |
| P24-07 ✅ | Handling comedy (player-driven only): one tack through two sheets (they move together until split with E), grabbing the wrong tack pulls a string off, two players grabbing one report tug for it. Nothing is ever destroyed; dropped items are rescued to a desk | C | S |
| P24-08 ✅ | Autotest: labels and leads carry no solution, chain unlocks reach only the target role, inconclusive results never dead-end, ghosts get nothing | C | S |
| P24-09 | Playtest: does carrying evidence to the board feel like progress, or like chores? | J | S |

**How it was built (P24-01 to P24-08):**

- **Number and label.** An item gets the next number the first time it is packed and keeps it on every copy. The label shows the number, the type, the department (both, for something two of them found together), who packed it and one honest state: NOT COMPARED, NO MATCH YET, LAB TESTED, CROSS-CHECKED, ON RECORD, NOT CHECKED, ON FILE or INCONCLUSIVE. It says how things stood when it was packed; pack it again and the new copy says more. On the board only the number shows, as a small tag in the department's colour. Point at a piece for the rest. There is no confidence percentage yet: that comes with the print database (P25-03). A matched print says whose it is.
- **Looks** (`EvidenceType`, `PageLook`, `BoardPiece`): signed lined statement, stapled transcript, ruled print card, sealed bag, coloured lab report, grey CCTV still with the time burned in, green-bar money records, dot-matrix call log, folded map, ruler strip for MATCH cards. Money records used to be newspaper cuttings on the board. The suspect profile, sticky note and theory card already existed. The red X card waits for P26-08, which decides what may trigger it now that the board has no "?!".
- **Packing** (`PackUI`): "Pack it" on the computer opens the desk. Drag the label onto the thing (or press Space). Paper comes out at the shared printer as before. A real thing comes out bagged on its own department's desk, even while the printer is jammed. Everything still costs one sheet.
- **Inconclusive.** One of the three lifts in every case is a smudge. It prints INCONCLUSIVE, closes that minigame and opens "Clean it up", which gets to the same print the long way round. Never random, never a dead end.
- **Leads** (`leads_from`): packing an item puts its follow-ups in the packer's leads: a task of their own, or a question for another department that the computer sends as a request slip.
- **Chains** (`chains`): four in each of the ten cases, one started by every department, always between the two players of a team of 2. Pinning the first item is what opens the other department's task. Until then their computer shows a grey card that says only what kind of task it is and who to talk to. The case's signature minigame is one of the four. Both departments get credit for the result, on the board tag and in the busy report.
- **Handling.** A sheet pushed in at a tack that is already there hangs on it too, up to three (E in the board view splits them). Pulling at a tack and letting go over bare cork takes its newest string off; U puts it back. Look at somebody who holds a sheet and press E to grab the other end, then both mash E. A lost sheet turns up on its department's desk.
- Validator: chains, second tests and leads are checked in every deal, and it plays each case forward to prove that everything can be reached. `tools/new_case.py` writes the skeleton for new cases.
- Pictures: [labels and pages](img/p24_pages.jpg), [packing](img/p24_pack.jpg), [board](img/p24_board.jpg). To take them: `-- --host --screenshot=/tmp/x --p24_shots`. Checks: `src/dev/p24_test.gd` inside the autotest.

### Phase 25: Forensics and Intelligence departments

**Exit test:** Forensics finishes the coffee-mug walkthrough (design 18.2) in case 001 in under 3 minutes; Intelligence finishes a financial trace and a CCTV still; both items arrive on the board through the evidence chain.

| ID | Task | Owner | Size |
|---|---|---|---|
| P25-01 ✅ | Exam table: a sealed bag arrives in the lab tray (case data, or carried in by Field); place the object, rotate it with the mouse, sweep the UV lamp; 3 candidate spots, 1 real. Builds on P11-03 | C | M |
| P25-02 ✅ | Forensic camera: photograph the found spot; a centred shot is clean, a sloppy one prints INCONCLUSIVE and can be retaken | C | S |
| P25-03 ✅ | Print database at the lab computer: upload the photo, compare against 3 profiles with a ridge overlay; result `MATCH: NAME · 94% · VERIFIED` from case data | C | M |
| P25-04 ✅ | One compare widget for the other lab tests: ballistics (casing marks), footwear, fabric, hair fibre, toolmark, blood, DNA. Each is "pick 1 of 3 references"; outputs the matching lab report type | C | M |
| P25-05 ✅ | Financial database: search an account from a lead, pick the suspicious transaction out of 3, hop to the business registry (owner and relatives). Extends P3B-08; prints a financial transaction report | C | M |
| P25-06 ✅ | CCTV request flow: building, camera, scrub, identify, capture still, timestamp, print. Building and camera are 3-option picks; extends Phase 12. Produces a timestamped still, which can contradict a witness | C | M |
| P25-07 ✅ | More records on the Intel computer, grouped as 3 tabs (Records: employee, access logs, social; Comms: phone, texts, email; Surveillance: CCTV, GPS). Each search is 3-option and prints its report type | C | M |
| P25-08 ✅ | Display rename: Forensic Analyst becomes **Forensics Specialist** in UI, taglines and docs (role id stays `forensic`) | C | S |
| P25-09 ✅ | Content for cases 001 to 006, validator rules, privacy autotest | C | M |
| P25-10 | Playtest: Forensics and Intelligence each run a full case | J | S |

**How it was built (P25-01 to P25-09):**

- **One engine for the longer jobs** (`Casework`, `jobs[]` in the case files). A job is a short row of steps with 3 choices at most and one right answer, checked by the host. The computer only gets the step it is on, without the answer. A wrong pick costs 10 seconds, never the job. Each job earns one hidden item, which is then labelled, packed and pinned like any other (Phase 24). Every case has five.
- **Exam table** (J1, `ExamTableFixture`, `ExamUI`): a new table in the Forensics Lab. Cut the seal, turn the mug, find the real print among three glowing spots with the UV lamp, photograph it. A photo off the middle prints one INCONCLUSIVE sheet and can be taken again. The bag comes from the case data; "carried in by Field" is left out because Field already starts chains for the lab.
- **Print database**: the photo goes straight into the comparison. Click a profile to lay it over the sample. Result: `MATCH: MARTY BLOOM`, `94% · VERIFIED`, and the percentage is on the evidence label. The number is `confidence` in the case data.
- **One comparison** (J2, `PatternView`): prints, casings, shoes, fabric, hair, toolmarks, blood and DNA are all drawn in code from a few numbers per reference (`look`).
- **Money** (J3): account, odd entry, owner, with a trail along the top. It replaces the two "follow the money" minigames (D9 and D10).
- **CCTV request** (J4): building, camera, scrub the tape, capture, name the person. The page and the board piece show the captured frame. In every case the still contradicts a statement. The people on the tape carry made-up ids, so the data never names them.
- **Records search** (J5): one more search per case, on phone records, GPS, texts, social or employee files. One and not six, so the Intelligence Analyst isn't buried.
- **Intel tabs** are Comms, Records and Surveillance. Gate and keycard logs sit under Surveillance beside the cameras, because the cross-reference minigame compares the two.
- Untouched jobs count as leads, survive a save and a reconnect, and hand over when somebody leaves. The validator checks every job in every deal, and `tools/new_case.py` writes the skeleton.
- Pictures: [exam table](img/p25_exam.jpg), [computers](img/p25_computers.jpg), [pages and board](img/p25_pages.jpg). To take them: `-- --host --screenshot=/tmp/x --p25_shots` (`CASE=case_05` for another case). Checks: `src/dev/p25_test.gd` inside the autotest.

### Phase 26: Field and Lead departments

**Exit test:** Field interviews two witnesses and one suspect per case with an approach choice and limited questions, producing signed statements; the Lead builds a timeline and a contradiction card from other departments' items without seeing any raw data of their own that names the culprit.

| ID | Task | Owner | Size |
|---|---|---|---|
| P26-01 ✅ | **[J]** Q22: move the Interrogation Room from the Lead to the Field Investigator, with the Lead behind the glass. **Josh, 2026-12-21: yes (A)** | J | S |
| P26-02 ✅ | Witness interviews: witness stand-ins (art list B29) in the Interrogation Room or by phone at the Field desk. Approach (Friendly / Professional / Aggressive), then 3 rounds of 1 of 3 questions; answers depend on the approach. Prints a signed statement with confidence and verification status | C | L |
| P26-03 ✅ | Suspect interviews move to Field (per Q22); the Lead takes the observer side of the glass, gets the tells and taps the glass. Still one suspect interview per case | C | M |
| P26-04 ✅ | Needs verification: Field marks a statement line, which becomes a lead for Intelligence or Forensics | C | S |
| P26-05 ✅ | Location inspection: point-and-click scene views (3 views, 3 hotspots each) produce a location report and an annotated photo. Extends P3B-11 | C | M |
| P26-06 ✅ | Witness and vehicle identification: compare a description against 3 profiles; prints an identification report | C | S |
| P26-07 ✅ | Lead timeline: drag timestamped items into the TIMELINE section in order; the Lead can print a timeline sheet snapshot | C | S |
| P26-08 ✅ | Lead card types (3): Theory, Contradiction (red X, placed across two strung items, prints a contradiction report), Opportunity (who had access). Relationships stay strings | C | M |
| P26-09 ✅ | Content for cases 001 to 006 (witness scripts, scenes, IDs), validator, autotest | C | M |
| P26-10 | Playtest: does Field feel like a detective and the Lead like a strategist? | J | S |

**How it was built (P26-02 to P26-09):**

- **Four more jobs for Field** (J6 to J9, on the `Casework` engine from Phase 25), in all ten cases: two witness calls, one scene visit, one identification. They replace the old re-interview and photo enhance minigames (D12, D13, D15).
- **Witness calls** (J6, J7) happen by phone at the Field desk, so there are no witness stand-ins in the Interrogation Room. Pick an approach, then ask 1 of 3 questions, three times. The last question has to be the right one; the others decide how sure the witness is when they sign:
  - Friendly: always signs if the last question is right, but only ever HALF SURE.
  - Professional: all three right is SURE, the last and one other is HALF SURE.
  - Aggressive: only two questions, both have to be right, and then they're SURE.
  - Otherwise they won't sign, and you ring again after 10 seconds. Nobody loses a statement for good.
- **Suspect interviews** (P26-03): the Interrogation Room belongs to Field, on Field's paper. The Lead is told when somebody is in the chair and has a stool at the glass. Since P33-01 the Lead and Field are always two people, so the stool always has somebody to sit on it.
- **Is it true?** (P26-04): every statement says NOT CHECKED. Field picks one line and asks Intelligence or Forensics. Whatever they send back shows on the statement (`CHECKED: #4`, or nothing found). It never says whether the line is true.
- **Scene visit** (J8, `SceneView`): three places, three things to look at in each. The report names what was found in the first two places; the photo of the third has a red ring round it, on the page and on the board. Nine warm pictures drawn in code, the same nine places the cameras know.
- **Identification** (J9): three things somebody said, three profiles, one that fits all three. Prints an ID REPORT with three ticks.
- **Lead cards** (Theory Cards tab, P26-07 and P26-08; only Theory and Opportunity are left since P33-16): Theory (as before), Contradiction (pick one of the red strings on the board; the card has both things with a red X between them and hangs itself on its string), Opportunity (suspect, then had a way in / was there / no alibi) and the timeline as it hangs right now (1 sheet). Cards repeat what the board already says. They never tell the Lead whether they're right, and carry no stamps or question marks (P29-13).
- **What the Lead still has of their own:** suspect files, one "Quick word" question by phone per suspect (nobody confesses to it any more) and the warrant. What a suspect says when they crack now goes to Field. In cases 001, 004 and 008 the personnel file from the Archive still goes to the Lead.
- Models: PROP_WatchStool, PROP_FieldClipboard, PROP_StatementPad ([plans and renders](img/p26_models.jpg)).
- Pictures: [Field](img/p26_field.jpg), [Lead](img/p26_lead.jpg), [pages and board](img/p26_pages.jpg). To take them: `-- --host --screenshot=/tmp/x --p26_shots` (`CASE=case_05 --unlock_all` for another case, `PART=jobs` or `PART=cards` for half of them). Checks: `src/dev/p26_test.gd` inside the autotest.

### Phase 27: The board where the truth lives

**Exit test:** the board shows six sections; the quality line follows what the team does on the board; the results screen grades reliability calls; the validator proves no single role's data covers Who, How and Why on its own.

| ID | Task | Owner | Size |
|---|---|---|---|
| P27-01 ✅ | Six board sections: SUSPECTS, EVIDENCE, LOCATIONS, TIMELINE, MOTIVE, THEORIES (design 18.4). Guides only; ruler and WHO / HOW / WHY slots keep working | C | M |
| P27-02 ✅ | Evidence quality _(re-planned, no marks)_: a NOT TRUE patch on the board, and one line in the mouse-over that follows from the patch, the twine and the label (design 18.5) | C | S |
| P27-03 ✅ | Reliability scoring _(re-planned, no marks)_: host-only case data `reliability` (lies, honest mistakes, forgeries, with what really happened); results show each call right or wrong; new score table (design 11, 18.5); validator | C | M |
| P27-04 ✅ | "Nobody knows" validator rule: for every role (and combined role at 2 and 3 players), its own items cannot cover Who, How **and** Why together | C | S |
| P27-05 ✅ | Results recap: "who found what" for each key item, by department and player | C | S |
| P27-06 ✅ | Autotest: reliability grades never reach clients before results; six sections sync | C | S |
| P27-07 | Playtest: does the board feel like the only place the truth exists? | J | S |

**How it was built (P27-01 to P27-06):**

- **Sections** (`InvestigationBoard.SECTIONS`): three big ones on top, the small ones under a line of tape, TIMELINE full height. Cards and tape are drawn in code (`BoardDressing`). The extra piece of cork from Phase 21 keeps its LOOSE ENDS card.
- **NOT TRUE** is a fourth patch beside WHO / HOW / WHY. Three seats; what hangs there goes grey for everybody. No stamps, no colour bands on labels and no hint whether it's right.
- **The mouse-over line** is worked out by `InvestigationBoard.quality()` from what is on the board. The label itself never changes.
- **`reliability` in every case** (host only): 3 to 5 things that aren't true, each with what really happened (42 characters at most) and the item that shows it, plus the ones that are half true and count neither way. A dealt false witness (`vary.herrings`) brings its own `truth`.
- **Score:** solved 60, key links 15, NOT TRUE 10, time 10, paper 5. The Gold Badge stays at 90, so it now takes at least one right call.
- **Results paper has three pages:** the front page with the new score row, "Who found what" (`RecapPage`), and the team photo. The recap is put together after the accusation and never goes to office ghosts.
- **Nobody knows** (P27-04): a question counts as settled by both ends of its key link, and Who also by any lie of the culprit's together with the item that shows it up. All ten cases passed as they were, because the role balance from P14-05 already splits every key link at 2 players; the rule is there for new cases.
- Pictures: [board](img/p27_board.jpg), [NOT TRUE](img/p27_patch.jpg), [who found what](img/p27_recap.jpg), [front page](img/p27_front.jpg). To take them: `-- --host --screenshot=/tmp/x --p27_shots`. Checks: `src/dev/p27_test.gd` inside the autotest.

---

## Phase 28: Social behavior (being yourself in the office)

Added 2026-12-21 from Josh's playthrough notes. Five features that let players show who they are (the comic intros moved to Phase 31 and are built): **emotes, comic intros, custom approval stickers, custom denial stickers and claimed desk items**. It runs after Phase 27, because the stickers sit on the finished board and the intros use the titles from P21-03, and before the external playtest (Phase 7), so testers see it. Phase numbers are ids, not the order.

**Exit test:** in a 4-player session every player sets up their intro, both stickers and a desk item in under 3 minutes without help; each player uses an emote during a case at least once; a teammate can tell whose sticker and whose desk they are looking at without asking; nothing here reveals, blocks or changes evidence.

**Rules for the whole phase**
- **Expression only.** No feature gives an advantage, costs case time or touches case data.
- **Three at a time.** 3 emotes on the wheel, 3 saved texts per sticker, 3 desk items out. The collection behind them may be bigger (Q20).
- **Meaning never depends on custom text.** Approval is always green with a ✔, denial always red with a ✖.
- **The host has the last word.** Clients send choices and text; the host cleans, limits and replicates them, as it does for names and chat.

| ID | Task | Owner | Size |
|---|---|---|---|
| P28-01 ✅ | Agent File data (the intro part exists since P31-07, add to it): equipped emotes, sticker texts and desk items saved in `user://profile.json`, sent with the join hello, cleaned by the host, replicated in the roster, kept through a reconnect (P16-02). Old profiles get defaults | C | M |
| P28-02 ✅ | More sections in the wardrobe, beside Clothes, You and Comic intro (P31-06): Emotes, Stickers and Desk. Live preview of each; locks during a case like the wardrobe | C | M |
| P28-03 ✅ | Emote system: hold B for a 3-slot wheel (same feel as the quick calls on C). Everyone nearby sees the body animation and a small icon over the head; you see your own hands. Moving or interacting cancels it. Works seated and with a sheet in hand, never drops the sheet, has a short cooldown | C | M |
| P28-04 ✅ | First 9 emotes, pick 3 to equip: wave, slow clap, facepalm, finger guns, dramatic point, shrug, salute, shocked gasp, victory dance. New clips on `CHAR_Rig` with upper-body versions for seated and carrying | C+J | L |
| P28-05 ✅ | High five: emote it at a teammate and they have 5 s to press E to complete it. Left hanging plays a sad sound | C | S |
| P28-06 ✅ | _Built early, in Phase 31 (P31-07, P31-08), because Josh asked for it with the new characters._ Comic intros: entrance, backdrop, sound and banner line, with a preview | - | - |
| P28-07 ✅ | Custom vote stickers: voting on a case slaps your sticker on the floating folder, where everyone sees it land. Accept uses your approval text, Decline your denial text, up to 24 characters each. 3 saved texts per kind, prefilled ("LET'S GO", "FINE, I GUESS", "MY MOM SAID YES" / "ABSOLUTELY NOT", "NOT ON MY LUNCH", "ASK MY LAWYER") and all editable | C | M |
| P28-08 | _Dropped 2026-12-22: the board has no marks to put stickers beside (P29-13)._ | - | - |
| P28-09 ✅ | Claimed desk items: pick up to 3 from a set of 9 (art list B30). When you claim a role desk they appear on its item spots with your nameplate; when you switch desks they move with you. A player holding two roles gets them on the first desk they claimed. Works with every desk, including the spare fifth one | C+J | M |
| P28-10 ✅ | Borrowing: anyone can pick up, throw or hide a claimed item. Looking at it shows "Property of Dana". It goes home when a case starts, and its owner can call it back from their nameplate. Items stay clear of the station, printer tray and evidence spots, and are never mistaken for evidence (checked against the C11 weapon families) | C | S |
| P28-11 ✅ | Custom text safety (built for the intro banner in P31-08; stickers use the same rules): single line, length caps, no control or markup characters, rate limit on edits. A "Show custom text" setting swaps everyone's text for the defaults on your screen; muting a player (P17-03) does it for that player. The host can reset a player's text from the player list. The word filter for public lobbies is P23-10 | C | S |
| P28-12 ✅ | Autotest: replication to late joiners and after a reconnect, oversized and markup text cleaned by the host, emotes never move a player or drop a sheet, items go home at case start, ghosts can't emote or show custom text to the living during a case (same rule as chat) | C | S |
| P28-13 | Playtest: 3 cases with 4 players, everyone builds an Agent File first. Are stickers funny on the third case, and do emotes help someone with no microphone? | J | S |

**Suggested PR order:** P28-01 and 02, then emotes (03 to 05), stickers (07, 08, 11) and desk items (09, 10). Custom text safety ships in the same PR as the first feature that shows typed text.

**How it was built (P28-01 to P28-12):**

- **Agent File** (`AgentFile`): one small dictionary, `file`, beside `cosmetics` and `intro` in the profile, the hello and the roster. The host runs `AgentFile.clean()` on everything; an old profile, a missing part or a double pick turns into the defaults. It is kept while a dropped player is away and in the resume save.
- **Emotes** (`Emotes`, B): the wheel is the quick-call wheel with your three emotes on it. The clip is laid over whatever the body is doing: all of it when you stand still, chest, head and arms when you sit. When your right hand holds something, that arm stays put and the left one does its part. Walking, using something, throwing or sitting down ends it. 1.5 s cooldown. You see your own hands through a second, headless copy of you that only your camera draws. A player who lost their voice can still emote; that is the point.
- **High five:** a quick tap on B while looking at a teammate next to you, so the wheel stays at three. They press E, or tap B back. After 5 s nobody came: a sad little sound and a hanging head.
- **Vote stickers** (`VoteFolder`, `VoteSticker`): the text banner is now a floating folder with a place for everybody. The tick, the cross and the colour are drawn by the game. After the last yes the reveal waits 1.4 s so that sticker is seen too.
- **Desk items** (`DeskItems`, `DeskToy`, `NamePlate`): twelve pooled props dealt out by the host. One spot beside the lamp and two on top of the monitor, the same on all five desks, away from where evidence and parcels land. Your nameplate takes the place of the plain role plate; E on it calls your things back. If two people claim the same desk, the first one has it. Going home happens at the briefing and again when the clock starts.
- **Text safety:** 24 characters, one line, no control characters and no `[ ] < >`. Edits go round at most four times a second per player, and the newest one is never lost. "Show the words friends write", Mute and the host's "Clear their words" now cover banners and stickers together.
- **Spare fifth desk:** it has its spots and a nameplate, but nobody can claim it until it gets a role.
- Pictures: [emotes](img/p28_emotes.jpg), [wheel](img/p28_wheel.jpg), [high five](img/p28_five.jpg), [vote](img/p28_vote.jpg), [desks](img/p28_desks.jpg), [wardrobe](img/p28_wardrobe.jpg), [the ten models](img/p28_models.jpg). To take them: `-- --host --screenshot=/tmp/x --p28_shots` (or one part: `=clips`, `=icons`, `=desks`, `=ui`, `=vote`, `=room`, `=hands`). Checks: `src/dev/p28_test.gd` inside the autotest, and desk and file in `tools/net_soak.py`.

## Phase 29: Evidence, paper and computer style

Added 2026-12-22 from Josh's reference, ReStory: Chill Electronics Repairs: simple models, nice palettes, a small but noticeable highlight; case files like its clipboard; every computer with the feel of its shop computer. Rules and reasoning: `07_Evidence_Style.md`. Built right after Phase 19, because Phases 24 to 27 put many more evidence items and screens on top of it.

**Exit test:** a new player can tell what a piece of evidence is from its picture alone, finds the pages of the case file without being told, and never asks what they can pick up.

| ID | Task | Owner | Size |
|---|---|---|---|
| P29-01 ✅ | Style guide for evidence, paper, computers and the highlight (`07_Evidence_Style.md`) | C | S |
| P29-02 ✅ | Case file: a manila folder on a clip with tape, paperclip, polaroids and pages that flip. Used for the lobby folder, the briefing, and any time during a case with G. Printed sheets match it | C | M |
| P29-03 ✅ | Computers: one CRT desktop for the role stations, the forensics lab and the CCTV review, with parody programs, picture cards, terminal readouts and the case time on the taskbar | C | L |
| P29-04 ✅ | CRT monitor and stuffed folder models in the office | C | S |
| P29-05 ✅ | 14 evidence models, a turntable exam mat with spots pinned on the model, and photos of them on cards and printed sheets | C | L |
| P29-06 ✅ | Highlight: a pale line on what E would use, a fainter one on loose evidence nearby | C | S |
| P29-07 ✅ | Autotest: models only reach the evidence's own role, ghosts get no case file and no glint, pages and computers open and close | C | S |
| P29-08 | Playtest: does it have the ReStory feel? Which models, screens or colours are off? | J | S |
| P29-09 ✅ | Board close-up: typed zone headers, coloured name tape, stamp frames, a round ?! sticker, a "Who did what" notepad, a key strip, a string picker that shows the yarn, and notes written on the sticky itself | C | M |
| P29-10 ✅ | Records Archive: a wooden counter with crank wheels, shelves and boxes, and MISFILED / FILE FOUND stamps | C | S |
| P29-11 ✅ | Results: The Daily Clue front page with a headline, the board as its picture, the truth, pen marks on the answer and a score box | C | S |
| P29-12 ✅ | Spiral notebook, and a pink "While you were out" slip for phone tips | C | S |
| P29-13 ✅ | Simpler corkboard: every pinned thing is one object (mug shot, baggie, print, polaroid, clipping, slip, map, quote) with a few big words; red, blue, green and white twine; no "?!", marks, stamps, name tapes or history | C | L |
| P29-14 ✅ | The other hands-on screens in the Records Archive look: coffee, planes, copier, filing, Supervisor calls and forms, interrogation, evidence locker, wardrobe, unfinished business; main menu, pause and settings on paper. Fewer, bigger words | C | L |

Not restyled yet: real scene photos for the Enhance minigame (art list B09).

## Phase 30: New art style

Added 2026-12-22 from Josh's picture (`img/style_target_v2.png`): "Adjust all of the UI, models, UVs, and textures of the game to match this new art style." Rules: `08_Art_Style.md`. Built on top of Phase 20's screens, because the picture is a repaint of them.

**Exit test:** a screenshot of any screen or room could sit next to the target picture without looking like another game.

| ID | Task | Owner | Size |
|---|---|---|---|
| P30-01 ✅ | Painted textures: a script paints the swatch atlas, the room surfaces and the poster from one list of colours | C | M |
| P30-02 ✅ | All 127 models rebuilt with rounded edges, unwrapped UVs and baked shade; new characters; warm office with pendant lamps, beams, plants and the NOBODY AGENCY poster | C | L |
| P30-03 ✅ | Every screen redrawn with one kit (`Look`): framed case files, dark monitors, wooden and steel boards, raised buttons, name tags, one typeface, blurred office behind; a picture of the scene on every case file | C | L |
| P30-04 ✅ | Style guide (`08_Art_Style.md`), comparison pictures and screenshot tour (`--style_shots`) | C | S |
| P30-05 | Playtest: which room, screen, face or colour is still off? | J | S |

## Phase 31: Character expansion

Added and built 2026-12-22 at Josh's request: a female body, all the outfits for it, more skin tones ("even ones whacky like green or purple"), a place to change your comic intro, a scrollbar when there are more than 6 things to choose from, and ridiculous hats.

**Exit test:** four players each make somebody the others recognise from across the office, in under 3 minutes and without help, and at least one hat or intro makes the whole team laugh.

| ID | Task | Owner | Size |
|---|---|---|---|
| P31-01 ✅ | Female body on the same skeleton as the first one, so every animation, seat and prop works for both. All existing clothes recut for it; Dolores wears it too | C | L |
| P31-02 ✅ | New clothes, for both bodies: ruffled blouse, power blazer, spotted dress, evening gown, pencil skirt, pleated skirt, leggings, high heels, ballet flats, knee boots, pearls, silk scarf, cat-eye glasses, hoop earrings, big bow, sun hat. Skirts move with the legs and sit down properly | C | L |
| P31-03 ✅ | 18 skin tones: 9 natural and 9 silly (alien green, grape, blueberry, bubblegum, fake tan, cartoon yellow, sunburn, seasick, statue). 7 hairstyles and 8 hair colours | C | M |
| P31-04 ✅ | 12 ridiculous hats: a cat that wags its tail, safety cone, jack-o'-lantern, santa hat, disco ball, rubber duck, toilet plunger, potted cactus, birthday cake, police siren, shark, flying saucer | C | L |
| P31-05 ✅ | Working hats: the disco ball, siren and saucer throw real coloured light around the room, candles flicker, propellers turn. "Party lights on hats" in the video settings switches it off | C | M |
| P31-06 ✅ | Wardrobe in three sections (Clothes, You, Comic intro) with a scrollbar as soon as a list has more than 6 choices | C | M |
| P31-07 ✅ | Comic intro (was P28-06): 3 entrances (hat tip, the trip, heroic wind), 3 backdrops, 3 sounds, and a banner that shows your title, a joke about your job or your own words. The mirror plays it; "Play my intro" shows the full page | C | M |
| P31-08 ✅ | Safety for typed words: one line of 40 letters, cleaned by the host; a setting to hide friends' words, muting hides them too, and the host can take them down for the session | C | S |
| P31-09 ✅ | Autotest: every piece exists for both bodies, old profiles still load, looks and intros reach everyone, junk is cleaned | C | S |
| P31-11 ✅ | Fix from Josh's first playtest: the wardrobe broke the second time you opened it (its tabs still pointed at the first visit's buttons) and left you stuck. The autotest now visits it three times on every machine | C | S |
| P31-12 ✅ | The wardrobe mirror and coat rack moved to the Break Room, beside the filing cabinets, at Josh's request. The Break Room is shut during a case, so clothes change between cases, as before | C | S |
| P31-13 ✅ | The wardrobe mirror and coat rack moved to the Break Room's service wall, between the coffee bar and the vending machine (Josh, 2026-12-28). The whiteboard and coffee bar moved right; the vending machine, copier and water cooler moved left | C | S |
| P31-10 | Playtest: which clothes poke through, which hat is too much, does the disco ball distract in a case? | J | S |

Pictures: `img/p31_office.jpg`, `img/p31_bodies_and_skins.jpg`, `img/p31_hats.jpg`, `img/p31_wardrobe.jpg`, `img/p31_comic_intros.jpg`.

**How it is built**
- `CHAR_Extras.py` and `CHAR_Hats.py` add pieces to the first body. The female model is the same list of pieces put through one shape function (`female_shape` in `CHAR_Base.py`), so a new piece of clothing is modelled once and fits both. `python3 tools/build_character.py` builds both.
- `CharacterLook` keeps one skeleton and swaps the meshes. `HatFx` runs the lamps, the propeller and the tail. A look is still a small dictionary of numbers; lists only grow at the end.
- A dress hides the trousers and the pumpkin hides the face and hair under it (`Closet.HIDES`).
- Hat lamps are decoration. They cast no shadows and work in a power cut, where they are a little useful on purpose.
- Six of the hats and the evening gown are unlocked by reputation (8 to 50); every hat Josh named is free from the start.
- Typed words need the word filter (P23-10) before public lobbies.

## Phase 32: Six case drawers, easy to unsolvable

Added and built 2026-12-23 at Josh's request: the island has room for two drawers per section, one on top and one below, so three drawers become six. Each holds 3 to 5 cases, from easy to unsolvable (95% of teams fail).

**Exit test:** a new group solves most of drawer A. A group that knows the game loses in drawer F, and wants to go straight back in.

| ID | Task | Owner | Size |
|---|---|---|---|
| P32-01 ✅ | Six difficulty tiers in one file, `data/case_tiers.json`: sheets of paper, waits, interruptions, reputation, and what a lost case tells you | C | M |
| P32-02 ✅ | Six half-height drawers in the island (A, B, C on top, D, E, F below). Opening one shuts the one above or below it. Six stars and the drawer's rules on the folder. Easy accusation forms come with one wrong How and Why already crossed off (Medium: How) | C | M |
| P32-03 ✅ | The validator knows what belongs in each drawer: how many key links have an end that must be earned, how many things aren't true, timer range, paper | C | M |
| P32-04 ✅ | Eight new cases, 011 to 018: two Hard, three Brutal, three Unsolvable. The last two drawers have a `frame`: an obvious answer that is wrong, and evidence that takes it apart | C | L |
| P32-05 ✅ | Sealed answers: a lost Brutal case only says how many of the three were right, a lost Unsolvable case says nothing. The solution never leaves the host, so the case can be tried again | C | M |
| P32-06 ✅ | `tools/case_odds.py` estimates how often a team solves each case; `tools/busy_report.py` prints the real win rate per drawer from the playtest log | C | S |
| P32-07 ✅ | Cover pictures for the eight new cases; autotest checks for all of the above; `--p32_shots` | C | S |
| P32-08 | Playtest: does each drawer feel harder than the one before, and is Unsolvable near 95% on the first try? Then tune `data/case_tiers.json` | J | M |

Pictures: `img/p32_island.jpg`, `img/p32_folders.jpg`, `img/p32_lost_cases.jpg`.

**How it is built**
- `CaseTiers` reads the tier file. The Director asks it for paper, waits (`wait_scale`), interruptions (`gap`, `mercy`) and reputation; nothing else in the game compares difficulty numbers.
- Case 010 moved to Hard and one of its key links now needs an earned photo. Cases 003 and 004 moved to Tricky and 002 to Medium; their text is unchanged.
- The estimate is a model with guessed constants, set so that the drawers land near their targets (about 74, 68, 50, 36, 18 and 7% solved). It is good for comparing cases, and it is not a measurement.
- Known limit: knowing that the obvious suspect in E and F is innocent helps a regular group a little. `frame` varies which How and Why are right, but the Who is always wrong.

## Phase 7: External playtest and tuning (runs after Phases 14 to 21 and 24 to 28)

Moved 2026-12-20: the external playtest now judges the game with the research phases in, so their fixes are tested by real groups before polish and Steam. The research targets are part of the exit test.

**Exit test:** 3 external groups play 5 cases in one session, 70%+ of cases end in a solve, the "would you play again" answer is yes from most players, every role is busy 80%+ of the timer (P14-01 log), each session produces at least one "chaos story", and players stay in the office between cases by choice.

| ID | Task | Owner | Size |
|---|---|---|---|
| P7-01 | Playtest build export (Windows) + short tester guide | C | S |
| P7-02 | Run 3 external group sessions; collect playtest logs and survey | J | M |
| P7-03 | Analyze logs: solve rate, time, prints used, stuck points per case, busy % per role and party size, disconnects and rejoins, time spent on office activities | C | S |
| P7-04 | Tune: timers, paper budget, Director pacing and moods, lead and request frequency, case clues | C+J | M |
| P7-05 | Bug bash and crash fixes | C | M |
| P7-06 | Slice retrospective and content roadmap update | C+J | S |

## Phase 33: Role mini games and the Lead's manual (runs before Phase 7)

Added 2026-12-23 at Josh's request. The list of mini games, the rules they follow and all the numbers are in [`09_Role_Mini_Games.md`](09_Role_Mini_Games.md), which Josh approved. In short: the Lead holds a manual and talks the other roles through their evidence, every mini game has an Easy, a Tricky and a Brutal version, and a case deals a random set that fits its drawer. Needs Phase 32 (six drawers, `data/case_tiers.json`).

**Exit test:** a new team of 4 solves a drawer A case and nobody asks what to do; nobody can finish a mini game without talking to the Lead; the same team in drawer E knows every mini game on sight and still runs out of time.

**Step 1: the manual, with one mini game per role.** Playtest this before building the rest.

_Status 2026-12-23: step 1 built (P33-01 to P33-06), P33-07 is Josh's playtest. Choices made on the way, all easy to change:_

- **Teams** (P33-01): 2 players are Lead / everything else, 3 are Lead / Forensics + Intelligence / Field, because no key link of any case sits inside Forensics + Intelligence. Two people can no longer be kept from holding Who, How and Why together, so the "nobody knows" rule starts at 3 players. "Nobody can solve it without the Lead" now comes from the manual.
- **A mini game stands in for a dig** (P33-02): `lift` is Lift the print, `crossref` is Find the fake, and the new action `faces` is Follow the details. Solving it gives what the dig gave. Follow the details (D21 in every case) finds the witness, and only then can Field ring them (J6).
- **The manual** (P33-03) opens with [T] anywhere, on top of whatever is open. One tab per mini game, one page per kind of dirt, tray or artist. The case folder shows the weather and a stamp, dealt per case and per replay.
- **Strikes** (P33-04): the clock runs at 1.1, 1.2 and 1.3 times the speed. A wrong answer also locks that table for 8 s and lays it out again, so guessing never beats asking.
- **Levels** are `mini` in `data/case_tiers.json`: the drawer's level, and how many kinds play one step harder.
- **Two left on the table?** From Tricky up the right print has a smudged twin. Lifting that one is a strike and gives the "inconclusive" result, which opens the long way round (D20).

| ID | Task | Owner | Size |
|---|---|---|---|
| P33-01 ✅ | Rules update: Rule of Three covers menus and answers, not things you search through (CLAUDE.md, design doc, validator); the Lead only leads in teams of 2 and 3 (`Roles.slots_for`, `Assist`, hand-over when somebody leaves, the validator's 2-player split) | C | M |
| P33-02 ✅ | Mini game core: one module format with `level` (easy, tricky, brutal) and a seed. The host builds the puzzle and its manual rules together, checks answers, and sends the evidence half to the role and the rules half to the Lead. Built on `Casework` and the digs | C | L |
| P33-03 ✅ | The manual (L1): a book with tabs the Lead opens anywhere, pages drawn with PaperKit, rules dealt again each case, case folder facts (number, stamps, weather) on the folder | C | L |
| P33-04 ✅ | Strikes: a wrong answer speeds the clock up a little, up to 3, shown to everybody | C | S |
| P33-05 ✅ | First three mini games at all three levels: Lift the print (F1), Find the fake (I1), Follow the details (D6) | C | L |
| P33-06 ✅ | Autotest: only the Lead gets manual pages, nobody gets the other half, ghosts get neither, no answer leaves the host; every seed of every level can be solved from the manual alone | C | M |
| P33-07 🟡 | Playtest: is it fun to describe and to be described to? Is the Lead swamped with 3 people calling? Tune before step 2 | J | S |

**Step 2: the other mini games**, one pull request per row.

_P33-08:_ a mini game can also stand in for one step of a lab job (`MiniGames.STEP_KIND`, id `J1/0`). `uv` is the UV lamp search, `compare` is Match the pattern (so the exam's print and the lab job), and every `labtest` dig is Mix the chemicals until F5 takes its share. No reference is a perfect twin any more: what the sample was found on spoils one part of it, and the manual says which part. Easy lamps show 3 marks, not 1, or there would be nothing to ask the Lead.

_P33-09:_ the lab test a teammate asks for (`D17` or `D18`) is Run the right test; the others stay Mix the chemicals. Put it back together is a new first step (`ripped`) of the lab's compare job in every case: somebody shredded the note that came with the sample. That is a stand-in until the dealer (P33-18) hands mini games out. An answer can now be any whole number, so an order of 13 pieces fits (`MiniGame.count`).

_P33-10:_ one step of each of Intelligence's three jobs is a mini game now: the odd transaction (`money`), the camera (`camera`) and the first step of a search (`record`). The case still writes the options of those steps, but only the right one's `label` and `reply` are used. The other steps are played as before. The manual has a chip per role at the top right, and shows only that role's tabs.

_P33-11:_ the phone trace (`phone`) is the oscilloscope now, and getting through plays all three calls. The second step of a search (`message`) is Crack the message. The words of the note come from a fixed list in `MessageGame`, never from the case.

_P33-12:_ Phone a witness (`phone`) is how both interviews start now, instead of choosing Friendly, Professional or Aggressive. The tone the call ends on decides how they answer the three questions after it, and being hung up on makes them HALF SURE at best. A statement they won't sign no longer means ringing again: you ask the three questions again. Search the scene (`tape`) replaces the three "what stands out?" pictures. The tapes show a house, an office and a backyard from `TapeGame`, and getting it right tells you what turned up at the case's own three places.

_P33-13:_ What fits the description? (`fits`) is the identify job in Scene Photos now. The photos are vans, suitcases or toolboxes from `FitsGame`; the ID report still names the case's own thing. Two of those reports were about a person (cases 004 and 009), so they are about that person's glasses and jacket now. Could they get there? (`route`) replaces the clicks of the travel check (`travel`): drawing the quickest way gets all three replies.

_P33-14:_ The stress sums are gone. Field points at a question before asking it (the mouse on a card is enough), and the suspect reacts. Whoever stands at the glass sees the reaction on a card with the suspect's face, but never which question it was. The new page in the manual (`NervesGame`) says which reactions hurt and whether to be the good cop, the bad cop or say nothing. Which page depends on the drink on the table, and only Field sees that. Question and way both right hurts them: once in 2 rounds (easy) or twice in 3 (tricky, brutal) and they crack. In brutal drawers they want a lawyer after 2 mistakes. It isn't a strike when it goes wrong, because there is only one interview per case. The question that hurts still comes from the case, so the `tell` lines are only on the case sheets now.

_P33-15:_ Convince the judge (`warrant` digs, `JudgeGame`) is the Lead's own mini game, in Suspect Files. The Lead picks one of three wordings for each line of a letter. Everybody else knows one thing about the judge (lunch, pet or mood), on the last page of their own case file, and the manual says what that makes the judge want to hear. After a wrong letter a Brutal judge stays cross four times as long. Rescue the manual is a new interruption that only the Lead gets (`manual` in `Pacing`, `MiniGames.host_spoil`). It hits a page the team still needs: coffee to wipe off (easy), a page in three pieces to put in order (tricky), or a page whose other half is stuck to a teammate's shoe (brutal). That teammate has to walk over to the Lead. They are told about the shoe, never what the page says.

_P33-16:_ Build the timeline (`timeline`, `TimelineGame`, `D1` in every case) and Catch the lie (`lie`, `LieGame`, opened by a teammate's pin: `D19`, or `D17` in cases 011, 012, 015 and 017) are the Lead's own, in Suspect Files. The Lead only sees cards or blank lines. The team has the words, on extra last pages of their own case file: what they heard last night by a watch that runs fast or slow, or whole statements in local slang. The host sends each player only their own role's pages (`MiniGames.notes`), and they change after a wrong answer. None of it is about the case. The timeline earns one answer from each suspect (`options`: the question and `NAME: question`, a new line, the answer); the lie earns the hidden item Quick word used to. Both replace the old Contradiction card and the printed timeline on the Lead's computer. The board keeps its red strings and its TIMELINE section, and still never says who is right.

_P33-17:_ [Four models](img/p33_models.jpg) stand on the desks whose mini games they belong to: the TV cart and the face board with Field, the oscilloscope with Intelligence, the manual on the Lead's side of the island (`Office.DESK_THINGS`). Since P33-23 you use them by hand. Pictures: `-- --host --screenshot=/tmp/x --p33_desks`.

_P33-18:_ `CaseDealer` (src/case/case_dealer.gd, twin tools/case_dealer.py) takes the dealt case and the size of the team and leaves only the tasks that team gets.

- **A task** is one dig or one job. The second try at a smudged print belongs to its first try, and Follow the details belongs to the witness it finds. That makes six tasks for each department and three for the Lead in every case. The four side rooms are extra and open to everybody, as before.
- **How many** is `tasks` (least and most, per player) and `lead` in `data/case_tiers.json`. In drawers A and B a job that would be two mini games in a row is only one of them (`short`).
- **What** is random from the case seed and the team size. Tasks with a clue the team can't do without come first: the ends of the key links, then what clears the frame. Everybody gets at least one task that needs the manual, and a player with several departments gets them mixed.
- **The rest** is handed over: those clues are in the file from the start, listed last and marked "came with the case". A two-player team in drawer F has more must-have clues than tasks, so a few of those are handed over too.
- Each player sees their own set as a checklist at the edge of the screen. The manual only has pages for what was dealt.
- Tests and pictures get every task (`deal_all`), unless started with `--deal`; the second case of the full test is always dealt. `tools/check_variants.py` compares both dealers.

_P33-19:_ every clue says which question it speaks to: `slot` in the case file, `who`, `how` or `why`.

- **On paper:** the word is a dark tag on the corner of everything that hangs on the board, and it comes first in the lists on the computers.
- **On the board:** `slots` in `data/case_tiers.json` makes 1, 2 or 3 places under each word. A clue snaps into a free place under its own word. Under another word it hangs just above and the board says why in one line. With three places each, NOT TRUE needs the room of the MOTIVE corner, so MOTIVE goes in drawers E and F.
- **Small teams** start with some of the clues that came with the case already hung, on white tacks: with 2 players one place under each word stays open, with 3 players two (`Investigation._hang_handed`).
- False clues have labels like all others, and a full board proves nothing. The board never says a place is right.
- Drawer F prints 3 sheets each instead of 2: nine places and NOT TRUE can't be filled with eight sheets.
- Pictures: `-- --host --screenshot=/tmp/x --p33_board --deal`.

_P33-20:_ `tools/validate_cases.py` deals each case with 50 seeds for 2, 3 and 4 players. It fails if a clue gets lost, a set has the wrong size, somebody has nothing to ask the Lead about, a chain between teammates can't open, or there aren't enough clues and paper to fill every place. `tools/new_case.py` writes a first guess for `slot`; check it by hand.

_P33-21:_ the playtest log now holds how many of their tasks each player finished, and the strikes. `tools/busy_report.py` prints both per drawer and team size: that is the table to tune `tasks` and `mini` with after P33-22. `tools/case_odds.py` plays the dealt sets, with teammates queueing for the one Lead (`--players 2` to `4`). Its guesses about people were fitted to the targets again, so it only shows which case or team size sticks out. With 4 players it says 75, 67, 57, 40, 20 and 4 percent for drawers A to F; 2 and 3 players land within 6 points of that.

_P33-23:_ Josh: "I want the interaction of the TV, oscilloscope, etc to be the object you highlight and then the UI comes up. It shouldn't be part of the computer."

- `Gadget` (src/office/gadget.gd) is the thing on the desk, `GadgetUI` its screen, and `MiniGames.THING` says which mini games are played that way: Trace the call, Search the scene and Follow the details. The manual opens on [E] too, and still on [T].
- A thing with something for you to do glints when you are near, like a dropped sheet. Your task list and your leads say where to go ("on the TV").
- What it earns still lands on the computer, because that is where it gets printed. A crashed computer doesn't stop the things on the desk; a power cut and a fire drill do.
- On the TV you grab a tape and push it into the VCR (drag it, or click it and then the VCR). Nothing plays until you do.
- Pictures: `KINDS=things,tapes,wave,faces`, `--p33_shots`.

_P33-24:_ Josh: "The chemicals should be on a chemistry lab to interact with, fingerprint should be an open case of microscope glass searching for the right one, or placing the evidence under the microscope to rotate and look through all the prints." He got both, on the microscope on the Forensics desk (`MicroscopeTables`):

- Lift the print: put the evidence on the stage, turn it, and brush the dirt off in the lens. The marks come past one by one.
- Match the pattern: the sample is under one lens. Take a glass slide out of the open case ([PROP_SlideCase](img/p33_slidecase.jpg)) and put it under the other. The exam table in the lab ends at the same microscope: photograph the print, then find its slide.
- Put it back together is laid out there too, because its pieces lead to the thing you match.
- One thing can now hold several digs and jobs ("Next one"), and a job goes on there until it is finished: `MiniGames.on_thing()`. The report can be packed right there.
- Pictures: `KINDS=things,lift,match,ripped`, `--p33_shots`.

_P33-25:_ the chemistry lab is [a bench of its own](img/p33_chembench.jpg) (PROP_ChemBench) against the wall by the Forensics desk. Mix the chemicals (`ChemTable`): take a bottle off the shelf and pour it into the flask; click an empty one to take it out again. Run the right test is the machine at the other end. The HANG IN THERE poster and its plant moved half a metre to make room.

_P33-26:_ the rest of the desk. Field phones witnesses on the phone, looks at photos on the clipboard and finds the route on the map on the wall next to TEAMWORK. Intelligence has [a tray of cards](img/p33_cardtray.jpg) (PROP_CardTray) and a filing cabinet by the CCTV room for records and coded messages. The Lead has a phone to the judge and a notepad for the timeline and the lie, both on the island. Every table is drawn on the thing it belongs to (`MiniArt.top`). Follow the money and the Camera wall stay on the computer, because that is where bank records and camera pictures live; the Forensics exam (Hidden marks) stays on the exam table in the lab. Small moves to make room: the rubber duck, three desk plants and two floor plants.
- A new one: a line in `Gadget.WHAT`, `MiniGames.THING` and `MiniGames.WHERE`, and the thing itself in office.gd. The check p33_every_thing_is_there fails if one is missing.

| ID | Task | Owner | Size |
|---|---|---|---|
| P33-08 ✅ | Forensics, upgraded: Match the pattern (F2), UV lamp search (F3), Mix the chemicals (F4) | C | L |
| P33-09 ✅ | Forensics, new: Run the right test (F5), Put it back together (F6) | C | L |
| P33-10 ✅ | Intelligence, upgraded: Follow the money (I2), Camera wall (I3), Find the right record (I5) | C | L |
| P33-11 ✅ | Intelligence, new: Trace the call on the oscilloscope (I4), Crack the message (I6) | C | L |
| P33-12 ✅ | Field, calls and tapes: Phone a witness (D1), Search the scene on VHS (D2) | C | L |
| P33-13 ✅ | Field, objects and routes: What fits the description? for objects only (D3), Could they get there? on the PC map (D4) | C | L |
| P33-14 ✅ | Interrogation as a pair: Question a suspect (D5) with Behind the glass (L3), and the chart of nerves in the manual | C | M |
| P33-15 ✅ | Lead: Rescue the manual (L2), tied to the Phase 19 interruptions; Convince the judge (L4) | C | M |
| P33-16 ✅ | Lead: Build the timeline (L5) and Catch the lie (L6) check the answer and give a new lead. No stamps or "!?" on the board (P29-13). Quick word goes | C | M |
| P33-17 ✅ | Models through the pipeline (art list B40): old TV with VCR and tapes, oscilloscope, face board, the manual | C+J | L |

**Step 3: cases that deal their own set.**

| ID | Task | Owner | Size |
|---|---|---|---|
| P33-18 ✅ | Dealer: task counts and levels per drawer in `data/case_tiers.json`, a random set per player from the case seed, clues the team must have always dealt, the rest handed over at the start | C | L |
| P33-19 ✅ | WHO, HOW and WHY labels on every object on the board, with matching slots: 1 each in A and B, 2 in C and D, 3 in E and F. False clues are labelled too; the board never says a slot is right | C | M |
| P33-20 ✅ | Convert all 18 cases to the new format; validator: every deal can be solved at 2, 3 and 4 players, and fills every slot | C | L |
| P33-21 ✅ | Refit `tools/case_odds.py` and `tools/busy_report.py` to the new tasks; full smoke test with 4 clients | C | M |
| P33-23 ✅ | The TV, the oscilloscope, the face board and the manual are used by hand: highlight one, press [E], its own screen opens. They leave the computer. VHS tapes are dragged into the VCR (Josh, 2026-12-23) | C | M |
| P33-24 ✅ | The microscope: put the evidence under it, turn it and look through the prints; an open case of glass slides to match with (Josh, 2026-12-23) | C | L |
| P33-25 ✅ | The chemistry lab: a bench where you pour the bottles into the flask by hand, and run the test machine (Josh, 2026-12-23) | C | L |
| P33-26 ✅ | A thing for every other mini game that fits one: phone, clipboard, wall map, card tray, filing cabinet, and for the Lead a phone and a notepad (Josh, 2026-12-23) | L F I | L |
| P33-22 | Playtest one case from every drawer, then tune the counts and levels | J | M |

## Phases 34 to 39: Case Depth (run before Phase 7)

Added 2026-12-24 at Josh's request. The structure, the numbers and the culprits of all 18 cases are in [`10_Case_Depth.md`](10_Case_Depth.md). In short: every case gets 2 or 3 possible culprits, the clues that prove the answer come out of the mini games, and each drawer needs one more clue than the drawer before it.

One phase per drawer, easiest first, so every phase ends with three finished cases to play. Phase 34 also builds the machinery the others use. Until its phase comes, a drawer plays as it does today.

| Phase | Drawer | Cases | Clues needed (2 / 3 / 4 players) | Culprits | New culprits to write | What the drawer adds |
|---|---|---|---|---|---|---|
| 34 | A Easy | 001, 006, 008 | 3 / 4 / 5 | 3 each | 6 | The structure itself |
| 35 | B Medium | 002, 007, 009 | 4 / 5 / 6 | 3 each | 6 | All three questions need a pair of clues |
| 36 | C Tricky | 003, 004, 005 | 5 / 6 / 7 | 3 each | 6 | The first chain, and clashes that need a third clue |
| 37 | D Hard | 010, 011, 012 | 6 / 7 / 8 | 2 each | 3 | Two chains, and clues that no longer name anybody |
| 38 | E Brutal | 013, 014, 015 | 7 / 8 / 9 | 2 each | 3 | A chain for every question, around the framed suspect |
| 39 | F Unsolvable | 016, 017, 018 | 8 / 9 / 10 | 2 each | 3 | A four-clue chain where no clue says it outright |

**"A case" in the tasks below means:** its theme, every culprit's proof, secrets and room scenes, a pass over the opening so that it gives nothing away, a cold read of every culprit, the case sheet, and the validator green for 2, 3 and 4 players.

## Phase 34: Case Depth, Easy

**Exit test:** the same team plays case 001 three times and meets more than one culprit; nobody can tell which from the opening; no team can answer before anybody has played a mini game; a new team of 4 solves it in 12 minutes.

| ID | Task | Owner | Size |
|---|---|---|---|
| P34-01 ✅ | The answer goes on the Supervisor's side window: three places (WHO, HOW, WHY), papers that face in, the last one held for 3 seconds. The Accusation Form leaves the Lead's computer (Josh, 2026-12-24) | C | M |
| P34-02 ✅ | The verdict on the Supervisor's desk: fade to black, a lamp flickers on, the three papers, his hand with a green SOLVED or a red FAILED stamp, then the team photo (Josh, 2026-12-24). Model: the hand | C | M |
| P34-03 ✅ | Case format: `theme`, `endings` with `proof`, `ways` and `first_on_board`, and the ladder in `data/case_tiers.json`. Cases without `endings` still load. `CASES_README.md`, `CLAUDE.md` and `tools/new_case.py` updated | C | M |
| P34-04 ✅ | The proof checker in `tools/validate_cases.py`: one answer with all needed clues, two or more without any one of them, counts against the ladder, the same opening in every ending. With tests that break each rule | C | L |
| P34-05 ✅ | Dealing a culprit: `CaseVariation` and `tools/case_variants.py` lay the ending over the case. The last culprit is half as likely. In E and F a lost case keeps its culprit. Resume and rejoin keep it too. The ending never leaves the host | C | L |
| P34-06 ✅ | Dealing the mini games: `CaseDealer` and `tools/case_dealer.py` pick one of a clue's `ways`, deal needed clues first, avoid the last run's mini games, use the task numbers per team size, and never hand over a needed clue | C | L |
| P34-07 ✅ | The Lead's three mini games can each earn a needed clue (Build the timeline gives none today) | C | M |
| P34-08 ✅ | The board: clues that already hang there for 2 and 3 players, and scoring and the recap page by steps of the proof instead of three key links | C | M |
| P34-09 ✅ | Case 001 The Purloined Prize Pumpkin: Marty, Gordon, Wendy | C | L |
| P34-10 ✅ | Case 006 Where Is Mittens?: Kevin, Dennis, Barb | C | L |
| P34-11 ✅ | Case 008 Twelve Minus One Penguins: Rex, Nina, Dolly | C | L |
| P34-12 ✅ | Culprits caught: small mugshots on the folder and in the case record, "1 of 3". The Archive keeps one report per culprit | C | M |
| P34-13 ✅ | `tools/case_odds.py` and `tools/busy_report.py` count needed clues; autotest: no ending, proof or `ways` reaches a client; full smoke test with 4 clients | C | M |
| P34-14 | Playtest each Easy case twice, then tune tasks and clock. Decide whether knowing the culprits makes How and Why too easy | J | M |
**How it was built**

_P34-01:_ three `AnswerSpot`s hang on the west pane next to the door of the Supervisor's office (`SupervisorRoom`). [E] opens `AnswerUI`: three cards, what the team hung on the board for that question, and one button. `Investigation.request_tape` puts one up and `request_final` takes the last one with the 3 second hold.
- Everybody is told which papers are up (`taped`). What they say (`taped_picks`) goes to the Lead only, and the back of the paper is blank.
- The blinds peek when a paper goes up. A crashed island computer doesn't matter here, but a fire drill does.
- A saved case keeps what the papers say as case ids, because the tokens are made up again when it is resumed.

_P34-02:_ `VerdictScene` plays on every machine from the results the host sent: black, a lamp that needs a few tries, three papers, [his hand](img/p34_bosshand.jpg) (PROP_BossHand) and [the stamp](img/p34_verdict.jpg). It takes about 8 seconds and [Space] skips it for yourself. The host gives the results that much longer.
- Then the pages: staff photo with poses and titles, front page, who found what. [Space] on the last one says you are done.
- When the clock runs out it goes straight to the photo.
- Pictures: `--p34_shots` for the window and the ending, `--p34_verdict` for the stamp.

_P34-03, P34-05:_ `CaseEndings` lays one ending over the case: its clues, its solution, what the side rooms turn up. `CaseVariation` does it for every seed but 0. The ending has dice of its own, so adding one doesn't change what else a seed deals. `Director.deal_seed` draws again half of the time when it lands on the last culprit, and in E and F it keeps the culprit until somebody solves the case.
- Seed 0 is still the case as it was first written. The old tests play that one.
- The names of the mini games had to become neutral too ("Lab test: something sticky"), or the task list would give the answer away.

_P34-04:_ `tools/case_proof.py`, run by the validator. It checks every ending at 2, 3 and 4 players, 50 deals each, and has a selftest that breaks a good case in 17 ways.

_P34-06, P34-07:_ `CaseEndings.deal` gives every player the needed clues of their departments first, each from one of its `ways`, and stays away from the mini games in `Agency.played`. All three of the Lead's mini games can earn the clue for Why. With 2 players the Lead has one task and the other player one to three.

_P34-08:_ `first_on_board` hangs one clue for 3 players and two for 2, on the place they belong to. The 15 points for links are shared over the steps of the proof, and a step of one clue counts when it hangs under its own word.

_P34-09 to P34-11:_ nine endings for 001, 006 and 008. The false witnesses of 008 now saw it too early in the afternoon, because Dolly's live video could no longer clear her when she did it herself.
- Claude read the needed clues of all nine endings on their own. That was not a blind read, because Claude wrote them. P34-14 is the real test.

_P34-12:_ [three small photos](img/p34_caught.jpg) on the folder and on the page of an old case, filled in as culprits get caught (`CaughtRow`, `Director.agency_public["caught"]`). Everybody in the office sees them. The Archive already keeps one report per case played.
- Pictures: `--p34_caught`.

_P34-13:_ `--autotest --part=endings` on the host plays all three cases with another culprit than the first one and looks through everything the clients were sent. `tools/case_odds.py` now puts Easy at 91 to 92% for 2, 3 and 4 players against a target of 85%; it is a model, so P34-14 decides. `tools/busy_report.py` prints how much of the proof a team had and which culprits were caught.


## Phase 35: Case Depth, Medium

**Exit test:** every question needs two clues from two people, and a team that solved a case last week still has to prove it this week.

| ID | Task | Owner | Size |
|---|---|---|---|
| P35-01 ✅ | Medium rules on: 6 clues, three untrue things, ruled-out steps for How | C | S |
| P35-02 ✅ | Case 002 The Shredder Job: Doug, Linda, Theo | C | L |
| P35-03 ✅ | Case 007 The Button Job: Vera, Harold, Pearl | C | L |
| P35-04 ✅ | Case 009 The Sauce Must Not Leave: Jasper, Bruno, Tilly. Must fit two sheets of paper each | C | L |
| P35-05 | Playtest and tune | J | M |

**How it was built**

_P35-01:_ the Medium numbers are in `data/case_tiers.json`. Who, How and Why each need two clues from two people: 6 clues with 4 players, 5 with 3 and 4 with 2.
- Who: what the culprit told the Lead against a log that Intel earns. How: one clue from Forensics and one from Field. Why: one from the Lead and one from Intel or Field. For How and Why each clue rules out one of the two wrong answers, so one clue alone never settles it.
- The third untrue thing is a second suspect with a small, harmless lie. The culprit's lie is about the time of the crime.
- The proof checker now knows about Paper shortage: a case with it has to fit two sheets for every role, at every team size.

_P35-02 to P35-04:_ nine endings for 002, 007 and 009. The culprit each case was written with is still the first one, and seed 0 is still the first version of the case.
- The false witnesses now saw it too early, at a time when a log clears the person they saw, whoever did it.
- What only fitted the old culprit left the opening: the pretzel review that cleared Tilly, the till camera that cleared Harold, Pitch 9 with Jasper's name on it. The interrogation questions and tells are neutral too.
- 009: the three typed copies are allergy lists now, because a suspect who was sent the recipe wouldn't have to work it out.
- `--autotest --part=endings` plays 002 with Linda, 007 with Pearl and 009 with Bruno as well.
- The full autotest now waits for what the clients checked during the cases. It used to run past its own time limit and pass without them.
- `tools/case_odds.py` puts Medium at 84 to 87% against a target of 70%, so it may be too easy. It is a model with guesses about people. P35-05 decides, and the clock is the first thing to change.

## Phase 36: Case Depth, Tricky

**Exit test:** testers use red twine for a clash and then go looking for the clue that settles it, without being told to.

| ID | Task | Owner | Size |
|---|---|---|---|
| P36-01 | Chains: a step's result can be the end of another step, in the checker, the scoring and the recap page. Every clash needs a clue that settles it | C | M |
| P36-02 | Case 003 The Missing Millionaire: Percy, Cassandra, Mr. Higgins | C | L |
| P36-03 | Case 004 Death at the Karaoke Bar: Rhonda, Kyle, Mei | C | L |
| P36-04 | Case 005 The Lighthouse Gala: Nadia, Felix, Vivian | C | L |
| P36-05 | Playtest and tune the clock (first guess 18 minutes) | J | M |

## Phase 37: Case Depth, Hard

**Exit test:** no needed clue for Who names the culprit by itself, and testers can say afterwards which clue made it click.

| ID | Task | Owner | Size |
|---|---|---|---|
| P37-01 | Clues that describe instead of name: a check that lists every needed clue holding a suspect's name, pass or job, and fails above the drawer's limit | C | M |
| P37-02 | Case 010 Murder at the Talent Show: Gloria, Dr. Holm. Must still work with the ends of the prints cut off | C | L |
| P37-03 | Case 011 The Big Cheese Has Rolled: Fern, Colin | C | L |
| P37-04 | Case 012 Legs Eleven Has Leaked: Dot, Nigel | C | L |
| P37-05 | Playtest and tune the clock (first guess 18 minutes) | J | M |

## Phase 38: Case Depth, Brutal

**Exit test:** most teams accuse the framed suspect the first time, and agree afterwards that the clues were fair.

| ID | Task | Owner | Size |
|---|---|---|---|
| P38-01 | The frame with two endings: the same framed suspect and opening in both, cleared by earned clues in each. The checker proves the frame falls apart | C | M |
| P38-02 | Case 013 Nobody Is In The Badger: Walt, Ron | C | L |
| P38-03 | Case 014 Death by Trifle: Marigold, Toby | C | L |
| P38-04 | Case 015 The Number 12 Is Late: Enid, Sheila | C | L |
| P38-05 | Playtest and tune the clock (first guess 17 minutes) | J | M |

## Phase 39: Case Depth, Unsolvable

**Exit test:** about 1 team in 20 solves it, and a team that lost can read the report of a later win and see that every step was there.

| ID | Task | Owner | Size |
|---|---|---|---|
| P39-01 | Unsolvable rules on: a chain of four clues and five untrue things, checked at 2, 3 and 4 players | C | M |
| P39-02 | Case 016 Murder on the Miniature Express: Dr. Tack, Percy | C | L |
| P39-03 | Case 017 Nobody Leaked It: Rhoda, Buck | C | L |
| P39-04 | Case 018 Where Is Everybody?: Lottie, Dame Honoria. Must still work with a lost voice | C | L |
| P39-05 | Compare all six drawers in `busy_report.py` and level the ladder | C | S |
| P39-06 | Playtest and tune the clock (first guess 14 minutes) | J | M |

## Phase 22: Final polish (after the external playtest)

Added 2026-12-20. Kept near the end on purpose (Josh): content first, then one polish pass on everything, then Steam. Takes what Phase 7's playtests found plus the platform items from C7 that a release needs.

**Exit test:** a first-time group finishes the tutorial case without help; a release-candidate playtest of all cases has no blocker bugs; min-spec and Steam Deck-class (1280×800) hardware hold 60 / 30 fps.

| ID | Task | Owner | Size |
|---|---|---|---|
| P22-01 | Tutorial case ("Case 000: The Missing Stapler") with first-time hints at each station, the board and the accusation | C | M |
| P22-02 | Accessibility (from C7): subtitles for every bark, call and NPC line; colour-blind check of strings, marks and cursors; text size; hold-to-toggle options | C | M |
| P22-03 | Controller support (from C7; needed for Steam Deck): every station, minigame, board action and activity | C | L |
| P22-04 | UI consistency pass: one font scale, one panel style, button prompts for mouse and pad | C | M |
| P22-05 | Performance on min spec and 1280×800: profile with `--perf_report`, fix the worst offenders | C | M |
| P22-06 | Audio final: recorded Supervisor and NPC lines, replace the synthesized placeholders that playtests flagged | C+J | M |
| P22-07 | Save data versioning: `profile.json`, `agency.json`, `settings.json` carry a version and migrate | C | S |
| P22-08 | Bug bash and crash logging (log file the player can attach) | C | M |
| P22-09 | Release-candidate playtest: all cases, 2, 3 and 4 players | J | M |

## Phase 23: Steam (at the very end; was Phase 8)

Josh moved Steam out of Phase 6 on 2026-12-19 and, on 2026-12-20, to the very end after the research phases and the final polish. The old ids P8-01 to P8-04 are now P23-01 to P23-04. Until then, friends join by IP. Friend groups are the main path; public play is optional and private stays the default.

**Exit test:** friends can join through a Steam invite (lobby only, never mid-case except as office ghosts) with in-game proximity voice; a dropped player rejoins their role through Steam; public lobbies are opt-in.

| ID | Task | Owner | Size |
|---|---|---|---|
| P23-01 | **[J]** Steamworks partner account + app ID (needed for P23-02 beyond test app 480) | J | S |
| P23-02 | GodotSteam + SteamMultiplayerPeer: lobbies, invites, join-in-progress to LOBBY (mid-case joiners stay office ghosts); reconnect (P16-02) mapped to Steam ids | C | L |
| P23-03 | Move proximity voice transport onto Steam voice when running through Steam (settings from Phase 17 still apply) | C | M |
| P23-04 | Steam page assets: capsule art with the agency badge (U04), screenshots, trailer capture | C+J | M |
| P23-05 | Lobby privacy: friends only (default), invite only, public; host controls (P16-05) work with Steam ids; Steam block list respected | C | S |
| P23-06 | Optional public matchmaking: "Looking for agents" lobby list filtered by players and case stars; no server browser | C | M |
| P23-07 | Rich presence ("Investigating case 004, 8:20 left") and join-from-friends-list | C | S |
| P23-08 | Achievements and stats (from C7), tied to titles (P21-03) | C | S |
| P23-09 | Steam Deck check: controller layout, 1280×800 UI, suspend/resume reconnect | C+J | M |
| P23-10 | Word filter for names, chat and all custom text (P28-11) through Steam's text filtering, required before public lobbies (P23-06) go live | C | S |

---

## After the slice: content phases (systems already exist)

_Pulled forward on 2026-12-20 into Phases 14 to 22: C1 cases 007 to 010 and 3 special conditions (Phase 20), C3 computer crash, power cut, delivery and coffee spill (P19-05), C4 wardrobe items (P21-05), C5 first 3 office unlocks (P21-06), C6 light per-run variation (P20-03), C7 accessibility and controller (Phase 22), achievements (P23-08). The rest stays after launch._

| Phase | Content |
|---|---|
| C1 | **Cases:** cases 007 to 015 (one per theme: office party, school science fair, cruise ship talent show, haunted B&B, food truck rally, museum night, marathon, wedding cake, zoo escape). A special conditions library (power cut mid-case, one role muted, paper budget of 2, Supervisor on holiday, "the printer only prints in landscape"). More phone tips and joke calls per case. Each case gets its room blocks (interview script, lab sequence, CCTV feeds, archive file). |
| C2 | **Roles 5 and 6:** Records Clerk (owns the Archive, filing cabinets, a date stamp and the "lost file" request) and Phone Desk (a switchboard with 3 lines, call transfers, a message pad). New desks for both (see C9 desk lists). 5 to 6 player balancing: paper budget, timer, distraction cadence and how many hidden items per role. |
| C3 | **More distractions:** coffee spill (slip zone, mop it up), power outage (screens off, torch on, 20 s), computer crash (blue screen, reboot by holding E), surprise delivery (a parcel nobody ordered blocks a desk), filing disaster (a cabinet drawer dumps paper), Supervisor visit (everyone has to look busy), broken coffee machine, a pigeon got in, the fire alarm test that isn't a drill, a squeaky chair that won't stop. |
| C4 | **Cosmetics:** pants and shoes categories, facial hair, glasses, ties and lanyards, more seasonal hats (body types, hairstyles and the first silly hats came in Phase 31), more reveal animations and taglines, a desk nameplate style per player. Custom intros, stickers and desk items start in Phase 28; this adds more of each. |
| C5 | **Office growth by reputation:** unlock a kitchenette, a break room couch, a bigger board (second panel), framed press clippings, a trophy shelf, an aquarium, a better coffee machine, the Supervisor's office interior. Each unlock is visible the next time the team is in the lobby. |
| C6 | **Procedural variations** on top of handcrafted templates: swap the culprit, shuffle red herrings, rename suspects, move the timeline, re-roll the locker code and the CCTV doubles. The validator runs on every generated variant. |
| C7 | **Platform:** controller support, accessibility (subtitles for every bark and call, colour-blind string colours, hold-to-toggle options, text size), localization, Steam achievements and stats. |
| C8 | Side rooms: moved into their own Phases 9 to 13 above (2026-12-19). |
| C10 | **Community cases (future):** Steam Workshop for player-made cases, built on the P20-05 authoring kit and the validator; only after the case format is stable. |
| Cadence | **Content roadmap after launch:** one new handcrafted case a month (P20-05 kit), a new category or room mechanic each quarter, seasonal cosmetics. Dale & Dawson reviews show a stalled roadmap loses the player base. |
| C9 | **Lived-in office pass:** the detail that makes the office and rooms feel like a real, slightly worn workplace. Full list below. |
| C11 | **Murder weapon library:** 30 physical evidence pieces in 9 lookalike families (3 to 5 items of similar shape, colour and description each), with an exam-table weapon identification and a purchase-record chain. Full list below. |

### C9: Lived-in office pass (environment detail)

Added 2026-12-20 at Josh's request. The slice office reads well but is clean and flat: plain wall boxes, one flat ceiling slab, spotless carpet, a cork board with no grain. This phase adds the layer of trim, wear and clutter that real offices have. It changes no gameplay. All models go in `docs/04_Art_Remodel_List.md` section B (B15 to B22).

**How to keep it in our style.** No photo textures. Everything stays flat colour from the shared `Palette`:
- **Trim** is real geometry: thin bevelled strips built in Blender and merged into one mesh per wall, so it adds almost no draw calls.
- **Wear** (stains, scuffs, smudges, rings, footprints) is a small set of flat-colour decal shapes: soft blobs and streaks one or two shades darker than the surface under them, low opacity, no detail inside the shape. One decal atlas, placed by a seeded script so every playthrough looks the same.
- **Repeating detail** (ceiling tile grid, carpet tiles, cork speckle, vent slats) uses MultiMesh or a tiny tileable palette texture, never one node per tile.
- **Budget:** every new piece respects `PerfBudget` (small clutter casts no shadow and hides past 11 m) and the side rooms stay under 150 draw calls.

#### Structure and trim (whole office and every room)

- **Baseboards:** replace the plain boxes with a profiled skirting board (rounded top lip), with scuffed kick marks along busy walls and mitred corners.
- **Door trim:** casings around every door with a slightly thicker head piece, a kick plate on the bottom of each door, a rubber door stop on the floor or wall, worn paint around the handle.
- **Chair rail:** a wood cap on the wainscot line at 1 m, with dents where chairs hit it behind the desks.
- **Crown moulding:** a simple cove where wall meets ceiling in the main office (the side rooms skip it; they're plainer).
- **Window trim:** sills with a dead fly, a mug ring and a dusty succulent, plus blinds with one bent slat and a pull cord.
- **Corner guards:** clear plastic or metal corner protectors on the outside corners near the printer and the corridor to the doors.
- **Pillars and bulkheads:** a boxed-in structural column, a duct bulkhead along one wall, an access hatch.

#### Ceiling

- **Drop ceiling:** a 0.6 m tile grid with thin metal T-bar in a light grey, replacing the flat slab. Built as a MultiMesh.
- **Imperfect tiles:** one tile with a brown water stain ring, one slightly pushed up and out of line, one missing with a dark gap (something should peek out: a pigeon, a lost sandal, a rubber duck).
- **Ceiling fixtures:** air vent grilles with dust streaks, smoke detectors with a blinking LED, sprinkler heads (B08), an exit sign, a speaker grille for the intercom, a security dome in the corner.
- **Cables:** a cable tray or a couple of cable runs where the IT cupboard is.

#### Floor

- **Carpet tiles:** a subtle 0.5 m tile pattern (alternate tiles turned 90° so the shade flips slightly), one replaced tile in a different colour.
- **Wear paths:** a darker worn path from the door to the coffee machine, to the printer and to the board, from years of foot traffic.
- **Stains:** a coffee stain under the coffee machine, a mystery stain nobody talks about near the Field desk, ink by the printer, gum by the water cooler.
- **Floor fixtures:** chair mats under every office chair (with chair-wheel scratches), floor outlet boxes with cables taped down with gaffer tape, transition strips where carpet meets the side rooms' vinyl, a "CAUTION WET FLOOR" sign kept handy.
- **Side room floors:** scuffed vinyl, black heel marks, a chair-drag arc under the interrogation chair.

#### Office walls

- **Electrical:** light switches and power sockets with paint around them, a thermostat (set to 18, with a "DO NOT TOUCH" sticky), a fire extinguisher in a wall bracket, a fire alarm pull station, a first aid box.
- **Things people stick up:** a staff notice board (rota, lost-and-found, "WHO TOOK MY YOGHURT", a pizza menu, a fun run sign-up sheet with one name), an "EMPLOYEE OF THE MONTH" frame with the same person every month, a framed agency licence, a calendar on the wrong month, a world clock row (local, "HQ", "Wherever Dave is").
- **Wear:** scuff marks at chair height behind each desk, nail holes and a paler rectangle where a picture used to hang, tape residue squares, a hairline crack running from one door corner, a fingerprint smudge patch next to every light switch.
- **Whiteboard:** a wall whiteboard near the board wall with rough marker smudges and ghosting from old writing that never fully wiped off, a half-erased flowchart, "DO NOT ERASE" in a box, a marker tray with three dried-out markers and an eraser.
- **Windows (north and south walls):** night city view through the blinds, condensation corners, a sticky note on the glass.

#### Investigation board wall

- **Cork texture:** a tileable cork speckle (two or three palette browns), darker worn patches where things are pinned most, rings of old pin holes, a few torn paper corners left under tacks, a sun-faded rectangle where a map used to hang.
- **Frame wear:** chipped dark wood frame corners, a crooked header card, a strip of tape holding the frame together.
- **Around the board:** marker smudges on the wall where someone missed the whiteboard, a spare string spool and a tack tin on the credenza, a box of fresh stickies, a step stool for the top row.

#### Desks (one list per role, plus what every desk has)

- **Every desk:** monitor riser made of old phone books, cable spaghetti behind the monitor, a mouse mat with a faded logo, coffee rings on the desktop, a sticky note on the monitor bezel, a drawer that doesn't fully close, a cushion on the chair, chewed pen, a desk fan or a tiny heater under the desk.
- **Lead:** in-tray and out-tray (in-tray overflowing), a "WORLD'S OKAYEST DETECTIVE" mug, a framed photo of a dog, a rubber stamp set and ink pad, a stress ball, a nameplate.
- **Forensic:** a magnifying lamp on an arm, a box of nitrile gloves, little evidence bags, a pair of tweezers, a plant that is clearly being experimented on, a lab coat on the chair back.
- **Intel:** two monitors and a laptop, headphones on a stand, a phone with a cord tangled into a knot, printouts with highlighter streaks, an energy drink can pyramid.
- **Field:** a muddy pair of boots under the desk, a raincoat on the chair, a city map with coffee stains, a camera bag, a thermos, a car key on a giant keyring.
- **Roles 5 and 6 (C2):** Records Clerk desk with a date stamp, a card index box and a label printer; Phone Desk with a switchboard, a headset and a "WHILE YOU WERE OUT" message pad.

#### Shared spaces in the main office

- **Coffee corner:** a kitchenette counter with a sink, a microwave with a "CLEAN ME" note, a fridge covered in magnets and passive-aggressive notes, a mug tree, a sugar spill, a paper-towel roll, a recycling bin overflowing with cans, a coffee stain trail.
- **Water cooler:** a stack of paper cones, a drip tray with a puddle decal, a wet ring on the carpet.
- **Printer area:** a paper ream stack, a recycling box of misprints, a toner box, a "PRINTER JAMMED AGAIN?" sign with a tally, a stapler chained to the table.
- **Central island:** worn lacquer edges, a spinning case-folder tray, a bowl of mints, sticky notes on the "OPEN CASES" sign.
- **Waiting area:** magazines months out of date, a fake plant with dust, a coat rack with one forgotten umbrella, a bowl of keys nobody claims.
- **Case Wall:** brass picture lights over the frames, a gap waiting for the next case, a small shelf with a trophy for "Most Cases Closed (Tied)".
- **Supervisor's office (seen through the blinds and in gags):** the silhouette of a big chair, a golf putter, a "WORLD'S OKAYEST BOSS" mug, a motivational poster about synergy.

#### Side rooms

- **Interrogation Room:** acoustic foam panels with one fallen off, a drain in the floor, a flickering tube light, a bolt ring on the table, a coffee cup that has been there since Tuesday, a ticking wall clock, scratch marks on the table edge, a two-way mirror smudge where someone pressed their face.
- **Forensics Lab:** an eye-wash station, a fume hood, a sharps box, a stained sink, a whiteboard with half a formula, chemical stains on the bench top, a burn mark from the foam-over gag, a fridge labelled "SAMPLES - NOT LUNCH".
- **CCTV Room:** cable bundles under the console, a gaffer-taped cable on the floor, a takeaway box, fingerprints on the screens, a wall of VHS and USB sticks, a burnt-out screen pixel, a dusty fan keeping the server rack cool.
- **Records Archive:** box labels in three different handwritings, dust on the top shelves, a dropped file with papers fanned out on the floor, a "LAST AUDIT 1987" sign, a broken box held together with tape, a reading lamp with a tilted shade, a ladder rail scuffed silver.

#### Light and atmosphere

- **Lights:** one ceiling panel slightly dimmer or flickering, warm desk lamps that pool light on cluttered desks, a monitor glow on faces, soft light spill under the side doors.
- **Air:** dust motes in the light from the windows and lamps (very light particles), steam from mugs, a faint haze in the Archive.
- **Sound (ties to P6-08):** HVAC hum, a fluorescent buzz in the Interrogation Room, a distant photocopier, a dripping tap in the kitchenette, a ticking clock per room.

#### C9 tasks

| ID | Task | Owner | Size |
|---|---|---|---|
| C9-01 | Decal system: one flat-colour decal atlas (stains, scuffs, smudges, rings, footprints, tape residue, pale rectangles), a seeded placement script, and a perf check | C | M |
| C9-02 | Trim kit in Blender (art list B15): skirting board, chair rail, crown cove, door casing, kick plate, corner guard, window sill; merged per wall | C | M |
| C9-03 | Drop ceiling (B16): MultiMesh tile grid + T-bar, stained, lifted and missing tiles, vents, smoke detectors, cable tray | C | M |
| C9-04 | Floor pass (B17): carpet tile pattern, wear paths, stains, chair mats, floor boxes, transition strips | C | S |
| C9-05 | Wall pass (B18): sockets and switches, thermostat, extinguisher, notice board, Employee of the Month, whiteboard with marker smudges and ghosting | C | M |
| C9-06 | Board wall pass (B19): cork speckle texture, worn patches, pin hole rings, frame wear, step stool | C | S |
| C9-07 | Desk clutter per role (B20): every-desk set + Lead, Forensic, Intel, Field sets | C+J | M |
| C9-08 | Shared spaces (B21): coffee corner kitchenette, water cooler, printer area, island, waiting area, Case Wall lights | C+J | M |
| C9-09 | Side room wear (B22): one detail set per room, from the lists above | C | M |
| C9-10 | Light and atmosphere: flicker, dust motes, mug steam, room tone sounds | C | S |
| C9-11 | Screenshot before/after sheet from the same 6 camera spots; perf report must stay within the P6-11 budget | C | S |
| C9-12 | Josh review: does it feel lived in without getting noisy? Mark items to cut or push further | J | S |

### C11: Murder weapon library (30 lookalike evidence pieces)

Added 2026-12-21 at Josh's request. Murder cases (comedic) get a library of 30 physical evidence pieces. The point is **lookalikes**: each weapon belongs to a family of 3 to 5 items with a similar shape, colour and description, so a witness saying "something small, black and L-shaped" or "a heavy red thing" fits several of them, and the team has to work out which one it really was.

**How a murder case uses it.** The case picks one family and puts 3 of its items in play (Rule of Three): the real weapon and 2 lookalikes, each tied to a different suspect. Forensics examines the bagged items on the exam table and finds the **tell** that separates them; Intelligence ties the right one to a purchase or ownership record (the "identify a weapon" chain, design 18.6); Field finds where each one was. For murder cases the accusation's **How** options are those same 3 lookalikes. The family, lineup and answer are host-only.

| Family (shared look) | # | Item | Look | The tell that separates it | Found by |
|---|---|---|---|---|---|
| **Small black handguns** (palm-sized, black, L-shaped) | W01 | Revolver (snub-nose) | Black, short barrel, round cylinder | One spent chamber; rifling matches the casing at the scene | Ballistics |
| | W02 | Gun (semi-auto pistol) | Black, square slide | Filed serial number that the lab restores | Ballistics, UV |
| | W03 | Starter pistol | Black, plugged barrel, faded red tip | Can't fire a bullet; blank residue only | Residue test |
| | W04 | Hot glue gun | Black, L-shaped, trigger and nozzle | Dried glue strings and a scorched nozzle | Fibre test |
| **Silver blades** (long silver blade, dark handle) | W05 | Knife (chef's knife) | 20 cm blade, black riveted handle | A chip in the edge matches the cut | Toolmark |
| | W06 | Razor (folding straight razor) | Folding blade, black handle | A barber's initials engraved inside the handle | Exam hotspot |
| | W07 | Letter opener | Silver, dull edge, crest on the handle | Edge too dull for a clean cut; ink stain | Toolmark |
| | W08 | Cake knife | Silver, serrated, black handle | Frosting in the serrations glows under UV | UV sweep |
| **Wooden clubs** (long, round, light wood) | W09 | Baseball bat | Light wood, taped grip | Wood grain pattern in the bruise; signed by a minor-league team | Fibre test |
| | W10 | Rolling pin | Light wood, spinning handles | Flour packed in the grain | Residue test |
| | W11 | Croquet mallet | Light wood, painted stripe | Blue paint flake at the scene | Fibre test |
| **Steel bars** (grey, bent or hooked end) | W12 | Tire iron | Grey L-bar, socket end | Hex socket shape matches the mark | Toolmark |
| | W13 | Crowbar | Grey bar, split claw end | Claw marks on the door frame | Toolmark |
| | W14 | Fire poker | Grey bar, hook spur, brass knob | Soot and ash | Residue test |
| **Heavy red desk items** (red, chunky, desk-sized) | W15 | Heavy red desk stapler | Red, long, chrome base | A staple still jammed in it matches the one at the scene; the victim's name engraved (it was "borrowed") | Exam hotspot |
| | W16 | Hole punch | Red, chunky, lever on top | Paper dots inside match the confetti at the scene | Fibre test |
| | W17 | Weighted tape dispenser | Red, heavy, tape roll | A fingerprint on the tape tab | Print lift |
| **Red cylinders** (red, tall, nozzle or cap on top) | W18 | Fire extinguisher | Red, gauge, black hose | Gauge in the red (discharged); powder at the scene | Residue test |
| | W19 | Thermos flask | Red, screw cup, dented | A cocoa ring and a dent that matches | Toolmark |
| | W20 | Seltzer siphon | Red, chrome trigger head | Soda residue (it fizzes in the reagent test) | Reagent test |
| **Gold trophies** (gold figure on a block base) | W21 | 2nd Place Trophy | Gold-ish figure, "2ND PLACE · REGIONAL CHILI" plaque | Plaque engraving; the 1st place winner is a suspect | Exam hotspot |
| | W22 | 1st Place Trophy | Bigger gold figure, marble base | Figure's arm snapped off; the arm is at the scene | Exam hotspot |
| | W23 | Bowling trophy | Gold bowler, heavy base | Weighted base matches the dent's depth | Toolmark |
| | W24 | Participation trophy | Gold plastic, hollow | Too light to hurt anyone (rules itself out, comedy) | Weigh-in on the exam table |
| **Yellow ducks** (yellow, small, beak) | W25 | Rubber duck | Yellow rubber, orange beak | A heel scuff on its back: someone stepped on it and fell | Footwear test |
| | W26 | Duck-shaped soap | Pale yellow, matte | Melts under the lab lamp; soap scum at the scene | UV sweep |
| | W27 | Duck bath thermometer | Yellow, red dial on its belly | Dial stuck at 41 °C, the bath the witness described | Exam hotspot |
| **Fuzzy toys** (round, fuzzy, big eyes) | W28 | Talking toy owl ("Chatterfluff", our own design, not a real brand) | Fuzzy, big eyes, ear tufts | It repeats the last thing it heard: an audio clue Intelligence can clean up | Audio playback |
| | W29 | Hamster plush | Fuzzy, round, big eyes | Stuffing replaced with a brick | Weigh-in on the exam table |
| | W30 | Fuzzy slipper with eyes | Fuzzy, round toe, googly eyes | Carpet fibres from the victim's office | Fibre test |

Nine families: 4 + 4 + 3 + 3 + 3 + 3 + 4 + 3 + 3 = 30. Every family has 3 to 5 members, so any case can field a lineup of 3. All designs are our own (the talking toy is a generic fuzzy owl, not a licensed toy).

| ID | Task | Owner | Size |
|---|---|---|---|
| C11-01 | Weapon schema: library file `data/weapons.json` (id, family, look tags: shape, colour, size; description; tells per test) and a host-only case `weapon` block (family, lineup of 3, answer). Validator: lineup from one family, answer in the lineup, every decoy has a tell some role can reach, murder cases' How options are the lineup | C | M |
| C11-02 | 30 models through the model pipeline (PLAN first, `tools/new_model.py`), one family per PR; family members share a silhouette and palette swatch on purpose, the tell is a small modelled detail. Family lineup sheets for Josh. Art list B28 | C+J | L |
| C11-03 | Weapon examination at the exam table (P25-01): rotate, UV, magnify, weigh; pick the tell; prints a weapon identification sheet | C | M |
| C11-04 | Ownership and purchase records for every weapon (receipts, registrations, a trophy engraving log) for Intelligence; the "identify a weapon" chain | C | S |
| C11-05 | Field descriptions written to fit the whole family ("something red and heavy"), plus where each lineup item was found | C | S |
| C11-06 | First 3 murder cases on the library (from the C1 themes), then at least one case per family over time | C+J | L |
| C11-07 | Per-run variation (with P20-03): a murder case can re-roll which 2 family members are the decoys; the real weapon and culprit stay fixed | C | S |
| C11-08 | Autotest: lineup answer never reaches a client, tells only reach Forensics, Rule of Three on the lineup | C | S |
| C11-09 | Playtest: can the team tell lookalikes apart without it feeling unfair? | J | S |

## Critical path

P0-03 → P0-04 → P1-01 → P1-03 → P2-04 → P3-01 → P3-02 → P3-08 → P3B-01 → P4-01 → P4-04 → P5-01 → (side rooms) → P14-01 → P14-02 → P15-02 → P16-02 → P17-02 → P19-01 → P20-03 → P24-01 → P24-06 → P25-01 → P26-02 → P27-03 → P34-04 → P34-06 → P34-09 → P7 → P22 → P23-02

The biggest risks are **idle players** (P14-01 measures it before anything else is built on top), **reconnect** (P16-02 is the largest networking task and touches every private data path), **board feel** (P4-03, P4-04: if pinning and stringing isn't satisfying, the signature mechanic fails) and **case clarity** (paper playtests in P0-09 de-risk this cheaply). Added 2026-12-21: **evidence chores** (P24-09: if carrying evidence feels like busywork, shorten the chain before adding more departments' tools). Prototype P4-03 and P4-04 as a single-player toy in Phase 1 spare time if possible.
