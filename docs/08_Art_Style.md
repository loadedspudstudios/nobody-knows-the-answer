# Art style

Josh's direction (2026-12-22): "Adjust all of the UI, models, UVs, and textures of the game to match this new art style." The picture that came with it is the target for everything you see:

![Style target](img/style_target_v2.png)

It replaces `docs/img/concept_art_v1.png` wherever the two differ. Garbled words in it are artifacts of the picture, not text for the game.

## In short

- **Warm late-afternoon office.** Taupe walls, tan floorboards, orange wood, terracotta pots, pendant lamps. Screens and steel are the only cool colours.
- **Soft, chunky shapes.** Every edge is rounded, surfaces are painted (a little grain, a little wear), corners are darker. No black outlines in the 3D world.
- **Screens are thick rounded objects** with a dark outline, a coloured frame and a name tag, lit from above. The office behind them goes out of focus.
- **One typeface**, condensed and bold, on every screen and sign.

## 1. The 3D world

| What | How | Where |
|---|---|---|
| Colours | One list of named swatches. The swatch names never change, only their values | `src/office/palette.gd`, mirrored in `art/scripts/nkta_helpers.py` |
| Painted textures | A script paints the swatch atlas (8 x 4 tiles of 256 px: wood grain, brushed metal, fabric, speckle), the room surfaces and the poster. Run it after changing a colour | `python3 tools/make_textures.py` |
| UVs | Each face is unwrapped into its swatch's tile, sized in metres, so grain is the same size on every model | `soften()` in `nkta_helpers.py` |
| Soft edges and shade | The final stage bevels every shell, welds normals and bakes corner shading into vertex colours. Model scripts stay simple | same |
| Lighting | Warm lamps, neutral fill, wrapped diffuse and a faint sheen | `src/office/office.gd`, `src/render/toon.gd` |
| Rooms | Walls, floor, ceiling and cork repeat by the metre from world position, so there are no stretched surfaces | `Palette.surface()` |
| People | Lofted bodies, tapered limbs, mitten hands, small painted faces. Fedora, trench coat and shades are the default look | `art/scripts/characters/CHAR_Base.py` |

The pale line round whatever E would act on is still there (`Highlight`). It is now the only outline in the room.

## 2. Screens

Everything is drawn by `Look` (`src/ui/look.gd`). Don't build a new style box; use one of these.

| Piece | Use for |
|---|---|
| `Look.frame()` | The outside of any big screen: outline, thick rim, inner line, face |
| `Look.tag()` | The name in the top left corner |
| `Look.paint(button, colour)` | Any button. `PaperKit.tab()` already does it |
| `Look.slab()` | Any card, plate or panel |
| `Look.gradient()` | A plain face lit from above |
| `UiKit.backdrop(screen)` | Blurs everything behind a screen while it is open. `Desk` already does it |

| Colour | Means |
|---|---|
| Green | The one main action |
| Blue | Close, or a link |
| Gold | Your choice, page turning, numbers |
| Red | A warning, a stamp, "clear", "shred" |
| Cream | Everything else you can press |
| Pale blue line | What you are pointing at |

| Screen | Frame |
|---|---|
| Case file, forms, menus | Tan card on cream |
| Wardrobe, archive, Supervisor | Dark wood |
| Keypad, interrogation | Blue-grey steel |
| Coffee, copier, planes | Pale green tile |
| Computers | Thin midnight-blue monitor |

Case file covers carry a small picture of "the scene" (`SceneArt`, one per case number). It shows what the title already says and never a clue. A new case needs one; without it the cover shows a magnifying glass.

## 3. Type

| Use | Font | Call |
|---|---|---|
| Titles, tags, stamps | Asap Condensed Bold | `Fonts.bold()` |
| Labels, buttons, signs | Asap Condensed SemiBold | `Fonts.hand()` |
| Text you read in full, computers | Asap Condensed Medium | `Fonts.typed()`, `Fonts.ui()` |
| What a player wrote: notebook, sticky notes | Patrick Hand | `Fonts.scrawl()` |
| Newspaper headlines, small print | Abril Fatface, Special Elite | `Fonts.headline()`, `Fonts.press()` |
| Green terminal text | VT323 | `Fonts.terminal()` |

Special Elite is Apache 2.0, the others are SIL OFL 1.1. Files and licence texts are in `assets/ui/fonts/`. Every new font goes into `Fonts.warm()`, or its first use freezes the game.

## 4. Checking your work

- `-- --host --screenshot=/tmp/x --style_shots`: people, island, poster wall, desk, overview (about a minute).
- `--p20_shots` (case files, map and door puzzles), `--desk_shots`, `--p29_shots` (computers), `--p29b_shots` (archive, notebook, phone, newspaper), `--board_shots`, `--p17_shots` (menus and settings).
- 1280 x 720 is the tight size for text. Look there first.

![Before and after](img/p30_before_after.png)
