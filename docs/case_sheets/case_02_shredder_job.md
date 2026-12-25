# Case 002: The Shredder Job

**Category:** espionage · **Type:** Embezzlement · **Difficulty:** ★★☆☆☆☆ (B, medium) · **Est.:** 12 min · **Timer:** 13:00 · **Special:** A suspect has an obvious motive and is lying about something else · **Unlock:** 0 rep

## Briefing (everyone sees this)

Papyrus & Sons Paper Co. is $48,000 short ahead of Friday's audit. Last night someone shredded the accounts binder: payroll, invoices, petty cash, all of it. The shredder is now 'emotionally unavailable'.

- **Victim:** Papyrus & Sons Paper Co.
- **Location:** Papyrus & Sons, 2nd floor accounting office
- **Time window:** Binder last seen 17:30. Shredder found full at 08:00.

### Suspects (free pre-printed mugshots)

| | Name | Occupation | ID | Look |
|---|---|---|---|---|
| S1 | Linda Crane | Senior accountant | Badge 201 | Cardigan, reading glasses on a chain, calculator holster |
| S2 | Theo Marsh | Sales rep, 'Top Seller' (self-awarded) | Badge 202 | Shiny suit, too much hair gel, lucky dice keychain |
| S3 | Doug Pruitt | Office manager | Badge 203 | Short-sleeve dress shirt, green pen in pocket, aggressive mustache |

### Accusation options (each column is a separate pick; order is shuffled)

| Who | How | Why |
|---|---|---|
| Theo Marsh | Paid fake vendor invoices to a shell company | Revenge for being passed over for promotion |
| Doug Pruitt | Added a fake 'ghost' employee to payroll | Fund a secret side business |
| Linda Crane | Skimmed cash from the office safe | Pay off gambling debts |

## Lead Investigator (private)

**Suspect Files**

- **[E01] Statement: Linda Crane**  
  I left at 17:30 and I did not come back. Last week I found a payroll name I didn't recognize, Gus Tavish, and I told Doug. He said he'd 'look into it'. HR told me his new-hire forms went to the Records Archive: FINANCIAL, filed 3 Feb, box F-12.
  *Leads once packed: ask the Intelligence Analyst about Linda Crane*
- **[E02] Statement: Theo Marsh**  
  I left at a quarter to six, never came back, and made sales calls from my car until 9 p.m. Very dedicated. Ask anyone. Don't ask anyone at a casino.
  *Leads once packed: ask the Intelligence Analyst about Theo Marsh*
- **[E03] Statement: Doug Pruitt**  
  I left at 17:00 sharp, like always, and I never come back. I don't even know how the payroll software works. Home address: 14 Elm Street.
  *Leads once packed: ask the Intelligence Analyst about Doug Pruitt*
- **[E36] Interview: Doug Pruitt, about next week** · *hidden until unlocked by D19#3*  
  I've booked Monday off. And every day after Monday. It's a dental thing. The dentist asked me to bring two hundred buns.

**Theory Cards** and **Accusation Form** are tools, not evidence.

**Minigames** (one pick at a time; ✔ unlocks hidden evidence)

- **[D1] Build the timeline** (timeline, Suspect Files)  
  _Put the night in order. The gap says what to ask._  
  - Do you have a dog?: "DOUG PRUITT: Do you have a dog?
Yes, a beagle named... Rex. Definitely Rex. Not Gus."  
  - Where were you really at 21:00?: "THEO MARSH: Where were you really at 21:00?
...The Lucky Clover Casino. From 6 to close. I lost my car keys in a bet. Twice. But I didn't touch payroll."  
  - What did Doug say about Gus?: "LINDA CRANE: What did Doug say about Gus?
'I'll look into it.' Then he changed the subject to hot dogs. Twice."  
- **[D4] Warrant request (the judge signs one)** (warrant, Suspect Files)  
  _The judge will sign exactly one warrant today. The records go to Intel._  
  - Rollin' Kitchens customer file ✔ → E16 after 30s: "Warrant granted. The file reaches Intel in about 30 seconds."  
  - Theo's casino tab: "Granted. It's $3,400 and a pair of car keys. Not this case, though."  
  - The office coffee fund: "Denied. 'Leave the coffee fund alone.'"  
- **[D19] Catch the lie: Doug Pruitt, about next week** (lie, Suspect Files) · opens when Intelligence Analyst pins E06  
  _Doug has a wall calendar. He is standing in front of it._  
  - Is that a mustard stain? (locks 20s): "It's a brooch."  
  - Do you like parades? (locks 20s): "Who told you about the parade? I mean yes."  
  - Any plans for next week? ✔ → E36: "Next week? I'm away. From Monday. It's nothing..."  


## Forensics Specialist (private)

**Print Compare**

- **[E08] Prints on the shredder bin lid**  
  Clear thumb print on the inside of the shredder bin lid. Compare against the 3 suspect print cards.
  *Leads once packed: dust the binder rings too (D5)*
  *Print Compare answer (shown to Forensic only after they pick): matches Doug Pruitt.*
- **[E17] Clean lift: payroll binder rings** · *hidden until unlocked by D5#3, D20#3*  
  A clean thumb print on the empty binder rings, inked green. Compare against the 3 suspect print cards.
  *Print Compare answer (shown to Forensic only after they pick): matches Doug Pruitt.*
- **[E38] Print on the shredder mug** · *hidden until unlocked by J1*  
  A mug left on top of the shredder, with an inch of coffee in it. The office machine only makes that blend after 19:00. One clean thumb on the back.
  *Print Compare answer (shown to Forensic only after they pick): matches Doug Pruitt.*

**Evidence Exam**

- **[E09] Reassembled shred strips**  
  Partial page: 'PAYROLL APPROVAL - EMP: G. TAVISH - APPROVED: D.P.' Signed in green ink.
  *Leads once packed: look closer at the strips (D6)*
- **[E18] Detail: doodle on a shred strip** · *hidden until unlocked by D6#1*  
  On one strip, in the margin: a doodle of a hot dog truck named 'GUS'S DOGS', drawn in green gel ink.
- **[E43] What is left of the binder**  
  Four empty rings and two kilos of confetti. Payroll, invoices and petty cash, all mixed. The lab calls it 'the salad'. Tag on the bag: 'Lost and found is in the CCTV locker, code 582. STOP ASKING.'

**Lab Request**

- **[E10] Lab: ink on Tavish timesheet** · lab result arrives after 45s  
  Green gel ink, brand 'Executive Envy'. The supply closet log shows only one person orders this pen.
- **[E19] Lab result: 'Gus Tavish' W-4 signature** · *hidden until unlocked by D7#1*  
  Pen pressure, slant and the loopy capital G match Doug Pruitt's signature on the office supply orders. Gus Tavish writes exactly like Doug.
- **[E26] Lab sequence: 'Gus Tavish' W-4** · *hidden until unlocked by forensics lab*  
  The green thumb smudge is gel ink pressed in while wet, the pen the supply closet orders for one person. The back of the form carries a desk-blotter imprint: 'OFFICE MANAGER - IN TRAY'.
- **[E34] Lab result: the payroll keyboard** · *hidden until unlocked by D17#1*  
  The G, U and S keys are worn smooth and smell of mustard. A label underneath gives the password hint: 'my dog'. Somebody knows this software very well.
- **[E37] Smudged lift: binder rings** · *hidden until unlocked by D5#2*  
  A bit of a pinky, too small to compare. It has some green ink on it. The lab won't rule out a raccoon.
- **[E39] Lab: scratches on the cabinet** · *hidden until unlocked by J2*  
  The payroll cabinet was forced open with a pair of deluxe grill tongs. The tongs were in the office manager's desk, in a drawer marked 'STATIONERY'.

**Minigames** (one pick at a time; ✔ unlocks hidden evidence)

- **[D5] Lift the print: binder rings** (lift, Print Compare)  
  _Brush it clean. Tell the Lead what you see._  
  - Lift 1: shredder dust smear (locks 15s): "Confetti. Beautiful, useless confetti."  
  - Lift 2: a partial pinky → inconclusive, E37: "Too small. Could be anyone's pinky. Could be a raccoon."  
  - Lift 3: full green-inked thumb ✔ → E17: "Clean lift! It's in Print Compare now."  
- **[D6] Examine: reassembled shred strips** (hotspot, Evidence Exam)  
  _Zoom in and click the spot that matters._  
  - The margin doodle ✔ → E18: "That's a doodle. A very specific doodle. Detail note added."  
  - The approval line (locks 10s): "'APPROVED: D.P.' Already in the notes."  
  - A coffee ring: "Coffee. Hazelnut. Someone has taste."  
- **[D7] Lab test: 'Gus Tavish' W-4 form** (labtest, Lab Request)  
  _Pick one test. The wrong test wastes the lab's 45 seconds._  
  - Handwriting analysis ✔ → E19 after 45s: "Sample sent. The lab will print the result when it's back."  
  - Fibers (locks 45s): "Office carpet fibers. Every form in the building has them."  
  - Blood / DNA (locks 45s): "Mustard. It's mustard. The lab is hungry now."  
- **[D17] Lab test: the payroll keyboard** (labtest, Lab Request) · opens when Lead Investigator pins E03  
  _It's a normal keyboard. It smells of lunch. Pick one test._  
  - Key wear and stains ✔ → E34 after 45s: "Sample sent. The lab will print the result when it's back."  
  - Fibers (locks 30s): "Cat hair. The office has no cat. Another day, another case."  
  - Blood / DNA (locks 30s): "One sneeze. Theo's. It was a loud one."  
- **[D20] Clean it up: binder rings** (labtest, Lab Request) · opens when D5 comes back inconclusive  
  _The lift was a mess. The lab knows three ways to rescue it._  
  - Make the pinky bigger (locks 20s): "It is now a large pinky. Still a raccoon, possibly."  
  - Ask the raccoon (locks 20s): "The raccoon wants a lawyer."  
  - Follow the green ink ✔ → E17 after 30s: "The ink runs round to a full thumb. A clean print is on its way."  

- **[J1] Shredder mug: "World's Best Boss"** (exam, exam table in the Forensics Lab) → E38 (Print on the shredder mug)  
  - Turn the mug. Shine the lamp. Click the print. Smear A ("Relish. Sweet relish.") / **Fingerprint** ✔ ("Ridges! That's a fingerprint.") / Smear B ("Shredder dust. It's everywhere.")  
  - Photograph it dead centre (a sloppy shot is INCONCLUSIVE; take another)  
  - Whose print is it? Linda Crane ("Look at the middle. It turns the wrong way.") / Theo Marsh ("The ridges don't meet.") / **Doug Pruitt** ✔ ("Ridge for ridge. It's a match.")  

- **[J2] Scratches on the payroll cabinet** (compare, Lab Request) → E39 (Lab: scratches on the cabinet)  
  - Somebody shredded the note that came with it. Put it back together (mini game)  
  - What opened this drawer? Linda's calculator holster ("Too close together. It's innocent, and so is the holster.") / **Grill tongs, deluxe** ✔ ("Two teeth, a gap, two teeth. Tongs.") / Theo's lucky dice ("Even gaps. These scratches limp.")  


## Intelligence Analyst (private)

**Comms**

- **[E07] Email: Linda to Doug (3 days ago)**  
  Doug, who is Gus Tavish? I can't find his HR file, his desk, or anyone who has met him. - Linda
- **[E33] Audit memo: the office manager's copy** · 19:14 · *hidden until unlocked by D16#3*  
  Audit memo, copy sent to Doug Pruitt. Opened 19:13, printed 19:14.  
  Unsent reply in drafts: 'Gus Tavish can't make the audit. Gus is on holiday. Gus is allergic to audits.'

**Records**

- **[E05] Payroll deposits: 'Gus Tavish'**  
  $4,000 monthly for 12 months to account #8812, holder G. Tavish. Account mailing address: 14 Elm Street.
  *Leads once packed: follow the money in that account (J3)*
- **[E06] Account #8812 outgoing payment**  
  $46,500 to 'Rollin' Kitchens Inc.', memo: 'food truck chassis + hot dog grill, deluxe'.
- **[E16] Warrant: Rollin' Kitchens customer file** · *hidden until unlocked by D4#1*  
  Customer: Douglas Pruitt, 14 Elm Street. Truck name: 'GUS'S DOGS'. Paid from account #8812. Opening day: next Monday. Note: 'Customer asked us to keep this quiet from his job.'
- **[E20] MATCH: Gus's pay → food truck** · *hidden until unlocked by D8#3*  
  Account #8812 received $48,000 as 'Gus Tavish' payroll.  
  The same account paid $46,500 to Rollin' Kitchens Inc.  
  Gus Tavish's wages bought a food truck.
- **[E21] Vehicle registration: food truck** · *hidden until unlocked by J3*  
  Food truck 'GUS'S DOGS'. Registered owner: Douglas Pruitt, 14 Elm Street. Insurance listed under 'side business'.
- **[E28] Locker: G. Tavish bank card** · *hidden until unlocked by cctv locker*  
  Bagged in the CCTV evidence locker (lost and found): a debit card in the name G. TAVISH. The PIN is written on the back. In green gel ink.
- **[E29] Archive: payroll setup, G. Tavish** · *hidden until unlocked by archive*  
  Payroll setup form for 'Gus Tavish', filed 3 Feb. Direct deposit to account #8812. Emergency contact: Doug Pruitt. Relationship: 'cousin? friend. Colleague. Just put friend.' Approved: D.P., in green gel ink.
- **[E41] Forum post: 'GusDad14'** · *hidden until unlocked by J5*  
  GusDad14 on GrillTalk: 'If you pay somebody who is really a dog, is that a crime? The dog is real. Asking for me.' Sent from the office manager's computer.

**Surveillance**

- **[E04] Building keycard log** · 19:12  
  17:00 Badge 203 OUT  
  17:31 Badge 201 OUT  
  17:45 Badge 202 OUT  
  19:12 Badge 203 IN  
  20:05 Badge 203 OUT
- **[E27] CCTV: two Dougs at 19:15** · 19:15 · *hidden until unlocked by cctv scrub*  
  At 19:15 Doug is signing out at the lobby desk on CAM 02 and feeding the payroll binder into the shredder on CAM 03. The lobby clip is a loop: the wall clock in it says 17:15 and the same moth hits the lamp twice. Somebody patched the lobby feed with footage from when he really left.
- **[E40] Still: the back stairs** · 20:01 · *hidden until unlocked by J4*  
  A frame from the back stairs at 20:01. Doug Pruitt is carrying two bags of shredded paper and whistling. One bag has a hole in it.

**Minigames** (one pick at a time; ✔ unlocks hidden evidence)

- **[D8] Find the fake: lost property** (crossref, Records)  
  _One thing on the tray isn't real._  
  - Badge 201 OUT 17:31 + Linda's email (locks 15s): "They line up: Linda asked questions, then went home. Not a crime. Usually."  
  - Badge 202 OUT 17:45 + Theo's 'sales calls': "No match. Theo's 'sales calls' appear in no log anywhere."  
  - #8812 deposits + #8812 outgoing payment ✔ → E20: "MATCH! Printing a card for the board."  
- **[D11] Phone trace: numbers from the logs** (phone, Comms)  
  _Dial a number. You can call each one._  
  - Elm Street post office: ""I keep delivering bank letters for a 'Gus Tavish' to the Pruitt house. Nobody named Gus lives there. There's a dog named Gus, though.""  
  - Rollin' Kitchens: ""Calling for Mr. Pruitt about the hot dog grill upgrade. Oh, wrong number? Tell him the relish dispenser is in.""  
  - Lucky Clover Casino: ""Lucky Clover. Theo? He's here right now. He just bet his tie.""  
- **[D16] Leak trace: the audit memo** (leak, Comms) · opens when Field Investigator pins E14  
  _Linda sent three copies, each with its own typo. One was printed beside the shredder. Ask Field what it says._  
  Decided by: E14 "Firday" (Field Investigator)  
  - Linda (locks 15s) [The audit is on Friday. Bring all your reciepts. The payroll binder stays on the shelf.]: "Linda's own copy. She checked it with a calculator."  
  - Theo (locks 15s) [The audit is on Friday. Bring all your receipts. The payroll binder stays on the shlef.]: "Theo never opened it. He never opens anything."  
  - Doug ✔ → E33 [The audit is on Firday. Bring all your receipts. The payroll binder stays on the shelf.]: "That's the one by the shredder. Print log and drafts attached."  

- **[J3] Who is behind account 8812?** (finance, Records) → E21 (Vehicle registration: food truck)  
  - Gus Tavish's account. Where do we start? **Who opened it?** ✔ ("Security question: 'My dog?' Answer: 'Gus'.") / Cash withdrawals ("None. They don't want cash. They want a truck.") / Interest earned ("Twelve cents. Not a motive.")  
  - Rollin' Kitchens has three lines. Which one? Hot dog grill ("The Deluxe. Of course it's the Deluxe.") / Relish dispenser ("Pending. It's 'on order'.") / **Food truck** ✔ ("It comes with a registration.")  
  - Who is the truck registered to? Gus Tavish ("No such person. There is such a dog.") / **Doug Pruitt** ✔ ("14 Elm Street. The dog lives there too.") / Papyrus & Sons ("They own 900 staplers and no trucks.")  

- **[J4] Who carried out the bags?** (cctv, Surveillance) → E40 (Still: the back stairs)  
  - Where do we look? Lucky Clover Casino ("Theo, losing his car keys.") / Town hall ("Closed. Even the pigeons left.") / **Papyrus & Sons** ✔ ("That's the one.")  
  - Which camera? Lobby ("The same moth, twice.") / **Back stairs** ✔ ("That's the one.") / Roof ("The same pigeon.")  
  - Tape 19:50-20:10, Back stairs: capture between 20:00 and 20:03  
  - Who is it? Linda Crane ("No. Look at the clothes.") / Theo Marsh ("No. Look at the clothes.") / **Doug Pruitt** ✔ ("That's them. Print it.")  

- **[J5] Who is asking about grills?** (search, Records) → E41 (Forum post: 'GusDad14')  
  - Which site? PaperPeople ("Forty posts about paper. One like.") / Dice Friends ("Theo. Theo. Theo again.") / **GrillTalk forum** ✔ ("Somebody new and very excited.")  
  - Which post is odd? **'Is it a crime if he's a dog?'** ✔ ("Posted from the office. Green pen in the photo.") / 'Best tongs?' ("Three hundred replies. All angry.") / 'Onions: yes or no' ("Yes.")  


## Field Investigator (private)

**Witness Statements**

- **[E11] Witness: Rosa, cleaning crew** · 19:30  
  The manager's car was in the lot around 7:30. Space 3. It has a bumper sticker that says 'I'd rather be grilling'.
  *Leads once packed: ask Rosa one more thing (J6)*
- **[E12] Witness: Lucky Clover Casino bartender** · 18:00  
  Theo? He was here from 6 p.m. to close. Lost his car keys in a bet. Then won them back. Then lost them again.
- **[E15] Interview: Doug Pruitt (cracked)** · *hidden until unlocked by interview S3*  
  Fine. I came back at 19:12. To shred. Recreationally. It's relaxing. Who is Gus? Gus is my dog. I mean Gus is an employee. A very good employee. Who is a dog.
- **[E22] Signed statement: Rosa, cleaning crew** · 19:30 · *hidden until unlocked by J6*  
  Mr. Pruitt was in accounting at 7:30, feeding the shredder like it owed him money. He told me to skip his office tonight. He never tells me to skip anything.
- **[E24] Interview: Linda Crane (rattled)** · *hidden until unlocked by interview S1*  
  I kept a photocopy of the payroll page before it went missing. Gus Tavish's home address is 14 Elm Street. I didn't push it because I wasn't sure whose house that was. Now I think I am.
- **[E25] Interview: Theo Marsh (rattled)** · *hidden until unlocked by interview S2*  
  I wasn't making sales calls, I was at the Lucky Dice. I drove back for my phone around 19:20 and the shredder was running in accounting. Doug's car was in the lot. Doug never stays late. Doug barely stays on time.
- **[E30] Witness: Mr. Fenwick, guard next door** · 18:30  
  Ms. Crane's car was in your lot at half past six, lights on, engine running. Space 1, I'd swear to it. I watch that lot every night.
- **[E31] Signed statement: Mr. Fenwick** · *hidden until unlocked by J7*  
  Space 1, counting from the street end. Oh, you count from the door end? Then my space 1 is the flower van. It lives there. Also I was watching the game on my phone. Overtime. Big overtime.
- **[E32] Sealed statement: Linda Crane's neighbor** · 17:50 · *hidden until unlocked by visitor at the front desk*  
  Linda's car pulled into her driveway at ten to six and stayed there all night. I know because it was blocking my bins. I left a note on it at eight and another at nine. Both notes were still there in the morning. So was the car.
- **[E35] Witness follow-up: Rosa, about the bins** · 20:00 · *hidden until unlocked by D18#2*  
  There were two bags of confetti by the back stairs at eight. Mr. Pruitt carried them out himself. He said they were for a parade. There was no parade. I checked.

**Scene Photos**

- **[E14] Scene photo: accounting office**  
  Overflowing shredder, payroll binder rings empty on the floor, a green pen under the desk. Beside the shredder, a printed memo: 'The audit is on Firday.'
  *Leads once packed: go and look round the scene (J8)*
- **[E23] Close-up: green pen under the desk** · *hidden until unlocked by J8*  
  The green pen under the desk has a label-maker sticker: 'D. PRUITT - DO NOT TOUCH - THIS MEANS YOU, THEO'.
- **[E42] ID report: the car in the lot** · *hidden until unlocked by J9*  
  Big, brown, a sticker that says 'I'd rather be grilling', and a strong smell of onions. Rosa's description fits one car on the staff list: Doug Pruitt's.

**Location Map**

- **[E13] Town map and parking chart**  
  Parking: space 1 Linda Crane, space 2 Theo Marsh, space 3 Doug Pruitt. Residences: 14 Elm Street = Pruitt residence. No 'Tavish' at any town address.
  *Leads once packed: check the driving times (D14)*

**Minigames** (one pick at a time; ✔ unlocks hidden evidence)

- **[D14] Alibi travel check** (travel, Location Map)  
  _Pick a route. The map shows walking, bike and car times._  
  - Office → 14 Elm Street: "Drive 8 min. Out at 17:00, home by 17:08, back for 19:12 with time to spare."  
  - Office → Lucky Clover Casino: "Drive 20 min. Theo left at 17:45 and the bartender has him by 18:00. It checks out."  
  - Parking space 3 → accounting office: "Walk 1 min."  
- **[D18] Re-interview: Rosa, about the bins** (reinterview, Witness Statements) · opens when Forensics Specialist pins E09  
  _Rosa has emptied every bin in this building. Twice._  
  - How's your back? (locks 20s): "Worse. Thank you for asking."  
  - Where did all the shreds go? ✔ → E35: "Hm. Now there's a story..."  
  - Who leaves the most mess? (locks 20s): "Whoever eats at the printer."  
- **[D21] Follow the details: who saw it?** (faces, Witness Statements)  
  _Somebody saw it happen. Find their face._  
  - The face that fits ✔ → next hop: "It's Rosa! You can ring them now."  

- **[J6] Interview: Rosa, cleaning crew** (witness, Witness Statements) → E22 (Signed statement: Rosa, cleaning crew)  
  - Phone a witness (mini game), then 3 questions. Needs 2 good ones and the last one. SURE with all 3 good and nobody hung up on  
  - Ask: What do you clean first? ("The coffee machine. Out of pity.") / Do they pay you well? ("They pay me in pens.") / **Which floor were you on?** ✔ ("Second. Right outside accounting.")  
  - Ask: **Were the lights on?** ✔ ("One. Accounting. And a lot of humming.") / Do you like your boss? ("I like his bins. They're honest.") / What's on your trolley? ("Everything. And a sandwich.")  
  - Ask: What's the worst office to clean? ("Sales. Theo leaves lottery tickets everywhere.") / **Did you see anyone inside?** ✔ ("Yes. Let me tell you...") / Can you clean my desk? ("No.")  

- **[J7] Interview: Mr. Fenwick, guard next door** (witness, Witness Statements) → E31 (Signed statement: Mr. Fenwick)  
  - Phone a witness (mini game), then 3 questions. Needs 2 good ones and the last one. SURE with all 3 good and nobody hung up on  
  - Ask: **How long did you look?** ✔ ("A second or so. I was busy.") / Do you know everyone here? ("By their shoes.") / Do you work every evening? ("It feels like it.")  
  - Ask: What did you have for lunch? ("That's between me and the fridge.") / **Did she say anything?** ✔ ("No. Which isn't like her, now I think of it.") / Can you spell your name? ("Yes.")  
  - Ask: Did you see the driver? ("Nope. Tinted windows. Very mysterious car.") / **Which end do you count the spaces from?** ✔ ("The street end. Everybody does. Don't they?") / Do you like Ms. Crane? ("She brings me muffins. Bran. I don't like bran.")  

- **[J8] Scene visit: the accounting office** (scene, Scene Photos) → E23 (Close-up: green pen under the desk)  
  - Search the scene (mini game) finds Back stairs: The bottom step ("Confetti. Tiny payroll confetti."); Parking lot: Space 3 ("A drip of mustard, still wet."); Accounting: Under the desk ("A green pen, with a label on it.")  

- **[J9] Whose car was it?** (identify, Scene Photos) → E42 (ID report: the car in the lot)  
  - Rosa saw it at half past seven. What fits the description? (mini game) finds **Doug's car**: Big and brown, Grill sticker, Smells of onions  

## Interrogation Room (Field interviews 1 of 3 suspects; the Lead behind the glass sees their nerves)

Ask the sore question the way the chart in the manual says: once in 2 rounds (easy) or twice in 3 (tricky, brutal) and they crack. In brutal drawers they want a lawyer after 2 mistakes.

**Linda Crane** · cracks → E24 (Interview: Linda Crane (rattled)): "Fine. I kept a copy. I'll tell you what's on it."  
- Round 1: sore = "Who has a key to accounting?" · why: _She touches the key ring on her calculator holster whenever keys come up._  
  lie: "Keys? I don't hand out keys. I barely hand out staples." · calm: "I left at 17:30. My bus is at 17:42. I have never missed it."  
- Round 2: sore = "Who is Gus Tavish?" · why: _Her lips go tight every time someone says 'Gus'._  
  lie: "I only asked about him once. Once is not a lot. It's the minimum." · calm: "What was in it? Numbers. They were very happy there."  
- Round 3: sore = "Passed over for anything lately?" · why: _She adjusts her glasses chain whenever promotions come up. Hard._  
  lie: "Promotions? I never think about promotions. Not at night. Not at three in the morning." · calm: "My money is fine. It's in a spreadsheet. Colour-coded."  

**Theo Marsh** · cracks → E25 (Interview: Theo Marsh (rattled)): "Okay, okay. I wasn't making sales calls. But I saw something."  
- Round 1: sore = "Where were you at 19:12?" · why: _He rattles his lucky dice keychain whenever anyone says a time._  
  lie: "19:12? On the phone. Selling. Hard. Very hard selling." · calm: "I left late. Dedicated. Check my call log. Please don't check my call log."  
- Round 2: sore = "Who touched the binder?" · why: _He checks his hair in the window whenever the binder comes up._  
  lie: "Never touched it. Never even seen it. Is it nice? I bet it's nice." · calm: "Gus? Never met him. Is he in sales? He's not beating my numbers."  
- Round 3: sore = "Any money trouble?" · why: _He spins his dice whenever money comes up. Snake eyes, twice._  
  lie: "Money trouble? I'm Top Seller. It says so on my mug. I bought the mug." · calm: "Side business? I barely have a front business."  

**Doug Pruitt** · cracks → E15 (Interview: Doug Pruitt (cracked)): "Can we take a break? I need to walk my dog. My employee. My dog."  
- Round 1: sore = "Where were you at 19:12?" · why: _He clicks his green pen whenever 19:12 comes up. Click click click._  
  lie: "I was home by 17:15. Watching a documentary. About shredders. No. About dogs." · calm: "I leave at 17:00 sharp. Everybody knows that. It's my brand."  
- Round 2: sore = "Who is Gus Tavish?" · why: _His mustache twitches every time someone says 'Gus'._  
  lie: "Gus? Good boy. Worker. Good worker. Never late. Never seen. Very private." · calm: "It was a binder. It had rings. That's all anybody can say about a binder."  
- Round 3: sore = "Got a side business?" · why: _He licks his lips whenever food or a side business comes up._  
  lie: "Side business? I have one job. And one hot dog. For lunch. A normal amount of hot dogs." · calm: "I'm the office manager. I don't need money. I have the supply closet."  

## Forensics Lab (Forensic runs one sample per case; wrong pick locks 10 s, wrong reagent order foams over for 20 s)

**Sample:** Ink from the 'Gus Tavish' W-4 · unlocks → E26 (Lab sequence: 'Gus Tavish' W-4) · monitor: Match 87.4% · EXECUTIVE ENVY GREEN  
1. Microscope: _Under the lens: glossy green gel ink, pooled in the loops. Which reference matches?_ Ballpoint, blue, office stock / Felt tip, black, from Theo's desk / **Gel, green, 'Executive Envy'** ✔  
2. UV sweep: _Sweep the UV lamp over the W-4. Swab what the signer left behind._ **Thumb smudge in green ink (glows)** ✔ / Coffee ring (dull brown) / Correction fluid (bright white, everywhere)  
3. Reagents: _Sticky note: 'Fixative goes on last or the ink runs. Separator is never first.'_ Order: Solvent → Separator → Fixative

## CCTV Room (Intel scrubs 3 feeds, marks the frame, names who is in two places; wrong guess locks 10 s)

**Window:** 18:50 to 19:50 · marks: 19:00 / **19:15** ✔ / 19:40 · in two places: **Doug Pruitt** · unlocks → E27 (CCTV: two Dougs at 19:15)  
- CAM 01 Parking lot (lot): cardigan, glasses on a chain 18:54-19:03; short sleeves, green pen, mustache 19:07-19:11; short sleeves, green pen, mustache 19:34-19:42  
- CAM 02 Lobby (hall): cleaning crew, cart 18:55-19:06; short sleeves, green pen, mustache 19:12-19:18  
- CAM 03 Accounting (room): short sleeves, green pen, mustache 19:12-19:30; cleaning crew, cart 19:36-19:50  
- Evidence locker: code **582**, printed on E43 (What is left of the binder, Forensics Specialist) · unlocks → E28 (Locker: G. Tavish bank card)

## Records Archive (any role cranks open an aisle, picks a shelf, then a box; wrong box locks 3 s, 1 in 3 wrong boxes is a misfiled gag)

**Clue:** E01 (Statement: Linda Crane, Lead Investigator) · aisle **Financial** · filed 3 Feb → shelf **bottom (Jan to Apr)** · boxes: F-11 / **F-12** ✔ / F-15 · unlocks → E29 (Archive: payroll setup, G. Tavish)

## Phone tip-offs (whoever answers hears one)

- "Hi, this is the Elm Street mail carrier. I keep delivering bank letters for a 'Gus Tavish' to the Pruitt house. Nobody named Gus lives there. There's a dog named Gus, though."
- "Rollin' Kitchens here, calling for Mr. Pruitt about the hot dog grill upgrade. Oh, wrong number? Sorry. Tell him the relish dispenser is in."

---

## GM answer key (do not show players)

**Solution:** Doug Pruitt · Added a fake 'ghost' employee to payroll · Fund a secret side business

Doug Pruitt invented employee 'Gus Tavish', paid him $4,000 a month for a year into an account mailed to Doug's own house, and used it to buy a food truck. When Linda asked who Gus was, Doug came back at 19:12 and shredded the payroll binder.

**Contradictions** (nobody is told: the team says so with red twine)

| Items | Kind | Note |
|---|---|---|
| E03 ↔ E04 | lie | Doug says he left at 17:00 and never came back; badge 203 re-entered at 19:12. |
| E03 ↔ E09 | lie | Doug says he can't use payroll; the shredded approval is initialed D.P. |
| E02 ↔ E12 | red_herring | Theo lied about working late to hide that he was gambling. |
| E03 ↔ E40 | lie | Doug says he left at 17:00 sharp. At 20:01 he's on the back stairs with the binder in two bags. |

**Same Event, Two Views (host only; strung together they flag ?!)**

- **V1: Where was Theo after 18:00?** E02 (Statement: Theo Marsh, Lead Investigator) vs E12 (Witness: Lucky Clover Casino bartender, Field Investigator): **E12 is right**, explained by E25 (Interview: Theo Marsh (rattled)). Theo says he worked late; the casino bartender says he was there from 18:00. Theo's own interview admits the casino.
- **V2: Was Linda Crane's car in the lot at 18:30?** E30 (Witness: Mr. Fenwick, guard next door, Field Investigator) vs E04 (Building keycard log, Intelligence Analyst): **E04 is right**, explained by E31 (Signed statement: Mr. Fenwick). Fenwick counts spaces from the other end: his 'space 1' is the flower van. Linda's badge was out at 18:30.

**Unreliable witnesses**

- E30 (Witness: Mr. Fenwick, guard next door): tell E31 via J7 (wrong_spot). Fenwick counts parking spaces from the street end and was watching the game.

**Doubtful mark → verification lead**

- E30 (Witness: Mr. Fenwick, guard next door) → Field Investigator: Call Mr. Fenwick (Witness Statements).
- E04 (Building keycard log) → Intelligence Analyst: Re-check the keycard log (Camera and Keycard Logs).
- E02 (Statement: Theo Marsh) → Field Investigator: Ask around about where Theo spent the evening (Witness Statements).
- E12 (Witness: Lucky Clover Casino bartender) → Lead Investigator: Ask Theo where he really was (Suspect Files).

**Not true** (P27-03: what belongs in the NOT TRUE corner of the board, 5 points each up to 10)

- E02 (Statement: Theo Marsh, Lead Investigator), lie: At the casino, losing his car keys. Shown by E12 (Witness: Lucky Clover Casino bartender)
- E03 (Statement: Doug Pruitt, Lead Investigator), lie: Came back at 19:12 to shred. Shown by E04 (Building keycard log)
- E30 (Witness: Mr. Fenwick, guard next door, Field Investigator), mistake: He counted from the wrong end. Shown by E31 (Signed statement: Mr. Fenwick)
- Half true, so no points either way: E15 (Interview: Doug Pruitt (cracked)); E29 (Archive: payroll setup, G. Tavish); E33 (Audit memo: the office manager's copy); E36 (Interview: Doug Pruitt, about next week); E41 (Forum post: 'GusDad14')

**Key links (score bonus)**

- **WHO:** E03 (Statement: Doug Pruitt, Lead Investigator) —contradicts→ E04 (Building keycard log, Intelligence Analyst)
- **HOW:** E09 (Reassembled shred strips, Forensics Specialist) —linked→ E14 (Scene photo: accounting office, Field Investigator)
- **WHY:** E06 (Account #8812 outgoing payment, Intelligence Analyst) —supports→ E11 (Witness: Rosa, cleaning crew, Field Investigator)

## The 3 ways it could have happened

Everything above is how the case was first written. In a real game one of these is dealt (theme: inside job). The mini games that can earn a clue are in brackets.

### Doug Pruitt

Added a fake 'ghost' employee to payroll. Fund a secret side business. Doug Pruitt invented employee 'Gus Tavish', paid him $4,000 a month for a year into an account mailed to Doug's own house, and used it to buy a food truck. Gus is his dog. When Linda asked who Gus was, Doug came back at 19:12 and shredded the binder.

- **WHO:** E03 (Statement: Doug Pruitt) contradicts E04 (Building keycard log). Rules out Linda Crane and Theo Marsh.
- **HOW:** E09 (Report: the office safe) supports E14 (Scene photo: the vendor list). Rules out Paid fake vendor invoices to a shell company and Skimmed cash from the office safe.
- **WHY:** E36 (HR file: this year's promotion) supports E16 (Reply from the casino). Rules out Pay off gambling debts and Revenge for being passed over for promotion.
- On the board already: E09 with 3 players, E04 too with 2

| | Clue | Earned by | Says |
|---|---|---|---|
| **needed** | E04 Building keycard log (intel) | D8, J4, J5 | 17:00 Badge 203 OUT / 17:31 Badge 201 OUT / 17:45 Badge 202 OUT / 18:02 Badge 202 IN / 18:09 Badge 202 OUT / 19:12 Badge 203 IN / 19:15 Shredder ON / 19:58 Shredder JAMMED / 20:05 Badge 203 OUT / No other badge was used. Every other door was locked. |
| **needed** | E09 Report: the office safe (forensic) | D7, D17, J2 | Sealed since the last count, and the seal has not been touched. Every banknote is there, down to the last cent. Also inside: one cheese sandwich, 2019. Nobody has ever skimmed anything out of this safe, not even the sandwich. |
| **needed** | E14 Scene photo: the vendor list (field) | D14, J8, J9 | Fourteen companies send this office bills. We knocked on all fourteen doors. Fourteen real shops, with real people and real paper. The list was pinned up with a printed memo: 'The audit is on Firday.' |
| **needed** | E36 HR file: this year's promotion (lead) | D1, D4, D19 | One promotion this year. Linda Crane asked for it, and Linda Crane got it. She starts on Monday. Theo Marsh was asked first and said it sounded like work. Doug Pruitt said he is 'already at the top'. All three signed the cake. |
| **needed** | E16 Reply from the casino (intel) | J3, D11 | The Lucky Clover has been through its books. 'Nobody at Papyrus & Sons owes us or anybody else a cent. Mr. Marsh did, until Tuesday. Then he won. We were all very surprised. We framed the dice.' |
|  | E17 Print from the binder rings (forensic) | D5, J1 | A clean thumb on the empty binder rings, inked green. Hold it against the three print cards. |
|  | E19 Lab result: a payroll signature (forensic) | J2, D7, D17 | The strip says 'EMPLOYEE: G. TAVISH. APPROVED.' in green gel ink, brand 'Executive Envy'. The supply closet has one customer for that pen. The employee and the boss who approved him have the same handwriting. |
|  | E41 Forum post: 'GusDad14' (intel) | J5 | GusDad14 on GrillTalk: 'If you pay somebody who is really a dog, is that a crime? The dog is real. Asking for me. Also, how many buns for an opening day?' |
|  | E33 Audit memo: who printed it (intel) | D16 | The copy with 'Firday' in it was opened at 19:13 and printed at 19:14. Unsent reply in drafts: 'Gus Tavish can't make the audit. Gus is on holiday. Gus is allergic to audits.' |
|  | E22 Signed statement: Rosa, cleaning crew (field) | J6 | Half past seven, a man with a big mustache was feeding the shredder like it owed him money. He told me to skip accounting tonight. He never tells me to skip anything. |
|  | E23 Close-up: under the desk (field) | J8, J9, D14 | A green pen, with a label-maker sticker: 'DO NOT TOUCH. THIS MEANS YOU, THEO.' Next to it: one dog biscuit, in a payslip envelope. |
|  | E15 Interview: Doug Pruitt (cracked) (field) | a side room or the visitor | Fine. I came back. To shred. Recreationally. It's relaxing. Who is Gus? Gus is my dog. I mean Gus is an employee. A very good employee. Who is a dog. |
|  | E24 Interview: Linda Crane (rattled) (field) | a side room or the visitor | I looked for Gus for a week. No desk. No lunch in the fridge. No complaints about the coffee. Everybody complains about the coffee. So he isn't anybody. |
|  | E25 Interview: Theo Marsh (rattled) (field) | a side room or the visitor | Okay. No sales calls. I went back for my phone at six, and then I was at the Lucky Clover until it closed. I won. I WON. Nobody has asked me about it. Please ask me about it. |
|  | E26 Lab sequence: the 'Tavish' form (forensic) | a side room or the visitor | Under UV the signature on Gus Tavish's hiring form is a paw print. Somebody held the paw. There's mustard on the somebody. |
|  | E27 CCTV: two Dougs at 19:15 (intel) | a side room or the visitor | At 19:15 Doug is signing out at the lobby desk on CAM 02 and feeding a binder into the shredder on CAM 03. The lobby clip is a loop: the clock in it says 17:15 and the same moth hits the lamp twice. |
|  | E28 Locker: G. Tavish bank card (intel) | a side room or the visitor | From the evidence locker: a debit card for account #8812, in the name G. TAVISH. The PIN is on the back in green ink. There are tooth marks on one corner. Small, happy ones. |
|  | E29 Archive: payroll setup, G. Tavish (intel) | a side room or the visitor | Hiring form for Gus Tavish, filed 3 Feb. Address: 14 Elm Street. Skills: 'sit, stay'. Reason for joining: 'food truck'. Emergency contact: Doug Pruitt. Relationship: 'best friend'. |
|  | E32 Sealed statement: Linda Crane's neighbor (field) | a side room or the visitor | Linda's car pulled into her driveway at ten to six and stayed there all night. I know because it was blocking my bins. I left a note on it at eight and another at nine. Both notes were still there in the morning. So was the car. |

### Linda Crane

Paid fake vendor invoices to a shell company. Revenge for being passed over for promotion. Linda Crane had been Senior accountant for eleven years and was passed over for Head again. She set up a shell company called Eleven Years Ltd. and paid its invoices for 'staples, emotional'. She never spent a cent of it. When the audit was announced she came back at 19:12 and shredded the binder. Gus Tavish is a real temp. She only asked about him so that everybody would look at Gus.

- **WHO:** E01 (Statement: Linda Crane) contradicts E04 (Building keycard log). Rules out Theo Marsh and Doug Pruitt.
- **HOW:** E09 (Report: the office safe) supports E14 (Scene photo: Gus Tavish). Rules out Added a fake 'ghost' employee to payroll and Skimmed cash from the office safe.
- **WHY:** E36 (HR check: side businesses) supports E16 (Reply from the casino). Rules out Pay off gambling debts and Fund a secret side business.
- On the board already: E09 with 3 players, E04 too with 2

| | Clue | Earned by | Says |
|---|---|---|---|
| **needed** | E04 Building keycard log (intel) | D8, J4, J5 | 17:00 Badge 203 OUT / 17:31 Badge 201 OUT / 17:45 Badge 202 OUT / 18:02 Badge 203 IN / 18:09 Badge 203 OUT / 19:12 Badge 201 IN / 19:15 Shredder ON / 19:58 Shredder JAMMED / 20:05 Badge 201 OUT / No other badge was used. Every other door was locked. |
| **needed** | E09 Report: the office safe (forensic) | D7, D17, J2 | Sealed since the last count, and the seal has not been touched. Every banknote is there, down to the last cent. Also inside: one cheese sandwich, 2019. Nobody has ever skimmed anything out of this safe, not even the sandwich. |
| **needed** | E14 Scene photo: Gus Tavish (field) | D14, J8, J9 | Behind the photocopier sits Gus Tavish. He is a real temp. He has worked here every day since February and earned every cent. Nobody noticed him. He would like a chair. He is sitting on a stack of printed memos: 'Bring all your reciepts.' |
| **needed** | E36 HR check: side businesses (lead) | D1, D4, D19 | Second jobs and side businesses, checked this week by a man in a van. Linda Crane: soup, crossword, bed. Theo Marsh: none, he can hardly manage this one. Doug Pruitt: once asked what a food truck costs, and had to sit down. Nobody here is starting anything. |
| **needed** | E16 Reply from the casino (intel) | J3, D11 | The Lucky Clover has been through its books. 'Nobody at Papyrus & Sons owes us or anybody else a cent. Mr. Marsh did, until Tuesday. Then he won. We were all very surprised. We framed the dice.' |
|  | E17 Print from the binder rings (forensic) | D5, J1 | A clean thumb on the empty binder rings. Whoever it was wiped the rings first, and then put them away in order of size. Hold it against the three print cards. |
|  | E19 Lab result: one odd invoice (forensic) | J2, D7, D17 | 'Invoice no. 12. For: staples, emotional. $4,000. Pay to: Eleven Years Ltd.' It was typed on this office's own typewriter, and every column adds up perfectly. The lab says it's the best fake they have ever seen. |
|  | E41 Review: the office, one star (intel) | J5 | Posted on WorkPlaces: 'One star. Eleven years. They gave Head of Accounting to the boss's nephew. He is nineteen. He counts on his fingers. He runs out of fingers.' It has footnotes. |
|  | E33 Audit memo: who printed it (intel) | D16 | The copy with 'reciepts' in it was opened at 19:13 and printed at 19:14. Unsent reply in drafts: 'You have spelled receipts wrong. This is what happens when you hire nephews.' |
|  | E22 Signed statement: Rosa, cleaning crew (field) | J6 | Half past seven, somebody was feeding the shredder one page at a time, very straight. I heard beads. No, a chain. And after every page they said 'thank you' to the machine. That's manners. |
|  | E23 Close-up: under the desk (field) | J8, J9, D14 | Taped under the desk where nobody would look: a brass nameplate, 'HEAD OF ACCOUNTING'. It is polished every day. The name on it has been left blank, except for a small sigh. |
|  | E15 Interview: Doug Pruitt (rattled) (field) | a side room or the visitor | Fine! I went back at six for half a sandwich. And my dog is called Gus too. I didn't want to say. When Linda asked who Gus was, I thought she meant the dog. I was very worried about the dog. |
|  | E24 Interview: Linda Crane (cracked) (field) | a side room or the visitor | Eleven years. He's NINETEEN. I never spent a cent of it. I only wanted them to notice that something was missing. Nobody noticed! I had to ask about Gus just to get anybody to look at the books. |
|  | E25 Interview: Theo Marsh (rattled) (field) | a side room or the visitor | Okay. No sales calls. I was at the Lucky Clover until it closed. I won. I WON. Then I bought everybody a drink and now I have nothing. Best night of my life. |
|  | E26 Lab sequence: a typewriter ribbon (forensic) | a side room or the visitor | You can still read the ribbon: twelve invoices in a row, for staples, clips and 'one (1) apology'. Under UV: hand cream, and one tear. It has been blotted. |
|  | E27 CCTV: two Lindas at 19:15 (intel) | a side room or the visitor | At 19:15 Linda is saying good night to the lobby plant on CAM 02 and feeding a binder into the shredder on CAM 03. The lobby clip is a loop: the clock in it says 17:30 and the same moth hits the lamp twice. |
|  | E28 Locker: a company stamp (intel) | a side room or the visitor | From the evidence locker: a rubber stamp, 'ELEVEN YEARS LTD.', in a calculator holster. The company has no office, no staff and no customers. It has very good handwriting. |
|  | E29 Archive: hiring form, G. Tavish (intel) | a side room or the visitor | Hiring form for Gus Tavish, filed 3 Feb. He is a temp, and he is real. The form was checked and signed by L. Crane, so she knew that. Behind it: eleven letters asking about promotion, one a year. |
|  | E32 Sealed statement: Lucky Clover bartender (field) | a side room or the visitor | Theo Marsh came in at quarter past six and he was here until we shut. I know because he won. He has never won. He rang the bell himself. He's still got the bell. |

### Theo Marsh

Skimmed cash from the office safe. Pay off gambling debts. Theo Marsh owed the Lucky Clover Casino $48,000, and its gift shop another $60. He had been taking cash out of the office safe in his lunch box for a year. When the audit was announced he came back at 19:12 and shredded the binder with the safe counts in it. Gus Tavish is a real temp who sits behind the photocopier.

- **WHO:** E02 (Statement: Theo Marsh) contradicts E04 (Building keycard log). Rules out Linda Crane and Doug Pruitt.
- **HOW:** E09 (Report: all 214 invoices) supports E14 (Scene photo: Gus Tavish). Rules out Added a fake 'ghost' employee to payroll and Paid fake vendor invoices to a shell company.
- **WHY:** E36 (HR file: this year's promotion) supports E16 (HR check: side businesses). Rules out Fund a secret side business and Revenge for being passed over for promotion.
- On the board already: E09 with 3 players, E04 too with 2

| | Clue | Earned by | Says |
|---|---|---|---|
| **needed** | E04 Building keycard log (intel) | D8, J4, J5 | 17:00 Badge 203 OUT / 17:31 Badge 201 OUT / 17:45 Badge 202 OUT / 18:02 Badge 201 IN / 18:09 Badge 201 OUT / 19:12 Badge 202 IN / 19:15 Shredder ON / 19:58 Shredder JAMMED / 20:05 Badge 202 OUT / No other badge was used. Every other door was locked. |
| **needed** | E09 Report: all 214 invoices (forensic) | D7, D17, J2 | The lab rebuilt all 214 invoices out of the salad and rang every company on them. All real. All paid for something real, mostly paper. One of them would like to complain about the paper. |
| **needed** | E14 Scene photo: Gus Tavish (field) | D14, J8, J9 | Behind the photocopier sits Gus Tavish. He is a real temp. He has worked here every day since February and earned every cent. Nobody noticed him. He would like a chair. He is sitting on a stack of printed memos: 'The binder stays on the shlef.' |
| **needed** | E36 HR file: this year's promotion (lead) | D1, D4, D19 | One promotion this year. Linda Crane asked for it, and Linda Crane got it. She starts on Monday. Theo Marsh was asked first and said it sounded like work. Doug Pruitt said he is 'already at the top'. All three signed the cake. |
| **needed** | E16 HR check: side businesses (intel) | J3, D11 | Second jobs and side businesses, checked this week by a man in a van. Linda Crane: soup, crossword, bed. Theo Marsh: none, he can hardly manage this one. Doug Pruitt: once asked what a food truck costs, and had to sit down. Nobody here is starting anything. |
|  | E17 Print from the binder rings (forensic) | D5, J1 | A clean thumb on the empty binder rings, in hair gel. Extra strong hold. The rings can't be opened any more. Hold it against the three print cards. |
|  | E19 Lab result: a lunch box (forensic) | J2, D7, D17 | A lunch box from the office fridge. No crumbs, no grease, no lunch. It's lined with the green dust you only get from banknotes. A label on the lid says 'SALAD. DO NOT CHECK.' |
|  | E41 Posts: 'TopSeller_202' (intel) | J5 | TopSeller_202 on Dice Friends: 'One more spin and I can put it all back.' Posted forty-one times, once a week. The last one says: 'One more spin and I can put MOST of it back.' |
|  | E33 Audit memo: who printed it (intel) | D16 | The copy with 'shlef' in it was opened at 19:13 and printed at 19:14. It's the only email he has ever opened. Unsent reply in drafts: 'What if the audit was next year. Or double or nothing.' |
|  | E22 Signed statement: Rosa, cleaning crew (field) | J6 | Half past seven, somebody in a very shiny suit was at the shredder. Before every page he blew on it and said 'come on, big money'. I've cleaned up after lucky men before. They're never lucky. |
|  | E23 Close-up: under the desk (field) | J8, J9, D14 | Nineteen pairs of fluffy dice under the desk, all with the price tag on. The bill from the casino gift shop says 'PAY US. WE MEAN IT. THE BEAR TOO.' The bear is behind the plant. |
|  | E15 Interview: Doug Pruitt (rattled) (field) | a side room or the visitor | Fine! My dog is called Gus. When Linda asked who Gus was, I thought she meant the dog. I said I'd 'look into it'. I looked into the dog. He's fine. I also order a lot of green pens. That's all my secrets. |
|  | E24 Interview: Linda Crane (rattled) (field) | a side room or the visitor | I went back at six to count the staplers. I couldn't sleep otherwise. There are forty. While I was counting I saw that the safe was a bit open. I shut it. I should have counted that too. |
|  | E25 Interview: Theo Marsh (cracked) (field) | a side room or the visitor | I was going to put it BACK. All of it. I had a system. The system was red. It has been black since March. You wouldn't have forty dollars, would you? Twenty? I have a very good feeling about twenty. |
|  | E26 Lab sequence: dust from the safe (forensic) | a side room or the visitor | Hair gel on the dial of the safe, 'Wet Look, Extreme'. Under UV, a cheek: somebody listened to it click. There's casino glitter in the ear part. |
|  | E27 CCTV: two Theos at 19:15 (intel) | a side room or the visitor | At 19:15 Theo is combing his hair in the lobby mirror on CAM 02 and feeding a binder into the shredder on CAM 03. The lobby clip is a loop: the clock in it says 17:45. Nobody noticed, because he does that every day anyway. |
|  | E28 Locker: a casino bucket (intel) | a side room or the visitor | From the evidence locker: a plastic casino bucket. Somebody has crossed out 'LUCKY CLOVER' and written 'PETTY CASH'. Then they crossed that out and wrote 'LUCKY CLOVER' again. |
|  | E29 Archive: safe counts, February (intel) | a side room or the visitor | In the box with Gus Tavish's hiring form (he's a real temp, he'd like a chair): the monthly counts of the office safe. Every month it is $4,000 short. Next to each one, in pencil: 'Probably fine. T.M.' |
|  | E32 Sealed statement: Linda Crane's neighbor (field) | a side room or the visitor | Linda's car pulled into her driveway at half past six and stayed there all night. I know because it was blocking my bins. I left a note on it at eight and another at nine. Both notes were still there in the morning. So was the car. |


**Designed handoffs (information that only makes sense when two roles talk)**

- Lead Investigator → Intelligence Analyst: Linda's statement names the Archive box for Gus Tavish's forms; the payroll setup form lands with the Intel.
- Intelligence Analyst → Lead Investigator: Badge 203 means nothing until Lead says it's Doug's.
- Intelligence Analyst → Field Investigator: The Tavish account's address only matters once Field reads 14 Elm St = Pruitt residence.
- Forensics Specialist → Field Investigator: Green ink on the approval plus the green pen in the scene photo.
- Field Investigator → Intelligence Analyst: The CCTV evidence locker code is on Forensic's 'What is left of the binder'; Intel can't open the locker without it.

**Evidence chains** (pinning the first item opens the task; the other department sees only the kind of task until then)

- Field Investigator pins E14 (Scene photo: accounting office) → Intelligence Analyst gets D16 (Leak trace: the audit memo) → E33 · identify, waiting card: "Three copies of one secret"
- Lead Investigator pins E03 (Statement: Doug Pruitt) → Forensics Specialist gets D17 (Lab test: the payroll keyboard) → E34 · alibi, waiting card: "A second sample to test"
- Forensics Specialist pins E09 (Reassembled shred strips) → Field Investigator gets D18 (Re-interview: Rosa, about the bins) → E35 · reconstruct, waiting card: "One more witness question"
- Intelligence Analyst pins E06 (Account #8812 outgoing payment) → Lead Investigator gets D19 (Catch the lie: Doug Pruitt, about next week) → E36 · motive, waiting card: "Somebody told a lie"

**Every replay is dealt again** (P20-03): locker code, Archive box, CCTV decoys, suspect order and minigame options, plus:

- False witness, 1 of 3: Mr. Fenwick, guard next door; Marv, vending machine man ("IT WAS A COAT STAND"); Priya, bus driver ("WRONG EVENING")
- "203" becomes one of: 203, 206, 209
- "8812" becomes one of: 8812, 4471, 6093
- "lucky dice keychain" becomes one of: lucky dice keychain, lucky rabbit foot, lucky poker chip
