# Playtest case files

Five handcrafted cases for the vertical slice, plus bonus case 006 (Josh asked for stupidly funny cases like a missing neighborhood cat). Each `.json` file is the source of truth the game loads; each `.md` file is generated from it for reading and paper playtests.

| # | Case | Type | Difficulty | Timer | Unlock | Special |
|---|---|---|---|---|---|---|
| 001 | The Purloined Prize Pumpkin | Theft | ★☆☆ | 12:00 | 0 | Tutorial |
| 002 | The Shredder Job | Embezzlement | ★☆☆ | 13:00 | 0 | Obvious-motive suspect lies about something else |
| 003 | The Missing Millionaire | Missing person | ★★☆ | 14:00 | 0 | Conflicting witnesses |
| 004 | Death at the Karaoke Bar | Murder | ★★☆ | 15:00 | 10 rep | Scene was cleaned |
| 005 | The Lighthouse Gala | Murder | ★★★ | 16:00 | 20 rep | Planted (forged) evidence. No "?!" indicators (3-star) |
| 006 | Where Is Mittens? | Missing cat | ★☆☆ | 12:00 | 0 | Everyone lies, only one lie matters |

## Design rules every case follows

- Exactly 3 suspects, 3 methods, 3 motives (Rule of Three).
- Every role has evidence. No single role can solve the case alone.
- At least 3 designed **handoffs**: facts that only make sense when two roles talk.
- At least one real **lie** (culprit) and at least one **red herring** contradiction (an innocent suspect lying about something embarrassing).
- Exactly 3 **key links** that give the board score bonus.
- 2 phone tip-offs: one helpful, one comedic or mildly helpful.

## Schema (short)

- `suspects[]`, `methods[]`, `motives[]`: 3 each, with ids `S1..3`, `M1..3`, `W1..3`.
- `solution`: `who`, `how`, `why` ids plus a plain-language explanation.
- `evidence[]`: `id`, `role` (`lead|forensic|intel|field`), `tool` (role's tool id), `kind`, `title`, `body`, optional `timestamp`, `matches` (Print Compare only, the suspect id), `delay_s` (Lab Request only).
- `model` (P29-05, optional, on evidence and `digs[]`): the 3D evidence model that illustrates it, `PROP_Ev*` from `assets/models/props`. A `hotspot` minigame with a model needs `at: [x, y, z]` (metres, in the model's space) on every option.
- `contradictions[]`: pairs of evidence ids the board flags with "?!" when strung together. `kind` is `lie`, `red_herring`, `witness_conflict`, `forgery` or `linked_fact`. Only the host ever sees this.
- `key_links[]`: 3 pairs plus string type, used for scoring. `answers` says which question the link settles (`who`, `how`, `why`, one each). P14-05 role balance: every player slot at 2, 3 and 4 players holds a key-link item, at 2 players every key link crosses both players, and no role holds more than 40% of the key-link items.
- `two_views[]` (P15-04, host only): exactly 2 pairs `{id, event, a, b, true: "a"|"b", explains, note}`. Two roles get different accounts of one event; `true` names the right side, `explains` is a third reachable item that shows why the other side is a lie or a mistake. The two sides must reach different roles. Strung together they flag ?! like contradictions (not on 3-star cases).
- `witness_tells[]` (P15-05, host only): at least 1 `{witness, tell, dig, kind, note}`. `witness` is a visible Field witness statement that is the wrong side of a `two_views` pair; `tell` is a hidden Field follow-up (wasn't wearing glasses, was asleep, owes the suspect money) that `dig` unlocks and that the pair names as its `explains`.
- `verifies{}` (P15-02, host only): `eid -> {role, tool, text}`. When someone marks that item Doubtful on the board, the holder of `role` gets a verification lead with `text` (up to 80 characters; say which tool, never which side is true). Items without an entry fall back to their own role and tool. Every `two_views` side needs an entry.
- `visitor` (P19-04): `{role, unlocks, at}`. Someone leaves a sealed statement at the front desk after `at` of the case timer (0.25 to 0.6). `unlocks` is a hidden item of that role which no minigame opens; its holder collects it from the Receptionist. It should clear an innocent, never name the culprit.
- `mood` (P19-02, optional): pins the Supervisor's mood: `micromanager`, `bureaucrat`, `chaos` or `slacker`. Without it the game picks one.
- `handoffs[]`: design notes for testers, not used at runtime.

Validate after editing: `python3 tools/validate_cases.py cases cases` (also regenerates the `.md` sheets).

## Paper playtest (before any code exists)

You can test the cases at a table this week, and it's the cheapest way to find broken logic.

1. One person is the GM and holds the answer key at the bottom of each `.md`.
2. Print each role's private section separately (one per player). With 2 or 3 players, combine roles as in the design doc section 9.
3. Lay the briefing and the 3 suspect cards on a table (the "board"). Give each player 4 index cards (their paper budget) to copy findings onto and pin.
4. Players talk only. They can't show their private sheets.
5. Print Compare: Forensic gets the result only after they say which suspect they think matches. Lab results: GM hands them over 45 s after they're requested.
6. Every ~90 s the GM fires a distraction (stand up and walk to another seat for 15 s; or the GM "calls" a random player and whispers a tip-off).
7. Lead fills in Who/How/Why. All three must be right to win (one attempt). Track time, score, and where people got stuck.
8. For 3-star cases the GM does not confirm contradictions; for 1 and 2-star cases the GM says "those don't fit" when players link a listed pair.
