# Art guide and Blender re-model list

**Visual target:** `docs/img/concept_art_v1.png` (Josh, 2026-12-18). Use it as the guide for all model, material and UI work. Our own designs: match the mood and proportions, don't copy anything from other games.

![concept](img/concept_art_v1.png)

## What the concept art tells us

- **Mood:** warm, soft-lit office in the evening. Ceiling panel lights, warm wood, purple-grey carpet, cream walls, blue-grey metal (filing cabinets, lockers). Lots of plants.
- **Shapes:** chunky, rounded low-poly with bevelled edges. Nothing razor-thin. Props are slightly oversized so they read in first person.
- **Characters:** stylized proportions. The head is about 1/5 of body height (bigger than our current mockup), with big readable features: mustaches, round glasses, lanyards, hats. Hands are simple mitts with a thumb.
- **Set dressing that sells "detective agency":** agency logo wall with a gold badge crest, folder stacks everywhere, sticky notes, coffee mugs, an "OPEN CASES" sign on the island, a red digital countdown clock on the wall.
- **Board:** cork in a dark wood frame. Paper header cards for SUSPECTS, EVIDENCE, LOCATIONS, TIMELINE and THEORIES. Photos with white borders, yellow sticky notes, red string, a wall clock and a city map pinned on it.
- **Case Wall ("OUR CASES"):** dark frames with a photo, the case number, the title, and a green ✔ Solved or red ✘ Failed ribbon.
- **UI:** dark slate panels with bold condensed headings. The comic reveal uses a starburst background, yellow title text with a black outline, and a yellow tagline banner. The results screen is a "CASE SOLVED!" sheet pinned to the board, with a mugshot, ✔ checklist, time and score, and a red rubber stamp.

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
| A03 | Central island + "OPEN CASES" sign | Wood box | Dark wood counter with a lighter top, folder stacks, angled sign with arrow | 1 | Built (P6) |
| A04 | Case folder | PROP_CaseFolder.glb | Manila folder with a coloured tab, paper peeking out, stamp area | 1 | Built (palette refresh) (P6) |
| A05 | Role desks ×4 | Coloured boxes | Wood desks with drawers, a monitor and keyboard, a desk lamp, a role colour accent strip | 1 | Built (P6) |
| A06 | Office chair | Box chair | Rolling chair with a star base and a rounded back | 1 | Built (P6) |
| A07 | Investigation Board | Cork box + labels | Dark wood frame, header cards ×5, push pins, red string spool, wall clock, pinned city map | 1 | Built (frame + header cards in Godot) (P6) |
| A08 | Printed sheet + photo card + sticky note | Box + texture | Paper with a slight curl; photo with a white border; square yellow sticky note | 1 | Needed |
| A09 | Printer | Off-white box | Chunky office laser printer with an output tray, a status light and a paper drawer | 1 | Built (P6) |
| A10 | Case Wall frames | Wood boxes | Dark frames, photo area, number/title plate, ✔/✘ ribbon, gold variant | 1 | Built (P6) |
| A11 | Red digital countdown clock (wall) | None (HUD only) | Red LED clock on the wall that mirrors the case timer | 2 | Built (P6) |
| A12 | Glass Supervisor office + blinds | Translucent boxes | Framed glass partition, closed blinds, door with a nameplate | 2 | Needed |
| A13 | Side doors ×4 + room signs | Wood boxes | Office doors with a window strip, handle and engraved room plate | 2 | Built (P6) |
| A14 | Filing cabinets + lockers | None | Blue-grey metal, 3–4 drawers, label slots | 2 | Built (P6) |
| A15 | Armchairs + side table (waiting area) | None | Navy fabric club chairs, small round table with magazines | 2 | Built (P6) |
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
| B01 | Interrogation Room set: table, 3 chairs, one-way mirror, lamp, recorder | C8 side rooms | West door | Needed |
| B02 | Forensics Lab set: microscope, UV lamp, fume hood, sample fridge, lab stools | C8 side rooms | West door | Needed |
| B03 | CCTV Room set: monitor wall (3×3), console, swivel chair, snack pile | C8 side rooms | East door | Needed |
| B04 | Records Archive set: sliding filing cabinets, ladder, box stacks | C8 side rooms / role 5 | East door | Needed |
| B05 | Supervisor office interior (only seen in gags) | C5 office growth | Desk, intercom, "World's Okayest Boss" mug | Needed |
| B06 | Cosmetics expansion: pants ×3, shoes ×3, cowboy hat, beanie variants | C4 | Concept shows pants/shoes categories | Needed |
| B07 | Phase 3.5 minigame props: print brush + lift cards, lab test kit, enhance-frame UI, map pins, warrant form + rubber stamp, Intel desk phone handset | P3B | Small props, mostly UI | Needed |
| B09 | Case "photos" for the Exam and Enhance minigames: one staged Blender render per photo (wagon, dolly, shred strips, boat shoes, bar sink, autopsy sketch, backyard, office, lighthouse), spots placed to match each case's hotspot positions | P3B | Render from the same low-poly kit; 2 per case | Needed |
| B08 | Distraction props: sprinkler heads, fire alarm bell, jammed-printer side panel (opens), coffee spill decal | Phase 5 | Needed for P5-02/P5-04; greybox stand-ins in the build now | Needed |
| B10 | Supervisor intercom speaker (wall box with grille), EXIT sign, painted fire assembly point floor marking | Phase 5 | Greybox box + label and a green disc in the build now; speaker should bounce when it talks | Needed |
| B11 | Office ghost look: translucent shader variant of the character, ghostly sheet-over-head cosmetic, possessed-prop glow | Phase 5 (P5-09) | Build uses plain transparency on the normal character | Needed |
| B12 | Coffee steam and cup props: mug with lid for the "Caffeinated" hand pose, steam sprite | Phase 5 (P5-05) | Steam is sphere particles now | Needed |
