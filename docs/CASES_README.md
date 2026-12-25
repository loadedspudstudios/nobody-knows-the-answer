# Playtest case files

Eighteen handcrafted cases, three in each of the island's six drawers. 001 to 006 came with the vertical slice, 007 to 010 with Phase 20, 011 to 018 with Phase 32. A drawer holds 3 to 5. Each `.json` file in `data/cases` is the source of truth the game loads; each `.md` file in `docs/case_sheets` is generated from it for reading and paper playtests.

| Drawer | # | Case | Category | Timer | Unlock (rep) | Special |
|---|---|---|---|---|---|---|
| A Easy | 001 | The Purloined Prize Pumpkin | Theft | 12:00 | 0 |  |
| A Easy | 006 | Where Is Mittens? | Missing | 12:00 | 0 |  |
| A Easy | 008 | Twelve Minus One Penguins | Missing | 13:00 | 0 | **Lost voice** |
| B Medium | 002 | The Shredder Job | Espionage | 13:00 | 0 |  |
| B Medium | 007 | The Button Job | Theft | 14:00 | 10 |  |
| B Medium | 009 | The Sauce Must Not Leave | Espionage | 14:00 | 10 | **Paper shortage** |
| C Tricky | 003 | The Missing Millionaire | Missing | 14:00 | 0 |  |
| C Tricky | 004 | Death at the Karaoke Bar | Murder | 15:00 | 10 |  |
| C Tricky | 005 | The Lighthouse Gala | Murder | 16:00 | 20 |  |
| D Hard | 010 | Murder at the Talent Show | Murder | 15:00 | 20 | **Sideways printer** |
| D Hard | 011 | The Big Cheese Has Rolled | Theft | 14:00 | 25 |  |
| D Hard | 012 | Legs Eleven Has Leaked | Espionage | 14:00 | 30 |  |
| E Brutal | 013 | Nobody Is In The Badger | Missing | 12:30 | 40 |  |
| E Brutal | 014 | Death by Trifle | Murder | 12:30 | 40 |  |
| E Brutal | 015 | The Number 12 Is Late | Theft | 12:45 | 40 |  |
| F Unsolvable | 016 | Murder on the Miniature Express | Murder | 10:00 | 60 |  |
| F Unsolvable | 017 | Nobody Leaked It | Espionage | 10:00 | 60 |  |
| F Unsolvable | 018 | Where Is Everybody? | Missing | 10:00 | 60 | **Lost voice** |

## The six drawers

`difficulty` (1 to 6) is the drawer. The rules live in `data/case_tiers.json`; the game, the validator and the odds model all read that file.

| | A Easy | B Medium | C Tricky | D Hard | E Brutal | F Unsolvable |
|---|---|---|---|---|---|---|
| Meant to be solved, first try | 85% | 70% | 55% | 35% | 15% | 5% |
| Sheets of paper each | 4 | 4 | 4 | 3 | 3 | 2 |
| Lab, warrant and wrong-pick waits | × 0.75 | × 1 | × 1.1 | × 1.25 | × 1.5 | × 2 |
| Time between interruptions | × 1.3 | × 1 | × 0.95 | × 0.9 | × 0.8 | × 0.7 |
| Interruptions ease off for a slow team | yes | yes | yes | yes | no | no |
| Wrong answers already crossed off the form | How, Why | How | | | | |
| Key links with an end you have to earn | 0 | 0 | 0 | 1 | 2 | 3 |
| Things that aren't true, at least | 2 | 3 | 3 | 3 | 4 | 5 |
| An obvious answer that is wrong (`frame`) | | | | | yes | yes |
| A lost case tells you | everything | everything | everything | everything | how many were right | nothing |
| Reputation for solving it | × 1 | × 1 | × 1.25 | × 1.5 | × 2 | × 4 |

- **Unsolvable is a promise, not a trick.** Every F case has one right answer that the evidence supports, and the validator checks that it can be reached. It is a lot to do in ten minutes.
- **How hard is it really?** `python3 tools/case_odds.py` plays every case thousands of times with made-up teams. Its constants about people are guesses, so use it to compare cases, not as proof. After playtests, `python3 tools/busy_report.py` prints the real win rate per drawer.

## Write a new case in a day

The target after launch is **one new case a month**.

1. **Start:** `python3 tools/new_case.py "Death of a Snowman" murder` (or `missing`, `theft`, `espionage`; add `--condition landscape`, `--difficulty 1` to `6` for the drawer, `--unlock 10`). It writes a complete case into `data/case_drafts` with a TODO wherever words are needed. The ids, unlocks, clocks and links already fit together, so you mostly write jokes.
2. **Story first (1 h).** Fill in `briefing`, `suspects`, `methods`, `motives` and `solution`. Say the solution out loud in three sentences. If you can't, simplify it.
3. **The three key links (1 h).** Who: E03 against E04. How: E10 with E13. Why: E08 with E14. Each pair must make sense only when two people talk.
4. **The rest of the evidence (2 h).** Every `body` says what the item is for. Then its `pin`: a few big words (20 characters) and one short fact (26).
5. **Minigames (1 h).** Three options each. The wrong ones should be the funniest lines in the case.
6. **The signature minigame** (D16). Put the deciding fact in the item that `needs` points at, word for word.
7. **The chains (1 h).** D16 to D19 open when a teammate pins the right item, D20 when a lift comes back smudged. Read each one from the other side: does that pin really give them something new to ask?
   Then the five longer `jobs`: the exam table, a lab comparison, a money trail, a CCTV request and a records search. The still should prove a statement wrong.
   Then `reliability`: what isn't true, and what really happened in one short, funny line.
8. **The rooms (1 h).** Interview tells, lab, CCTV and the Archive box.
9. **Replays (`vary`, 30 min).** Two more false witnesses and two or three small details to swap.
10. **Check as you go:** `python3 tools/new_case.py --check` lists the TODOs left and anything that doesn't fit.
11. **Publish:** `python3 tools/new_case.py --publish` moves finished drafts into the game, writes their case sheets and checks every case 50 ways.
12. **Play it:** `godot -- --host --unlock_all`. Add `--case_seed=0` to get it exactly as written, or `--case_seed=7` for one particular deal.

Before publishing, ask:

- Is it silly, and would a ten-year-old laugh at the title?
- Does the innocent's lie have a harmless, embarrassing reason?
- Can you solve it with only the board and people talking? (Do the paper playtest below.)
- Does any single screen give away the culprit?
- Could every body be a sentence shorter?
- Does it reuse existing models? New ones follow docs/06_Model_Pipeline.md and go on the art list.

## Give a case more culprits

For the Easy (P34) and Medium (P35) drawers, and for the others when their phase comes. Read `10_Case_Depth.md` sections 5, 6 and 10 first. Use 006 as the example for one-clue steps and 002 for steps that need two people.

1. **Clean the table (1 h).** Go through everything that is open at the start and keep only what says nothing about who did it: the statements, harmless logs, the map, the false witness. Those ids are `shared`. The locker code and the Archive note must be on one of them.
2. **Neutral names (30 min).** Give every mini game a title in `tasks` that would fit any culprit.
3. **The proof (1 h per culprit).** One log clashes with the culprit's statement and clears the other two. Two finds each rule out one method. One paper in the Lead's file says why. Then the lie, the false witness and the innocents' harmless secrets.
4. **Support (1 h per culprit).** One clue for every other task and for each side room.
5. **Check:** the validator, then `python3 tools/case_proof.py --read 006 barb` for somebody who doesn't know the answer.

## Categories, signature minigames and conditions

`category` puts the stamp on the folder, sets the least evidence a case needs, and brings exactly one signature minigame.

| Category | Needs at least | Signature (`action`, tool) | Each option has | Also on the dig |
|---|---|---|---|---|
| `murder` | 2 lab, 1 exam, 1 bank | `death_window`, Evidence Exam | `from`, `to` | `clues`: temp, watch, meal, each `big` + `fact` |
| `missing` | 2 witness, 1 map, 1 keycard | `trail`, Location Map | `pos` | `stops` (3 × `label`, `pos`) and `order` |
| `theft` | 1 photo, 2 keycard, 1 bank | `getaway`, Camera and Keycard Logs | `card`, `cam` | |
| `espionage` | 2 phone and email, 1 keycard, 1 bank | `leak`, Phone and Email Logs | `copy` | |

- One option unlocks the hidden item, the other two make you wait. `needs` lists the items (`eid`, plus the exact `text` in its body) that decide it. They must belong to a player on the other side of a team of 2. `order` and `needs` never leave the host.
- Blackmail, Heist, Cold case and Serial are designed in docs/08_Later_Categories.md and can't be used yet.

`condition` (optional) puts a red sticker on the folder: `muted` (whoever holds one random role can't use voice or typed chat; quick calls, slips and the board still work), `short_paper` (2 sheets per role instead of 4, so no role may hold more than 2 key items) or `landscape` (every print loses the end of its text, so its owner has to say it).

## The same case, dealt differently

Every run deals a case from a random seed (`src/case/case_variation.gd`). In the Easy and Medium drawers that includes **who did it**: 001, 002, 006, 007, 008 and 009 have three endings each (P34 and P35, format in `10_Case_Depth.md`, section 10). In the other drawers the culprit, the method, the motive and the proof never change until their phase is built. These change everywhere: the false witness, the locker code, the Archive box, the CCTV decoys and camera order, the order of suspects, minigame options and lab trays, and the small details. A replay always gets another false witness and another code. Seed 0 is the case as written.

`vary` holds what the seed picks from:

- `details[]`: `{find, pool}`. `find` is replaced everywhere by a word from `pool`, which includes itself. Never use a detail that proves something.
- `herrings[]`: 2 or more other false witnesses. Each has the `witness` statement, the `tell`, the `dig` (one option with `tells: true`), the `view` (event and note), `kind`, `note`, `verify` and `truth` (what they really saw, for `reliability`).

The validator is Python and the game is GDScript, so the dealing exists twice. After changing either, run `python3 tools/check_variants.py`: it deals every case both ways and compares them.

## Design rules every case follows

- Exactly 3 suspects, 3 methods, 3 motives (Rule of Three).
- Every role has evidence. No single role can solve the case alone.
- At least 3 designed **handoffs**: facts that only make sense when two roles talk.
- At least one real **lie** (culprit) and at least one **red herring** contradiction (an innocent suspect lying about something embarrassing).
- Exactly 3 **key links** that give the board score bonus. A case with `endings` has the steps of its `proof` instead.
- 3 to 6 things that **aren't true**, from at least two departments (`reliability`). A case with `endings` has exactly the drawer's number: 2 in Easy, 3 in Medium.
- **Nobody knows the answer** (P27-04): at 3 and 4 players, no player's own items settle Who, How and Why together. (With 2, one player has all the evidence and the Lead has the manual.)
- 2 phone tip-offs: one helpful, one comedic or mildly helpful.

## Schema (short)

- **The dealer** (P33-18): a team never sees every dig and job of a case. `src/case/case_dealer.gd` deals a set by drawer and team size, and the clues of the rest are handed over at the start. So every clue must also make sense without the task that earns it, and every department needs exactly six tasks (the Lead three).
- **Mini games** (P33): a dig with the action `lift`, `crossref` or `faces` is played as Lift the print, Find the fake or Follow the details. The game deals the table and the manual by itself; the case only says what a right answer gives (the option with `unlocks`, or `next: true`) and, for `lift`, the `inconclusive` one. Every case has one `faces` dig for Field, and the job of the true witness (`J6`) has `"after": "<that dig>"`, so nobody can ring a witness who hasn't been found. A `labtest` dig is Mix the chemicals (`D17` and `D18`: Run the right test), a `phone` dig is Trace the call (a right answer plays every `reply`), and the `uv` and `compare` steps of the lab jobs are UV lamp search and Match the pattern: there the case only gives the `reply` and `label` of the right option (plus the `test` and, for `uv`, where there is room for a mark), the pictures are dealt. The same goes for `money` (step 2 of `finance`), `camera` (step 2 of `cctv`) `record` and `message` (the two steps of `search`), which are otherwise written like a `pick`. How hard they are is `mini` in `data/case_tiers.json`.
- `suspects[]`, `methods[]`, `motives[]`: 3 each, with ids `S1..3`, `M1..3`, `W1..3`.
- `solution`: `who`, `how`, `why` ids plus a plain-language explanation.
- `evidence[]`: `id`, `role` (`lead|forensic|intel|field`), `tool` (role's tool id), `kind`, `title`, `body`, optional `timestamp`, `matches` (Print Compare only, the suspect id), `delay_s` (Lab Request only).
- `slot` (P33-19, on every item of `evidence[]`): `who`, `how` or `why`, the question the clue speaks to. It is printed on the clue and decides which places on the board it fits. Both ends of a key link usually carry the question the link answers. False clues get the label they pretend to have. Each word needs at least one clue more than the drawer's `slots`, for every team size.
- `model` (P29-05, optional, on evidence and `digs[]`): the 3D evidence model that illustrates it, `PROP_Ev*` from `assets/models/props`. A `hotspot` minigame with a model needs `at: [x, y, z]` (metres, in the model's space) on every option.
- `jobs[]` (P25, host only): exactly one of each kind: `exam` and `compare` (Forensics), `finance`, `cctv` and `search` (Intel), `scene` and `identify` (Field), plus two `witness` calls (Field). `{id, kind, role, tool, title, unlocks, steps[]}`. `unlocks` is a hidden item of the same department. In drawers A to C no key link may need it; from D up it can be the hidden end of one. Step types: `uv` (3 spots with `at: [x, y, z]`), `photo`, `ripped` (first step of the `compare` job, played as Put it back together: a `prompt`, what goes on the trail when it is `done`, and a `reply`), `compare` (`test` and a `look` per option), `pick` (3 options with an optional `icon` and `sub`), `still` (a `window`, the `moment` when only the right person is in view, a `miss` line and a CCTV `feed`, where a track can have its own `look`) and `who` (the 3 suspects). Every step with options has an `answer` (0 to 2) and a `reply` per option.
  - `witness` (P26): `witness` is the statement being followed up, `unlocks` what they sign. Steps: one `phone` (played as Phone a witness: a `prompt`, and `say`: what they say once you are through, for a FRIENDLY, CALM or FIRM call), then three `ask` steps. Exactly one useful question per step (`answer`). An option has a `reply`, or `replies` with one per tone. The last question must be the one that leads to the statement; its reply is hardly seen, because they sign.
  - `scene` (P26): one `tape` step (played as Search the scene) with a `prompt` and three `spots`: `{place, label, reply}`, what the tapes turn up at the three places of this case. `unlocks` is a photo; the host adds the "Also on site" lines and the red ring.
  - `identify` (P26): one `fits` step (played as What fits the description?) with three `wanted` lines, what was found in `done` and a `reply`. A thing, never a person. `unlocks` is an item of type `ident`; the host adds the ticks.
  - `witness_tells` names the `job` where the truth comes out, and a dealt herring brings its own `interview` for J7.
- `frame{}` (P32-04, drawers E and F only, host only): `{who, how, why, items, cleared_by, note}`, the answer everything points at in the first minute. `who` must be innocent; in E at least 1 of the three is wrong, in F at least 2. `items` are what everybody starts with (E 3+, F 4+, from three departments). `cleared_by` is at least two earned items from two departments that take it apart. Change which parts are right from case to case, so "the obvious answer" never becomes a rule.
- `look` (P25-04): the numbers that draw a pattern in `PatternView`. The sample is drawn from the right option, damaged, so two options may never be the same. Lengths: print 4, casing 3, shoe 3, fabric 3, hair 4, toolmark 2 to 6, blood 3, dna 3 to 8.
- `confidence` (P25-03, on the print that the exam earns): 80 to 99, shown as `MATCH: NAME · 94%`.
- `type` (P25-07, optional, on evidence): the report type when the kind alone doesn't say it: `record`, `log`, `map`, `message`, `phone` or `bank`.
- `chains[]` (P24-06, host only): 3 or more `{id, kind, from: {role, item}, to: {role, dig}, ask, result}`. Pinning `item` to the board opens `dig` for the other department, and nothing else does. `result` is what that minigame unlocks. Every department starts at least one, and a chain always goes to somebody else, in a team of 3 too (Forensics and Intelligence are one person there). `kind` is `identify`, `alibi`, `motive`, `weapon`, `reconstruct`, `accomplice` or `statement`. The waiting player sees only `ask` (40 characters) and which department it depends on, so `ask` says what kind of task it is, never a name, a number or what the item says.
- `inconclusive` (P24-04, on a minigame option): the hidden item this option gives instead of a result (`"inconclusive": true` on the item). It proves nothing and closes the minigame, so another minigame with `after_inconclusive: "<dig id>"` must unlock the same thing the right option would have.
- `leads_from[]` (P24-05, on evidence, up to 3): follow-ups that appear in the holder's leads once the item is packed. `{dig, text}` points at one of their own minigames without giving the answer away. `{ask, kind, who}` fills in a request slip for another department (`kind` 0 where were they, 1 what did they touch, 2 why would they do it).
- `contradictions[]`: pairs of evidence ids the board flags with "?!" when strung together. `kind` is `lie`, `red_herring`, `witness_conflict`, `forgery` or `linked_fact`. Only the host ever sees this.
- `key_links[]`: 3 pairs plus string type, used for scoring. `answers` says which question the link settles (`who`, `how`, `why`, one each). P14-05 role balance: every player with evidence at 2, 3 and 4 players holds a key-link item, at 3 players every key link crosses two players, and no role holds more than 40% of the key-link items.
- `reliability{}` (P27-03, host only): what belongs in the NOT TRUE patch on the board.
  - `untrue[]`: 3 to 6 of `{item, kind: "lie"|"mistake"|"forgery", truth, by}`. `truth` is what really happened (42 characters at most) and is printed on the results paper. `by` is the item that shows it; it has to come from another department, unless it is the witness's own tell. Every false side of a `two_views` pair and every false witness must be listed.
  - `half[]`: items that are partly true (a cracked interview that still dodges something). They count neither way.
- `two_views[]` (P15-04, host only): exactly 2 pairs `{id, event, a, b, true: "a"|"b", explains, note}`. Two roles get different accounts of one event; `true` names the right side, `explains` is a third reachable item that shows why the other side is a lie or a mistake. The two sides must reach different roles. Strung together they flag ?! like contradictions (the board stopped showing this in P29-13).
- `witness_tells[]` (P15-05, host only): at least 1 `{witness, tell, dig, kind, note}`. `witness` is a visible Field witness statement that is the wrong side of a `two_views` pair; `tell` is a hidden Field follow-up (wasn't wearing glasses, was asleep, owes the suspect money) that `dig` unlocks and that the pair names as its `explains`.
- `verifies{}` (P15-02, host only): `eid -> {role, tool, text}`. When someone marks that item Doubtful on the board, the holder of `role` gets a verification lead with `text` (up to 80 characters; say which tool, never which side is true). Items without an entry fall back to their own role and tool. Every `two_views` side needs an entry.
- `visitor` (P19-04): `{role, unlocks, at}`. Someone leaves a sealed statement at the front desk after `at` of the case timer (0.25 to 0.6). `unlocks` is a hidden item of that role which no minigame opens; its holder collects it from the Receptionist. It should clear an innocent, never name the culprit.
- `mood` (P19-02, optional): pins the Supervisor's mood: `micromanager`, `bureaucrat`, `chaos` or `slacker`. Without it the game picks one.
- `handoffs[]`: design notes for testers, not used at runtime.

Validate after editing: `python3 tools/validate_cases.py data/cases docs/case_sheets` (checks every case as written and dealt 50 ways, and regenerates the `.md` sheets).

## Paper playtest (before any code exists)

You can test a case at a table before anyone loads the game, and it's the cheapest way to find broken logic.

1. One person is the GM and holds the answer key at the bottom of each `.md`.
2. Print each role's private section separately (one per player). With 2 or 3 players, combine roles as in the design doc section 9.
3. Lay the briefing and the 3 suspect cards on a table (the "board"). Give each player 4 index cards (2 with a paper shortage) (their paper budget) to copy findings onto and pin.
4. Players talk only. They can't show their private sheets.
5. Print Compare: Forensic gets the result only after they say which suspect they think matches. Lab results: GM hands them over 45 s after they're requested.
6. Every ~90 s the GM fires a distraction (stand up and walk to another seat for 15 s; or the GM "calls" a random player and whispers a tip-off).
7. Lead fills in Who/How/Why. All three must be right to win (one attempt). Track time, score, and where people got stuck.
8. From drawer C up the GM does not confirm contradictions; for drawers A and B the GM says "those don't fit" when players link a listed pair.
