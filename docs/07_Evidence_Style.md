# Evidence, paper and computer style

Josh's direction (2026-12-22): physical evidence, case files and computers should feel like **ReStory: Chill Electronics Repairs**. Simple models, nice palettes, a small but noticeable highlight. The clipboard is the model for case files (manila folders, tape, paperclips, flipping sheets of paper), and the shop computer is the model for every computer. The reference sets the mood. Every model, screen, name and font here is our own or openly licensed; nothing is copied from the game.

Overall look, colours, frames and fonts: `08_Art_Style.md` (Josh's new style, 2026-12-22). This page covers what you hold, read and click.

## 1. Evidence models

- **One silhouette, one joke.** Readable at card size (82 x 64 px) from the 3/4 view. If a detail doesn't show there, leave it out.
- **Palette colours, one accent.** A quiet body (cream, steel, wood) and one saturated colour that is the thing you remember.
- **250 to 1,500 triangles**, before the soft pass rounds them (`06_Model_Pipeline.md`). Named `PROP_Ev*`.
- **Clues are part of the model** (blue thread in the axle, a ticket under the shoe), small and never labelled. Looking closely should pay off, but the text is still what proves it.
- Shown on the green exam mat (`EvidenceView`): drag to turn, scroll to zoom. Marked spots all look the same, so the picture never says which one matters.
- The same model makes the photo on its listing card and on the printed sheet. No separate art.
- In case data: `"model": "PROP_EvDolly"` on evidence or a minigame, `"at": [x, y, z]` (metres, model space) on every option of a spot exam. Kinds without a model (statements, logs, maps) use the drawn icons in `PaperKit`.

## 2. Paper and case files

- **Everything official is a thick card folder**: tan frame, cream page, case number on a tag, buttons in the bottom right corner.
- **Pages turn.** The top sheet lifts up and over. One subject per page, never a scrollbar.
- **Bold titles, small bold labels above plain values.** Handwriting only for what a player wrote.
- **Pictures are polaroids**, each at its own small angle (up to 4 degrees).
- **Stamps** (red, double weight, tilted) only for a state: LOCKED, times, verdicts. Never on the corkboard.
- Buttons are raised and rounded: blue closes, gold turns the page, green is the one main action.
- Pieces: `PaperKit` (sheet, tape, paperclip, photo, stamp, icon) and `CaseFile` (folder with pages).
- Text that may run long goes through `PaperKit.paragraph()`, which shrinks it to fit its box, and `PaperKit.line()` for one line that must not wrap.

### What a printed page says about itself (P24)

You can tell a page's kind from across the room, before you read a word. `EvidenceType.of()` picks the kind, `PageLook` draws it.

| Kind | Look |
|---|---|
| Statement / transcript | Lined, signed / stapled pages with a side margin |
| Fingerprint | White card with ruler edges |
| Physical item | Clear bag, red striped seal |
| Lab report | Coloured header: teal test, red result, amber lab sequence |
| CCTV still | Grey frame, REC, the time burned in |
| Bank / phone / access log | Tractor-feed paper: green bars / blue bars / plain |
| Map / timeline | Fold lines on green / ruler across the top |

- **Every page carries one label**, bottom left: number on the department's colour, kind, who packed it, state in red. Colours: Lead mustard, Forensics mint, Intel blue, Field coral.
- Long text gets a smaller picture first, then smaller type, never under 17 pt. The autotest builds every page of every case and fails if one runs under its label.

### The other paper screens

Each one is a single real object, never a panel with buttons on it. **The Records Archive is the target look for the others** (Josh, 2026-12-22): big shapes, dark outline, one thing to do at a time, few words in large type.

| Screen | Object | Code |
|---|---|---|
| Board close-up | The corkboard itself, with nothing on it but what the team pinned. See section 5 | `InvestigationBoard`, `BoardPiece`, `board_ui.gd` |
| Results | The Daily Clue: headline, the finished board as the picture, felt-pen ticks and crosses. The only place with newspaper type | `Newspaper` |
| Notebook | A spiral pad with 12 ruled lines, handwriting only | `NotebookUI` (`notebook_ui.gd`) |
| Phone tip | A pink "While you were out" slip, on the side so the office stays visible | `PhoneSlip` |
| Records Archive | A wooden counter: blue steel aisles with crank wheels, shelves, cardboard boxes. Results are stamped | `ArchiveUI` |

### Hands-on screens

Everything you do with your hands (coffee, paper planes, the copier, filing, Supervisor calls and forms, interrogation, the evidence locker, the wardrobe, unfinished business) sits on one worktop, in the spirit of the Records Archive.

- `Desk` is the worktop: wood for paperwork, steel for police work, mint tile for the Break Room. `FOLDER` is a form in a case file's frame. A tag says where you are and the blue ✕ leaves.
- `PickCard` is one of the three things you can pick: a picture, its name in big letters, at most a few red words more. Put the small words in brackets at the end of the label. Add a picture in `PickCard.ART`: a `PROP_` model, or a flat drawing.
- **The object says it, not a sentence.** If a screen needs an instruction line, change the object first.
- Plain panels (pause, settings, people, votes) use `PaperKit.theme()`: ink on paper, gold for the chosen one.
- Pictures: `--desk_shots`.

## 3. Computers

- **A dark rounded monitor fills the view**, with the office out of focus around it. `RetroScreen` draws the case, title bar, tabs, address bar, taskbar and clock.
- **Our own parody programs**: Netsnooper (evidence tools), Outluck Express (leads and request slips), LabRat 98 (forensics lab), TapeWorm Player (CCTV).
- Lists are **picture cards**: photo or icon left, bold title, one small status line.
- One green button per page: the thing that spends or commits. Everything else is cream.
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

- **One pinned thing, one object** you can name from across the room, rounded corners, dark outline, soft drawn shadow.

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
| `still`, `lab`, `bank`, `phone`, `strip` | CCTV frame, lab report, green-bar printout, call log, time ruler | Picked by the game from the kind of evidence (P24). Case files keep writing `photo`, `bag`, `news` or `slip` |

- **Words live in the case data**: `"pin": {"piece": "bag", "big": "DOLLY", "fact": "says PIE TENT", "prop": "PROP_EvDolly"}`. `big` is at most 20 characters, `fact` at most 26. Suspects carry `"mug"`. The validator checks both. The fact states what the page says and never what it means.
- **A CCTV still shows its own frame** (P25): the place, the person and the time, on the page and on the board.
- **Phase 26 pieces:** an ID report shows its three ticks, a scene photo has one loop of red marker round the thing that matters, a contradiction card shows both things with a red X between them, an opportunity card shows a face and a reason. The X means "the Lead says these clash", never "the game says so". The scene visit is a video tape on an old TV (P33-12, `MiniArt.room` and `thing`): flat warm shapes, ink outlines.
- **Colour says who**: tack and sticky are in the player's colour. Point at a thing for its title and their name.
- **The small tag top left is the evidence number**, in the colour of the department it came from. Two colours: two departments found it together.
- **Twine goes behind the pieces.** White first, then red (clashes), blue (linked) or green (backs it up).
- **Nothing covers a piece**: zone names above, clock in the corner, keys in one strip below.
- Pictures: `--board_shots` (with `PIECES=1` in the environment, also a sheet of every piece in every case).

## Fonts

See `08_Art_Style.md`, section 3.

`Fonts.warm()` runs in the main menu and works out the letter shapes on a background thread. A new font must be added there too: letters drawn for the first time in the middle of a case freeze the game (about a second for a whole page).

## Pictures

![Case files](img/p29_case_file.png)
![Computers](img/p29_computers.png)
![Evidence models](img/p29_models.png)
![Board](img/p29_board.png)
![Newspaper, archive, notebook and phone slip](img/p29_paper_screens.png)
![Hands-on screens](img/p29_desks.png)
