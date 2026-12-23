# Art guide and Blender re-model list

**Visual target:** `docs/img/style_target_v2.png` (Josh, 2026-12-22, rules in `08_Art_Style.md`). The first concept, `docs/img/concept_art_v1.png` (Josh, 2026-12-18), still shows the office layout and mood. Use it as the guide for all model, material and UI work. Our own designs: match the mood and proportions, don't copy anything from other games.

![concept](img/concept_art_v1.png)

## What the concept art tells us

- **Mood:** warm, soft-lit office in the evening. Ceiling panel lights, warm wood, purple-grey carpet, cream walls, blue-grey metal (filing cabinets, lockers). Lots of plants.
- **Shapes:** chunky, rounded low-poly with bevelled edges. Nothing razor-thin. Props are slightly oversized so they read in first person.
- **Characters:** stylized proportions. The head is about 1/5 of body height (bigger than our current mockup), with big readable features: mustaches, round glasses, lanyards, hats. Hands are simple mitts with a thumb.
- **Set dressing that sells "detective agency":** agency logo wall with a gold badge crest, folder stacks everywhere, sticky notes, coffee mugs, an "OPEN CASES" sign on the island, a red digital countdown clock on the wall.
- **Board:** cork in a dark wood frame. Paper header cards for SUSPECTS, EVIDENCE, LOCATIONS, TIMELINE and THEORIES. Photos with white borders, yellow sticky notes, red string, a wall clock and a city map pinned on it.
- **Case Wall ("OUR CASES"):** dark frames with a photo, the case number, the title, and a green ✔ Solved or red ✘ Failed ribbon.
- **UI:** dark slate panels with bold condensed headings. The comic reveal uses a starburst background, yellow title text with a black outline, and a yellow tagline banner. The results screen is a "CASE SOLVED!" sheet pinned to the board, with a mugshot, ✔ checklist, time and score, and a red rubber stamp.

## Flat cartoon style rules (from `art/reference_art/`, Josh 2026-12-19)

Josh added six reference images: the concept board, the corkboard, and the four side rooms (Interrogation, Forensics Lab, CCTV Review, Records Archive). What they agree on, and how the game does it (P6-12):

| Reference trait | In game |
|---|---|
| Flat, matte colour fills; no glossy highlights | Godot toon diffuse, specular off, roughness 0.75+, one shared palette strip (`Palette` in `src/office/palette.gd` drives every glb's colours at runtime) |
| Soft two-tone shading: warm key light, cool lavender shadows | Warm sun (energy 1.05) + cool ambient fill (0.80, 0.82, 0.96); soft shadow blur; faint rim (0.2) |
| Things sit on the floor: soft contact darkening under desks and in corners | SSAO (Forward+), and only floor-standing things cast shadows (the room shell and wall-mounted items don't) |
| Glowing ceiling panels, lamps and screens | Emissive panels + gentle soft-light glow |
| Two-tone walls: darker slate wainscot below about 1 m | Office walls split at 1 m: `wainscot` swatch below, cream above, dark wood baseboard |
| Clean shapes with no heavy black outline | A thin (about 2 px at 1080p) dark plum outline that hugs the mesh (welded hull, so it never floats off hard edges) and thins with distance |
| Bevelled, chunky, slightly oversized props | Keep using `nk.box(..., bevel=)`; avoid razor-thin parts |
| Muted slate and gunmetal furniture with saturated accents (yellow evidence folders, red LED clocks, green plants, amber lamps) | New room kits stay in `steel`, `charcoal`, `navy`; accents from `mustard`, `red`, `plant`, `gold` |
| Recurring brand props: "Nobody Knows" mug, crest poster, EVIDENCE folders, numbered evidence tents, dome security camera | Shared room kit B13 below |

The side rooms are moodier than the office: dimmer cool ambient, one warm hero lamp, and screens as the brightest thing in the room.

**Differences from the current slice:**
- The concept wardrobe shows 4 options per category, plus pants and shoes. The slice keeps the Rule of Three (3 options); pants and shoes go to cosmetics expansion C4.
- Agency name (Josh, 2026-12-18): **Nobody Agency**, not the concept art's "Riverview Detective Agency". It's silly on purpose and plays on the game title. Use it on the logo wall, letterheads, mugs and the newspaper.

## Process

1. Pick the next item from the table, in order (Priority 1 first).
2. Write or update its Blender Python script in `art/scripts/props/` (or `art/scripts/characters/`) using `nkta_helpers.py` and the palette, and match the concept art notes in the row.
3. Build it via Blender MCP (or headless with `tools/build_props.py`), export the `.glb` to `assets/models/...`, and render a contact sheet thumbnail into `art/thumbs/`.
4. Swap it into the office scene, take an in-game screenshot, and set Status to **Built** with a link to the PR.
5. **Rule:** any feature built outside the vertical slice adds its models to this list (section B) in the same PR, with status **Needed**, so art never gets forgotten.

Status: **Needed** → **Scripted** (script written) → **Built** (glb in game) → **Polished** (Josh's pass).

## A. Vertical slice re-models (match the concept art)

Phase 6 (2026-12-19): 25 prop scripts in `art/scripts/props/`, built headless with Blender 5.3 (`pip install bpy`, then `python3 tools/build_props.py art/scripts assets/models/props art/thumbs`). Contact sheet: `docs/img/props_contact_sheet.png`. In game every model is toon shaded with an outline (`src/render/toon.gd`). The palette grew to 24 swatches (dark wood, gold, plant green, navy, steel, cream, carpet, black); new swatches are appended so old UVs stay valid.

![props](img/props_contact_sheet.png)

| # | Asset | Today | Concept art target | Priority | Status |
|---|---|---|---|---|---|
| A01 | Office shell: carpet, walls, ceiling tiles, panel lights, baseboards, window bands with blinds | Flat greybox boxes | Purple-grey carpet tiles, cream walls, recessed ceiling panels, blinds on the windows | 1 | Partial (P6): carpet, cream walls, baseboards, ceiling panel lights; windows with blinds still needed |
| A02 | Agency logo wall | None | Gold shield crest plus "NOBODY AGENCY" lettering on a dark accent wall behind the island | 1 | Built (P6) |
| A03 | Central island + "OPEN CASES" sign | Wood box | Dark wood counter with a lighter top, folder stacks, angled sign with arrow | 1 | Built (P6); rebuilt with three drawer bays and PROP_CaseDrawer (P18-13) |
| A04 | Case folder | PROP_CaseFolder.glb | Manila folder with a coloured tab, paper peeking out, stamp area | 1 | Built (palette refresh) (P6) |
| A05 | Role desks ×4 | Coloured boxes | Wood desks with drawers, a monitor and keyboard, a desk lamp, a role colour accent strip | 1 | Built (P6) |
| A06 | Office chair | Box chair | Rolling chair with a star base and a rounded back | 1 | Built (P6) |
| A07 | Investigation Board | Cork box + labels | Dark wood frame, header cards ×5, push pins, red string spool, wall clock, pinned city map | 1 | Built (frame + header cards in Godot) (P6) |
| A08 | Printed sheet + photo card + sticky note | Box + texture | Paper with a slight curl; photo with a white border; square yellow sticky note | 1 | Needed |
| A09 | Printer | Off-white box | Chunky office laser printer with an output tray, a status light and a paper drawer | 1 | Built (P6) |
| A10 | Case Wall frames | Wood boxes | Dark frames, photo area, number/title plate, ✔/✘ ribbon, gold variant | 1 | Built (P6) |
| A11 | Red digital countdown clock (wall) | None (HUD only) | Red LED clock on the wall that mirrors the case timer | 2 | Built (P6) |
| A12 | Glass Supervisor office + blinds | Translucent boxes | Framed glass partition, closed blinds, door with a nameplate | 2 | Built (P18-16; frame and moving slats are made in `SupervisorRoom`) |
| A13 | Side doors ×4 + room signs | Wood boxes | Office doors with a window strip, handle and engraved room plate | 2 | Built (P6) |
| A14 | Filing cabinets + lockers | None | Blue-grey metal, 3–4 drawers, label slots | 2 | Built (P6) |
| A15 | Armchairs + side table (waiting area) | None | Navy fabric club chairs, small round table with magazines | 2 | Built (P6); in the Break Room lounge since P18 |
| A16 | Plants (3 variants) | None | Potted floor plant, desk succulent, sad droopy plant (comedy) | 2 | Built (P6) |
| A17 | Coffee machine | Box | Chunky espresso machine with a mug slot and a steam wand | 2 | Built (P6) |
| A18 | Water cooler | Box | Classic jug cooler | 3 | Built (P6) |
| A19 | Desk phone | PROP_DeskPhone.glb | Match palette, bigger buttons | 3 | Built (palette refresh) (P6) |
| A20 | Mug, stapler, rubber duck, paper ball | Mixed | Chunkier, bevelled, palette colours | 3 | Built (P6) |
| A21 | Wardrobe mirror | Box + glass | Standing mirror with a wood frame and a coat rack beside it | 2 | Built (P6) |
| A22 | Laptop + monitors + keyboards | Boxes | Rounded low-poly tech with simple screen glow | 2 | Built (P6) |

### Characters

| # | Asset | Today | Concept art target | Priority | Status |
|---|---|---|---|---|---|
| C01 | Base body proportions | CHAR_Base (rigid parts, small head) | Bigger head (~1/5 of height), rounded torso, mitt hands with a thumb, chunky shoes | 1 | Needed |
| C02 | Faces | Plain | 3 face sets: eyebrows plus mustache / glasses / freckles as swappable meshes or decals | 1 | Needed |
| C03 | Hair | Hair colour only | 3 hairstyles (short, bun, curly) that fit under hats | 2 | Needed |
| C04 | Hats ×3 | Fedora, cap, none | Fedora with band, baseball cap, beanie (concept also shows a cowboy hat, see B) | 1 | Built (refresh) |
| C05 | Outfits ×3 | Shirt+tie, Hawaiian, trench | Shirt with tie and lanyard, Hawaiian shirt, belted trench coat with collar | 1 | Built (refresh) |
| C06 | Accessories ×3 | Glasses, lanyard, headset | Round glasses, ID lanyard, sunglasses | 2 | Built (refresh) |

### UI art

| # | Asset | Today | Concept art target | Priority | Status |
|---|---|---|---|---|---|
| U01 | Wardrobe screen | Paper panel + buttons | Dark slate panel, icon tiles per option, big character preview | 2 | Needed |
| U02 | Mugshot reveal | Halftone panel | Starburst rays, yellow outlined name, yellow tagline banner, speed lines | 2 | Needed |
| U03 | Results sheet | Newspaper panel | Pinned "CASE SOLVED!" sheet: green banner, mugshot, ✔ list, red stamp (keep the newspaper as the transition) | 2 | Needed |
| U04 | Agency badge icon | None | Gold shield for the logo wall, loading screen and Steam capsule | 3 | Needed |

## B. Outside the vertical slice (grows with every feature)

| # | Asset | Feature / phase | Notes | Status |
|---|---|---|---|---|
| B01 | Interrogation Room set (ref: `Interrogation Room Evidence Setup.png`): brushed-metal table, 2 padded metal chairs, hanging dome pendant lamp, camcorder on tripod with red light, one-way mirror window, red "ON AIR" light box, height-chart wall strip, door with "INTERROGATION ROOM B" sign and wired-glass window, handcuffs, tape recorder, photo prints | Phase 10 | West door. Scripted and built: PROP_PaddedChair, PROP_CamcorderTripod, PROP_OnAirBox, PROP_HeightChart, PROP_Handcuffs, PROP_TapeRecorder, PROP_OneWayWindow (frame; the mirror and tinted glass are built in code); table, pendant lamp, folder and mug reuse B13; photo prints are built in code. The door's wired glass reuses the B13 door leaf's window strip | Built |
| B02 | Forensics Lab set (ref: `Forensics Lab_ Fingerprint Analysis.png`): lab bench with drawers, 2 microscopes, test-tube racks, sample bottles, "fingerprint match" wall monitor, laptop, DNA analyser (white box, blue glow), lab stool, lab coat on a hook, yellow biohazard bin, tool tray, joke skull on the shelf, "FORENSICS" crest sign | Phase 11 | West door. Scripted and built: PROP_LabBench, PROP_Microscope, PROP_TestTubeRack, PROP_SampleBottle, PROP_WallMonitor, PROP_Laptop, PROP_DNAAnalyser, PROP_LabStool, PROP_LabCoatHook, PROP_BiohazardBin, PROP_ToolTray, PROP_Skull; the crest sign reuses B13's crest poster plus the room title and motto labels | Built |
| B03 | CCTV Room set (ref: `CCTV Evidence Review Room.png`): 2×2 monitor wall (3 live feeds + 1 gag screen, Rule of Three), console desk with keyboard and jog panel, speakers, swivel chair, "REVIEW. ANALYZE. FIND THE TRUTH." poster, evidence locker with keypad, evidence table with paper evidence bag, bagged prop gun, camera, evidence tape roll | Phase 12 | East door. Scripted and built: PROP_MonitorWall (the 4 feeds are SubViewports in game), PROP_ConsoleDesk, PROP_JogPanel, PROP_Speaker, PROP_EvidenceLocker + PROP_LockerDoor (swinging, carries the keypad), PROP_EvidenceBag, PROP_BaggedGun, PROP_PhotoCamera, PROP_TapeRoll, PROP_WasteBin; keyboard, desk lamp, swivel chair, mug, folder, tent, table and magnifier reuse earlier props; poster and signs are built in code | Built |
| B04 | Records Archive set (ref: `Records Archive Room.png`): tall steel shelving with labelled archive boxes (Financial Records, Personnel Records, Case Files, Evidence Archive, Witness Statements), rolling library ladder, filing cabinets, box cart, reading desk with arm lamp, wire file basket, pen cup, "RECORD ARCHIVES" crest poster | Phase 13 / role 5 | East door. Scripted and built: PROP_MobileShelf (a rolling carriage with its boxes, crank wheel and end tag baked in), PROP_RollingLadder, PROP_BoxCart, PROP_WireBasket; filing cabinets, desk lamp, pen cup, mug, folders, chair, table, crest poster and shared kit reuse earlier props; aisle headers, shelf date labels and the poster motto are built in code. Josh's polish pass: dust, box label handwriting, a "LAST AUDIT 1987" sign | Built |
| B05 | Supervisor office interior | P18-16 (was C5 office growth) | Scripted and built: PROP_ExecDesk, PROP_BossChair, PROP_BossIntercom, PROP_BossMug ("World's Okayest Boss"); filing cabinets, coat rack, sad plant and lamp reused | Built |
| B06 | Cosmetics expansion (Phase 21): hats (cowboy hat, bobble hat, propeller cap), tops (sweater vest, coffee-stained shirt, tuxedo), faces (round glasses, monocle, nose-and-moustache disguise), neck (bow tie, fish tie, gold medal; the terrible tie and lanyard are now their own pieces), trousers (jeans, khakis, shorts, pyjama bottoms, golf trousers), shoes (sneakers, loafers, cowboy boots, bunny slippers, rubber boots) | P21-05 | Scripted and built in `CHAR_Base.py` (`closet()`): COS_Hat_*, COS_Outfit_*, COS_Acc_*, COS_Neck_*, COS_Pants_*, COS_Shoes_*. Josh may polish shapes and colours | Built |
| B07 | Phase 3.5 minigame props: print brush + lift cards, lab test kit, enhance-frame UI, map pins, warrant form + rubber stamp, Intel desk phone handset | P3B | Small props, mostly UI | Needed |
| B09 | Case "photos" for the Enhance minigame and scene photos: one staged Blender render per photo (fairgrounds, backyard, office, lighthouse, photo booth, bar), spots placed to match each case's positions. The Exam photos are done: they use the B32 models | P3B | Render from the same low-poly kit; 1 per case. A drawn skyline stands in now | Needed |
| B08 | Distraction props: sprinkler heads, fire alarm bell, jammed-printer side panel (opens), coffee spill decal | Phase 5 | Needed for P5-02/P5-04; greybox stand-ins in the build now | Needed |
| B10 | Supervisor intercom speaker (wall box with grille), EXIT sign, painted fire assembly point floor marking | Phase 5 | Greybox box + label and a green disc in the build now; speaker should bounce when it talks | Needed |
| B11 | Office ghost look: translucent shader variant of the character, ghostly sheet-over-head cosmetic, possessed-prop glow | Phase 5 (P5-09) | Build uses plain transparency on the normal character | Needed |
| B12 | Coffee steam and cup props: mug with lid for the "Caffeinated" hand pose, steam sprite | Phase 5 (P5-05) | Steam is sphere particles now | Needed |
| B13 | Shared side-room kit (in every reference room): steel shelving unit, archive box (3 label variants), slate wainscot wall panel and checker vinyl floor, ceiling light panel, dome security camera, "Nobody Knows" mug, crest poster frame, EVIDENCE folder and envelope, numbered evidence tent, dark metal desk lamp, potted plant | Phase 9 | Built once, reused by B01 to B04. Scripted and built: PROP_SteelShelf, PROP_ArchiveBox, PROP_DomeCamera, PROP_CrestPoster, PROP_EvidenceTent, PROP_PendantLamp, PROP_MetalTable, PROP_Sawhorse, PROP_DoorFrame, PROP_DoorLeaf (+ existing mug, plant, case folder); checker floor and ceiling panel are built in code | Built |
| B14 | Board dressing from `Nobody Knows_ CorkboardConcept.png`: suspect portrait cards, polaroid photos, typed timeline note, "THEORY" and "MOTIVE?" sticky notes, pinned city map with red X, case-number note, red LED desk clock, magnifying glass | P6-13 | Built: PROP_CityMap, PROP_DeskClockLED, PROP_Magnifier, PROP_PenCup, PROP_FolderStack, PROP_Credenza; stickies, tacks and marker tray are built in code. Suspect portrait cards left out (they would give away free info) | Built |
| B15 | Trim kit: profiled skirting board with mitred corners, chair rail cap at 1 m, crown cove, door casing with head piece, door kick plate, rubber door stop, corner guard, window sill, blinds with one bent slat | C9 lived-in pass | Merge per wall; replaces the plain baseboard boxes | Needed |
| B16 | Drop ceiling: 0.6 m tile + T-bar grid (MultiMesh), stained tile, lifted tile, missing tile with something peeking out, vent grille, smoke detector with LED, cable tray, access hatch | C9 | Replaces the flat ceiling slab | Needed |
| B17 | Floor detail: carpet tile pattern, chair mat, floor outlet box with taped cable, carpet-to-vinyl transition strip, "CAUTION WET FLOOR" sign | C9 | Wear paths and stains come from the C9-01 decal atlas | Needed |
| B18 | Wall fixtures: light switch, power socket, thermostat, fire extinguisher + bracket, fire alarm pull station, first aid box, staff notice board with pinned flyers, Employee of the Month frame, agency licence frame, wrong-month calendar, world clock row, wall whiteboard with marker tray (smudge and ghosting decals) | C9 | Scuffs, nail holes, tape residue, pale picture rectangles and the crack are decals | Needed |
| B19 | Board wall detail: tileable cork speckle (2 to 3 palette browns), worn patches and pin-hole rings, torn paper corners, chipped frame corners, tape repair strip, string spool, tack tin, step stool | C9 | Board itself stays; this is a surface and dressing pass | Needed |
| B20 | Desk clutter sets: every desk (phone-book monitor riser, cable bundle, mouse mat, chair cushion, half-open drawer, desk fan / heater); Lead (in/out trays, OKAYEST DETECTIVE mug, dog photo, stamp set, stress ball); Forensic (arm magnifier lamp, glove box, evidence baggies, tweezers); Intel (second monitor, headphones on stand, energy can pyramid); Field (muddy boots, raincoat, thermos, camera bag, giant keyring); Records Clerk and Phone Desk sets for C2 | C9 / C2 | Small clutter follows PerfBudget (no shadow, hidden past 11 m) | Needed |
| B21 | Shared spaces: kitchenette counter with sink, microwave, fridge with magnets and notes, mug tree, paper towel roll, recycling bin, paper cone stack for the water cooler, paper ream stack, toner box, chained stapler, bowl of mints, out-of-date magazines, umbrella, Case Wall picture lights, trophy shelf | C9 / C5 | The kitchenette and trophy shelf are built (B35) | Needed |
| B22 | Side room wear sets: Interrogation (acoustic foam panels, floor drain, flickering tube light, table bolt ring, wall clock); Forensics (eye-wash station, fume hood, sharps box, stained sink, SAMPLES - NOT LUNCH fridge); CCTV (under-console cable bundle, takeaway box, tape and USB wall shelf, server rack with fan); Archive (dropped file, LAST AUDIT 1987 sign, taped-up box, tilted reading lamp) | C9 | Stains, burn mark and scratches are decals | Needed |
| B23 | Office activity props (Phase 18): three waste bins (one "basketball" bin with a tiny hoop), crumpled paper ball, paper airplane ×3 designs, dartboard + darts, taped race course floor decal and start/finish banner, photocopier with an openable lid, filing-challenge cabinets with 3 labelled drawers, high-score whiteboard, break-area couch, vending machine, snack packets | Phase 18 | Activity props are lobby-only; photocopier and cabinets may reuse C9 shapes. Scripted and built: PROP_HoopBin, PROP_RecycleBox, PROP_PlaneDart, PROP_PlaneGlider, PROP_PlaneBrick, PROP_Dartboard, PROP_Dart, PROP_RaceChair, PROP_StartPost, PROP_Photocopier, PROP_CoffeeBar, PROP_SortCabinet, PROP_ScoreBoard, PROP_Couch, PROP_VendingMachine, PROP_SnackChips, PROP_SnackBar, PROP_SnackCan (sheet: `docs/img/p18_models.png`); paper ball, side table, armchairs, plants and water cooler are reused; track tape, arrows, rug and signs are built in code | Built |
| B24 | Office NPCs (Phase 19): Janitor with mop cart, Receptionist at a front desk, IT Technician with a toolbag, The Intern (oversized lanyard, coffee tray); front desk, mop cart, toolbag. The Supervisor stays unseen: only his blinds animate | Phase 19 | Built on `CHAR_Base` with their own outfits; simple wander, Idle / Walk clips and a carry pose. Scripted and built: PROP_FrontDesk, PROP_MopCart, PROP_Toolbag, PROP_Parcel, PROP_CoffeeTray (sheet: `docs/img/p19_models.png`) and the outfits COS_NPC_Janitor, COS_NPC_Receptionist, COS_NPC_IT, COS_NPC_Intern in `CHAR_Base.glb`. The printer's out tray, the coffee puddle and the sealed envelope are simple shapes made in code: candidates for a later pass | Built |
| B25 | Board and comms dressing (Phases 15, 17): Verified / Doubtful / Disproven rubber stamps and ink pad, WHO / HOW / WHY header cards, attribution tag, request lamp on every station (greyboxed in code in Phase 14: a red bulb on a stalk on each monitor, `RoleDesk._build_lamp`); Phase 15 greyboxes in code: mark stamps as outlined Label3D text with a red cross bar pair for Disproven (`InvestigationBoard._draw_item`), WHO / HOW / WHY dashed slot frames (`_build_slots`), SUBMITTED BY tags, the pocket notebook as a 2D panel (`NotebookUI`), pocket notebook, team photo frame for the Case Wall, archive binder | Phases 14, 15, 17, 21 | Small props and decals, mostly built in code | Needed. P29-13 dropped the mark stamps, ink pad and attribution tags; board pieces are drawn in code (`BoardPiece`) |
| B26 | Category mechanic props (Phase 20): last-seen map pins, three memo copies, getaway exit signs, stopped wristwatch, category stamps on folders | Phase 20 | Built as drawn screens in `src/ui/signature_view.gd` and a folder stamp; no models needed. A 3D stopped wristwatch would still help the exam | Drawn |
| B27 | Evidence chain props (Phases 24 to 27): clear ziplock evidence bag with red-striped label, evidence label sheet, label printer (one per department), exam table with turntable, handheld UV lamp, forensic camera, sealed evidence tray, fingerprint card, lab report headers (one colour per test), green-bar printout, dot-matrix call log, folded map, timeline strip, coloured index cards, red X contradiction card; six board section header cards (SUSPECTS, EVIDENCE, LOCATIONS, TIMELINE, MOTIVE, THEORIES) | Phases 24 to 27 | Paper types are document-generator templates plus a thin prop; each must be recognisable at 3 m. Phase 24 draws the bag, label, print card, lab report, green-bar and dot-matrix pages, map and timeline strip in code (`PageLook`, `BoardPiece`) and reuses PROP_LabelMaker as the label printer on the Forensic, Intel and Field desks. The evidence bag in the hand is still a flat clear sheet: a candidate for a real model | Part built. Phase 25 built PROP_ExamTable (turntable, UV lamp, camera and tray in one) and PROP_EvMug. Phase 26 draws the red X card, opportunity card and ID report in code (`BoardPiece`). Phase 27 draws the six section cards, the tape and the NOT TRUE patch in code (`BoardDressing`, `InvestigationBoard`) |
| B28 | Murder weapon library, 30 props in 9 lookalike families (`03_Development_Phases.md` C11): handguns (revolver, pistol, starter pistol, hot glue gun), silver blades (chef's knife, straight razor, letter opener, cake knife), wooden clubs (baseball bat, rolling pin, croquet mallet), steel bars (tire iron, crowbar, fire poker), heavy red desk items (desk stapler, hole punch, tape dispenser), red cylinders (fire extinguisher, thermos, seltzer siphon), gold trophies (2nd place, 1st place, bowling, participation), yellow ducks (rubber duck, duck soap, duck thermometer), fuzzy toys (talking toy owl, own design; hamster plush; fuzzy slipper) | C11 | Family members share a silhouette and palette swatch on purpose; the tell is a small modelled detail (chip, engraving, gauge). Plan each through `tools/new_model.py`; one family per PR | Needed |
| B29 | Field interviews (Phase 26): witness stand-ins (CHAR_Base outfits: neighbour, delivery driver, bartender), Field clipboard, signed statement pad, observer chair for the Lead behind the glass | Phase 26 | Reuses the Interrogation Room set (B01). Built: PROP_WatchStool (by the glass), PROP_FieldClipboard and PROP_StatementPad (Field desk), sheet `docs/img/p26_models.jpg`. Witnesses are on the phone, with a drawn face, so stand-ins are only needed if they ever come in. The nine scene pictures (`SceneView`) are drawn in code | Built, stand-ins not needed |
| B31 | Out For Lunch placard for the free fifth desk (tent card with half a sandwich) | P18-15 | Scripted and built: PROP_LunchPlacard | Built |
| B30 | Social behavior (Phase 28): 9 claimed desk items (novelty mug, framed pet photo, bobblehead, snow globe, desk cactus, "perfect attendance" rosette, stress ball, wind-up toy, mini zen garden), engraved nameplate, approval and denial sticker sheets, 9 emote clips plus the high five (the reveal entrances are B38) | Phase 28 | Desk items must not share a silhouette with a B28 weapon family; stickers and backdrops are 2D; clips are keyed on `CHAR_Rig` | Needed |
| B32 | Evidence models (Phase 29): dolly, shred strips board, payroll binder, boat shoes, wine bag, ship wheel, bar sink, honey jar, brass telescope, autopsy mannequin, red wagon, tuna can, fingerprint card, lab sample; CRT monitor for every station; stuffed case folder | P29-04, P29-05 | Scripted and built through the model pipeline: PROP_Ev*, PROP_CRTMonitor, PROP_CaseFolder. Josh may polish shapes and colours | Built |
| B33 | Office cat (standing, full stretch, napping: the run swaps the first two) and mouse with cheese; the mouse hole is built in code | P19-09 | Scripted and built through the model pipeline: PROP_CatStand, PROP_CatStretch, PROP_CatNap (shared parts in `art/scripts/cat_parts.py`), PROP_Mouse | Built |
| B34 | Evidence models for cases 007 to 010 (Phase 20): giant red museum button, penguin-sized yellow raincoat, sauce-stained menu with a leek, stage sandbag with a cut rope end, gold ceremonial scissors | Phase 20 | The menu and trolley exams reuse PROP_EvShredStrips and PROP_EvDolly; the raincoat and sandbag exams use the flat photo for now | Needed |
| B35 | Archive and office growth (Phase 21): case binder on a reading stand, trophy shelf, trophy cup, kitchenette (fridge, sink, microwave, mugs) | P21-02, P21-06 | Scripted and built through the model pipeline: PROP_ArchiveBinder, PROP_TrophyShelf, PROP_TrophyCup, PROP_Kitchenette. The bigger board and the Case Wall name plates are built in code | Built |
| B36 | Female character body with every existing piece of clothing recut for it, 16 new pieces of clothing and jewellery, 7 hairstyles | P31-01 to P31-03 | Scripted and built: `CHAR_Female.glb`, `COS_*` from `art/scripts/characters/CHAR_Extras.py` | Built |
| B37 | Ridiculous hats: cat, safety cone, jack-o'-lantern, santa hat, disco ball, rubber duck, toilet plunger, potted cactus, birthday cake, police siren, shark, flying saucer | P31-04 | Scripted and built: `COS_Hat_*` from `art/scripts/characters/CHAR_Hats.py`, light shafts in `assets/shaders/beam.gdshader` | Built |
| B38 | Comic intro: three entrance clips, speed-line and pop-dot backdrops, flying paper | P31-07 | Clips in `CHAR_Anims.py`, backdrops in `assets/ui/` | Built |
