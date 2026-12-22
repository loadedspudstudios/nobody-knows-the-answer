# Evidence, paper and computer style

Josh's direction (2026-12-22): physical evidence, case files and computers should feel like **ReStory: Chill Electronics Repairs**. Simple models, nice palettes, a small but noticeable highlight. The clipboard is the model for case files (manila folders, tape, paperclips, flipping sheets of paper), and the shop computer is the model for every computer. The reference sets the mood. Every model, screen, name and font here is our own or openly licensed; nothing is copied from the game.

Overall look: `docs/img/concept_art_v1.png` still leads. This page covers what you hold, read and click.

## 1. Evidence models

- **One silhouette, one joke.** Readable at card size (82 x 64 px) from the 3/4 view. If a detail doesn't show there, leave it out.
- **Flat palette colours, one accent.** A quiet body (cream, steel, wood) and one saturated colour that is the thing you remember.
- **250 to 1,500 triangles**, soft bevels on the big shapes, dark outline from `Toon`. Built through `06_Model_Pipeline.md`, named `PROP_Ev*`.
- **Clues are part of the model** (blue thread in the axle, a ticket under the shoe), small and never labelled. Looking closely should pay off, but the text is still what proves it.
- Shown on the green exam mat (`EvidenceView`): drag to turn, scroll to zoom. Marked spots all look the same, so the picture never says which one matters.
- The same model makes the photo on its listing card and on the printed sheet. No separate art.
- In case data: `"model": "PROP_EvDolly"` on evidence or a minigame, `"at": [x, y, z]` (metres, model space) on every option of a spot exam. Kinds without a model (statements, logs, maps) use the drawn icons in `PaperKit`.

## 2. Paper and case files

- **Everything official is a stuffed manila folder**: tab with a typed case number, brass clip, two or three crooked sheets behind the page, paperclip on the left edge.
- **Pages turn.** The top sheet lifts over the clip. One subject per page, never a scrollbar.
- **Two hands.** Handwriting (Patrick Hand) for titles and notes; typewriter (Special Elite) for facts. Small faint handwritten labels above typed values.
- **Pictures are polaroids** held by tape, each at its own small angle (up to 4 degrees).
- **Stamps** (red, double weight, tilted) only for a state: LOCKED, times, verdicts. Never on the corkboard.
- Buttons are sticky tabs: blue closes, mustard turns the page, green is the one main action.
- Pieces: `PaperKit` (sheet, tape, paperclip, photo, stamp, icon) and `CaseFile` (folder with pages).
- Text that may run long goes through `PaperKit.paragraph()`, which shrinks it to fit its box, and `PaperKit.line()` for one line that must not wrap.

### The other paper screens

Each one is a single real object, never a panel with buttons on it. **The Records Archive is the target look for the others** (Josh, 2026-12-22): big flat shapes, dark outline, one thing to do at a time, few words in large type.

| Screen | Object | Code |
|---|---|---|
| Board close-up | The corkboard itself, with nothing on it but what the team pinned. See section 5 | `InvestigationBoard`, `BoardPiece`, `board_ui.gd` |
| Results | The Daily Clue: headline, the finished board as the picture, felt-pen ticks and crosses. The only place with newspaper type | `Newspaper` |
| Notebook | A spiral pad with 12 ruled lines, handwriting only | `NotebookUI` (`notebook_ui.gd`) |
| Phone tip | A pink "While you were out" slip, on the side so the office stays visible | `PhoneSlip` |
| Records Archive | A wooden counter: blue steel aisles with crank wheels, shelves, cardboard boxes. Results are stamped | `ArchiveUI` |

### Hands-on screens

Everything you do with your hands (coffee, paper planes, the copier, filing, Supervisor calls and forms, interrogation, the evidence locker, the wardrobe, unfinished business) sits on one worktop, in the spirit of the Records Archive.

- `Desk` is the worktop: wood for paperwork, steel for police work, mint tile for the Break Room. A brass plate says where you are and the ✕ tab leaves.
- `PickCard` is one of the three things you can pick: a picture, its name in big letters, at most a few red words more. Put the small words in brackets at the end of the label. Add a picture in `PickCard.ART`: a `PROP_` model, or a flat drawing.
- **The object says it, not a sentence.** If a screen needs an instruction line, change the object first.
- Plain panels (pause, settings, people, votes) use `PaperKit.theme()`: ink on paper, mustard for the chosen one.
- Pictures: `--desk_shots`.

## 3. Computers

- **A chunky beige CRT fills the view**, with the office visible around it. `RetroScreen` draws the case, title bar, tabs, address bar, taskbar and clock.
- **Our own parody programs**: Netsnooper (evidence tools), Outluck Express (leads and request slips), LabRat 98 (forensics lab), TapeWorm Player (CCTV).
- Lists are **picture cards**: photo or icon left, bold title, one small status line.
- One green button per page: the thing that spends or commits. Everything else is grey.
- Logs and results are **green terminal text** (VT323) on black.
- The green Log off button and Esc always leave. The taskbar shows how long the case has left, and office news pops up as a balloon, because the screen covers both.
- In the office every station has the CRT model, showing a tiny desktop in the role's colour.

## 4. Highlight

- **What E would act on right now** gets a thin pale-blue line with a faint glow. Nothing else in the room does, and nothing large (over 2.8 m) ever does.
- **Loose printed evidence** within 4.5 m gets a fainter line during a case, so a dropped sheet isn't lost on the carpet. Office ghosts don't see it.
- Colour is always the same. It never hints at guilt, value or whose item it is.
- Code: `Highlight` on the local player, `highlight.gdshader`.

## 5. The corkboard

Concise like Keep Talking and Nobody Explodes: the object carries the information, with less text and bigger words.

- **One pinned thing, one object** you can name from across the room, flat colours, dark outline, soft drawn shadow.

| `piece` | Object | Use for |
|---|---|---|
| (suspects) | Mug shot | Face built from `mug`: hair, hat, glasses, moustache |
| `bag` | Evidence baggie | A thing, with its model inside |
| `print` | Fingerprint card | Fingerprints |
| `photo` | Polaroid | Scenes and CCTV |
| `news` | Torn article from The Daily Clue | Background and public facts |
| `slip` | Till slip | Logs, messages, money |
| `map` | Folded map with a red X | Places |
| `quote` | Speech bubble | What somebody said |

- **Words live in the case data**: `"pin": {"piece": "bag", "big": "DOLLY", "fact": "says PIE TENT", "prop": "PROP_EvDolly"}`. `big` is at most 20 characters, `fact` at most 26. Suspects carry `"mug"`. The validator checks both. The fact states what the page says and never what it means.
- **Colour says who**: tack and sticky are in the player's colour. Point at a thing for its title and their name.
- **Twine goes behind the pieces.** White first, then red (clashes), blue (linked) or green (backs it up).
- **Nothing covers a piece**: zone names above, clock in the corner, keys in one strip below.
- Pictures: `--board_shots` (with `PIECES=1` in the environment, also a sheet of every piece in every case).

## Fonts

| Use | Font | Licence |
|---|---|---|
| Handwriting | Patrick Hand | SIL OFL 1.1 |
| Typewriter | Special Elite | Apache 2.0 |
| Terminal | VT323 | SIL OFL 1.1 |
| Newspaper headlines | Abril Fatface | SIL OFL 1.1 |

Files and licence texts are in `assets/ui/fonts/`. Add them to the credits screen when there is one.

`Fonts.warm()` runs in the main menu and works out the letter shapes on a background thread. A new font must be added there too: letters drawn for the first time in the middle of a case freeze the game (about a second for a whole page).

## Pictures

![Case files](img/p29_case_file.png)
![Computers](img/p29_computers.png)
![Evidence models](img/p29_models.png)
![Board](img/p29_board.png)
![Newspaper, archive, notebook and phone slip](img/p29_paper_screens.png)
![Hands-on screens](img/p29_desks.png)
