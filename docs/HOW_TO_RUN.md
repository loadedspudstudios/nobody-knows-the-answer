# How to run (Phase 1 office sandbox)

Godot: 4.7.2 standard (`C:\Users\joshu\OneDrive\Desktop\Game Dev\Godot_v4.7.2-stable_win64.exe`).

## Play with yourself (4 windows on one PC)
1. Open the project in Godot (Import → pick `project.godot`).
2. Debug → Customize Run Instances… → Enable multiple instances, set **4**.
3. Launch arguments per instance:
   - Instance 1: `-- --host --name=Josh`
   - Instances 2–4: `-- --join=127.0.0.1 --name=Bob` (Carla, Dee…)
4. Press F5. Every window drops straight into the office.

Or just press F5 with one instance and use the menu: **Host an office**, then run more copies and **Join an office**.

## Play with friends
- Host: click **Host an office**. Friends need your IP address and UDP port **24680** open/forwarded (Steam lobbies replace this in Phase 6).
- Friends: type the host's IP, click **Join an office**.
- Voice: in-game proximity voice. Teammates are at full volume within 4 m and silent past 18 m. Pick your microphone and test it under Esc > Settings > Voice (or Settings on the main menu). M mutes. Voice uses the TwoVoIP addon (Opus, MIT) in `addons/twovoip`; only the Windows and Linux x64 libraries are included.
- No microphone: Enter to type to everyone, or hold C for a quick call (need help here, found something, check the board).
- One friend too loud: Esc, then drag their slider or press Mute. The game remembers it. "I can't hear them" tells that player to check their mic.

## Being yourself
The mirror in the Break Room has six sections: Clothes, You, Comic intro, **Emotes** (three for the wheel on B), **Stickers** (what your yes and your no say on the folder) and **Desk** (three things that stand on whichever desk you claim). Press E on your nameplate to call your things back when somebody has walked off with them.

## When the connection drops
- **You dropped:** click **Rejoin the office** on the menu within 3 minutes. Your role, evidence, leads and the board come back, and whatever you carried is on your desk. A dead line can take 10 to 15 s to be noticed.
- **A teammate dropped (host):** press **P** to stop the case clock for up to 2 minutes, once per case. After 3 minutes, Esc lets you hand their role to someone.
- **The host's game closed or crashed:** host again and pick **Resume case**. The case is saved every 30 s and the clock waits for the team. **Shred it** throws the save away.
- **Host panel (Esc):** kick, ban, lock the office, 2 to 4 players, and an optional password. Friends coming back mid-case never need the password.

To try it with several windows on one PC, close a client window mid-case and start it again. Each window claims its own player id in the order they start, so restart only one at a time, or give each window its own with `--pid=bob`.

## Controls
WASD move · Shift run · Mouse look · E interact (sit, pick up, use) · LMB throw · Q place on the desk/floor you aim at (or drop) · Tab ping · C quick call (hold) · B emote (hold; tap it at a teammate next to you for a high five, E to answer one) · Enter chat · V talk (push-to-talk or toggle mode) · M mute · Esc menu (Resume, Settings, Leave, plus the player list and the host panel) · P pause the case clock (host, while someone is missing)
Y / N vote on a proposed case · F offer a role swap (look at a teammate during the briefing) · G turn the page of the case file (during a case: open or close it) · T open or close the manual (the Lead, during a case) · Space skip the reveal (everyone must press it) and leave the results screen
R spin your chair while seated · Office ghosts (joined mid-case): E possess a prop, R rattle the furniture you look at, F flicker the nearest lamp

## Things to try
**The Investigation Board** (north wall): walk up and press E for the close-up. Click to pin the sheet you're holding, drag paper to move it, drag from a tack to another item to run string (Supports / Contradicts / Linked), right-click to unpin, cut a string or remove a note, N for a sticky note, R to read, wheel to zoom, WASD to pan, E or Esc to step back. The Lead stamps theory cards with 1 / 2 / 3. In the lobby the board is a doodle board.

Sit at every desk, throw the rubber duck at someone, knock on the Supervisor's door (watch the blinds), brew coffee, ping the board, pick up a mug and place it on the island with Q. Lost items (thrown out of the room or under the floor) pop back onto the floor by themselves.

**The Break Room** (south wall, next to the coffee machine; open in the lobby, locked during a case). E takes or starts things, left click throws:

- Paper hoops: take a misprint from the blue box, throw from behind the line. 1, 2 or 3 points; a miss ends the streak.
- Paper planes: fold 1 of 3 at the table by the door. The first thing it touches ends the flight.
- Chair racing: press the button on the start post, take a chair within 8 s, 3 laps in the direction of the arrows. WASD pushes the chair.
- Darts: 301 down to zero, 3 darts a turn, up to 4 players.
- Coffee bar: make the Supervisor's order in 3 steps (1, 2, 3 or click). It gets faster.
- Filing cabinets: 45 s of falling sheets, alone, together or against each other.
- Photocopier: sit on it, pick a pose, take your copy to the doodle board.
- Vending machine, couch, armchairs and water cooler: no score, just hanging out.

Phase 2 lobby loop: change your outfit at the wardrobe mirror in the Break Room, claim a role at a desk computer (the Lead's is on the central island), pull out a drawer in the island (A easy, B medium, C tricky on top; D hard, E brutal, F unsolvable below. Opening one shuts the one above or below it), open a case folder and propose it, vote, watch the comic reveal, read the briefing (swap roles in the first 15 s), then investigate: press E at your own station (3 tools per role), print findings at the shared printer (4 sheets per role), pick up sheets and right-click to read them, and have the Lead tape Who, How and Why to the side window of the Supervisor's office (hold the third one for 3 s) before the case timer runs out. His hand stamps the papers SOLVED or FAILED, everybody poses for the team photo, and the newspaper shows what you got right and your score. Back in the office, the Case Wall shows the case. A lost case from drawer E only says how many of the three were right, and a lost case from drawer F says nothing, so it can be tried again. Harder drawers are locked until the agency has reputation (D from 20, E 40, F 60); launch with `-- --unlock_all` to open every folder for playtests.

**Distractions (Phase 5)**: during a case the Supervisor's intercom will name people. A jammed printer (red light) blocks every print until someone mashes E at it; a second person mashing with you halves the work, and a coffee makes it instant. When the phone rings, whoever answers hears a private call (sometimes a real tip-off); voices are muffled while you stand next to it. Around the middle of the case comes the Fire Drill or a power cut: get to the green assembly point by the EXIT sign within 20 s or lose a sheet of paper. Coffee takes 5 s and keeps you caffeinated for 3 min. Join a game mid-case to try being an office ghost.

**The Director, moods and office characters (Phase 19)**: the briefing says what mood the Supervisor is in today. Interruptions start after 3 quiet minutes, come faster when the team is ahead and ease off when it's behind.
- Status update: the Lead answers at the intercom on the island (1 of 3). Fit the answer to his mood: a good one buys quiet, a bad one means a form.
- Form: three boxes at the wire basket on the front desk. The form's own first line says what goes in them. No printing until it's filed.
- Blue screen: hold E at the computer for 4 s, or fetch Desmond from IT (by the logo wall). He's much faster if you're caffeinated or holding a mug.
- Parcel on your desk: pick it up and drop it anywhere else. Coffee on the floor: walk through it and you slide; press E five times to mop, or wait for Mort.
- Power cut: 20 s of torches; stations are off. Don't run past the printer's out tray.
- Cat and mouse: the cat runs across the island and two desks and sends papers flying. Press E on the cat to grab it and end the chase, or hold on to your sheets and pick up afterwards. When it's asleep on the filing cabinets you can pet it.
- Dolores at the front desk takes a ringing call for you and keeps the visitor's sealed envelope for the role it's addressed to. Pip is no help at all.
- To test one mood: `godot -- --host --mood=chaos` (or `micromanager`, `bureaucrat`, `slacker`).

**Kinds of case and replays (Phase 20)**: the stamp on a folder says what kind of case it is, and each kind has one big picture minigame on someone's computer: time of death (Murder, Forensic), last seen trail (Missing, Field), getaway route (Theft, Intel), leak trace (Espionage, Intel). A red sticker means a special condition for the whole case.
- Playing a case again deals it differently: another false witness, other codes, other camera decoys. The culprit stays the same.
- To pick the deal: `godot -- --host --unlock_all --case_seed=7` (0 is the case as written).
- Write your own: docs/CASES_README.md.

## Automated check
`godot --headless --max-fps 60 -- --host --autotest --expect=4 --fast` and 3 × `godot --headless --max-fps 60 -- --join=127.0.0.1 --name=X --autotest --fast` → prints `AUTOTEST PASS`. The test covers movement, seats, props, pings, desk claims, cosmetics, a locked folder, a declined vote, two full cases (reveal, role swap, results, unanimous reveal skip) and checks that clients never receive case files or the solution before the results. `--part=lobby` or `--part=case` on the host tries only the lobby half or only the first case again. `--part=endings` is a run of its own that the full test doesn't include: it plays the Easy and Medium cases with another culprit than the first one, and looks through everything the clients were sent. `--fast` shortens the reveal, briefing, investigation and results timers. Add `--ghost` to the host and start one more client with `--ghost` after the host log prints `ghost window` to test a mid-case office ghost (2 or 3 players; the office holds 4).

Bad-network test (Linux, about 90 s): `python3 tools/net_soak.py` runs two 4-player offices behind a 150 ms, 5% loss line. One kills and unplugs clients; the other crashes and resumes the host, then plays 3 cases back to back. Prints `NETWORK SOAK PASS`. Pass `--ping`, `--loss` or `--only reconnect` to change it.

Smoothness test (Linux, about 35 s): `python3 tools/net_smooth.py` runs a host and two players behind the same kind of line and measures, frame by frame, how steadily players, items, chairs and board cards move on each screen. Prints `SMOOTH PASS`. `--report` prints the numbers without judging them. Run it after touching anything that moves.

Case checks: `python3 tools/validate_cases.py data/cases docs/case_sheets` (every case, dealt 50 ways), `python3 tools/check_variants.py` (the game and the validator deal alike), `python3 tools/case_proof.py --selftest` (the proof checker notices a broken case) and `python3 tools/new_case.py --selftest` (the case template).

Opus codec check: `godot --headless -s res://src/dev/voice_codec_check.gd` → `VOICE CODEC PASS`.

Screenshots of every Phase 2 screen: `godot -- --host --screenshot=/tmp/shot --loop_shots`. Phase 5 distractions: `--p5_shots`. Phase 6 office look: `--p6_shots` (also walks through the side rooms). Side rooms on their own: `--p12_shots` (CCTV), `--p13_shots` (Records Archive). Drops, resume and the host panel: `--p16_shots`. Settings, chat and the quick-call wheel: `--p17_shots`. The Break Room, its activities and the bigger role rooms: `--p18_shots`. The island, desks and the Supervisor's office: `--layout_shots`. The corkboard: `--board_shots`. Every hands-on screen (coffee, planes, copier, filing, Supervisor, interrogation, locker, wardrobe): `--desk_shots`. Phase 19: `--p19_shots` (or `--p19_shots=lobby` and `--p19_shots=case` for half each, `--p19_shots=chase` for the cat and mouse). Phase 20 folders, signature minigames and sideways prints: `--p20_shots`. Phase 24 pages, packing, waiting cards and board tags: `--p24_shots` (`PAGES=1` in the environment for the pages only). Phase 28 emotes, stickers and desk items: `--p28_shots` (or one part: `=clips`, `=icons`, `=desks`, `=ui`, `=vote`, `=room`, `=hands`). Phase 31 characters, hats, wardrobe and intros: `--p31_shots` (or one part: `=clothes`, `=styles`, `=hats`, `=moves`, `=skins`, `=intros`, `=ui`, `=reveal`, `=room`, `=break`).

## Audio

All sounds and both music loops are generated by `python3 tools/make_audio.py` (needs numpy and ffmpeg with libvorbis).
To use a recorded sound instead, drop a file with the same name into `assets/audio/sfx/` (WAV) or
`assets/audio/music/` (Ogg) and reimport in Godot. Volumes go through the `Music` and `SFX` buses.

## Performance report

`godot -- --host --screenshot=/tmp/perf --perf_report` walks the camera to 4 spots and prints draw calls, objects,
primitives and fps per spot, plus light and shadow counts. Run it on a real GPU for meaningful fps.

