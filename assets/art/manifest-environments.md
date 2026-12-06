# Art manifest: environments, tiles, portraits, title (producer A2), round 2

Round 2, 2026-12-05, answering `production/qa/evidence/art/critic-environments-round1.md`.
Model `gpt-image-2.5-sunburst` (16:9, 1K, high). **Generations this round: 8 of 40**
(act1 mid 2, cast sheet 2, tavern road 1, tavern wall edit 2, title edit 1). Round 1 used 8.

Every shipped file passes the palette check (0 off-palette, 0 semi-alpha). Report:
`production/qa/evidence/art/palette_check_round2.md` (palette, value cap per layer,
colours used, isolated single pixels; observations only). Scores are my own against
Appendix A (stills: mean of the nine criteria other than animation); the critics decide.

## What changed at the root (pipeline)

`tools/asset-pipeline/scenepix.py` (new; `pixelize.py` CLI unchanged) replaces round 1's
quantise-then-majority-downscale, which caused the mixel mosaic in act1 far:
1. median smoothing at source size (kills JPEG speckle and the fake pixel grid), then an
   area downscale, and only then quantising: one decision per output pixel on one grid;
2. a per-layer tone map instead of clamping: the brightest non-light pixel maps to the
   layer's cap (bible 4.5: far and mid Dusk N4, near Ash N5) with a levels black point, so
   relative contrast survives; light sources (flames, candles) are detected on the source
   and are the only pixels allowed above the cap;
3. an optional material-banded quantiser (stone, mould, wood classified by Lab hue and
   chroma, optionally limited to boxes, each mapped to its own ramp by luminance): no
   hue-hopping blotches, no warm patches in cold stone;
4. 3 x 3 majority filter, then a minimum-cluster pass (clusters under N px merge into their
   neighbour), so no isolated pixels; magenta key grown by 1 px so JPEG blends never turn
   into Wine or Blood edges; optional Ink outline for portraits (bottom edge open).
`scenepix.report()` writes the automated check. Build scripts (re-runnable, from repo root):
`assets/art/_wip/a2r2/build_act1.py`, `build_tiles_act1.py`, `build_tavern.py`,
`build_tiles_tavern.py`, `build_portraits.py`, `build_title.py`, then `assemble.py`
(copies to game paths, writes every evidence file below).

## Evidence for critics

- Per asset `production/qa/evidence/art/<asset_id>/`: `raw.jpg`, processed file, `preview_4x.png`
  on Umbra N3, `tiled_twice_1x.png` and `seam_check_3x.png` for every wrapping layer.
- **In-context mock-ups at 640 x 360** (with tiles and the Newcomer idle frame 1, plus a Cellar
  Grunt in Act 1): `bg_act1_*/composite_source_{1x,2x}.png` (file values) and
  `composite_ingame_{1x,2x}.png` (far x 0.6, mid x 0.72, room tint #8a7fa6, as
  `room_backdrop.gd` and `rooms.json` do); `bg_tavern_*/composite_{1x,2x}.png`.
- **Tiling mock-up**: `tile_act1/tiling_mockup_{1x,4x}.png` (random 20 x 4 field of all top and
  fill variants, ledge with end caps, ceiling strip, one-way plank).
- **Real engine frames** (Godot 4.7.2, Xvfb, opengl3): `ingame_round2/act1_enemy_arena_frame89.png`,
  `ingame_round2/title_frame119.png`, and `ingame_round2/tavern_frame119_BEFORE_code_reads_near_png.png`
  (shows the tavern is broken until code loads `near.png`: see notes for code).
- Portraits: `portrait_<id>/cast_contact_{1x,4x}.png` (all six side by side).

## Summary

Flows: R2 = `0uQMmtRHMO8AWBDih7Lp`; A = `CrjIC4ZInbKTZZRe64vH`; B = `rqKe74FjDmEkyLdpyOdL` (round 1);
C = `p3LPBNTelvEgx8vqCB25`.

| Asset id | Game path | Size | Frames / fps | Flow / generation | My score |
|:-|:-|:-|:-|:-|:-|
| bg_act1_far | assets/art/backgrounds/act1/far.png | 640 x 360 opaque | 1 / n.a. | B / 0LJoZZT2IVbxdAVInzwF (round 1 raw, reprocessed) | 7.6 |
| bg_act1_mid | assets/art/backgrounds/act1/mid.png | 640 x 360 alpha | 1 / n.a. | R2 / zRerbiJjsttmk7aLYvWb | 7.7 |
| tile_act1 | assets/art/tiles/act1/tiles.png | 128 x 64 (16 px cells) | 1 / n.a. | none (drawn at 1:1) | 8.0 |
| bg_tavern_near (NEW) | assets/art/backgrounds/tavern/near.png | 640 x 360 alpha | 1 / n.a. | A / 8ZLWZKnlORjLbV3tLxgk (edit of VMYKDlfsJXm2bVhp7OqX) | 7.7 |
| bg_tavern_far | assets/art/backgrounds/tavern/far.png | 640 x 360 opaque | 1 / n.a. | R2 / e5bW5x4R4Ze1kcJAxQOf | 7.5 |
| bg_tavern_mid (foreground) | assets/art/backgrounds/tavern/mid.png | 640 x 360 alpha | 1 / n.a. | A / tlCLjFNboIshXxbhiXmn (round 1, cleaned) | 8.0 |
| tile_tavern (NEW) | assets/art/tiles/tavern/tiles.png | 128 x 48 (16 px cells) | 1 / n.a. | none (drawn at 1:1) | 7.6 |
| bg_title_far | assets/art/backgrounds/title/far.png | 640 x 360 opaque | 1 / n.a. | C / tPL5Q4Xk7MA4XMtKJOXX (edit of 0KmVFegyJXp5tK8AOHkY) | 7.9 |
| portrait_mara | assets/art/portraits/mara.png | 96 x 96 alpha | 1 / n.a. | R2 / a0G9gDgIElJ7roLkOBy2 | 7.6 |
| portrait_tobin | assets/art/portraits/tobin.png | 96 x 96 alpha | 1 / n.a. | R2 / KSYG27BPlzG6lOjtx1Cf | 7.6 |
| portrait_brenna | assets/art/portraits/brenna.png | 96 x 96 alpha | 1 / n.a. | R2 / a0G9gDgIElJ7roLkOBy2 | 7.8 |
| portrait_ysolde | assets/art/portraits/ysolde.png | 96 x 96 alpha | 1 / n.a. | R2 / a0G9gDgIElJ7roLkOBy2 | 7.8 |
| portrait_pip | assets/art/portraits/pip.png | 96 x 96 alpha | 1 / n.a. | R2 / KSYG27BPlzG6lOjtx1Cf | 7.4 |
| portrait_hal | assets/art/portraits/hal.png | 96 x 96 alpha | 1 / n.a. | R2 / a0G9gDgIElJ7roLkOBy2 | 7.8 |

Unused this round: act1 mid variation R2 / xZHvcdV7pLxxvEixORQH (flat brick ledge along the
bottom), tavern wall edit A / VcRKzkwuJVJxOQaJqaWL (busier shelves).

## Notes for code (must read)

1. **Tavern layers are split (bible 6 layer table). `tavern_view.gd` must change or the tavern is
   broken** (see the BEFORE frame): draw `near.png` where it now draws `far.png` (1.0, z -10,
   tiled every 640 px); draw `far.png` (the night road) behind it in a `Parallax2D` at
   scroll 0.15, z -12, repeat 640. `ending_view.gd` (FAR_PATH) should use `near.png` likewise.
   `near.png` is transparent below y = 261 (the floor) and inside the window glass.
   Measured on `near.png`: windows (42, 83, 43 x 37) and (548, 83, 44 x 37) (the current
   `WINDOWS` consts still fit); clock centre (225, 52) (unchanged); hearth fire centre (367, 220),
   forge mouth (486, 215); the five candles at (119, 90), (516, 97), (327, 142), (401, 141),
   (224, 202): the `LIGHTS` candle entries at (316, 98), (437, 100) and their +640 twins no
   longer have a painted candle under them.
2. `mid.png` (tavern) is the 1.25 foreground; the corner barrel is gone, so the
   `region_rect` crop to 120 rows is no longer needed (it is harmless).
3. `tiles/tavern/tiles.png` (new, same 8 x 3 layout as the dungeon sets): floorboard tops,
   under-floor fills, bench planks (one-way), tankard, candle, stool, cask. Optional: lay a
   row at the floor line y = 304 instead of the flat Char rectangle (see the tavern composite).
4. `tiles/act1/tiles.png` is now 128 x 64: rows 0 to 2 keep the contract; row 3 is extra
   (top-left cap, top-right cap, single-width top, left face, right face, ceiling underside,
   ceiling left, ceiling right) for an autotiler later. `RoomTileset` reads rows 0 to 2 only.
   Fill tiles tile with any other fill in any order (upper course joint at x 0, lower course
   joint at x 8); top tiles sit on any fill.
5. Parallax layers stay 640 wide because `rooms.json` `repeat_px` is 640 (the bible asks 1280
   for mid and near; that needs `repeat_px` per layer first).
6. Title: the sky over the logo and the upper right (x 176 to 639, y 0 to 91) is Deep C1 and
   Slate C2 only; there is no rain in the painting (`title_screen.gd` already animates rain).
7. Portraits: 96 x 96, binary alpha, 1 px Ink outline except along the cut bottom edge, eye
   line on rows 36 to 40. One neutral expression each (the 4 expressions, blink and mouth
   overlays of bible 5.4 are not made).

## Per asset

### bg_act1_far (7.6)
Source: round 1 raw (prompt in round 1's manifest, quoted in `production/qa/evidence/art/bg_act1_far/`
history: brick barrel-vault arcade fading into black-violet). Processing: `scenepix` far layer,
cap Umbra N3 (darker than the N4 limit so the mid layer leads), black point at the 45th
percentile, stone and mould bands only (N1 to N3, M1, M2): the rust drips are gone; 24 px mirror
seam; six distant lantern specks (2 x 2 Gold F5 with a Spark F6 core and a Soot hook pixel) in
the big arch openings (master colours: Act 1 carries the M ramp, not H). A 2 x 2 fog band was
tried and dropped (it read as a hard rectangle).
Scores: palette 8, silhouette 7.5, technical 7.5, line 7.5, cleanliness 8, light 7, value 8.5,
style 7.5, originality 7. Weak: the upper arcade is very faint; the seam pier is a mirror.

### bg_act1_mid (7.7)
Prompt: "Wide 16:9 landscape image. Middle-distance parallax background layer for a 2D
side-scrolling pixel art game, on a flat solid pure magenta (#FF00FF) background: everything that
is not brickwork or a prop is flat magenta. Strict side-on orthographic front elevation, no
perspective, no vanishing point. Hard-edged square pixels, fine pixel grid (about 2 screen pixels
per art pixel), limited palette, flat cel shading with 3 tones per material, no outlines, no black
contour lines, no characters, no creatures. Subject: an old underground wine cellar wall seen
straight on. Three tall round brick barrel-vault arches side by side across the full width,
separated by thick squat brick piers. The left and right edges of the image cut exactly through
the middle of a pier so the image can repeat sideways. The arch openings are empty flat magenta (a
deeper layer shows through). Bricks are irregular, worn and chipped, in varied sizes, with a few
missing bricks and rough broken edges along the top of the wall; the top of the wall is ragged and
uneven, never a flat straight ledge. Inside the left arch: a tall narrow wooden wine rack full of
dusty bottles lying on their sides, reaching up into the arch; inside the right arch: a second,
shorter wine rack, leaning slightly, with a few bottles missing. In the middle arch: only a rusty
iron chain hanging from the keystone and a few old pipes running down the pier. Hanging cobwebs in
the arch corners. Patches of dull olive mould and damp streaks running down the piers. No barrels,
no casks, no crates, no tables, no shelves or flat-topped objects at mid height. Lighting and
value: the whole layer is very dark and low in contrast, cold dusky grey-violet and plum brick,
dark brown wood, light from directly above, only the upper edges of bricks very slightly lighter.
No glow, no torches, no fire, no bright highlights. Mood: damp, mouldy, cramped, dusty, forgotten.
Avoid: blur, anti-aliasing, gradients, soft airbrush shading, glow haze, 3D render, photo,
painterly, isometric, perspective, outlines, text, letters, numbers, watermark, signature, logo,
frame, border, dithering noise, magenta-coloured objects."
Processing: `scenepix` mid layer, cap Dusk N4, stone bands Soot N2 to Dusk N4 (no Ink anywhere,
so no outlines), mould M2 and M3; the two wine racks redrawn at 1:1 (posts and shelves Char and
Dark oak, bottle ends Soot with a Moss dark top) because the generator's racks melted at 640;
24 px mirror seam. No cask pyramid, no flat-lit ledge; stone is two to three steps darker than
the walkable tiles (N5/N6), see the composites.
Scores: palette 8, silhouette 8, technical 7.5, line 7, cleanliness 7.5, light 7, value 8.5,
style 7.5, originality 8. Weak: stone faces are soft rather than crisp; the racks are simple.

### tile_act1 (8.0)
Drawn at 1:1 (`build_tiles_act1.py`), no generation. Irregular dressed blocks in two 8-row courses,
light from above on every block (Pewter top row with unlit end pixels, Ash body, Dusk bottom row,
Umbra mortar), worn highlights and 2 px pits per block, about 1 in 4 blocks a darker stone.
Lip: 2 px Cellar Mould M5 over M4 with M6 highlights, moss clumps hanging over the edge
(M4, M3, M2) and drips of varied length. Fill variants: plain, crack, mould creep, chipped corners,
pitted, damp streak, smith's hammer mark (Hal's hint), missing chunk. Planks 6 px with an M5 lip,
iron brackets. Spikes: iron with an Ember red rim (hazard, bible 4.3). Decorations: bottles (Moss
dark and Wine glass, no Ember red), candle (master Flame, Gold, Spark), cobweb, cask. Row 3 extras
as in the notes. Scores: palette 8, silhouette 8, technical 8, line 8, cleanliness 8, light 8,
value 8.5, style 8, originality 8. Weak: still a regular course height; no full 47-tile set.

### bg_tavern_near (7.7), NEW
Edit prompt (on round 1's wall): "Edit this pixel art tavern back wall (a game background layer).
Keep it a wide 16:9 image. Change: 1. Remove the plank floor completely: everything below the stone
footings at the bottom of the wall (the dark brown floor band across the bottom quarter) becomes
flat solid pure magenta (#FF00FF). 2. The glass of both small leaded windows becomes flat solid
pure magenta (#FF00FF) inside the lead cames and frames, so the outside can be added later. No
rain, no blue glass. 3. Remove every orange glow halo and light smear painted on the timber and
plaster around the wall candles and sconces. Keep only five small candles in total: two on the
mantel shelf, one on the bar counter, and one high up beside each window. Delete all other candles
and sconces, including those on the posts at head height. 4. Replace the fleur-de-lis banner above
the hearth with a dark red cloth banner showing a simple pale tankard emblem. 5. Make the plaster
panels, the chimney stone and the mantel noticeably darker and smokier, aged brown and grey, so
the whole wall is dim; the hearth fire and the forge mouth stay bright. 6. Clean up the bottles and
jars on the shelves into fewer, larger, simpler shapes. Preserve: the exact layout and positions of
everything else (posts at both edges, the door on the left, the clock, the back-bar and shelves,
the inglenook hearth with its cauldron, the forge arch, the notice board, the cellar door on the
right), the strict side-on view, the hard-edged pixel art style, flat cel shading, the warm brown
and amber colours. Constraints: no people, no new objects, no glow, no gradients, no text, no
letters, no numbers on the clock face beyond simple tick marks, no watermark, no border."
Processing: `scenepix` near layer, cap Ash N5, Hearthlight ramp; window glass transparent with a
clean 2 px Dark oak cross mullion; fire-lit rims of the hearth and forge arches taken down to H2
(no painted glow; only the fire bodies and five candle flames exceed the cap). Five candles, none
in rows 140 to 220 except the bar candle at (224, 202) and the mantel pair at row 141.
Scores: palette 8, silhouette 7.5, technical 7.5, line 6.5, cleanliness 7.5, light 7.5, value 8.5,
style 8, originality 8.5. Weak: soft, slightly mushy shapes at this darkness; no dice alcove yet.

### bg_tavern_far (7.5)
Prompt: "Wide 16:9 landscape image. Far parallax background layer for a 2D side-scrolling pixel art
game: the night outside an old roadside inn, as glimpsed through its windows. Strict side-on
orthographic view, flat, no perspective. Hard-edged square pixels (about 2 screen pixels per art
pixel), limited palette, flat cel shading, no outlines, no characters, no people, no buildings in
the foreground. Subject, in horizontal bands: a dark cloudy night sky in deep navy and slate blue,
with a few large simple flat cloud shapes and no stars; a low line of distant rounded hills and a
dark wood of tree silhouettes; a dry stone field wall running across the whole width at mid height;
a muddy cart road with wet puddles in front of it, reflecting the sky in flat pale blue shapes; one
old wooden lamp post with a small warm lantern near the left third, and a wooden signpost near the
right third. The left and right edges must match so the image repeats sideways: the wall, hills and
road continue straight across both edges with nothing cut in half. Lighting and value: cold and
dark, deep blue and slate, very low contrast, the lantern flame the only warm and bright spot. No
rain, no rain streaks, no falling drops, no lightning, no moon. Avoid: blur, anti-aliasing,
gradients, soft airbrush shading, glow haze, 3D render, photo, painterly, isometric, perspective,
text, letters, numbers, watermark, signature, logo, frame, border, dithering noise."
Processing: far layer cap N4 (Deep, Slate, N1 to N4, Char, Dark oak), lifted 105 px so the
treeline and field wall sit in the window rows (83 to 120), lantern flame redrawn 2 x 3, mirror
seam. Scores: palette 8, silhouette 7, technical 8, line 7, cleanliness 7.5, light 7, value 8.5,
style 7.5, originality 7. Weak: clouds were lost to the cap; only seen through two small windows.

### bg_tavern_mid, the foreground (8.0)
Round 1 silhouettes cleaned: corner barrel deleted, every non-light pixel Ink or Soot in 4 px+
clusters, beam flat Soot with an Ink shadow row, lantern-flame notches filled with H5, nothing
crosses the left or right edge below the beam (clean wrap). Coverage now well under 15%.
Scores: palette 8.5, silhouette 8, technical 8, line 7.5, cleanliness 8, light 7.5, value 8.5,
style 8, originality 7.5.

### tile_tavern (7.6), NEW
Drawn at 1:1: floorboards with a Honey and Tan lip, board joints and knots in 2 px clusters, the
platform face in shadow below; bench planks; tankard, candle, stool, cask. Scores: palette 8,
silhouette 7.5, technical 8, line 7.5, cleanliness 8, light 7.5, value 7.5, style 7.5, originality 7.

### bg_title_far (7.9)
Edit prompt (on round 1's title): "Edit this pixel art title screen background of an inn at night.
Keep it a wide 16:9 image. Change: 1. Remove all rain: every rain streak and falling drop in the sky
and over the scene is gone. The ground stays wet with its reflections and puddles. 2. Make the upper
right part of the sky (the right half of the image above the roofline, roughly the top third) a
calm, nearly flat area of deep navy blue with only one or two very large, soft-edged but hard-pixel
cloud shapes in slightly lighter slate blue, low contrast, so that a game logo and menu text can be
placed there later. 3. Simplify the clouds on the left into a few large flat shapes made of big
clean pixel clusters, no blotchy speckle. 4. Simplify the grass and the ground at the bottom into
larger, cleaner flat shapes with no single-pixel noise. 5. Draw the right-hand wing of the inn flat
and side-on, facing the viewer like the rest of the facade, not receding in perspective. Preserve:
the inn's position, size and silhouette, the warm lit windows, the hanging tankard sign, the chimney
smoke, the lantern by the door, the cellar hatch with its lantern, the fences, the dark tree on the
right, the hard-edged pixel art style, the deep blue night palette. Constraints: no rain, no text,
no letters, no logo, no watermark, no border, no glow haze, no gradients."
Processing: full-range scene (not a parallax layer), two majority passes, logo and menu zone
reduced to C1 and C2. Scores: palette 8, silhouette 8.5, technical 7.5, line 7, cleanliness 7,
light 8, value 8, style 8, originality 9. Weak: roof slate keeps a dotted texture (merging it
erased the roof against the sky); the right wing still recedes slightly; warm light pools by the
door and cellar lanterns are still painted.

### Portraits (one cast sheet, two variations)
Prompt: "Square 1:1 image. A character sheet of six dialogue portraits for a 2D pixel art fantasy
tavern game, arranged in a grid of 3 columns and 2 rows with wide gaps, each portrait a
head-and-shoulders bust cut off flat at the bottom of its cell, every bust the same size and
framing, all facing three-quarters to the right, eyes at the same height in every cell. Flat solid
pure magenta (#FF00FF) background everywhere around the busts, no frames, no borders, no panels, no
backdrop colour. Style for all six: hand-made pixel art, hard-edged square pixels, limited palette,
a clean 1-pixel near-black outline around each whole silhouette, flat cel shading with 3 tones per
material plus 1 highlight, strong key light from directly above and slightly in front (tops of
heads, brows, noses and shoulders lit; shadow under chins, brows and hat brims), thin warm amber rim
light on the top of the head and shoulders only, never lit from the left or right side. Warm
candlelit tavern palette, but each character has a clearly different hair colour, silhouette and
one colour accent. Row 1, left: Mara, the landlady, about 40, warm brown skin, a thick near-black
braid falling over her front shoulder, sleeves rolled, deep wine-red bodice over a cream shirt, a
folded cream bar towel draped clearly over her right shoulder, a ring of iron keys, a calm knowing
half smile. Row 1, middle: Old Tobin, the storyteller, very old, pale weathered skin, thin wispy
white hair and white stubble, stooped forward, a patched long dark green coat, a long mustard-yellow
scarf wound high around his throat, the wooden neck and tuning pegs of a lute rising beside his left
shoulder, kind tired eyes. Row 1, right: Brenna Coalhand, the smith, broad shoulders, dark brown skin
with grey soot smudges on the cheek, short cropped copper-red hair, sleeveless dark leather apron
over bare muscular arms, a heavy iron smithing hammer resting on her shoulder with its head visible
above the shoulder, a firm frown. Row 2, left: Sister Ysolde, the fortune teller, tall pointed
near-black hood rising high above her head, the hood lining deep crimson-magenta velvet, pale skin,
the upper half of her face in shadow under the hood with only the mouth and chin lit, a cord
necklace with two small bone-white dice, a faint smile. Row 2, middle: Pip, the pot-boy, a small
child of about 11, freckles, tufts of sandy hair under a round dark slate-blue flat cap, big wide
bright eyes with clear white catchlights, an oversized apron, the round rim of a wooden serving tray
held up at the bottom edge, an eager grin. Row 2, right: Hal Coalhand, the lost smith, Brenna's
older brother, gaunt, long tangled dark auburn beard and hair streaked grey, damp skin, a cold
blue-grey wet cloak, rusted iron chain links over one shoulder, an old iron lantern with a small
warm flame held up beside his face, haunted eyes. Avoid: blur, anti-aliasing, gradients, soft
airbrush shading, glow haze, 3D render, photo, painterly, anime, chibi, text, letters, numbers,
names, labels, watermark, signature, logo, frames, borders, side lighting, magenta-coloured clothing."
Processing (`build_portraits.py`): square crop per character so the eye line lands on rows 36 to
40, neighbouring cells masked, `scenepix` portrait mode (master plus Hearthlight minus Ember red
F3 and Flame H4, chroma weight 0.6, clusters of 2 px or more, 1 px Ink outline, bottom open).
Brenna's hair Blood to Hearthlight H3 (copper); Ysolde's lining to Velvet V3 and V4 (bible 5.3; her
file is clean against H plus those two). Distinct keys: Mara near-black braid and cream towel;
Tobin white hair, green coat, lute neck; Brenna copper crop and hammer; Ysolde tall black hood with
velvet lining and dice; Pip round slate cap and tray rim; Hal grey-streaked auburn beard, blue cloak,
chain and lit lantern.
Scores (palette, silhouette, technical, line, cleanliness, light, value, style, originality):
Mara 8, 8, 8, 7, 7, 7, 8, 8, 7.5 = 7.6. Tobin 8, 8, 8, 7, 7, 7, 8, 7.5, 8 = 7.6.
Brenna 8, 8.5, 8, 7, 7, 7, 8, 8, 8.5 = 7.8. Ysolde 8, 8.5, 8, 7, 7.5, 7, 8, 8, 8.5 = 7.8.
Pip 8, 7.5, 8, 7, 7, 7, 8, 7.5, 7 = 7.4 (the grin was lost, face soft). Hal 8, 8, 8, 7, 7, 7.5,
8, 8, 8.5 = 7.8. Weak across the cast: interior forms are soft after the 3x downscale; hands and
Mara's ring are out of frame; one expression each.
