# Later case categories (P20-07)

Four more kinds of case, designed on paper. None of them is built. The stamps already exist (`CaseLibrary.CATEGORIES`) and the validator already knows each evidence mix (`CATEGORY_MIX`), but it refuses a case in one of these categories until its minigame is in the game.

What all of them share:

- The accusation stays **Who + How + Why**, one try.
- One signature minigame per case, on one role's computer, with **3 choices**. It plugs in the way the first four do: a dig with an `action`, three options and one hidden item it unlocks.
- The deciding fact always sits with somebody else, across the 2-player split (`needs`).
- Big pictures, few words (docs/07_Evidence_Style.md).

## At a glance

| Category | The question | Signature minigame | Who plays it | Who holds the deciding fact | Evidence mix (at least) |
|---|---|---|---|---|---|
| Blackmail | Who sent the note? | **Cut-out letters**: which magazine were they cut from? | Forensic, Evidence Exam | Field | 2 phone and email, 2 bank, 1 exam |
| Heist | Who did which job? | **The crew**: put 3 suspects into 3 jobs | Lead, Suspect Files | Intel | 2 keycard, 1 map, 1 photo |
| Cold case | What did we miss last time? | **Then and now**: the old photo beside a new one | Field, Scene Photos | Forensic | 2 lab, 2 witness, 1 photo |
| Serial | What links the two scenes? | **The calling card**: which detail is at both? | Forensic, Print Compare | Lead or Field | 2 photo, 1 print, 1 map |

## Blackmail: cut-out letters

Somebody is being blackmailed over something very small. The mayor's prize marrow was shop-bought. The choir mimes.

- **On screen:** the note, big, made of cut-out letters. Below it three magazine covers, each with its own lettering: *Trout Monthly* (blocky), *Modern Curtains* (curly), *Your Knees And You* (round). Pick the magazine the letters came from.
- **The catch:** two magazines share a letter style. Only one had a hole in it at the scene, and Field has the photo of the waiting room.
- **Right answer unlocks:** the subscriber card, with a name that matches a suspect's lie.
- **Wrong answer:** 15 s of reading *Trout Monthly*.
- **New data:** `font` and `cover` on each option, plus `note` on the dig.
- **Why (motives):** the demand itself is the joke. "Leave £4 and an apology under the duck."
- **First case idea:** *The Marrow Letters*. A village fete, three judges, one note.

## Heist: the crew

One theft, three people, three jobs. Only one of them planned it, and that is the Who.

- **On screen:** three mug shots and three job cards: the **brains**, the **hands**, the **getaway**. Drag (or click) each face onto a job, then press Check.
- **The catch:** the Lead knows the people, Intel knows who was where. The keycards say one of them never left the car park.
- **Right answer unlocks:** the plan on a napkin, in the brains' handwriting.
- **Wrong answer:** the host says only that the crew doesn't fit, then a 15 s wait. It never says which face is right.
- **New data:** `jobs` (3 labels) and `crew` (the true order). It can reuse the trail's `order` request, because it is also "put three things in the right order".
- **Rule to keep:** the accusation names the brains. The other two confess to their small part in their interviews.
- **First case idea:** *The Trifle Job*. The world's largest trifle leaves a locked marquee in 40 buckets.

## Cold case: then and now

A case the agency got wrong. The Case Wall already remembers failures, so this one can be *your* failure.

- **How it opens:** a failed case on the Case Wall gets a "reopen" button. With no failure on the wall, the drawer holds a ready-made one from "before your time".
- **What is different:** the board starts with the old sheets already pinned, yellowed, with last time's wrong string. One suspect has aged badly. **One new item** arrived in the post today and it breaks the old theory.
- **On screen:** the old photo and today's photo of the same spot, side by side. Three circles. Only one thing has really changed.
- **The catch:** Forensic knows from the lab what the new item is made of, which says what to look for.
- **Right answer unlocks:** what was hidden there for twenty years.
- **New data:** `then` and `now` pictures, and a `pos` per option like Enhance.
- **Host rules:** old sheets are rebuilt on the host from the case, never from a client's memory of last time. A reopened case is dealt with a new seed, so last time's codes don't work.
- **First case idea:** *The Gnome of 2004*. The new item is a postcard from the gnome.

## Serial: the calling card

Two short scenes, one culprit with a silly habit. Nobody is murdered twice.

- **How it plays:** two mini-cases back to back, 7 minutes each. The board **keeps the first half**. Halfway through, the second folder drops on the island and everybody gets a few new items.
- **On screen:** three details from the first scene beside three from the second, as pictures. Pick the pair that matches.
- **The catch:** two pairs look alike. The Lead's interview or Field's witness says which one was there before the culprit arrived.
- **Right answer unlocks:** the pattern, which also gives away where the third one would have been.
- **New data:** `part: 2` on evidence and digs that arrive in the second half, and `pair` pictures on each option.
- **Host rules:** second-half items are hidden like any locked item. They go only to the roles that hold them, when the clock reaches the half.
- **First case idea:** *The Midnight Re-Arranger*. Someone breaks into houses and moves the furniture slightly to the left.

## What each would cost

| Category | New code | New art | Build after |
|---|---|---|---|
| Blackmail | One picture view (small) | 3 magazine covers, cut-out letters | Anything |
| Heist | One picture view that reuses the trail's order check (small) | Job cards | Anything |
| Cold case | Reopen from the Case Wall, pre-pinned board (medium) | Yellowed paper look | Phase 21, which rebuilds the Case Wall |
| Serial | Second wave of evidence halfway (large) | None | Cold case, because it also needs the board to start half full |

Suggested order: Blackmail, Heist, Cold case, Serial.
