# Nobody Knows The Answer: Vertical Slice Design

Version 0.3 · 2026-12-21 · Status: Josh's answers to Q1–Q17 applied; section 18 (role-based evidence identity) added

## 1. What the vertical slice must prove

The vertical slice is the smallest build where **every pillar of the game works end to end at its core**, with placeholder-quality content but final-quality interaction feel. After the slice, the team adds content (cases, cosmetics, distractions, rooms), not new systems.

A slice playtest is a success when a group of 2 to 4 friends can:

1. Join one host and spawn into the office lobby.
2. Customize a character at the wardrobe mirror.
3. Pick a case folder at the central island and pass a party vote.
4. Watch the comic-book mugshot reveals with their names and outfits.
5. Investigate using private workstations, voice, the printer and the Investigation Board.
6. Deal with at least one in-world distraction.
7. Submit an accusation, see results, and land back in the office.
8. See the case hanging on the Case Wall and start another case.

### The Rule of Three (slice-wide constraint)

Any time a player chooses between things, there are **2 or 3 options, never more**. This applies to every menu, tool list, accusation field, cosmetic category and string type in the slice. Content beyond three options is post-slice work. Since Phase 33 it covers menus and answers only: things you search through (prints on a trunk, cards on a tray, faces, files) can be more.

| Place a choice happens | Slice options |
|---|---|
| Party vote | Accept, Decline |
| Wardrobe categories | Hat, Outfit, Accessory |
| Items per wardrobe category | 3 each |
| Tools per workstation | 3 per role |
| String types | Clashes, Linked, Backs it up (plain white twine means "not sure yet") |
| Board zones | People, Evidence, Timeline |
| Accusation fields | Who, How, Why |
| Choices per accusation field | 3 (each case has 3 suspects, 3 methods, 3 motives) |
| Distractions | Printer Jam, Ringing Phone, Fire Drill (team-wide) |
| Results screen actions | Back to office (auto), Review board, Propose next case (at the island) |
| Ghost actions (late joiners) | Possess, Rattle, Flicker |

## 2. Locked decisions (carried forward)

| Category | Decision |
|---|---|
| Genre | Co-op asymmetric detective game, inspired by Keep Talking and Nobody Explodes |
| Players | 2 to 6, ideal 4. **Slice supports 2 to 4** |
| Engine | Godot 4 (4.7.2 stable) |
| Networking | One persistent host-authoritative session that moves between lobby and investigation states |
| Communication | Voice-first |
| Environment | One shared physical office. Private role workstations |
| Case solutions | Definitive answer, with optional misleading evidence (confirmed) |
| Distractions | Individual interruptions plus occasional team-wide events (confirmed) |
| Case structure | Handcrafted cases now, procedural variations later (confirmed) |
| Art | Stylized low-poly 3D office comedy, bright and readable, inspired by Dale & Dawson Stationery Supplies |
| Board | Physical corkboard with documents, thumbtacks, string and notes. Persistent through a case |
| Lobby | The office itself. Case folders on the central island. Unanimous vote to start |
| Intro | Comic-book "action mugshot" reveal per player using real name and outfit |
| After a case | Win or lose, return to the office. The case is archived on the Case Wall |

## 3. Core loop

```
OFFICE LOBBY ──pick folder──▶ PARTY VOTE ──all accept──▶ MUGSHOT REVEALS
     ▲                              │ any decline                │
     │                              ▼                            ▼
     │                         stay in lobby              CASE BRIEFING (20s)
     │                                                           │
  RESULTS ◀──accusation or timer ends── INVESTIGATION (12–15 min)
```

All six states live inside **one** networked session. Nobody disconnects between them. The office scene is never unloaded; the investigation is an overlay of state on top of it (workstations switch on, board unlocks, timer appears, wardrobe locks).

## 4. The office (one room for the slice)

One open-plan office, 20 m × 14 m (widened 2026-12-18 so four players can move freely between desks, island and board), with a small glass-walled Supervisor's office in one corner. Future rooms (Interrogation, Forensics Lab, CCTV Room, Records Archive) open off the side walls; in the slice they are locked doors with a joke line. After the slice: those four rooms are 7.5 × 6 m each, and a 14 × 10 m Break Room behind the south wall holds the lobby activities (Phase 18). Visual target: `docs/img/style_target_v2.png` (see `docs/08_Art_Style.md`). Its blinds are usually shut; they open or part for interruptions such as a ringing phone, a knock or the last minute of a case (P18-16). The Supervisor is never seen: his chair is always turned away, and he only speaks over the office intercom.

| Object | Lobby behavior | Investigation behavior |
|---|---|---|
| Central island | 6 half-height drawers of case folders by difficulty (Cases A, B, C on top, D, E, F below; Phase 32), read, propose; claim the Lead role | Drawers shut; Lead tools, accusation |
| Investigation Board (whole wall) | Free doodling with pins and string (resets) | Persistent case board |
| Free fifth desk | Sit, spin chair, "Out for lunch" placard | Same; kept for a fifth player |
| Forensic workstation | Sit, toy microscope | Forensic tools |
| Intelligence workstation | Sit, screensaver | Intelligence tools |
| Field desk | Sit, camera prop | Field tools |
| Printer | Prints a silly cover page | Prints findings, can jam |
| Telephone | Prank dial tone | Rings, sometimes carries evidence |
| Coffee machine | Make coffee, throw cup | Coffee buff, see Distractions |
| Wardrobe mirror | Customize | Locked ("No changing during work hours!") |
| Case Wall | Framed past cases | Same |
| Supervisor's office + intercom | Door is locked; knock and the intercom tells you to go away | Intercom announces distractions, paper budget, Fire Drill |

Physics props (stapler, mugs, paper balls, rubber duck, printed sheets) can be picked up and thrown in all states. Q places the held item on whatever surface you aim at (desk, island, floor); anything that ever ends up outside the room or under the floor is put back automatically. Throwing is the main "mess around" verb in the lobby.

## 5. Players and controls

First-person camera (changed from third-person after the Phase 1 playtest). Your own body is hidden from your own view but still casts a shadow; other players see your full character and where you're looking. Held items float in the lower right of your view. Workstations and the board switch to a fixed close-up. Your outfit is seen by others, in the wardrobe mirror, and in the mugshot reveal.

| Input (KB/M) | Action |
|---|---|
| WASD / Shift | Move / run |
| E | Interact (sit, pick up, use) |
| LMB | Throw held prop / place held document |
| RMB | Inspect held document (zooms it to screen) |
| Q | Drop |
| Tab | Ping (points a hand at what you're looking at; everyone sees an arrow for 3s) |
| V | Push-to-talk (if the group chooses PTT) |

Every player can carry **one** item in hand at a time. This is deliberate: it creates walking, handing things over, and traffic jams at the board.

## 6. Customization (slice)

Walk to the wardrobe mirror (in the Break Room since 2026-12-22), press E, and the camera swings to face your character. Three categories, three items each, cycled with left/right. Since Phase 28 the same screen also holds your three emotes, your vote stickers and the three things on your desk.

| Hat | Outfit | Accessory |
|---|---|---|
| Fedora | Shirt and terrible tie | Oversized glasses |
| Baseball cap | Hawaiian shirt | Office lanyard |
| No hat | Detective trench coat | Headset |

One base body (stylized, chunky) with 3 skin tones and 3 hair colors (hair shape fixed in the slice). Body types, hairstyles and more items come after the slice. Selections replicate to everyone and persist for the session (and locally between sessions).

## 7. Starting a case: island, folder, vote

1. Any player pulls out a drawer in the island (Phase 32: Cases A easy, B medium, C tricky on top; D hard, E brutal, F unsolvable below) and opens a folder (E). The folder opens in their hands and shows: case name, difficulty (1 to 6 stars), the drawer and its rules, estimated time, number of suspects (always 3 in the slice), case type, and one special condition.
2. Press E again to **Propose**. A big rubber-stamp "PROPOSED" lands on the folder, the folder floats above the island, and every player gets a vote prompt.
3. Each player votes **Accept** or **Decline** from anywhere in the office. Not voting = waiting. Since Phase 28 the proposed folder floats in view and every vote slaps that player's own sticker on it: always a green tick or a red cross, with their own words.
4. Unanimous Accept starts the case. Any Decline cancels it with a sad trombone. A proposal times out after 30 seconds.

Locked folders (cases 4 and 5) show a padlock and the reputation needed. For playtests there is a dev toggle to unlock all.

## 8. Mugshot reveals

Comic-book transition: the screen shatters into panels with halftone dots and action lines.

- **Per player, 2.5 seconds.** A dedicated reveal stage (a small off-screen set) renders that player's actual character with their outfit.
- Text: `PLAYER 2` / player name in big block letters, prefixed with a random rank (Detective, Inspector, Agent) / a tagline from the role's pool.
- One of **three** reveal animations at random: adjust hat with a smirk, trip into frame, heroic pose with wind. 
- After all players: a group panel. "THE NOBODY AGENCY HAS BEEN ASSIGNED A CASE."
- Skip: once every client has finished playing the sequence once in the session, a hold-to-skip prompt appears for later cases.

Role is assigned **before** the reveals so the tagline fits ("The Printer Whisperer" for Forensics, etc.).

## 9. Roles

Four roles in the slice. Each role owns one workstation with exactly three tools. Each role sees private information nobody else can see on screen.

| Role | Station | Tool 1 | Tool 2 | Tool 3 |
|---|---|---|---|---|
| Lead Investigator | Case island | Suspect Files (statements and alibis) | Theory Cards (write, set status) | The answer on the Supervisor's window (P34-01, not on the computer) |
| Forensics Specialist | Lab bench | Print Compare (match a lifted print to 3 suspect print cards) | Evidence Exam (inspect item photos for details) | Lab Request (send a sample, result prints in 45s) |
| Intelligence Analyst | Computer | Phone and Email Logs | Bank and Purchase Records | Camera and Keycard Logs |
| Field Investigator | Field desk | Witness Statements | Scene Photos | Location Map |

**Fewer than 4 players.** Roles combine so every station is still covered:

| Players | Assignment |
|---|---|
| 2 | P1: Lead. P2: Forensic + Intelligence + Field |
| 3 | P1: Lead. P2: Forensic + Intelligence. P3: Field |
| 4 | One role each |
| 5–6 (post-slice) | Add Records Clerk (filing cabinets) and Phone Desk roles |

**Claiming roles (in the lobby).** Before or during the vote, players claim a role by sitting at its desk and pressing E ("Claim"); the Lead claims at the central island. A name tag appears on the desk for everyone.

- Ties (two players want the same desk) and unclaimed roles are resolved randomly by the host when the case starts.
- During the briefing there is a **15-second switch window**: two players who both press the swap button while looking at each other trade roles.
- With 2 or 3 players, claiming one half of a combined pair (for example Forensics) claims the whole pair.
- The Lead only leads (P33-01): they hold the manual, so they never hold evidence too. If the Lead leaves for good, whoever takes over passes their evidence roles to a teammate, as long as there is one.

### Private information, the core tension

Each case's evidence is split across roles so that **no single role can solve it**. Each case is designed with at least 3 "handoffs" where one role's information only makes sense with another's (for example, Intelligence sees a keycard swipe at 21:14 under badge #0417; only Lead's suspect files say who owns badge #0417).

Raw documents never leave the screen. Information moves in two ways:

1. **Voice.** Read it aloud, describe it, argue about it.
2. **Printing a Finding.** From any tool, a player can print the item they're viewing. It comes out of the shared printer as a physical sheet with a photo or excerpt. Anyone can pick it up and pin it.

**Paper Budget:** each role has **4 sheets** per case (shown as a little stack icon). This stops "print everything" and makes the team decide what deserves to go on the board. Supervisor intercom line when you run out: "Paper doesn't grow on trees. Well. It does. But not OUR trees."

Case briefing items (victim photo, 3 suspect mugshots, crime scene location card) are pre-printed and start on the island for free, so the board never starts empty.

## 10. The Investigation Board

The board is the signature mechanic and the place the whole team physically gathers.

### Physical workflow

1. Carry a sheet to the board. Press E: the camera moves to a board close-up and your sheet hovers under your cursor.
2. Click to place, and a thumbtack is pushed in automatically with a satisfying "thunk". (Fetching tacks separately was cut for the slice to keep the pace up; the tack jar stays as a prop.)
3. Click and drag from one pinned item's tack to another item to run string. On release, plain white twine goes up at once; three balls of twine then offer a meaning (red, blue, green), or click away to leave it white. (Dragging the paper itself moves it.)
4. Press N on a string or item to attach a sticky note (short typed text, max 60 chars).
5. Drag pinned items to rearrange. Right-click to unpin (the item drops into your hands).

Multiple players can work on the board at the same time. Each player's cursor is visible as a little hand in their character's color.

### Zones

Six sections, marked with paper cards and tape (P27-01, section 18.4): **Suspects**, **Evidence** and **Timeline** along the top, **Locations**, **Motive** and **Theories** below. The Timeline has a printed time ruler along the bottom that spans each case's time window (set per case in the case data). Sections are a guide only; anything can go anywhere. Items pinned in the Timeline zone snap their bottom edge to the ruler if they carry a timestamp.

### Pieces, not pages (P29-13)

Pinning a sheet turns it into one object that carries the point by itself: a mug shot, an evidence baggie, a fingerprint card, a polaroid, a torn newspaper article, a till slip, a map with a red X, a speech bubble with somebody's words, or the Lead's pink theory note. Each has a few big words (20 characters at most) and one short fact (26 at most). R still opens the full page. The target is Keep Talking and Nobody Explodes: you can say what you see in one breath.

Nothing else goes on the cork: no badges, no stamps, no name tapes. The tack or sticky is in the colour of whoever put it there, and pointing at a thing shows its title and their name.

### Twine (white, plus 3 colours)

| Twine | Meaning |
|---|---|
| White | Not sure yet (every new string starts here) |
| Red, pulled tight | Clashes: "these can't both be true" |
| Blue | Linked: "these are connected somehow" |
| Green | Backs it up |

Twine runs behind the pieces, so it never crosses anybody's words, and is tied round the tack at each end.

### Contradictions

The board never tells anyone that two things don't fit (the "?!" was removed 2026-12-22, Josh). The team says so with red twine. Each case still lists its **contradiction pairs** and **key links** in the case data (host-only): pairs are for writing and checking cases, and key links are scored at the end. Red herrings are written so that some honest suspects also contradict something (for example, someone lying about an affair, not the crime).

### Theory cards

The Lead Investigator writes theory cards at the island (tool 2): a title (pick a suspect + a free-text line). The card prints for free and gets pinned like anything else. Strings into the theory card count as supporting or contradicting it. It has no status: the twine tied to it shows how it is doing.

### Persistence

The board persists for the whole case and is saved as a snapshot at the end. On a win, the snapshot is shown as the "completed case display" on the results screen and a thumbnail of it goes into the frame on the Case Wall.

## 11. Accusation and scoring

The Lead Investigator tapes the answer to the side window of the Supervisor's office (P34-01), one paper per question, facing in. Each has 3 choices from the case data:

- **Who** did it (3 suspects)
- **How** (3 methods)
- **Why** (3 motives)

The game shuffles the order of the choices in each field every session (case data always lists the correct method first, so display order must never come from the file). The first two papers can be changed. The third hands everything in: the Lead must hold it for 3 seconds while the other players see a "FINAL ANSWER?" banner and can shout objections. **One submission per case.**

| Result | Condition |
|---|---|
| Case Solved | Who, How **and** Why are all correct |
| Case Failed | Any of the three is wrong, or the timer runs out |

All three are required so a team can't guess a culprit and win. With 3 × 3 × 3 options a blind guess wins 1 time in 27. With one submission and a ticking clock, the final minute should feel high-stakes.

Score (0 to 100):

| Component | Points |
|---|---|
| Case Solved (all three correct) | 60 |
| Key connections on the board (each case lists 3 "key links", 5 each) | up to 15 |
| Rightly hung under NOT TRUE on the board (5 each, a wrong one takes 5 back; P27-03, section 18.5) | up to 10 |
| Time remaining (proportional) | up to 10 |
| Prints left over (1 each) | up to 5 |

A failed case scores only the board, time and paper components, and the results screen shows which of Who / How / Why were right so the team learns something. Reputation earned = score ÷ 10, rounded down. Failure still earns reputation, so failure is never wasted. A **Gold Badge** frame on the Case Wall goes to solves scoring 90+.

## 12. Distractions (slice set)

A distraction director fires one individual distraction roughly every 90 seconds (randomized 60 to 120s, never two on the same player within 60s), plus one team-wide event per case at about the 60% mark.

| Distraction | Scope | What happens | Fix |
|---|---|---|---|
| Printer Jam | Individual (whoever printed last) | Printer flashes red, no prints come out | Walk over, open the panel, mash E for 3s (a second player halves the time) |
| Ringing Phone | Individual (the Supervisor names a player over the intercom) | Desk phone rings loudly and the ring muffles voice for players nearby | Answer it. 1 in 3 calls is a tip-off with a real clue that only the answerer hears. Others are wrong numbers and pizza orders |
| Fire Drill | Team-wide | Alarm, sprinklers mist the room, everyone must walk to the assembly point by the door within 20s | Workstations lock for 25s total. Players who don't make it lose 1 sheet of paper |

**Coffee:** making coffee at the machine (5s) gives that player "Caffeinated" for 3 minutes: their Printer Jam fixes are instant and they move 10% faster. Coffee spills arrived with Phase 19.

**Since Phase 19** the director watches how the team is doing instead of using fixed times, the Supervisor has one of four moods per case, and there are more interruptions (computer crash, power cut, parcel, coffee spill, scattered sheets, a cat and mouse chase over the desks, status updates and forms). See Phase 19 in `03_Development_Phases.md`.

## 13. Results and return

1. After an accusation (P34-02): fade to black, a lamp flickers on over the Supervisor's desk, and his hand stamps the three papers SOLVED (green) or FAILED (red). Then the team photo with the titles. After a timeout it goes straight to the photo. The newspaper comes next (win: "INTERNS CRACK CASE", fail: "INTERNS BAFFLED, AGAIN").
2. The paper, two pages: correct solution, what you picked and the score; then who found and pinned each half of the 3 key links, and what wasn't true (P27-05).
3. After 10 seconds (or when everyone presses Continue), the overlay fades and players are back in the office, still standing where they were.
4. The case folder flies onto the **Case Wall** as a frame: case number, title, SOLVED or FAILED stamp, team names, score, and the board thumbnail.
5. The board clears with a comedic animation (the janitor sweeps it, or everything falls off). Players can propose the next case right away.

## 13a. Late joiners: office ghosts

Someone who joins while a case is running spawns as a translucent **ghost** in the office until the team returns to the lobby, then becomes a normal player.

- Ghosts **hear** proximity voice but can't speak, can't use workstations, and never receive any evidence data.
- Ghosts can't touch evidence sheets or the board.
- Ghosts have 3 actions, which make them a fun extra distraction:

| Ghost action | Effect | Cooldown |
|---|---|---|
| Possess | Take over a throwable prop (mug, stapler, duck) and float or toss it | 10 s |
| Rattle | Shake a piece of furniture with a spooky sound | 15 s |
| Flicker | Flicker the lamp over one desk for 3 s | 30 s |

## 14. Networking (slice scope)

- **Topology:** one host, up to 3 clients. Host is authoritative for everything except local camera.
- **Transport:** Godot `ENetMultiplayerPeer` for the slice (direct IP or LAN). Steam lobbies through GodotSteam's `SteamMultiplayerPeer` are Phase 23 (at the very end, after the research phases, playtest and polish) so the slice is not blocked on Steamworks.
- **Session state machine** on the host: `LOBBY → VOTE → REVEAL → BRIEFING → INVESTIGATION → RESULTS → LOBBY`, replicated as a single synced enum.
- **Private evidence:** the host loads the full case and sends each client **only** the documents for their role(s), using RPCs targeted at that peer ID. Clients never receive the solution, other roles' documents, or fact tags. Contradiction checks run on the host.
- **Replicated:** player transforms and animation state (MultiplayerSynchronizer, 20 Hz), held items, board items and strings (host-owned list, delta RPCs), printer queue, distraction states, timer (host time, clients interpolate).
- **Voice:** in-game **proximity voice** (confirmed). Voice is captured with `AudioEffectCapture`, Opus-encoded, sent unreliably to the host which relays it, and played on an `AudioStreamPlayer3D` on the speaker's head. Full volume within 4 m, fading to silent at 18 m, so the whole office can still hear a shout. The ringing phone and fire alarm duck nearby voices. A Steam voice backend replaces the transport in Phase 23. Until in-game voice works (Phase 2), playtests use Discord.
- **Ghosts:** see section 13a.

## 15. Art direction summary

Stylized, low-poly, bright office comedy. Chunky characters with simple geometric shapes, oversized heads and hands, dot eyes and expressive eyebrows, flat or two-tone colors with no realistic texturing, soft daylight lighting and slightly squashy animation. Think "corporate catalog clip-art brought to life", not film noir. The game should look like its own thing; the reference is for mood and fidelity, not for copying characters, logos or specific designs. Full rules in `02_Dev_Pipeline_Prep.md`.

## 16. Out of scope for the slice

More than one office room, office upgrades, 5–6 player roles, body type and hairstyle variety, filing cabinets as a mechanic, whiteboard, coffee spills, power outage and the other 6 distractions, procedural case variations, Steam integration, controller support, localization, save/progression beyond the local Case Wall.

## 17. Beyond the slice: player research (2026-12-20)

Josh's Steam review research on Scam Line and Dale & Dawson Stationery Supplies set the rules for everything built after the side rooms. Full write-up: `05_Player_Research_Steam_Reviews.md`; tasks: Phases 14 to 21 in `03_Development_Phases.md`, before the external playtest, final polish and Steam.

The short version: solving the case together is the gameplay, and the office is fun enough that nobody minds being there. The corkboard, asymmetric evidence and physical office interaction are the three defining mechanics. Nobody sits idle, no task is busywork, voice is preferred but never required, the board records and never solves, the office is never a waiting room, and friend groups come first.

## 18. The identity of Nobody Knows: role-based evidence (2026-12-21)

Added 2026-12-21 from Josh's role-based evidence design. This section is the game's identity statement. Everything after the slice is judged against it. Tasks: Phases 24 to 27 and content phase C11 in `03_Development_Phases.md`.

> **Four players, four departments, four incomplete versions of the truth, and one enormous corkboard that brings everything together.**

**The fundamental principle:** every player is responsible for physically discovering, processing, validating and submitting a different kind of evidence. Nobody receives a document, reads it aloud and is finished. Each player works their station, operates equipment, makes decisions, and produces a **physical evidence item** that is carried to the board. The Investigation Board is the **only** place where the complete picture of the case exists.

- Forensics knows whose fingerprints were found.
- Intelligence knows who paid whom.
- Field knows who was seen at the scene.
- The Lead knows how the evidence fits together.

Nobody knows the whole story until the team talks and physically connects the evidence.

### 18.1 The four departments

| Role (display name) | Department | Gameplay identity | Signature interaction | Primary output |
|---|---|---|---|---|
| Lead Investigator | Central Investigation Office | Strategic deduction and organisation | Physical corkboard manipulation, theory cards, timeline | Theories, timelines, contradiction reports, the final accusation |
| Forensics Specialist | Forensics Laboratory | Hands-on lab work | UV examination and fingerprint matching | Bagged physical evidence and lab reports |
| Intelligence Analyst | Intelligence & Records | Digital detective work | Database searches and CCTV review | Printed digital records and timestamped stills |
| Field Investigator | Field Operations | Interviews and environmental investigation | Witness interviews | Signed statements and location reports |

Role ids in code stay `lead`, `forensic`, `intel`, `field`; only display names change ("Forensic Analyst" becomes "Forensics Specialist"). The Lead organises the investigation but **cannot access all the information** from their own desk. The Lead is not primarily collecting; they are interpreting.

What exists today and what this section adds:

| Department | Already built (slice + Phases 3.5 to 15) | Added by this section |
|---|---|---|
| Forensics | Print Compare, Lift the Print, Evidence Exam hotspots, lab test choice, Forensics Lab (microscope, UV sweep, reagents, match monitor) | Sealed evidence bags arrive at the lab; the item is placed on the exam table and **rotated** under UV; forensic camera photo; database compare with a confidence %; package into a labelled bag; weapon examination against lookalikes (C11); ballistics, footwear, fabric and toolmark comparisons; inconclusive results |
| Intelligence | Logs and records viewers, cross-reference MATCH cards, follow the money, phone trace, CCTV Room scrub and locker | Financial database search and business registry hop; GPS and building access history; email and message recovery; CCTV stills printed with a timestamp; employee records and social connections |
| Field | Witness statements, scene photos, location map, alibi travel check | **Witness interview room** with an approach choice; point-and-click location inspection; witness identification against suspect profiles; signed statements with a verification status; neighbourhood and vehicle reports |
| Lead | Suspect Files, theory cards with stamps, accusation, warrant request, Interrogation Room, WHO / HOW / WHY slots | Six board sections, timeline arrangement, contradiction cards (red X), relationship and opportunity cards, contradiction reports printed from the board |

**Who runs interviews.** In the new identity, interviews are Field's signature. The Interrogation Room (Phase 10, built for the Lead) becomes the **Field Investigator's** room for suspect and witness interviews, and the Lead moves to the observation side of the one-way glass, where they already get the tells. This keeps the Lead interpreting instead of collecting. Josh confirmed this on 2026-12-21 (Q22, answer A); built in Phase 26, with witnesses on the phone at the Field desk.

### 18.2 The evidence chain (one loop for every role)

Every piece of evidence, whatever department it comes from, goes through the same chain:

| Step | What the player does | Example (fingerprint on a mug) |
|---|---|---|
| 1. Receive | A lead, sealed evidence bag or assignment arrives at the station | A sealed bag with the victim's coffee mug lands in the lab tray |
| 2. Discover | Operate equipment to find something | Place the mug on the exam table, switch on the UV lamp, rotate it until a print glows |
| 3. Capture | Turn the discovery into an item in your station inventory | Photograph the print with the forensic camera |
| 4. Process / validate | Compare, search, cross-check; the result can be **inconclusive** | Upload to the print database, compare against 3 profiles: MATCH: DANIEL BROOKS, 94%, VERIFIED |
| 5. Package | Print the report, bag or file it, and attach an **evidence label** | Report + photo go into a clear evidence bag, label printer stamps EVIDENCE #014 |
| 6. Carry | Walk it to the board (one item in hand) | |
| 7. Pin | Auto-tack through the label | |
| 8. Connect | String it to suspects, places, the timeline, theories | Brooks, the victim's office, the mug, the timeline |
| 9. Judge | Note and mark it (Verified / Doubtful / Disproven) | Verified |

Steps 1 to 5 happen at the department's station or side room; steps 6 to 9 at the board, where the whole team can see them. Steps 8 and 9 already exist (Phases 4 and 15).

**Inconclusive results.** Not every analysis gives an answer: a smudged print, a contaminated DNA sample, damaged weapon markings, no database match, a witness who didn't see clearly. An inconclusive result still prints (marked INCONCLUSIVE) and opens a follow-up lead: request more evidence from another department, or re-run the test with a better sample. Inconclusive results are written into case data, never random, so the team is never punished by dice.

**Evidence ownership.** Every item carries its origin on its label, and the label is what everyone reads on the board:

```
EVIDENCE #014        Fingerprint Analysis
Discovered by: Forensics          Processed by: Ghosty
Source: Coffee mug (victim's office)
Result: Daniel Brooks · 94%        Status: Verified
```

Evidence numbers count up per case in the order items are first packaged, so "#014" is a handle the team can say out loud.

*As built in Phase 24:* labels carry the number, type, department, who packed it and one state. The computer never fills in what an item means, and there is no confidence percentage before Phase 25. Marks (step 9) were taken off the board in P29-13. See `03_Development_Phases.md`, Phase 24.

### 18.3 The physical evidence inventory

Each output type has its own look, so players can tell what something is from across the room. These are the item **types** any department can produce.

| Physical item | Appearance | Used for | Made by |
|---|---|---|---|
| Evidence photograph | Printed photo with white border | Visual evidence | Forensics, Field |
| Evidence bag | Clear ziplock bag with a red-striped label | Physical samples and objects | Forensics |
| Fingerprint card | White card, black print, ruler marks | Identity matching | Forensics |
| Lab report (DNA, blood, fibre, ballistics, toolmark, footwear) | Printed lab sheet with a coloured header bar per test | Biological and physical analysis | Forensics |
| Witness statement | Lined page with a signature | Testimony | Field |
| Interview transcript | Stapled 2-page printout | Suspect questioning | Field |
| CCTV still | Grey photo with a burned-in timestamp | Surveillance | Intelligence |
| Financial report | Green-bar spreadsheet printout | Money trails | Intelligence |
| Phone record | Dot-matrix call log | Communications | Intelligence |
| Location map | Folded paper map with a pin hole | Geography | Field |
| Timeline sheet | Printed strip with a time ruler | Event reconstruction | Lead, Intelligence (MATCH cards) |
| Suspect profile | Mugshot card with details | Suspect identification | Lead (briefing) |
| Handwritten note | Yellow sticky note | Player theories | Anyone |
| Theory card | Coloured index card | Proposed explanations | Lead |
| Contradiction marker | Red X card | Conflicting information | Lead |

### 18.4 The board: six sections

_Built in Phase 27 (P27-01)._ The corkboard has six labelled sections. Sections are **guides, not choices**: anything can be pinned anywhere, so the Rule of Three is unaffected.

| Section | Purpose |
|---|---|
| SUSPECTS | People potentially connected to the incident |
| EVIDENCE | All collected physical and digital evidence |
| LOCATIONS | Maps, buildings, scenes, relevant places |
| TIMELINE | Chronological reconstruction (keeps the time ruler and snapping) |
| MOTIVE | Financial, personal, professional or other motivations |
| THEORIES | Theory cards, contradiction cards, the WHO / HOW / WHY patches and the NOT TRUE patch (18.5) |

**Theory cards** are the Lead's unique tool: the Lead writes and pins them and stamps them **Open / Supported / Disproven** (built in Phase 4). Anyone can string evidence into a theory to support or contradict it, so deduction is collaborative rather than the Lead giving orders.

### 18.5 Evidence quality (Rule of Three safe)

_Re-planned and built in Phase 27 (P27-02, P27-03), without marks or stamps: Josh took those off the board on 2026-12-22 (P29-13)._

**Every clue says WHO, HOW or WHY** (P33-19) and hangs under that word only: one place each in drawers A and B, two in C and D, three in E and F. The board never says a clue is right.

**One place on the board says it all.** Next to WHO, HOW and WHY there is a fourth patch: **NOT TRUE**. Drag a statement there and the team is saying "we don't believe this". It goes grey, so everybody in the room sees it. Three things fit (Rule of Three); a fourth hangs just above the patch until one comes out. Taking something out again takes the call back.

Pointing at a thing shows one short line about how good it is. Nobody picks it; it follows from what the team did:

| The line says | When |
|---|---|
| **NOT TRUE, WE THINK** | It hangs in the NOT TRUE patch |
| **CLASHES WITH #4** | Red twine runs to it |
| **BACKED UP BY #7** | Green twine runs to it |
| what its label says (LAB TESTED, MATCH, NOT CHECKED, INCONCLUSIVE, ...) | None of those |

**Scoring rewards judgement, not volume.** At the end the host holds the NOT TRUE patch against the case file (`reliability`, host only): 5 points for each thing that really wasn't true, up to 10, and a wrong one takes 5 of those back. Things that are half true count neither way. There is no live hint: the board never tells you whether you're right. The results paper does, with what really happened in one line each.

| Component (post-slice score) | Points |
|---|---|
| Case solved (Who + How + Why) | 60 |
| Key links on the board | up to 15 |
| **NOT TRUE calls** (5 each, minus 5 for each wrong one) | up to 10 |
| Time remaining | up to 10 |
| Prints left over | up to 5 |

### 18.6 Cross-department chains

Some evidence can only be finished by two departments. The first department's result becomes the second department's input (a lead or a request slip), and the finished item names both.

| Investigation | First | Second | Final result |
|---|---|---|---|
| Identify a suspect | Forensics | Intelligence | Fingerprint matched to employee records |
| Verify an alibi | Field | Intelligence | Witness statement contradicted by CCTV |
| Establish motive | Intelligence | Field | Financial records connected to witness testimony |
| Identify a weapon | Forensics | Intelligence | Weapon examination connected to purchase records |
| Reconstruct an incident | Field | Intelligence | Witness account connected to phone and CCTV timestamps |
| Identify an accomplice | Forensics | Field | Physical evidence connected to a witness identification |

Every case has at least **3 chains**, and each department starts at least one. The accomplice chain is the "whole team cheers" moment: Forensics finds an unknown print, Intelligence finds that person messaging the suspect, Field gets a witness to identify them, and the Lead connects all three. (The accusation stays Who + How + Why; an accomplice is part of the How or Why, or a bonus line on the results screen, never a fourth required field.)

### 18.7 Investigation leads keep everyone busy

Completing a task generates follow-up leads from the discovery (built as the lead system in Phase 14). After this section, leads come from results, not only from untried tools:

- Forensics identifies a print: *Identify the owner · Compare against employee records · Find who owns the object.*
- Intelligence finds a phone number: *Identify the owner · Review its messages · Compare call times with the timeline.*

Leads appear at the player's station; they pick which one to follow. Still max 3 open, still never filler.

### 18.8 The rhythm of a 15-minute case

| Time | Forensics | Intelligence | Field | Lead |
|---|---|---|---|---|
| 0 to 3 min | Examine physical evidence | Review communications | Interview first witness | Review case file, pin suspects |
| 3 to 6 min | Find and capture a print | Search financial records | Inspect the scene | Build suspect profiles |
| 6 to 9 min | Match the print | Find CCTV footage | Interview second witness | Build timeline and theories |
| 9 to 12 min | Analyse more evidence, weapon exam | Verify money connections | Chase witness contradictions | Connect evidence, set motive |
| 12 to 15 min | Submit final report | Submit final report | Submit final report | Make the accusation |

Timing varies per case; what matters is that every player has meaningful work all the way through. Phase 14's telemetry measures it.

### 18.9 Field interviews: the approach choice

Field interviews start with an approach, 3 options (it reuses the Interrogation Room's stance system):

| Approach | Effect |
|---|---|
| Friendly | Witness cooperates but may hold something back |
| Professional | Balanced |
| Aggressive | Can expose inconsistencies but makes the witness defensive (fewer answers) |

Interviews give a **limited number of questions** (3 rounds, 1 of 3 questions each), so you can't click everything. Field can mark any statement **Needs verification**, which becomes a Doubtful mark and a lead for another department.

### 18.10 Physical handling comedy

Handling evidence is part of the fun, and mishaps come from the players, not the game:

- Dropping a bag, or two players grabbing the same report.
- Pinning two sheets together with one tack (they move as one until split).
- Pulling a string off by grabbing the wrong tack.
- Pinning a report in the wrong section.
- Printers jamming (built) and optional office chaos (Director, Phase 19).

The game **never randomly destroys or hides important evidence**. Anything dropped stays where it fell or is rescued to a desk; anything mis-pinned can be moved; undo covers your own last board action (Phase 15).

### 18.11 Murder weapons and lookalikes (after launch, C11)

Murder cases get a library of 30 physical weapon pieces in lookalike families (3 to 5 items each of similar shape, colour and description: a revolver next to a starter pistol and a hot glue gun; a baseball bat next to a rolling pin). A murder case shows 3 lookalikes from one family (Rule of Three), Forensics examines them for the tell that matters, and Intelligence ties the right one to a purchase record. Full list in `03_Development_Phases.md`, C11.

## 19. The Lead's manual (Phase 33, step 1 built)

Approved by Josh 2026-12-23. The Lead gets a manual and guides the other roles through their mini games, in the spirit of Keep Talking and Nobody Explodes. Each mini game comes in three levels, each case deals a random set that fits its drawer, and every object on the board is labelled WHO, HOW or WHY. It changes three things above: the Rule of Three covers menus and answers but not things you search through (section 1, done), the Lead no longer shares a player with Field in teams of 2 and 3 (section 9, done), and harder cases need more clues per slot (section 10, step 3). The full list is in [`09_Role_Mini_Games.md`](09_Role_Mini_Games.md).
