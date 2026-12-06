# Art manifest: environments, tiles, portraits, title (producer A2), round 3

Round 3, 2026-12-06, answering `production/qa/evidence/art/critic-environments-round2.md`.
Model `gpt-image-2.5-sunburst` (16:9, 1K, high). **Generations this round: 10 of 40**
(portrait lineup 2, Act 1 mid 2, Act 1 far 2, tavern wall edit 2, title edit 2). Round 2 used 8,
round 1 used 8. The round 2 manifest is kept at `assets/art/_wip/a2r3/manifest_round2_backup.md`.

Every shipped file passes the palette check (0 off-palette, 0 semi-alpha; Ysolde against
Hearthlight plus Velvet V3 and V4 only). Every far and mid layer is under its value cap except
light-source colours. Report: `production/qa/evidence/art/palette_check_round3.md`
(observations only). Scores are my own against Appendix A (stills: mean of the nine criteria
other than animation); the critics decide. No Godot binary was on PATH in this session, so there
are no new in-engine frames; the 640 x 360 mock-ups below are built from the shipped files.

## What changed at the root

1. **Cleanup stage** (`tools/asset-pipeline/cleanpix.py`, new; `pixelize.py` and `scenepix.py`
   CLIs unchanged). After quantising, per material region: material map mode-filtered and regions
   under N px merged (no hue-hopping blotches); optional per-region posterise to 3 or 4 steps of
   the region's own ramp; colour mode filter restricted to the material (so an eye or a mortar
   line of another material survives); clusters under N px merged into the neighbour they touch
   most; isolated pixels and 1 px spurs straightened; protect masks for faces and lights; binary
   alpha. Plus `rim_and_outline` (portraits: H5 rim on top-facing edges, 1 px Ink outline, bottom
   open). Posterise is off for every shipped asset: on these sources it banded gradients.
2. **Generate chunky, not painterly.** Every new prompt asks for "large hard-edged square pixels
   on a coarse grid (the whole image about 320 pixels wide), big deliberate flat clusters, 3 flat
   tones plus 1 highlight per material". The tavern wall and the title are edits of the round 2
   images with that instruction and "same layout"; they came back as real flat clusters, so the
   768 -> 640 downscale keeps them and the cleanup only merges what quantising breaks up.
3. **Masonry re-pixelled at 1:1 where the cap kills it.** Under the N4 cap, brick and mortar of
   any painted source fall into one tone. Act 1 far and mid take their composition from the new
   generations (arch count, pier width, springing, ring depth, mould and chain placement) and are
   drawn by script on a fixed grid (`assets/art/_wip/a2r3/vault.py`): running-bond bricks with a
   lit top row, voussoir rings with lit extrados and shadowed soffits, keystones, imposts, damp
   patches over several bricks, mould as fringes and drips, all periodic in 640 px.
4. **Portraits: one image, one chain.** All six from one lineup prompt with a strict shared spec,
   processed identically; heads matched by eye-to-chin distance (15 to 16 px), eyes on rows 38
   to 40, all facing right.

Build scripts (re-runnable, from the repo root, in order): `assets/art/_wip/a2r3/build_portraits.py`,
`build_act1.py`, `build_tiles.py`, `build_tavern_layers.py`, `build_near_title.py`, then
`assemble.py` (copies to game paths, writes every evidence file).

## Evidence for critics

- Per asset `production/qa/evidence/art/<asset_id>/`: `raw.jpg` (the generation it comes from,
  or for Act 1 the composition source), processed file, `preview_4x.png` on Umbra N3,
  `tiled_twice_1x.png` and `seam_check_3x.png` for every wrapping layer.
- **640 x 360 mock-ups with the Newcomer** (and a Cellar Grunt in Act 1):
  `bg_act1_*/composite_source_{1x,2x}.png` and `composite_ingame_{1x,2x}.png` (far x 0.6, mid
  x 0.72, room tint #8a7fa6, as `room_backdrop.gd` and `rooms.json` do); the Act 1 terrain in the
  mock-up (floor, a raised block with a step, a ceiling ledge) is built from the blob set by mask.
  `bg_tavern_*/composite_{1x,2x}.png` (far, near, floor tiles, five 32 x 32 props, foreground).
- **Tiling mock-ups** `tile_act1/` and `tile_tavern/tiling_mockup_{1x,4x}.png`: a field with a pit,
  a block with a step (inner corners), a floating ledge with an underside, a one-wide pillar and a
  single block, every cell chosen from `blob47.json` by its neighbour mask.
- Portraits: `portrait_<id>/cast_contact_{1x,4x}.png` (all six) and
  `dialogue_panel_mock_2x.png` (each on a Soot panel, as the dialogue box shows them).

## Summary

Flows: P3 = `sMiRN36RoKFbnS09qoAh` (portraits); A3 = `2YBX3tZprPKYrDJHNlke` (Act 1);
A = `CrjIC4ZInbKTZZRe64vH` (tavern wall); C = `p3LPBNTelvEgx8vqCB25` (title).

| Asset id | Game path | Size | Frames / fps | Flow / generation | My score |
|:-|:-|:-|:-|:-|:-|
| bg_act1_far | assets/art/backgrounds/act1/far.png | 640 x 360 opaque | 1 / n.a. | A3 / ObAXJJEwPD0qiCoEPDGU (composition; drawn 1:1) | 7.9 |
| bg_act1_mid | assets/art/backgrounds/act1/mid.png | 640 x 360 alpha | 1 / n.a. | A3 / gBVwDRgRX8ynOERaZhCK (composition; drawn 1:1) | 7.9 |
| tile_act1 | assets/art/tiles/act1/tiles.png (+ blob47.json) | 128 x 160 (16 px cells) | 1 / n.a. | none (drawn at 1:1) | 8.1 |
| bg_tavern_near | assets/art/backgrounds/tavern/near.png | 640 x 360 alpha (windows) | 1 / n.a. | A / DdpASBCF9IWYDPL9cJkJ (edit of 8ZLWZKnlORjLbV3tLxgk) | 7.8 |
| bg_tavern_far | assets/art/backgrounds/tavern/far.png | 640 x 360 opaque | 1 / n.a. | none (drawn at 1:1) | 7.5 |
| bg_tavern_mid (foreground) | assets/art/backgrounds/tavern/mid.png | 640 x 360 alpha | 1 / n.a. | A / tlCLjFNboIshXxbhiXmn (round 1 beam kept; lanterns and herbs drawn 1:1) | 7.5 |
| tile_tavern | assets/art/tiles/tavern/tiles.png (+ blob47.json) | 128 x 224 (16 px cells) | 1 / n.a. | none (drawn at 1:1) | 7.6 |
| bg_title_far | assets/art/backgrounds/title/far.png | 640 x 360 opaque | 1 / n.a. | C / DEZ9RfAkbJYtuyAYYA6c (edit of tPL5Q4Xk7MA4XMtKJOXX) | 8.0 |
| portrait_mara | assets/art/portraits/mara.png | 96 x 96 alpha | 1 / n.a. | P3 / LxaL3d6YPAv8OeWlBI4n | 7.8 |
| portrait_tobin | assets/art/portraits/tobin.png | 96 x 96 alpha | 1 / n.a. | P3 / LxaL3d6YPAv8OeWlBI4n | 7.5 |
| portrait_brenna | assets/art/portraits/brenna.png | 96 x 96 alpha | 1 / n.a. | P3 / hIRPvQ1VQOfuXNHiot2I | 7.8 |
| portrait_ysolde | assets/art/portraits/ysolde.png | 96 x 96 alpha | 1 / n.a. | P3 / hIRPvQ1VQOfuXNHiot2I | 7.9 |
| portrait_pip | assets/art/portraits/pip.png | 96 x 96 alpha | 1 / n.a. | P3 / hIRPvQ1VQOfuXNHiot2I | 7.6 |
| portrait_hal | assets/art/portraits/hal.png | 96 x 96 alpha | 1 / n.a. | P3 / hIRPvQ1VQOfuXNHiot2I | 7.6 |

Unused: Act 1 mid B 608a1E09fRTXjcg1ZBWk, Act 1 far B 4oqI7UnUSXI8rVOFFMWr, tavern wall
LEOEXUUm5XgQ75KFjLvw, title Wr7nlVUmbTiSCx53ZtuQ (all close alternatives).

## Tileset layout (code must read this)

Both atlases: 16 x 16 cells, 8 columns. **Rows 0 to 3 keep their positions and meaning**:
row 0 eight top-surface variants, row 1 eight fill variants, row 2 one-way left, middle, right,
then spikes (tavern: tankard), then four props (act1: bottles, candle, cobweb, cask; tavern:
candle, stool, cask, stool), row 3 the edge row (top-left cap, top-right cap, single-width top,
left face, right face, ceiling underside, ceiling left, ceiling right; "left" = open on the
left). The tavern atlas gains row 3 too.

**New: rows 4 to 9 are the 47-tile blob terrain set.** Cell for a solid tile = look up its
8-neighbour mask in `assets/art/tiles/<biome>/blob47.json` (`mask_to_cell`: mask -> [col, row]).
Bits: N=1, NE=2, E=4, SE=8, S=16, SW=32, W=64, NW=128; a diagonal bit counts only when both
orthogonals beside it are solid (standard 47 reduction). Mask 255 (all solid) has its own blob
cell, but use the 8 fill variants of row 1 for variety; mask 255 minus N, NE, NW (open above
only) likewise has a blob cell, but use the 8 top variants of row 0. Cell (7, 9) is a spare
fill. Every blob cell is full-solid for collision. `assemble.py` `blob_lookup()` is a working
reference. `RoomTileset` today builds rows 0 to 3 only (it reads `has_edges` from the height),
so nothing breaks: the new rows are ignored until code uses them.

**Tavern only, rows 10 to 13: eight 32 x 32 props** (bible 6 asks 20 to 30 props per tavern
screen; the 16 px row-2 props were half the size of the baked stools). Pixel rects
[x, y, w, h], also in `tiles/tavern/blob47.json` `props_32`: round_table [0, 160], bar_stool
[32, 160], big_cask [64, 160], crates [96, 160], coat_rack [0, 192], dog_bowl [32, 192],
tankard_tray [64, 192], bucket_broom [96, 192], each 32 x 32, feet on the bottom row.
`TavernFloor` can draw them like the row 2 decor with a 32 px cell.

## Other notes for code

1. `tavern/near.png` is now painted down to the bottom: rows 262 to 303 are floorboards seen
   from just above, a wall-foot shadow, a flagstone hearth apron and a rug (critic: "dead band
   behind the patrons"). It is opaque except the window glass, so `WALL_BOTTOM` and the plain
   plank `ColorRect` are now fully covered (harmless; they can go). Layout is the round 2 layout:
   window glass measured at (42, 83)-(85, 120) and (549, 83)-(593, 120) (the `WINDOWS` consts fit
   within 1 px), clock centre about (226, 50), hearth fire (366, 231), forge mouth (484, 219),
   flames still painted in light colours at (223, 88), (328, 137) and (224, 198); the other
   candles are painted unlit, so runtime lights there are fine.
2. The notice-board prop that code draws over the painted notice board (x about 540 to 600,
   y 125 to 175 on `near.png`) doubles it; drop the prop or move it.
3. `tavern/mid.png` is the bible's 1.25 foreground (beam, braces, three different lanterns,
   three herb bundles), loaded under the name "mid". Recorded deviation: the file name stays so
   the code path does not change.
4. `tavern/far.png` is seen only through the windows: lantern posts at x 54 and 560 (lanterns at
   y 88 to 95) and the signpost at x 445 sit in the window rows 84 to 120.
5. Portraits: 96 x 96, binary alpha, 1 px Ink outline except the cut bottom edge, H5 rim on
   top-facing edges, eyes on rows 38 to 40, all facing right. One neutral expression each.

## Per asset

### Portraits (one lineup, identical processing)
Prompt (2 variations, one call): "Wide 16:9 image. A matched lineup sheet of six dialogue
portraits for a 2D pixel art fantasy tavern game, drawn by one pixel artist in one sitting,
arranged in a grid of 3 columns and 2 rows with wide even gaps. Strict shared spec for all six,
identical in every cell: chest-up bust cut off flat at the bottom of its cell; three-quarter
view, body and face turned towards the RIGHT side of the image (we see more of the left cheek,
the nose points right); every head exactly the same size, about one third of the cell height,
the eyes at the same height in every cell, the top of every head well inside the cell. Chunky
hand-made pixel art: large hard-edged square pixels, each bust drawn on a coarse grid of about
80 by 80 pixels, big deliberate flat colour clusters, 3 flat tones plus 1 highlight per material,
no texture noise, no dithering, no speckle. A clean unbroken 1-pixel near-black outline around
every whole silhouette. Lighting identical in every cell: one warm key light from directly above
(top of the head, brow, bridge of the nose, cheekbones and tops of the shoulders lit); clear
shadow shapes under the brows, under the nose, under the chin and under hat brims; cool dusky
violet-grey fill in the shadows; a thin warm amber rim line along the top of the head and
shoulders only. Never lit from the left or right side. Flat solid pure magenta (#FF00FF)
background everywhere around the busts, no frames, no panels, no backdrop. Small, simple faces in
the same proportions for all six: small eyes of two or three pixels, a short nose shape, a simple
mouth line. [then one sentence per character: Mara (braid, cream shirt, wine bodice, bar towel),
Old Tobin (bald, white moustache, moss coat, mustard scarf, fiddle with scroll and pegs), Brenna
(copper crop, leather apron, iron hammer with grey head), Ysolde (tall black hood, crimson-violet
lining, one eye and the chin lit, two bone dice), Pip (freckles, brown felt cap, cream apron, tray
with two pewter tankards), Hal (auburn beard streaked grey, blue-grey hooded cloak, rusted chain,
lantern fully inside the cell)] Avoid: blur, anti-aliasing, gradients, soft shading, airbrush,
glow haze, 3D render, photo, painterly, anime, big eyes, chibi, text, letters, numbers, names,
labels, watermark, signature, logo, frames, borders, side lighting, characters facing left,
magenta clothing." The full text is in the flow.
Processing (`build_portraits.py`, same chain for all six): cell crop scaled so eye-to-chin is
15 px (Tobin and Pip 16 px so the bust reaches the frame bottom), eyes on row 38 (Tobin and Pip
40); scenepix portrait (master plus Hearthlight, Ember red removed); cleanpix with the face box
protected (material smoothing, clusters under 3 px merged, no colour mode filter); Brenna's hair
Blood and Wine to H3 and H2 (copper); Ysolde's lining to V4 and V3 only; H5 rim on every
top-facing edge pixel in rows 0 to 69; 1 px Ink outline, bottom open.
Scores (palette, silhouette, technical, line, cleanliness, light, value, style, originality):
Mara 8, 8, 8, 8, 7, 8, 8, 8, 7.5 = 7.8. Tobin 8, 7.5, 8, 7.5, 6.5, 7.5, 7.5, 8, 7.5 = 7.5
(coat still mottled, fiddle scroll small). Brenna 8, 8.5, 8, 8, 7, 7.5, 8, 8, 7.5 = 7.8.
Ysolde 8.5, 8.5, 8, 8, 7.5, 8, 7.5, 8, 7.5 = 7.9. Pip 8, 8, 8, 7.5, 6.5, 7.5, 7.5, 8, 7 = 7.6
(apron mottled). Hal 8, 8, 8, 7.5, 6.5, 7.5, 7.5, 8, 8 = 7.6 (cloak mottled).
Weak across the cast: cloth interiors keep some source texture; one expression each.

### bg_act1_mid (7.9)
Composition prompt (2 variations): "Wide 16:9 landscape image. Middle-distance parallax background
layer for a 2D side-scrolling pixel art game, on a flat solid pure magenta (#FF00FF) background.
Strict side-on orthographic front elevation, no perspective. Chunky hand-made pixel art: large
hard-edged square pixels on a coarse grid (the whole image about 320 pixels wide), big deliberate
flat clusters, crisp straight brick courses, 3 flat tones plus 1 highlight per material, no
texture noise, no speckle, no dithering, no outlines. Subject: an old underground brick wine
cellar wall seen straight on. Three low, wide round barrel-vault arches side by side across the
full width, on thick squat brick piers; the left and right image edges cut exactly through the
middle of a pier so the image repeats sideways. Each arch ring is built from clearly separate
wedge-shaped voussoir bricks radiating from the centre with a keystone, stepping cleanly around
the curve; the top face of every arch ring and the top course of every pier is lit from directly
above, and the underside (soffit) of each arch is in deep shadow. The arch openings are empty flat
magenta. [...] Nothing inside the arches, no wine racks, no ladders, no shelves, no barrels, no
scaffolding, no horizontal bars. [...] Value: very dark and low contrast overall, dusky
grey-violet and plum brick, cold shadows. No glow, no torches, no fire. Mood: damp, mouldy,
cramped, dusty, forgotten. Avoid: [standard negatives]." Full text in the flow.
Drawn at 1:1 (`build_act1.py`, `vault.py`): bricks 9 x 4 (Dusk top row, Umbra body, Soot mortar,
darker bricks in damp patches), three vaults on 75 px piers, 17 voussoirs per ring with lit
extrados (Dusk), Soot soffit band and 4 px reveal inside every opening, imposts, keystones, a
broken top in whole bricks, Cellar Mould (M2, M1) fringes on each haunch with drips, drips from
every springer, a chain from the middle crown. **Wine racks: diamond-lattice racks with a low
pitched cap and bottle ends in the diamonds, Char under the cap, no rungs, no flat lit top**,
both lower than the hero's head. Cap N4: no pixel above it.
Scores: palette 8, silhouette 8, technical 8, line 8, cleanliness 8, light 7.5, value 8.5,
style 8, originality 7. Weak: regular, slightly mechanical brick field; one ring shape repeated.

### bg_act1_far (7.9)
Composition prompt (2 variations): far-layer version of the above: "the far depths of an
underground brick cellar, almost black. Two rows of distant brick barrel-vault arcades: a back
row of five small round arches across the full width, and lower down a nearer row of four
larger round arches on squat piers [...] only the top edge of each ring faintly lit from above;
the arch openings are pure flat near-black [...] In three of the dark arch openings, a tiny
distant hanging lantern, a few pixels tall, with a small warm amber flame." Full text in the flow.
Drawn at 1:1: opaque, back arcade (5 arches, 8 x 4 bricks, Soot) over a string course, front
arcade (4 arches, Soot bricks, Umbra-lit ring tops), Ink openings, floor band; four lanterns
(4 x 4 body, 2 px flame Gold with Spark core, chain) in four openings. Cap N4 except flames.
Scores: palette 8, silhouette 8, technical 8, line 8, cleanliness 8.5, light 7.5, value 8.5,
style 8, originality 7. Weak: very regular; reads as two arcades, not great depth.

### tile_act1 (8.1)
Drawn at 1:1 (`build_tiles.py`, the round 2 block and lip drawing reused). Fixes: every stone
tone one step down (Ash lit top row, Dusk body, Umbra shadow row, Soot mortar) plus a 2 px
Pewter highlight at each block's top-left, so the Cellar Mould lip (M5 over M4, M6 highlights)
is clearly the brightest band; single-pixel cracks and the cyan drip pixels merged into their
neighbours; the 47-tile blob set (rows 4 to 9) with side faces (Soot edge, Umbra face), rounded
outer corners, inner-corner notches and undersides; row 3 regenerated from the same renderer.
Scores: palette 8, silhouette 8.5, technical 8, line 8, cleanliness 8, light 8, value 8.5,
style 8, originality 7.5. Weak: inner corners are simple notches; props unchanged from round 2.

### bg_tavern_near (7.8)
Edit prompt (2 variations): "Redraw this pixel art tavern back wall as clean, chunky, hand-made
pixel art. Keep it a wide 16:9 image with exactly the same layout: every object stays at the same
position and size (posts at both edges, the front door on the left, the two small leaded windows
high on the left and right, the round clock, the back-bar shelves and the bar counter with its
stools, the candles, the banner with the tankard emblem over the inglenook hearth with its
cauldron, the forge arch, the notice board, the cellar door on the right). Change: 1. Style:
large hard-edged square pixels on a coarse grid [...] 2. Shelves: fewer, larger, clearly separate
objects [...] 3. Plaster panels [...] flat smoky brown with a few deliberate cracks, not blotches.
4. The hearth fire: smaller and lower, a compact flame shape in orange and amber, no white-hot
core, no glow on the surrounding stone [...] 5. The flat magenta band along the bottom becomes a
wooden floor seen from slightly above [...] a soft dark shadow strip along the base of the wall,
a square stone hearth apron of grey flagstones in front of the fireplace, and a worn dark red rug
in front of the bar. 6. The window glass stays flat solid pure magenta (#FF00FF). [...]" Full
text in the flow.
Processing: scenepix near (cap Ash N5, warm palette, no Ember red, no cold blues), cleanpix
(material smoothing, clusters under 3 px merged), window glass transparent with the leading kept
in Char, hearth one step down (no Candle or H6 core, fire-lit stone H3 to H2), light colours
kept only in the fire, the forge mouth and flame-shaped candle pixels (clock face and notice
papers under the cap). Layout matches round 2 (see notes for code).
Scores: palette 8, silhouette 8, technical 8, line 7.5, cleanliness 7.5, light 7.5, value 8,
style 8, originality 8. Weak: floorboard band slightly blotchy; painted wall sconces unlit.

### bg_tavern_far (7.5)
Drawn at 1:1 (`build_tavern_layers.py`): sky in Deep with three flat Slate clouds (2 x 2 checker
on their lower edge only), a treeline of rounded crowns and firs, a dry-stone field wall with
lit top rows, mud road with ruts and puddles, Moss tufts, two lantern posts (x 54, 560) and a
signpost (x 445), all inside the window rows. No duplicated band. Cap N4 except the flames.
Scores: palette 8, silhouette 7.5, technical 8, line 8, cleanliness 8.5, light 7, value 8.5,
style 7, originality 7. Weak: simple, sparse; only judged through two small windows.

### bg_tavern_mid, the foreground (7.5)
Round 2 beam and corner braces kept. Three different lanterns drawn at 1:1: a tall six-sided
lantern on a long chain, a squat caged globe on a short chain, a peaked cage with a candle on
the longest chain (Ink and Soot, Hearthlight glass). Three drying bundles as Ink teardrops with
2 px leaf tips and Soot lit tips, different lengths. Fragments under 8 px removed. Coverage
well under 15%.
Scores: palette 8.5, silhouette 7.5, technical 8, line 7.5, cleanliness 8, light 7, value 8,
style 7, originality 7. Weak: lanterns are smaller than round 2's; herbs read as dark cones.

### tile_tavern (7.6)
Drawn at 1:1. Floorboard tops: Hearthlight H5 lip over Honey, board face Tan, Oak, Dark oak,
board-end seams with a lit edge, worn H6 spots, 2 px nail heads, a dark gap, then joist bricks.
Fills: two brick courses, each block highlight (Oak, 2 px), lit top (Dark oak), body (Char, 1 in
7 Hearthlight H2), shadow row; chips, a spilt-ale brick, tally scratches. Benches, a pewter
tankard with foam, a candle, a stool and a cask filling their cells. Rows 3 to 9: edge row and
the 47-tile blob set. Rows 10 to 13: eight 32 x 32 props (round table with a tankard and a die,
bar stool, big cask with tap, crate stack, coat rack with cloak and hat, dog bowl with a bone,
tankard tray, bucket and broom).
Scores: palette 8, silhouette 8, technical 8, line 7.5, cleanliness 8, light 7.5, value 7.5,
style 7.5, originality 7. Weak: props are simple; brick fills are busy.

### bg_title_far (8.0)
Edit prompt (2 variations): "Redraw this pixel art title screen background (an old
timber-framed inn at night) as clean, chunky, hand-made pixel art. Keep it a wide 16:9 image with
exactly the same composition [...] Change: 1. Style: large hard-edged square pixels on a coarse
grid [...] no scattered single pixels anywhere [...] 2. The roof: clear horizontal courses of
slate tiles in dark slate blue, each course a clean row with a slightly lighter top edge, the
ridge line lit from above. 3. The plaster panels [...] flat pale grey-violet, clean. 4. The left
hedge and grass: a few big rounded clumps of dark green, no smudges. 5. The lantern by the cellar
hatch and the door lantern: warm orange-amber flames like the windows, not yellow-green. 6. The
sky: completely clean deep navy with only a few large simple cloud shapes on the left, no specks,
no stars. Constraints: no rain, no text, no letters, no logo, no watermark, no border, no glow
haze, no gradients." Full text in the flow.
Processing: scenepix full layer without Arcane (the saturated navy turned purple), cleanpix
(material smoothing, colour mode filter inside each material, clusters under 4 px merged), logo
and menu zone x 176 to 639, y 0 to 91 Deep and Slate only.
Scores: palette 8, silhouette 9, technical 8, line 7.5, cleanliness 8, light 8, value 8,
style 8, originality 8.5. Weak: warm light pools round the door and cellar lanterns are still
painted; isolated pixels 0.09%.
