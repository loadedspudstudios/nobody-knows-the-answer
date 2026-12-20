# Development Phases and Tasks

Version 0.2 · 2026-12-18 · Josh's answers applied

Each phase ends with something **playable** and a clear exit test. Task ids (P2-04) are meant to become GitHub issues. Owner: **C** = Claude Code, **J** = Josh, **C+J** = Claude builds, Josh reviews or tests. Size: S (under half a day of agent work), M (about a day), L (several days).

**Status marks:** ✅ done · 🟡 built by Claude, waiting on Josh's test, review or a remaining part · no mark: not started (updated 2026-12-20).

Order rationale: networking and the session state machine come first because everything else replicates through them. The board comes after the basic investigation loop so it is built against real case data. Art comes late, on top of working greybox.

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
| P4-07 ✅ | Contradiction check on host: any string between a listed pair → "?!" glow for everyone (never reveals which side lies). Disabled for 3-star cases | C | S |
| P4-08 ✅ | Theory cards: pin, strings count as support/contradict, Lead's rubber stamp with 3 statuses | C | M |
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

**Exit test:** the slice looks like the target art style in every room and screen, sounds like an office comedy, and runs at 60 fps at 1080p on a GTX 1060-class GPU. (Steam moved to Phase 8, Josh 2026-12-19.)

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

## Phase 7: Vertical slice playtest and tuning

**Exit test (= slice complete):** 3 external groups play all 5 cases in one session, 70%+ of cases end in a solve, and the "would you play again" answer is yes from most players.

| ID | Task | Owner | Size |
|---|---|---|---|
| P7-01 | Playtest build export (Windows) + short tester guide | C | S |
| P7-02 | Run 3 external group sessions; collect playtest logs and survey | J | M |
| P7-03 | Analyze logs: solve rate, time, prints used, stuck points per case | C | S |
| P7-04 | Tune: timers, paper budget, distraction cadence, case clues | C+J | M |
| P7-05 | Bug bash and crash fixes | C | M |
| P7-06 | Slice retrospective and content roadmap update | C+J | S |

## Phase 8: Steam (its own phase, after the slice playtest)

Josh moved Steam out of Phase 6 on 2026-12-19. Until then, friends join by IP.

**Exit test:** friends can join through a Steam invite (lobby only, never mid-case except as office ghosts) with in-game proximity voice.

| ID | Task | Owner | Size |
|---|---|---|---|
| P8-01 | **[J]** Steamworks partner account + app ID (needed for P8-02 beyond test app 480) | J | S |
| P8-02 | GodotSteam + SteamMultiplayerPeer: lobbies, invites, join-in-progress to LOBBY (mid-case joiners stay office ghosts) | C | L |
| P8-03 | Move proximity voice transport onto Steam voice when running through Steam | C | M |
| P8-04 | Steam page assets: capsule art with the agency badge (U04), screenshots, trailer capture | C+J | M |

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

_Status 2026-12-20 (first PR): P12-01 to P12-04 built, P12-05 content and autotest done; Josh's playtest is open. Every case now opens the CCTV Room too (`rooms: ["interrogation", "forensics", "cctv"]`). **Room set:** a 2 × 2 monitor wall under "CCTV REVIEW" over a console desk with a keyboard, jog panel, two speakers, a desk lamp, a mug and a swivel chair; a "REVIEW. ANALYZE. FIND THE TRUTH." poster; an evidence locker whose right door swings open and carries the keypad; an evidence table with a paper evidence bag, a bagged (toy) pistol, a camera, tape and a numbered tent; a waste bin (11 new Blender props, art list B03). The Archive's side wall pokes 0.2 m into this room, so the monitor wall sits in front of it. **Feeds (P12-02):** each case has 3 cameras drawn flat in 2D in the office palette, washed to security-camera blue-grey: a place (gate, hall, room, lot, stage, garden, dock, street, stalls) and low-poly people walking their tracks, each tagged with how they look ("apron, paper hat"). The 4th screen is the gag channel: the same pigeon, a bouncing NOBODY KNOWS screensaver, static, in turn. The wall shows the feeds only on the Intel's client (looping the tape while nobody scrubs); everyone else sees INTEL EYES ONLY. **Scrub (P12-03, `Cctv`, host-authoritative):** at the console the Intel drags one timeline across all 3 feeds (or presses Play), snaps "Mark this frame" to one of 3 ▲ marks, then names who is in two places (1 of 3 suspects, with their look). Right unlocks a new hidden Intel "CCTV" item; wrong locks the tape for 10 s. The doubles: a cardboard standee, a looped lobby clip, a sweater on a hat stand, a mannequin backup singer, a wax figure, a little sister in a giant helmet. **Locker (P12-04):** 3-digit keypad (Rule of Three). The code is printed on one Field or Forensic item per case, so it has to be read out or printed. Right code swings the door open for everyone and unlocks a second hidden Intel item; wrong code buzzes, flashes red and locks for 5 s. Answers and codes never leave the host; footage and the keypad go only to `SideRoom.host_viewers()`. **Validator:** checks the `cctv` shape (window, cast looks and colours, 3 feeds with known scenes, tracks inside 0-1, 3 marks inside the window), that the answer mark shows only the answer suspect on two feeds and no decoy mark shows anyone twice, that each mark shows at least 2 people, and that the locker code is on a visible non-Intel item. Case sheets list the feeds, marks and code. **Autotest:** room open for the case, a non-Intel is ignored, a wrong mark and a wrong person both lock, a wrong code locks, both unlocks reach Intel holders only, footage only goes to the Intel; clients check only the Intel gets footage or the keypad, the Intel sees the match, and everyone sees the locker open._

### Phase 13: Records Archive (east door, Records Clerk)

Reference: `Records Archive Room.png`. Tall steel shelves of labelled archive boxes, a rolling ladder, filing cabinets and a reading desk with an arm lamp.

**Exit test:** a player can find the right file by date and code inside the 15-minute timer, and misfiling is funny, not frustrating.

| ID | Task | Owner | Size |
|---|---|---|---|
| P13-01 | **[J]** Decide who uses the Archive before role 5 exists (C2): any role, or only whoever has the fewest tools | J | S |
| P13-02 | Room set (art list B04) built, dressed and lit to match the reference | C+J | L |
| P13-03 | Find-the-file: 3 aisles (Financial, Personnel, Witness); pick the aisle, then the shelf, then the box (3 options each step), guided by a date and a code from case data | C | M |
| P13-04 | Rolling ladder: climb to the top shelf; sliding cabinets you can get stuck behind for 3 s (comedy, not a fail) | C | S |
| P13-05 | Misfiled gag: 1 in 3 boxes holds something silly (a sandwich, the Supervisor's fan mail) | C | S |
| P13-06 | Archive content for cases 01 to 06; autotest; Josh playtest | C+J | M |

---

## After the slice: content phases (systems already exist)

| Phase | Content |
|---|---|
| C1 | **Cases:** cases 007 to 015 (one per theme: office party, school science fair, cruise ship talent show, haunted B&B, food truck rally, museum night, marathon, wedding cake, zoo escape). A special conditions library (power cut mid-case, one role muted, paper budget of 2, Supervisor on holiday, "the printer only prints in landscape"). More phone tips and joke calls per case. Each case gets its room blocks (interview script, lab sequence, CCTV feeds, archive file). |
| C2 | **Roles 5 and 6:** Records Clerk (owns the Archive, filing cabinets, a date stamp and the "lost file" request) and Phone Desk (a switchboard with 3 lines, call transfers, a message pad). New desks for both (see C9 desk lists). 5 to 6 player balancing: paper budget, timer, distraction cadence and how many hidden items per role. |
| C3 | **More distractions:** coffee spill (slip zone, mop it up), power outage (screens off, torch on, 20 s), computer crash (blue screen, reboot by holding E), surprise delivery (a parcel nobody ordered blocks a desk), filing disaster (a cabinet drawer dumps paper), Supervisor visit (everyone has to look busy), broken coffee machine, a pigeon got in, the fire alarm test that isn't a drill, a squeaky chair that won't stop. |
| C4 | **Cosmetics:** pants and shoes categories, body types, hairstyles and facial hair, glasses, ties and lanyards, seasonal hats, more reveal animations and taglines, a desk nameplate style per player. |
| C5 | **Office growth by reputation:** unlock a kitchenette, a break room couch, a bigger board (second panel), framed press clippings, a trophy shelf, an aquarium, a better coffee machine, the Supervisor's office interior. Each unlock is visible the next time the team is in the lobby. |
| C6 | **Procedural variations** on top of handcrafted templates: swap the culprit, shuffle red herrings, rename suspects, move the timeline, re-roll the locker code and the CCTV doubles. The validator runs on every generated variant. |
| C7 | **Platform:** controller support, accessibility (subtitles for every bark and call, colour-blind string colours, hold-to-toggle options, text size), localization, Steam achievements and stats. |
| C8 | Side rooms: moved into their own Phases 9 to 13 above (2026-12-19). |
| C9 | **Lived-in office pass:** the detail that makes the office and rooms feel like a real, slightly worn workplace. Full list below. |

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

## Critical path

P0-03 → P0-04 → P1-01 → P1-03 → P2-04 → P3-01 → P3-02 → P3-08 → P3B-01 → P4-01 → P4-04 → P5-01 → P7

The two biggest risks are **board feel** (P4-03, P4-04: if pinning and stringing isn't satisfying, the signature mechanic fails) and **case clarity** (paper playtests in P0-09 de-risk this cheaply). Prototype P4-03 and P4-04 as a single-player toy in Phase 1 spare time if possible.
