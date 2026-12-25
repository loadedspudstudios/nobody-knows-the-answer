# Case Depth: how a case is built and solved

Version 1.0 · 2026-12-24 · Design for Phases 34 to 39 in `03_Development_Phases.md`. Asked for by Josh. **Built so far:** the machinery and drawer A (Phase 34), and drawer B (Phase 35). Drawers C to F still work the old way until their phase. Where this file and `CASES_README.md` differ, `CASES_README.md` describes today's game and this file describes what replaces it, drawer by drawer.

## 1. In short

- **Every case has a theme**, such as kidnapping, murder or grand theft auto. It decides what kind of proof to expect.
- **Every case has 2 or 3 possible culprits.** One of them did it each time the case is dealt, with their own method, motive and evidence. Drawers A to C have 3, drawers D to F have 2.
- **You solve a case by joining clues with twine.** Red means one of these is false, blue means these are the same thing, green means these agree.
- **Nearly all the clues you need come out of the mini games.** Which mini game gives which clue changes on every deal.
- **Each drawer needs one more clue than the drawer before it**, from 5 in Easy to 10 in Unsolvable with 4 players. Smaller teams need fewer.

"2 or 3 culprits" is read here as 2 or 3 *possible* culprits with one guilty per deal, not 2 or 3 people who did it together.

## 2. What is wrong today

Counted from the 18 case files on 2026-12-24, dealt 50 ways for 2, 3 and 4 players:

| | A Easy | B Medium | C Tricky | D Hard | E Brutal | F Unsolvable |
|---|---|---|---|---|---|---|
| Clues that prove the answer | 5 to 6 | 5 to 6 | 5 to 6 | 6 | 6 | 6 |
| Of those, earned in a mini game | **0** | **0** | **0** | 1 | 2 | 3 |
| Possible culprits | 1 | 1 | 1 | 1 | 1 | 1 |

1. **Easy and Unsolvable need the same amount of proof.** The harder drawers are harder because of the clock, the noise and the false leads.
2. **In the first nine cases every clue that proves the answer is on the table at the start.** The mini games there only add support.
3. **A replay has the same answer.**

## 3. The ladder

| | A Easy | B Medium | C Tricky | D Hard | E Brutal | F Unsolvable |
|---|---|---|---|---|---|---|
| **Clues needed, 4 players** | **5** | **6** | **7** | **8** | **9** | **10** |
| Clues needed, 3 players | 4 | 5 | 6 | 7 | 8 | 9 |
| Clues needed, 2 players | 3 | 4 | 5 | 6 | 7 | 8 |
| Split over Who / How / Why (4 players) | 2 / 2 / 1 | 2 / 2 / 2 | 3 / 2 / 2 | 3 / 3 / 2 | 3 / 3 / 3 | 4 / 3 / 3 |
| Of those, open from the start | 1 | 1 | 1 | 2 | 2 | 2 |
| Of those, earned in mini games (4 players) | 4 | 5 | 6 | 6 | 7 | 8 |
| Twine steps (4 players) | 2 | 3 | 4 | 5 | 6 | 7 |
| How plainly a clue speaks | Says it | Says it | One clue per question needs another to make sense | Two do | Most do | None says it outright |
| Things that aren't true | 2 | 3 | 3 | 4 | 4 | 5 |
| Possible culprits | 3 | 3 | 3 | 2 | 2 | 2 |

**Clues needed** is a hard count, not a feeling. With all of them, one answer is left for Who, How and Why. Take any one away and at least two answers still fit. The validator checks both.

**Twine steps:** a question that needs 3 clues takes 2 pieces of twine to tie them together. That is why the places under WHO, HOW and WHY can stay as they are (1, 1, 2, 2, 3, 3): a place is for the clue that finishes a step, and its partners hang next to it.

**Smaller teams.** The proof is written once, for 4 players. With 3 players one of its clues already hangs on the board at the start, with 2 players two of them do. They are picked so that every question still has something missing and every player still has a needed clue to earn.

**Easy is honest.** Only two things aren't true: the culprit's lie and one silly mistake. No clue in Easy needs an expert to read it.

## 4. Themes

`theme` is a new field next to `category`. The category keeps choosing the signature mini game. The theme says what the case is about and what proof looks like, so players learn what to look for.

| Theme | Who usually hangs on | How usually hangs on | Why usually hangs on | Cases |
|---|---|---|---|---|
| **Big theft** | Who got back in after closing | Marks and tracks that rule out the other ways out | What they were going to do with it | 001, 007, 011 |
| **Grand theft auto** | Who had the key, or didn't need one | Where the vehicle was seen, and what moved it | Where it was going | 015 |
| **Kidnapping** | Who was last near the victim | How somebody leaves without being seen | Who gains while they're away | 003, 006, 008, 013, 018 |
| **Murder** | Whose alibi has a hole at the time of death | What the lab says against what it looks like | Money, pride or an old grudge | 004, 005, 010, 014, 016 |
| **Inside job** | Whose badge, whose handwriting | How the money left the building | What it paid for | 002 |
| **Leak** | Whose copy it was | How it got out of the room | What they were promised | 009, 012, 017 |

New themes later (blackmail, cold case, serial) follow `08_Later_Categories.md`.

## 5. How clues prove something

There are four ways to use clues. Every step in every case is one of them.

| Step | Twine | What the team works out | Example |
|---|---|---|---|
| **Caught out** | Red, Clashes | Two clues can't both be true, so somebody lied or got it wrong | Marty: "I never came back." The pass log: V-07 in at 23:10 |
| **Same thing** | Blue, Linked | A number, object or habit in one clue belongs to somebody in another | The log only says pass V-07. Marty's mugshot says whose pass that is |
| **Two agree** | Green, Backs it up | Two people who never met say the same | A wet trail in the hall, and a valet who saw somebody come in soaked |
| **Ruled out** | Red or green | Each clue crosses off one option. What is left is the answer | The tracks rule out the pickup, the flat battery rules out the forklift |

Rules:

1. **Two players per step.** With 3 or 4 players, the two ends of a step belong to different people, so they have to talk.
2. **Chains, from C up.** The result of one step is an end of the next. Tricky has one chain, Unsolvable has three.
3. **A clash needs a judge, from C up.** Red twine only says that one of the two is false. A third clue says which. In A and B it is plain, because one side is a log or a camera.
4. **An innocent liar can be cleared.** Every innocent suspect hides something harmless and embarrassing, and every deal holds the clue that explains it.
5. **Two kinds of extra clue.** *Support* points the same way as the proof and is welcome. *False leads* are counted in the table above. Neither is ever needed.
6. **The board never says who is right.** That stays as it is.

### A Tricky step up close

Case 003, if Percy did it, the way it would be rewritten. Three clues for Who:

- **Percy's statement** (open): "My pants are wet because I spilled punch."
- **Lab: the puddle in the hall** (Forensics, earned): sea water, with a small shrimp in it.
- **The valet** (Field, earned): at 23:35 a man in a dinner jacket came in from the garden, soaked. He tipped in seaweed.

The statement and the puddle clash (red). The puddle and the valet agree (green). Without the lab, punch explains everything. Without the valet, the puddle could be anybody's. Without the statement, nobody knows which dinner jacket was wet.

## 6. Culprits

An **ending** is one culprit with their method, their motive, their proof and the harmless secrets of the other two.

- **The opening is word for word the same in every ending:** briefing, suspects, statements and everything else that is open at the start. Otherwise a replay gives itself away on the first page. This is why statements stay fixed and proofs change.
- **The form doesn't change.** The three answers for Who, How and Why are the ones each case has today. The wrong answers of today become the true stories of tomorrow.
- **Who is guilty is drawn from the seed.** The last culprit is half as likely next time. It is never impossible, because "it can't be the one from last time" would be a free clue.
- **After a loss in E or F the culprit stays the same** until somebody solves the case, because those drawers don't tell you the answer. In A to D the answer is shown, so the next deal draws again.
- **In E and F the obvious answer stays false.** The framed suspect of today is framed in both endings, so the opening doesn't change.
- **The ending never leaves the host**, like the solution today.
- **A reason to come back:** the folder shows a small mugshot for each culprit you have caught, "1 of 3".

**Known limit:** the method and motive belong to the culprit, so a team that has seen all the endings needs only Who. If playtests show teams doing that, the fix is a second method for one culprit per case.

### The 18 cases

**Bold** is the culprit the case has today. The others are new and use answers that are already on the form.

| # | Culprit | How | Why | What happened |
|---|---|---|---|---|
| **A Easy** | | | | |
| 001 Pumpkin | **Marty** | Dolly to a food stall | Champion Pumpkin Pie | As today |
| | Gordon | Pickup, livestock gate | To finally win | Four times second. He has already written his winner's speech, and it thanks the pumpkin |
| | Wendy | Pavilion forklift | Get back at the Fair Board | They're letting her go for sleeping. She was wide awake for this |
| 006 Mittens | **Kevin** | Wagon and tuna | Collect the reward | As today |
| | Dennis | Into a moving truck | Stop her sleeping on his car | Rule 213: no cats on sedans. He wrote it that morning |
| | Barb | Garage, cardboard box | Secret pet | "Not a cat lady" has bought a very small bed |
| 008 Penguins | **Rex** | Child's raincoat | Star of the ice cream van | As today |
| | Nina | The zoo's laundry | Take him home as a pet | She skipped the count because she knew what it would be |
| | Dolly | Ice cream freezer on wheels | Ten million views | "Penguin Tries Ice Cream", part one of six |
| **B Medium** | | | | |
| 002 Shredder | **Doug** | Ghost employee | Side business | As today |
| | Linda | Fake invoices, shell company | Passed over for promotion | Eleven years, no promotion. The shell company is called Eleven Years Ltd. Gus is a real temp nobody remembers |
| | Theo | Cash from the safe | Gambling debts | "Top Seller" owes a casino, and also its gift shop |
| 007 Button | **Vera** | Rolled out as a cafe table | World's Largest Cardigan | As today |
| | Harold | Skylight, on ropes | Ruin the rival's night | A zip man in a harness. The harness has a button. He hates that |
| | Pearl | Posted in a mail crate | Stop the board selling it | She posted it to herself, second class, to give it a rest |
| 009 Sauce | **Jasper** | Hidden in a lunch menu | A truck of their own | As today |
| | Bruno | Followed the spice deliveries | The Golden Spatula | A false beard, six portions and a very long spreadsheet |
| | Tilly | Read out over a walkie-talkie | Thrown out of the queue | She reviewed it as she read. Four stars |
| **C Tricky** | | | | |
| 003 Millionaire | **Percy** | Yacht to Gull Island | Loan sharks | As today |
| | Cassandra | Catering van | Inherit early | Her sister drives the van. He is under the vol-au-vents |
| | Mr. Higgins | Hidden room, wine cellar | Decades of mistreatment | Thirty-one years of "Higgins!". He still brings him supper on a tray |
| 004 Karaoke | **Rhonda** | Honey tea | Insurance | As today |
| | Kyle | The microphone | Win the championship | He sang with gloves on. He said it was for the drama |
| | Mei | The cocktail | A bad breakup | It was never about the blender. It was a bit about the blender |
| 005 Lighthouse | **Nadia** | Brass telescope | Cover up the sale | As today |
| | Felix | Pushed down the stairs | Steal the credit | The last footnote |
| | Vivian | Champagne | Life insurance | She danced for both of them. She had known for a week she'd need the practice |
| **D Hard** | | | | |
| 010 Talent Show | **Gloria** | Sandbag | The show was fixed | As today |
| | Dr. Holm | Throat spray | The stolen magic act | He was dead before the sandbag fell. The rope was just old |
| 011 Big Cheese | **Fern** | Pram | Foam cheese | As today |
| | Colin | Milk float | Insurance | He left the cushion. Gerald has always liked that cushion |
| 012 Legs Eleven | **Dot** | Scarf | Lucky seat | As today |
| | Nigel | Winked from the stage | Jet ski | Six numbers, six winks. The front row thought it was flirting |
| **E Brutal** (Fiona, Bruno and Gavin stay framed) | | | | |
| 013 Badger | **Walt** | Laundry basket | Save the grass | As today |
| | Ron | The wrong bus | Keep the tactics secret | He told Tim it was the team bus. It goes to Swanbridge and it doesn't stop |
| 014 Trifle | **Marigold** | Frozen baguette | Family recipe | As today |
| | Toby | Pushed off the cake stand | "Damp" | The damp sponge was Toby's. He had never shown anybody before |
| 015 Number 12 | **Enid** | Driver's spare hat | Seaside | As today |
| | Sheila | Let off the brake, downhill | Turn it into a café | Thirty years at the wheel. She only wanted the bus to sit still for once |
| **F Unsolvable** (Hilda, Vince and Barnaby stay framed) | | | | |
| 016 Miniature Express | **Dr. Tack** | Heavy train | Selling the railway | As today |
| | Percy | Live wire | Next president | Rule 9: if the president is indisposed, it's the treasurer. He wrote rule 9 |
| 017 Nobody Leaked It | **Rhoda** | Tube of crisps | An old case | As today |
| | Buck | Held up to a window | Get the Supervisor fired | He has cleaned that window for years and never once been waved at |
| 018 Everybody | **Lottie** | Swapped the signs | Paid by the hour | As today |
| | Dame Honoria | Told him it was cancelled | Haunted house tickets | He went home. She sells tickets to the room he isn't in |

That is 45 culprits, 27 of them new.

## 7. Mini games and clues

**The clue stays, the mini game changes.** Today a task is a fixed pair: this mini game gives that clue. From now on a needed clue lists two or three mini games of its department that can earn it, and the deal picks one.

> **Lab: the puddle in the hall** (Forensics). Earned by Mix the chemicals, Run the right test or UV lamp search.

So there are three layers of chance: who did it, which mini game leads to which clue, and how that mini game itself is laid out.

1. Needed clues are dealt first. Everybody has at least one.
2. No needed clue ever "came with the case". Only support and the clues that already hang on the board (section 3) are given away.
3. The deal avoids the mini games of the team's last run of this case.
4. All three of the Lead's mini games must be able to earn a clue. Today Build the timeline gives none.
5. The side rooms (Interrogation, Forensics Lab, CCTV, Archive) stay extra. They give support, never a needed clue.
6. A mini game never locks for good, so a needed clue can always still be earned.

**Fewer tasks for bigger teams.** With 4 players, today's numbers in F are 17 tasks for 8 needed clues, and everybody plays nearly every mini game they have, every time. Proposed tasks per player:

| Tasks each (Lead) | A | B | C | D | E | F |
|---|---|---|---|---|---|---|
| 2 players | 1 to 3 (1) | 2 to 3 (1) | 3 (1) | 3 to 4 (2) | 4 (2) | 5 (2) |
| 3 players | 1 to 2 (1) | 2 to 3 (1) | 2 to 3 (1) | 2 to 3 (2) | 3 (2) | 3 (2) |
| 4 players | 1 to 2 (1) | 2 (1) | 2 (1) | 2 to 3 (2) | 3 (2) | 3 (2) |

The 2-player row is what the game has now. All of these fit the clues to be earned. With them, no more than two mini games per deal *have* to repeat after the last run. The Lead has only three to choose from and stays the role that repeats first.

## 8. Clocks

A longer proof takes longer. I put the new counts into a rough copy of the odds model (`tools/case_odds.py`, guesses about people). With today's clocks A and B land at or above their targets, and C to F fall below them.

| | A | B | C | D | E | F |
|---|---|---|---|---|---|---|
| Today | 12 to 13 min | 13 to 14 | 14 to 16 | 14 to 15 | 12½ to 12¾ | 10 |
| First guess for the new cases | same | same | 18 | 18 | 17 | 14 |

These only give the playtests somewhere to start. With these clocks the model still puts teams of 3 and 4 in D and E, and every team in F, under their targets. The last task of every phase tunes the clock against real games.

## 9. A whole Easy case: 001, three ways

Open for everybody, and the same every time: all three statements.

> **Gordon:** "I was home all evening." **Wendy:** "I patrolled all night. Gates locked at 22:00. Nothing unusual." **Marty:** "I closed at 20:00, went home and never came back."

| | If Marty did it | If Gordon did it | If Wendy did it |
|---|---|---|---|
| **Who:** the statement (open) and the gate log (Intelligence). Red | Badge 112 on patrol, pass V-07 in at 23:10. Wendy said she'd be there. Marty said he wasn't | Badge 112 on patrol, pass E-31 in at 23:10. Gordon said he was home | Livestock gate opened from inside at 23:10, badge 112. A guard may do that. She said the gates stayed locked |
| **How:** the ground (Field) and the exam (Forensics). Two rule-outs | Tracks go to the food court, so no pickup. The forklift's battery has been flat since Tuesday | Tracks go to the livestock gate, so no food stall. The same flat battery | Deep square dents by the podium, too heavy for the dolly. Gordon's pickup holds hay and one sandwich, no pumpkin |
| **Why** (the Lead; the oven bill goes to Intelligence today) | A rented oven: "big batch, 1,100 lbs big" | A winner's speech, written yesterday | A letter: her last night is Sunday |

- **4 players:** five clues, one open and four to earn, one each.
- **3 players:** the exam already hangs on the board. Three to earn, one each.
- **2 players:** the exam and the gate log already hang on the board. Two to earn, one each. The team still has to see what the log clashes with.

I checked this table for all three culprits and all three team sizes: one answer is left with every clue, and at least two are left without any one of them.

## 10. Case file format

New in `data/cases/*.json`. All of it is host only, except the clue texts a role is given.

```json
"theme": "big_theft",
"shared": ["E01", "E02", "E03", "E07", "E13", "E29", "E30", "E42"],
"tasks": {"D7": {"title": "Lab test: something sticky", "prompt": "The lab wants to know what to look for."}},
"endings": [
  {
    "id": "marty", "who": "S3", "how": "M1", "why": "W1", "explanation": "...",
    "proof": {
      "who": [{"a": "E03", "b": "E04", "twine": "contradicts", "rules_out": ["S1", "S2"]}],
      "how": [{"a": "E12", "b": "E09", "twine": "supports", "rules_out": ["M2", "M3"]}],
      "why": [{"a": "E15", "rules_out": ["W2", "W3"]}]
    },
    "first_on_board": ["E09", "E04"],
    "evidence": [{"id": "E04", "hidden": true, "body": "...", "ways": ["D8", "J4", "J5"]}],
    "untrue": [], "half": [], "tasks": {"D16": {"options": []}}, "rooms": {"cctv": {}}
  }
]
```

- `proof` replaces `key_links`. Each step has one or two ends. A clue that rules something out alone says so with its own `rules_out`.
- `shared` lists the evidence of the case that is the same whoever did it. Everything else in the base case's `evidence` is only used when the case is dealt from seed 0, which is the case as it was first written (tests use that).
- `ways` lists the tasks (`D8`, `J4`) that can earn a clue, two or more for every needed one, and all from the clue's own department. A clue without `ways` comes from a side room or the front desk.
- `tasks`, next to `endings`, gives every mini game a name that says nothing about who did it. An ending's own `tasks` only fills in the signature mini game (D16): its three answers, with `"right": true` on one.
- Mini games that don't need the Lead's manual (the close look, the getaway route, the trail, the time of death, the leak and a second interview) can earn support but never a needed clue.
- `first_on_board` is the order in which clues hang on the board for 3 and 2 players.
- `rooms` is laid over the side rooms: what a suspect says when they crack, the lab sample, the camera footage, the phone tips. The questions and nervous habits in the Interrogation Room may not change, because anybody can look at them early.
- Not built yet, and needed from drawer C on: a step whose end is another step's result.
- The ladder is in `data/case_tiers.json`: `need`, `open`, `untrue`, `culprits`, and `deal` and `lead_deal` for the tasks per team size.
- A case without `endings` keeps working as it does now, so the drawers can change one at a time.

**Scoring:** the 15 points for links are shared over the steps of the proof, instead of over three key links.

## 11. Handing it in

Josh, 2026-12-24: the answer goes on the Supervisor's window, and the verdict comes back on his desk.

1. **The window.** The side window of the Supervisor's office has three places: WHO, HOW and WHY. The Lead picks an answer for each and tapes it up. The paper faces in, so he can read it and the office only sees the back.
2. **Changing your mind.** Until the third one is up, the Lead can swap any of them. The third is pressed on for 3 seconds with everybody watching ("FINAL ANSWER?"), and letting go cancels it. After that there is no way back. There is still one submission per case.
3. **The verdict.** The game fades to black. A lamp flickers on over the Supervisor's clean wooden desk. The three papers lie on it. His hand comes in and stamps them: a green SOLVED or a red FAILED. It never says which paper was wrong, because in the last two drawers that stays a secret.
4. **The photo.** Then everybody poses for the team photo, as before. The newspaper and the page with who found what come after it.

This replaces the Accusation Form on the Lead's computer. When the clock runs out there is nothing on the desk to stamp, so that goes straight to the photo. An answer that is taped up but not finished doesn't count.

## 12. What the validator checks

For every ending, at 2, 3 and 4 players, dealt 50 ways:

1. All needed clues together leave exactly one Who, one How and one Why.
2. Without any one of them, at least two answers are left.
3. The number of needed, open and earned clues matches the ladder.
4. Every player has a needed clue to earn, and no player holds a whole answer (at 3 and 4 players).
5. Every needed clue has two or more ways, and the dealt tasks can earn all of them.
6. The opening is the same in every ending, letter for letter.
7. Every lie and mistake can be shown false with clues from the same deal.
8. The paper is enough to hang the proof.
9. Every mini game looks the same whoever did it. Only what it earns may differ.

`python3 tools/case_proof.py --selftest` breaks a good case in 17 ways and checks that each one is noticed. `--read 001 marty` prints the needed clues of one ending for a cold read.

The validator trusts `rules_out`. It can't tell whether the words really prove it, so every case also gets a **cold read**: somebody who hasn't seen the answer gets only the needed clues and must reach the answer, then gets them with one missing and must not.

## 13. What it costs to write

Rough estimate: 12 to 15 clue texts for a new culprit in Easy and 25 or more in Unsolvable, so around 450 for the 27 new ones. The 18 culprits of today need their proof rewritten to the new count, most of all in D to F. No new menus and no new models are planned. If an ending does need one, it goes through `06_Model_Pipeline.md` and onto the art list.
