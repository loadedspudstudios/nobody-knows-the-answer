# Answers (Josh, 2026-12-17)

| Q | Answer |
|---|---|
| Q1 | A. Confirmed: definitive solutions with optional misleading evidence; individual + team-wide distractions; handcrafted now, procedural later |
| Q2 | A. 2 to 4 players |
| Q3 | ~~A. Third-person~~ → **First person** (Josh changed this 2026-12-17 after playing Phase 1) |
| Q4 | B. In-game proximity voice |
| Q5 | C. Claude produces Blender Python low-poly mockup models, Josh polishes |
| Q6 | B. Claude creates the private repo |
| Q7 | B. 4 sheets |
| Q8 | A. One shot. High stakes as the timer ticks down |
| Q9 | C. Who, How and Why all required, so random guesses don't win |
| Q10 | B. Claim desks in the lobby. Ties are random. 15-second switch window |
| Q11 | B. Indicators on for easier cases, off for 3-star cases |
| Q12 | A. Auto-tack |
| Q13 | A. Rule of Three trims accepted |
| Q14 | A. Comedic murders fine. Include stupidly funny cases (e.g. "Where is Mittens, the neighborhood cat") |
| Q15 | A. Late joiners are ghosts: hear voice, possess items as a fun distraction, full player back in the lobby |
| Q16 | B. Supervisor is an intercom voice only |
| Q17 | A. Windows on Steam first |

All answers are applied to the design doc, pipeline doc and phase plan (v0.2).

---

# Open Questions for Josh

Version 0.1 · 2026-12-18

Answer in the thread with the question number and letter, for example `Q1 A, Q4 B, Q7 C`. Anything you skip uses the **recommended** option (marked ★), which is what the docs already assume. Every question has 3 options at most, per the Rule of Three.

## Blocking: answer before Phase 1 starts

**Q1. Your "C, C, C" decisions.** That message referenced questions I can't see. I read them as:
- Case solutions: definitive answer, with optional misleading evidence
- Distractions: individual interruptions plus occasional team-wide events
- Case structure: handcrafted now, procedural variations later

- A ★ That's right
- B Not quite (tell me which questions the three C's answered)

**Q2. How many players does the slice support?**
- A ★ 2 to 4 (4 roles, combined roles for 2 or 3). 5 to 6 come after the slice
- B 2 to 6 from day one (adds 2 thin roles now, more case writing)

**Q3. Camera.**
- A ★ Third-person over the shoulder, close-up at stations and the board (shows off outfits)
- B First-person (more immersive at the board, but you rarely see your own character)
- C Switchable

**Q4. Voice chat.**
- A Steam voice, everyone hears everyone at full volume
- B ★ In-game proximity voice (walking over to talk matters, the ringing phone drowns people out)
- C No in-game voice, players use Discord

**Q5. Who builds the character model and animations?**
- A You model and animate in Blender, Claude helps by script
- B ★ Commission a freelance 3D artist for the base character and rig. Claude and Blender MCP do props and cosmetics
- C Claude blocks out by script and you polish

**Q6. Repo setup.**
- A You create the private GitHub repo and attach it to the project
- B ★ I create a private repo named `nobody-knows-the-answer` in your account and attach it

## Before Phase 3 (investigation and scoring)

**Q7. Paper budget (prints per role per case).**
- A 3 sheets (tight, more talking)
- B ★ 4 sheets
- C Unlimited printing, but the printer is slow

**Q8. Accusation attempts.**
- A ★ One shot. Wrong culprit = case failed
- B Two attempts, second one halves the score
- C Unlimited, each wrong guess costs 2 minutes

**Q9. What counts as a win?**
- A ★ Correct culprit wins. How and Why add score ("Perfect Case" for all three)
- B Culprit and method both needed
- C All three needed

**Q10. Role assignment.**
- A ★ Random, with a 10-second mutual swap window during the briefing
- B Players claim a desk in the lobby before proposing a case
- C Host assigns

## Before Phase 4 (board)

**Q11. Contradiction "?!" highlighting.** _Superseded 2026-12-22: Josh removed the "?!" from the board (P29-13)._
- A ★ Always on (it only says two things don't fit, never who's lying)
- B Off for 3-star cases
- C An agency setting the party chooses

**Q12. Thumbtacks.**
- A ★ Auto-tack when you place a sheet (fast)
- B Grab a tack from the jar each time (more physical, slower)
- C Limited tacks in the jar per case (adds a resource to manage)

**Q13. I trimmed your lists to fit the Rule of Three for the slice. OK?**
- String types: Supports, Contradicts, Linked (from 8); since P29-13 shown as Backs it up, Clashes and Linked, with plain white twine as the start. Board zones: People, Evidence, Timeline (from 8). Theory statuses: none since P29-13 (were Open, Supported, Disproven)
- A ★ Yes. Add more after the slice if playtests ask for it
- B No, keep the original lists even though they break the rule

## Can wait (Phase 5 or later)

**Q14. Tone check on crimes.**
- A ★ Comedic murders are fine (cases 004 and 005 are murders)
- B Keep the slice to thefts, fraud and missing persons

**Q15. Players who join during an investigation.**
- A ★ They spawn in the office as a spectator ghost and join fully back in the lobby
- B They join as an extra helper with no workstation
- C They wait in a menu until the case ends

**Q16. The Supervisor.**
- A ★ A visible NPC in the glass office with barked voice lines
- B Only an intercom voice, never seen
- C Cut him from the slice

**Q17. Launch platforms.**
- A ★ Windows on Steam first
- B Windows plus Linux and Steam Deck verified at launch
- C Also plan for consoles later (affects UI and controller work early)

## From the Steam review research (2026-12-20)

Phases 14 to 21 in `03_Development_Phases.md` are planned with the ★ answers below. Change any of them and the matching tasks change.

**Q18. Host migration (research asks for it).**
- A ★ No migration during a case: the solution would have to move onto a player's machine. The host saves a resume snapshot every 30 s and the team picks the case up when the host is back (P16-04)
- B Migrate in the lobby only (no case running), revisit with Steam
- C Full migration mid-case, accepting that the new host could read the answer

**Q19. Visible office NPCs.**
- A ★ The Supervisor stays an unseen intercom voice; Janitor, Receptionist, IT Technician and the Intern are visible NPCs (P19-04)
- B Also show the Supervisor walking in for status updates (changes the Q16 answer)
- C No visible NPCs; everything stays voice-only

**Q20. Rule of Three for cosmetics after the slice.**
- A ★ Gameplay choices keep the rule forever; the wardrobe may show more than 3 items per category (self-expression, not a decision under pressure)
- B Keep 3 per category; unlocks swap which 3 you see
- C Keep 3 per category, no more items

_Phases 21 and 31 are built with A (6 to 20 per category, with a scrollbar past 6). Changing it later is one list in `src/player/closet.gd`._

**Q21. Typed chat.**
- A ★ Yes, as a fallback: global, short lines, off for ghosts during a case (P17-06)
- B Quick-comms wheel only, no typing
- C Neither; voice and request slips only

## From the role-based evidence design (2026-12-21)

Phases 24 to 27 in `03_Development_Phases.md` are planned with the ★ answer below.

**Q22. Who runs the Interrogation Room.** Answered by Josh 2026-12-21: **A**.
- A ★ The Field Investigator interviews suspects and witnesses there; the Lead moves to the observation side of the glass (gets the tells, taps the glass). Interviews are Field's signature and the Lead stays the interpreter (design section 18.1)
- B Keep suspect interrogation with the Lead (as built in Phase 10); Field interviews witnesses only, by phone at the Field desk
- C Both: Field runs witness interviews in the room, the Lead keeps the one suspect interrogation per case

## From the Social Behavior phase (2026-12-21)

Phase 28 in `03_Development_Phases.md` is planned with the ★ answers below.

**Q23. Where custom approval and denial stickers show up.**
- B ★ Case vote only; the board stays clean (P28-07). The only answer left since 2026-12-22, when Josh took the marks and stamps off the board (P29-13)
- ~~A Also beside Verified / Disproven marks on the board~~
- ~~C They replace the wording of the marks~~

**Q24. What "claimed desk items" means.**
- A ★ Personal items you pick in your Agent File, which appear on whichever desk you claim (P28-09)
- B Items already lying around the office that you claim by putting your name on them
- C Both: start with A, and let players keep one found item per session
