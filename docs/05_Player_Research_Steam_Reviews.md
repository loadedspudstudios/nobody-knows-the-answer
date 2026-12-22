# Player research: Steam reviews of Scam Line and Dale & Dawson

Version 1.0 · 2026-12-20 · Research shared by Josh, turned into design rules and Phases 14 to 21 of `03_Development_Phases.md`.

Two games sit closest to ours on Steam:

- **Scam Line** (app 2794590): communication, deception, short multiplayer challenges. Players are split up and must talk through limited channels.
- **Dale & Dawson Stationery Supplies** (app 2920570): a shared workplace, role-play, social deception, office comedy. Also the mood reference for our art.
- **Nobody Knows The Answer:** co-op investigation, asymmetric information, physical evidence on a board, office comedy, time pressure.

Our niche, in one line: **solving the case together is the gameplay, and the office is fun enough that nobody minds being there.** We are not a realistic detective simulator: the investigation should feel clever, the experience should stay quick to learn, chaotic, funny and social.

**The three defining mechanics** (what makes us recognisable rather than generic "friendslop"): the corkboard, asymmetric evidence, and physical office interaction. Any new feature should feed at least one of the three.

**Research limit (from the source):** Steam's pagination did not expose 200 reviews per game, so this is built from the accessible helpful, negative and recent reviews plus community threads. Treat the player complaints as strong signals, not counts.

Sources: [Scam Line reviews](https://steamcommunity.com/app/2794590/reviews/), [Scam Line most helpful](https://steamcommunity.com/app/2794590/reviews/?browsefilter=toprated&l=english), [Dale & Dawson reviews](https://steamcommunity.com/app/2920570/reviews/?l=english), [Dale & Dawson community hub](https://steamcommunity.com/app/2920570/), [detailed negative review](https://steamcommunity.com/id/Shortchen/recommended/2920570/).

---

## 1. What players like, and what we take

| Seen in | Players like | We take it as |
|---|---|---|
| Scam Line | You *have* to talk to get anything done | Asymmetric evidence stays the core: no role can solve a case alone (already true, keep it) |
| Scam Line | You can't fully trust what you hear | Unreliable witnesses and **Same Event, Two Views** pairs: two roles see one event differently (P15-04, P15-05) |
| Scam Line | Simple concept, understood in a minute | Every minigame keeps the Rule of Three; a tutorial case in polish (P22-01) |
| Scam Line | Short, varied challenges | Each case mixes several distinct activities (digs, rooms, board), plus a category mechanic per case type (Phase 20) |
| Scam Line | Different behaviour, different game | Per-run variation inside handcrafted cases (P20-03) |
| Scam Line | Fun with a small group | 2 and 3 players get combined roles that are measured to be just as busy (P14-06) |
| Dale & Dawson | A familiar office you get instantly | Keep the office as the lobby and make it a real workplace (already true) |
| Dale & Dawson | Role-play and personalities | Distinct role desks, titles at the reveal, recurring office NPCs (P19-04, P21-03) |
| Dale & Dawson | Freedom to mess around | Office activities between cases (Phase 18) |
| Dale & Dawson | Customization | Cosmetic unlocks and a bigger wardrobe (Phase 21) |
| Dale & Dawson | Ordinary office stuff turned into comedy | Distractions with personalities, NPCs, office gags (Phase 19) |
| Dale & Dawson | Memories with friends | The Case Archive remembers every case, including the worst mistake (P21-01) |

The Dale & Dawson point that matters most: players remember **the experience they had together**, not the individual tasks. Everything we add should create a story someone retells.

## 2. What players hate, and how we avoid it

| Seen in | Complaint | Our rule | Where |
|---|---|---|---|
| Scam Line | Odd player counts leave one player out of the talking | Every role, at every party size, has its own work and someone to talk to. No mechanic needs an exact pair | P14-04, P14-06 |
| Scam Line | Poor volume controls, no push-to-talk, noise | Full voice settings: device pick, mic test, per-player volume and mute, noise suppression, speaking indicators | Phase 17 |
| Scam Line | Very high GPU use | Frame cap, background throttle when the window is unfocused, quality presets | P17-07 |
| Scam Line | Steam Deck disconnects, lost progress | Reconnect to your role mid-case with your evidence; host-side resume after a crash | Phase 16 |
| Scam Line | Hard to find a full group | Friend groups first; public matchmaking is optional and comes with Steam | Phase 23 |
| Scam Line | Not enough variety after the first sessions | Case categories, per-run variation, a case authoring kit for regular new cases | Phase 20 |
| Dale & Dawson | Repetitive, stale tasks | Every task pays off with real case data; no busywork | Rule 2 below |
| Dale & Dawson | Tedious tasks | Minigames stay short (under a minute), funny, Rule of Three | Rule 3 below |
| Dale & Dawson | Downtime between rounds | The office is the game between cases: activities, high scores, the Archive | Phase 18 |
| Dale & Dawson | Some roles rarely win or matter | Information value is balanced per role and checked by the validator | P14-05 |
| Dale & Dawson | Updates stopped | Case authoring kit and a monthly case cadence after launch | P20-05, C-phases |
| Dale & Dawson | Hackers and trolls in public lobbies | Private by default, host-authoritative, kick/ban/lock/password | P16-05, Phase 23 |
| Dale & Dawson | Shrinking player base, empty lobbies | The game never depends on strangers: friend groups are the main path | Phase 23 |

**Biggest single lesson (Scam Line): never make the game depend on perfect communication.** Voice is the preferred way to play, never the only way. Request slips, quick comms, typed chat, board attribution and evidence marks all carry information when a mic is bad or missing.

**Biggest single lesson (Dale & Dawson): the office is not a waiting room.**

## 3. Design rules we are locking in

1. **Nobody sits idle.** At any moment of a case, each player has at least one meaningful thing to do. The host measures it (P14-01) so we know, not guess.
2. **No busywork.** Every task either unlocks case data, corroborates it, or moves it onto the board. If a task can't change what the team believes, cut it.
3. **Short and simple, together.** Individual actions are quick and readable; the difficulty lives in combining what different people know.
4. **Voice-first, not voice-only.** Every piece of information can travel without a microphone, just more slowly.
5. **The board is the deduction system, not a display.** The game never draws a connection for the players. It records who found what, what the team thinks of it, and what they are about to accuse.
6. **The office is worth being in.** Something to do alone, something to do together, and a reason to look around (the Archive, the high scores).
7. **Friend groups first.** Private sessions, reconnect, host controls. Public play is a bonus that can't hurt the core.
8. **Variety by mechanics, not names.** A new case category brings a new way of digging, not just new suspects.
9. **Existing rules still win:** Rule of Three for every player choice, host authority (solution and contradiction pairs never leave the host, ghosts get no evidence), Who + How + Why in one accusation, the Supervisor is heard and never seen.

## 4. The six recommendations, expanded

### R1. Every player always has something to do (Phase 14)

**The problem.** Asymmetric information has a built-in idle risk: the Intel finishes their logs and waits while the Lead stares at the board. P3B (minigames) and the side rooms already give each role 4 to 6 things to dig, but nobody has measured the idle gaps yet (P3B-15 is still open).

**What we build.**
- **Measure first.** The host records each player's meaningful actions (dig, print, pin, string, mark, room action, request answered) and logs idle stretches over 45 s per role. Playtest logs show a busy % per role (P14-01).
- **Follow-up leads.** A player with nothing open for 60 s gets a lead card at their station, drawn from case data: an unfinished dig, a verification job ("Field says the van was red. Can CCTV confirm?"), or a request waiting for them. Leads always point at something that can change the board. No filler (P14-02).
- **Request slips.** Any player can send a request to another role from their station: pick the role, pick 1 of 3 kinds (*Where was someone?*, *Who touched something?*, *Why would someone?*) and a subject (a suspect or a board item). The other station's request lamp lights up. The Lead gets the research's "request information" job for real, and it works with no microphone (P14-03).
- **Assist actions.** A second player can help someone else's dig or room task (hold the UV lamp, read the numbers, steady the ladder): it goes faster with two, never needs two. This gives a spare player at odd party sizes something worthwhile to do (P14-04).

**Per-role responsibilities** (what the research asks for, against what we have):

| Role | Research list | Already built | Added by these phases |
|---|---|---|---|
| Lead | Organise evidence, develop theories, request information, identify contradictions, submit | Suspect files, theory cards, accusation, interview, warrant, Interrogation Room | Request slips (P14-03), theory slots on the board (P15-03), Supervisor status reports (P19-03) |
| Forensic | Fingerprints, DNA, photos, lab tests, physical evidence | Print compare, lift the print, exam hotspots, lab test choice, Forensics Lab | Verification jobs (P14-02), category mechanics such as time of death (P20-02) |
| Intel | Phone records, money, emails, digital timeline, communication inconsistencies | Logs, cross-reference, follow the money, phone trace, CCTV Room | Leak trace for espionage cases (P20-02), verification jobs |
| Field | Witnesses, photos, scene reconstruction, locations, suspect descriptions | Witness re-interview, enhance, alibi travel check, map | Unreliable witness tells (P15-05), last-seen trail for missing-person cases (P20-02) |

### R2. The Investigation Board is a real gameplay system (Phase 15)

_Since 2026-12-22 (P29-13) the "?!", marks, stamps and name tags described here are off the board again: Josh found it too complicated._

Already built in Phase 4: physical pinning with auto-tack, drag to rearrange, string with 3 types (Supports, Contradicts, Linked), sticky notes, zones (People, Evidence, Timeline), Lead theory stamps, host-only "?!" contradiction glow, key-link scoring, snapshot.

**What we add.**
- **Attribution.** Every pinned sheet, sticky and string carries a small tag in the player's cursor colour: `SUBMITTED BY: JIMMY`. Printed sheets say who printed them (P15-01).
- **Evidence marks (3, Rule of Three):** *Verified*, *Doubtful*, *Disproven*. Unmarked means not checked yet. The research listed four (verified, unverified, contradictory, disproven); "unverified" is the unmarked state and "contradictory" is already the Contradicts string plus "?!". Each mark shows who stamped it. Disproven sheets get a red cross and their strings go grey. A Doubtful mark creates a verification lead for a role that can check it (ties back to R1) (P15-02).
- **Theory slots WHO / HOW / WHY.** Three slots on the Theories header where the team pins what they believe. The accusation form shows what is in the slots as a reminder, nothing more: no "correct" hint, no auto-fill (P15-03).
- **Relationships stay player-made.** The research's Suspect → Motive / Location / Weapon links become: a string type (3) + the theory slot it ends in + a sticky note. We do not add more string types (Rule of Three) and we never solve a link for the players.
- **Same Event, Two Views** and **unreliable witnesses** (from Scam Line's "you can't trust what you hear"): see Phase 15 tasks.
- **Pocket notebook** (N): private scribbles you can post to the board as a sticky. This is the "shared notes" item from the research (P15-06).
- **Board history:** a short log of who did what, and undo for your own last action (P15-07).

### R3. An office activity system (Phase 18)

Activities exist to make the office fun between cases. They **never touch an investigation:** they lock during INVESTIGATION the same way the wardrobe does (throwing things around stays allowed, it's part of the chaos). All of them work solo, so the first player in is never bored while the others join. Scores go on a high-score board in the office (host's `agency.json`).

| Activity | Players | Shape (Rule of Three) |
|---|---|---|
| Paper basketball | 1+ | Crumple a misprint, throw at 3 bins at 3 distances; streak counter |
| Photocopier selfie | 1+ | Sit on the copier, pick 1 of 3 poses; prints a silly halftone copy of you that can be pinned on the doodle board |
| Office chair racing | 2 to 4 | Taped course on the carpet, 3 laps |
| Paper airplanes | 1+ | Fold 1 of 3 designs (dart, glider, "the brick"); longest flight record |
| Darts | 1 to 4 | 3 darts per turn |
| Coffee orders | 1+ | The Supervisor orders increasingly silly drinks over the intercom; make it in 3 steps |
| Filing challenge | 2 | Race to sort sheets into 3 cabinets in 45 s, co-op or versus |

Also between cases: walk up to the Case Wall and read old cases (P21-02), and the break area (couch, vending machine) becomes a hangout.

### R4. Every investigation is different (Phase 20)

Case categories, each with its own evidence mix and **one signature mechanic**. Our cases stay comedic (missing cats, sabotaged pumpkins), so these are categories of *how a case plays*, not grim themes.

| Category | Focus | Signature mechanic (3 options per step) |
|---|---|---|
| Murder (comedic) | Forensics, motive, timeline | Time-of-death window: pick 1 of 3 windows from body temperature, stopped watch, last meal |
| Missing person / pet | Witnesses, locations, habits | Last-seen trail: order 3 sightings on the map, then pick where they went |
| Theft | Who had access, where it went | Getaway route: which of 3 exits, checked against keycards and CCTV |
| Corporate espionage | Emails, money, access logs | Leak trace: compare 3 copies of a leaked memo and find whose copy has the tell-tale typo |
| Blackmail | Who knows what | Ransom letter: match the cut-out letters to 1 of 3 magazines found at suspects' desks |
| Heist | Accomplices, timing | Crew roles: put 3 suspects into 3 jobs (lookout, driver, inside man) |
| Cold case | Old evidence, one new item | Reopen a failed case from our own Case Wall with its old sheets plus one new item |
| Serial | Several related incidents | Two linked mini-cases share one culprit; the board keeps the first half |

The accusation stays Who + How + Why for every category (for a missing pet: who took or hid her, how, and why).

**Per-run variation** inside handcrafted cases (pulled forward from C6): red herrings drawn from a pool, the locker code, CCTV decoy order, suspect order and small details re-roll each time. The culprit stays fixed for now. The validator checks every variant.

**Case authoring kit** so new cases are cheap: a scaffold script, a template, a checklist. This is how we avoid Dale & Dawson's "updates stopped" problem.

### R5. A dynamic distraction Director (Phase 19)

Already built: a host director that spreads 2 to 4 individual distractions per player across a case (Printer Jam, Ringing Phone), one team Fire Drill at 60% of the timer, the coffee buff, the Supervisor's intercom, office ghosts.

**What we add.**
- **Adaptive pacing.** The Director watches progress (unlocks, key links on the board, theory slots filled) against time left, idle players and open distractions. Quiet first 3 minutes; then it ramps. A struggling team gets fewer interruptions; a cruising team gets more. Never more than 1 open distraction per player and 1 team event at a time. An idle player is a preferred target, so a distraction doubles as a nudge (P19-01).
- **Supervisor moods** (the research's "Director personalities"), shown on the briefing: *The Micromanager* (status demands), *The Bureaucrat* (forms to fill), *The Chaos Coordinator* (more team events), *The Slacker* (pointless distractions, fewer of them). The game picks one per case; a case can pin one (P19-02).
- **Status updates.** "The supervisor arrives requesting an update" becomes an intercom demand: the Lead answers at the intercom with 1 of 3 replies; a good bluff buys peace, a bad one brings a paperwork form. The Supervisor stays unseen; at most his blinds snap open and shut (P19-03).
- **New interruptions** pulled forward from C3: computer crash, power cut (team event), surprise delivery, coffee spill, and the evidence spill (someone bumps the sheet tray and sheets scatter).

### R6. Built around friend groups (Phases 16, 17 and 23)

| Feature | Research priority | Where |
|---|---|---|
| Private friend lobby | Essential | Default today (IP); Steam friends-only lobby in Phase 23 |
| Steam invites | Essential | Phase 23 |
| Join-in-progress to the lobby | Essential | Built (late joiners mid-case are office ghosts); smoothed in P16-06 |
| Reconnect after disconnect, with role and private evidence | Essential | P16-01, P16-02 |
| Host migration | High | **Not mid-case** (see section 6). Host crash → resume snapshot (P16-04) |
| Password-protected lobbies | High | IP password in P16-05; Steam lobby privacy in Phase 23 |
| Kick / ban | High | P16-05 |
| Lobby privacy settings | High | Phase 23 (friends only, invite only, public) |
| Public matchmaking | Medium | Optional, Phase 23 |
| Server browser | Low | Not planned |

## 5. Three extra features

- **A. The Case Archive.** Every case, solved or failed, gets a permanent record on the Case Wall: case number, name, category, a team photo taken on the results screen, players, time taken, score, solved/failed, and the team's worst mistake ("FAILED. Incorrectly accused the mayor's wife."). Walk up and read any of them (P21-01, P21-02).
- **B. The office has a personality.** Recurring NPCs (P19-04). The Supervisor stays an unseen intercom voice (Josh's call; the running gag works). New visible NPCs:
  - *The Janitor* wanders with a mop cart; once per case may hand back a sheet someone dropped, or point out (in words, no data) that a dig hasn't been tried.
  - *The Receptionist* is the voice that routes calls and announces deliveries; a "visitor" event can drop off a sealed statement (a hidden item) at the front desk.
  - *The IT Technician* shows up for the computer crash distraction and fixes it faster if you fetch him coffee.
  - *The Intern Who Knows Nothing* follows people around offering useless advice. Never correct, never misleading about the solution: pure comedy.
- **C. Titles.** Funny titles from per-case stats, shown in the mugshot reveal and on the Case Wall: *The Evidence Enthusiast*, *Professional Fingerprint Guy*, *The Wrongfully Accused*, *The Coffee Addict*, *Timeline Terrorist*, *Chief of Misidentification*, *The Human Filing Cabinet* (P21-03).

## 6. Where the research meets our existing rules

| Research suggests | Our rule | Resolution |
|---|---|---|
| Host migration | Solution and contradiction pairs never leave the host | No host migration during a case: passing the case to a player's machine would hand them the answer. Instead the host saves a resume snapshot every 30 s, and the team can pick the case up when the host comes back. Lobby-only handover can be revisited with Steam (open question Q18) |
| Supervisor walks in for updates | Supervisor is heard, never seen | He stays unseen; status demands are intercom events. Other NPCs are visible (Q19) |
| Four evidence statuses | Rule of Three | Three marks (Verified, Doubtful, Disproven) + unmarked |
| More cosmetics | Rule of Three in the slice | Gameplay choices keep the rule forever. The wardrobe may show more than 3 per category once we leave the slice (Q20) |
| More board link types | Rule of Three | Keep 3 string types; theory slots + sticky notes carry the meaning |
| Janitor "discovers something important" | No free answers | He returns lost sheets and nudges toward untried digs; never gives new evidence data |
| Typed chat | Proximity voice | Typed chat is global and plain, a fallback; voice stays the main channel (Q21) |
| Public matchmaking | Friend groups first | Optional, private by default, after Steam lands |

## 7. Updated priorities (from the research)

| Priority | System | Our phase |
|---|---|---|
| 1 | Investigation gameplay | 14 (nobody idle) |
| 2 | Multiplayer networking | 16 (reliable sessions) |
| 3 | Asymmetric information | 15 (Two Views, unreliable witnesses) |
| 4 | Investigation Board | 15 |
| 5 | Persistent office | 18 |
| 6 | Distraction system | 19 |
| 7 | Case variety | 20 |
| 8 | Character customization | 21 |
| 9 | Office minigames | 18 |
| 10 | Long-term progression | 21 |

Voice and settings (Phase 17) sit right after networking because Scam Line's complaints show they decide whether the core mechanic works at all.

## 8. What success looks like

The research's picture of a good session, as our playtest target: four friends, one on fingerprints, one scrubbing CCTV, one re-interviewing a witness, the Lead at the corkboard. Everyone shouting. A wrong string, someone insisting a suspect is innocent, the printer jams, the Supervisor demands an update, someone knocks over the sheet tray. Two minutes left, the team realises the person they suspected was the accomplice. CASE SOLVED, comic-book reveal, back to the office, and someone grabs the next folder straight away.

Measured in Phase 7: every role busy 80%+ of the timer, at least one "chaos story" per session, most players want another case immediately, and players stay in the office for a few minutes between cases by choice.
