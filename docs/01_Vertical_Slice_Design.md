# Nobody Knows The Answer: Vertical Slice Design

Version 0.2 · 2026-12-18 · Status: Josh's answers to Q1–Q17 applied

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

Any time a player chooses between things, there are **2 or 3 options, never more**. This applies to every menu, tool list, accusation field, cosmetic category and string type in the slice. Content beyond three options is post-slice work.

| Place a choice happens | Slice options |
|---|---|
| Party vote | Accept, Decline |
| Wardrobe categories | Hat, Outfit, Accessory |
| Items per wardrobe category | 3 each |
| Tools per workstation | 3 per role |
| String types | Supports, Contradicts, Linked |
| Theory card status | Open, Supported, Disproven |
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

One open-plan office, 20 m × 14 m (widened 2026-12-18 so four players can move freely between desks, island and board), with a small glass-walled Supervisor's office in one corner. Future rooms (Interrogation, Forensics Lab, CCTV Room, Records Archive) open off the side walls; in the slice they are locked doors with a joke line. Visual target: `docs/img/concept_art_v1.png` (see `docs/04_Art_Remodel_List.md`). Its blinds are always closed. The Supervisor is never seen; he only speaks over the office intercom.

| Object | Lobby behavior | Investigation behavior |
|---|---|---|
| Central island | 5 case folders, pick up and read, propose | Open case folder shows briefing summary |
| Investigation Board (whole wall) | Free doodling with pins and string (resets) | Persistent case board |
| Lead Investigator desk | Sit, spin chair | Case desk tools, accusation |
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

Walk to the wardrobe mirror, press E, and the camera swings to face your character. Three categories, three items each, cycled with left/right.

| Hat | Outfit | Accessory |
|---|---|---|
| Fedora | Shirt and terrible tie | Oversized glasses |
| Baseball cap | Hawaiian shirt | Office lanyard |
| No hat | Detective trench coat | Headset |

One base body (stylized, chunky) with 3 skin tones and 3 hair colors (hair shape fixed in the slice). Body types, hairstyles and more items come after the slice. Selections replicate to everyone and persist for the session (and locally between sessions).

## 7. Starting a case: island, folder, vote

1. Any player picks up a folder from the island (E). The folder opens in their hands and shows: case name, difficulty (1 to 3 stars), estimated time, number of suspects (always 3 in the slice), case type, and one special condition.
2. Press E again to **Propose**. A big rubber-stamp "PROPOSED" lands on the folder, the folder floats above the island, and every player gets a vote prompt.
3. Each player votes **Accept** or **Decline** from anywhere in the office. Not voting = waiting.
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
| Lead Investigator | Case desk | Suspect Files (statements and alibis) | Theory Cards (write, set status) | Accusation Form |
| Forensic Analyst | Lab bench | Print Compare (match a lifted print to 3 suspect print cards) | Evidence Exam (inspect item photos for details) | Lab Request (send a sample, result prints in 45s) |
| Intelligence Analyst | Computer | Phone and Email Logs | Bank and Purchase Records | Camera and Keycard Logs |
| Field Investigator | Field desk | Witness Statements | Scene Photos | Location Map |

**Fewer than 4 players.** Roles combine so every station is still covered:

| Players | Assignment |
|---|---|
| 2 | P1: Lead + Field. P2: Forensic + Intelligence |
| 3 | P1: Lead + Field. P2: Forensic. P3: Intelligence |
| 4 | One role each |
| 5–6 (post-slice) | Add Records Clerk (filing cabinets) and Phone Desk roles |

**Claiming roles (in the lobby).** Before or during the vote, players claim a role by sitting at its desk and pressing E ("Claim"). A name tag appears on the desk for everyone.

- Ties (two players want the same desk) and unclaimed roles are resolved randomly by the host when the case starts.
- During the briefing there is a **15-second switch window**: two players who both press the swap button while looking at each other trade roles.
- With 2 or 3 players, claiming either half of a combined pair (for example the Lead desk) claims the whole pair (Lead + Field).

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
3. Click and drag from one pinned item's tack to another item to run string. On release, a 3-option pick chooses the string type. (Dragging the paper itself moves it.)
4. Press N on a string or item to attach a sticky note (short typed text, max 60 chars).
5. Drag pinned items to rearrange. Right-click to unpin (the item drops into your hands).

Multiple players can work on the board at the same time. Each player's cursor is visible as a little hand in their character's color.

### Zones

The board is painted into three soft zones: **People** (left), **Evidence** (middle), **Timeline** (right, with a printed time ruler along the bottom that spans each case's time window (set per case in the case data)). Zones are a guide only; anything can go anywhere. Items pinned in the Timeline zone snap their bottom edge to the ruler if they carry a timestamp.

### String types (3)

| String | Color | Meaning |
|---|---|---|
| Supports | Red | "This backs that up" |
| Contradicts | Blue, zig-zag | "These can't both be true" |
| Linked | White | "These are connected somehow" |

### Contradiction detection

Each case lists its **contradiction pairs** in the case data (host-only). When any string connects two items that form a pair, the string's tacks pop and glow yellow with a "?!" badge for everyone.

**Difficulty gating:** indicators are **on** for 1-star and 2-star cases and **off** for 3-star cases. Harder cases expect the team to spot inconsistencies themselves.

The game never says who is lying. It only says "these two things don't fit". Red herrings are written so that some honest suspects also produce contradictions (for example, someone lying about an affair, not the crime).

### Theory cards

The Lead Investigator writes theory cards at their desk (tool 2): a title (pick a suspect + a free-text line). The card prints for free and gets pinned like anything else. Strings into the theory card count as supporting or contradicting it. The Lead sets its status with a rubber stamp: **Open**, **Supported**, **Disproven**.

### Persistence

The board persists for the whole case and is saved as a snapshot at the end. On a win, the snapshot is shown as the "completed case display" on the results screen and a thumbnail of it goes into the frame on the Case Wall.

## 11. Accusation and scoring

The Lead Investigator submits at the Lead desk (tool 3). The form has three fields, each with 3 choices from the case data:

- **Who** did it (3 suspects)
- **How** (3 methods)
- **Why** (3 motives)

The game shuffles the order of the choices in each field every session (case data always lists the correct method first, so display order must never come from the file). Before submitting, the Lead must hold E for 3 seconds while the other players see a "FINAL ANSWER?" banner and can shout objections. **One submission per case.**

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
| Time remaining (proportional) | up to 15 |
| Prints left over (2 each, max 10) | up to 10 |

A failed case scores only the board and time components, and the results screen shows which of Who / How / Why were right so the team learns something. Reputation earned = score ÷ 10, rounded down. Failure still earns reputation, so failure is never wasted. A **Gold Badge** frame on the Case Wall goes to solves scoring 90+.

## 12. Distractions (slice set)

A distraction director fires one individual distraction roughly every 90 seconds (randomized 60 to 120s, never two on the same player within 60s), plus one team-wide event per case at about the 60% mark.

| Distraction | Scope | What happens | Fix |
|---|---|---|---|
| Printer Jam | Individual (whoever printed last) | Printer flashes red, no prints come out | Walk over, open the panel, mash E for 3s (a second player halves the time) |
| Ringing Phone | Individual (the Supervisor names a player over the intercom) | Desk phone rings loudly and the ring muffles voice for players nearby | Answer it. 1 in 3 calls is a tip-off with a real clue that only the answerer hears. Others are wrong numbers and pizza orders |
| Fire Drill | Team-wide | Alarm, sprinklers mist the room, everyone must walk to the assembly point by the door within 20s | Workstations lock for 25s total. Players who don't make it lose 1 sheet of paper |

**Coffee:** making coffee at the machine (5s) gives that player "Caffeinated" for 3 minutes: their Printer Jam fixes are instant and they move 10% faster. Coffee spills are a post-slice distraction.

## 13. Results and return

1. Accusation or timeout: a newspaper headline spins onto the screen (win: "INTERNS CRACK CASE", fail: "INTERNS BAFFLED, AGAIN").
2. Results panel: correct solution, what you picked, score breakdown, the 3 key links (found or missed), reputation earned.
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
