# Art manifest: environments, tiles, portraits, title (producer A2)

Made 2026-12-05 with ElevenLabs `gpt-image-2.5-sunburst` (16:9, 1K, high), cleaned to the
art bible palette. **Generations used: 8 of 35.** Every file passes `pixelize.py check`
(0 off-palette, 0 semi-alpha). Scores are my own against Appendix A (stills: mean of the nine
criteria other than animation); the critics' scores decide shipping.

Evidence: `production/qa/evidence/art/<asset_id>/` holds `raw.jpg` (the generator preview),
the processed file, `preview_4x.png` on Umbra N3, plus composites, seam checks and mock-ups
named below.

Pipeline scripts (re-runnable, raw previews in each evidence folder):
- `tools/asset-pipeline/envpix.py` (new): scene downscale by majority vote, palette subset,
  art bible 4.5 value cap with light sources and windows exempt, magenta key, Ink silhouette
  mode for foregrounds, orphan clean-up.
- `assets/art/_wip/a2/`: `post_tavern_far.py`, `banded.py` (material-banded quantiser for the
  dim cellar layers), `stain_to_mould.py`, `seamfix.py`, `build_tiles_act1.py`,
  `portraits.py`, `assemble.py` (copies into game folders and writes all evidence).

Flows: A = `CrjIC4ZInbKTZZRe64vH`, B = `rqKe74FjDmEkyLdpyOdL`, C = `p3LPBNTelvEgx8vqCB25`,
D = `XfyRRPfKNqkomuIACGaj`.

## Summary

| Asset id | Game path | Size | Frames / fps | Flow / generation | Score |
|:-|:-|:-|:-|:-|:-|
| bg_tavern_far | assets/art/backgrounds/tavern/far.png | 640 x 360 opaque | 1 / n.a. | A / VMYKDlfsJXm2bVhp7OqX | 7.6 |
| bg_tavern_mid | assets/art/backgrounds/tavern/mid.png | 640 x 360 alpha | 1 / n.a. | A / tlCLjFNboIshXxbhiXmn | 7.7 |
| bg_act1_far | assets/art/backgrounds/act1/far.png | 640 x 360 opaque | 1 / n.a. | A / 0LJoZZT2IVbxdAVInzwF (ref: act1 mid) | 7.3 |
| bg_act1_mid | assets/art/backgrounds/act1/mid.png | 640 x 360 alpha | 1 / n.a. | A / 425a3VJxkG6CzzYXdqTz | 7.4 |
| tile_act1 | assets/art/tiles/act1/tiles.png | 128 x 48 (16 px cells) | 1 / n.a. | D / xFJQY3WrmaxE3fwHBpIs (decorations only) | 7.7 |
| portrait_mara | assets/art/portraits/mara.png | 96 x 96 alpha | 1 / n.a. | A / ZsRzZDfQMTO9LWj2bmel | 8.0 |
| portrait_tobin | assets/art/portraits/tobin.png | 96 x 96 alpha | 1 / n.a. | A / ZsRzZDfQMTO9LWj2bmel | 8.0 |
| portrait_brenna | assets/art/portraits/brenna.png | 96 x 96 alpha | 1 / n.a. | A / ZsRzZDfQMTO9LWj2bmel | 7.7 |
| portrait_ysolde | assets/art/portraits/ysolde.png | 96 x 96 alpha | 1 / n.a. | A / ZsRzZDfQMTO9LWj2bmel | 8.0 |
| portrait_pip | assets/art/portraits/pip.png | 96 x 96 alpha | 1 / n.a. | A / ZsRzZDfQMTO9LWj2bmel | 7.8 |
| portrait_hal | assets/art/portraits/hal.png | 96 x 96 alpha | 1 / n.a. | A / ZsRzZDfQMTO9LWj2bmel | 7.6 |
| bg_title_far | assets/art/backgrounds/title/far.png | 640 x 360 opaque | 1 / n.a. | C / 0KmVFegyJXp5tK8AOHkY | 7.9 |

Unused generation: act1 far v1 (B / 9RUM2mYouktuAAq8aoTq), too noisy once quantised; replaced
by the referenced v2.

## Notes for code

- **Tavern far** is the back wall (hearth, bar, shelves, clock, forge arch, two rain windows,
  notice board, cellar door). Wall base meets a hand-drawn plank floor band at **y = 264**;
  the gameplay floor in `tavern-hub.md` is y = 304, so the band reads as the floor's depth.
  Tiles seamlessly at 640 px (timber posts at both edges; `seam_check_3x.png`).
- **Tavern mid is a foreground overlay**: Ink and Soot silhouettes (ceiling beam, braces, three
  hanging lanterns with lit flames, herb bundles, one barrel bottom right), 14.2% coverage
  (bible limit 15%). Draw it **above** the gameplay layer at about 1.25 scroll. Tiles at 640 px.
- **Act 1 far** caps at Umbra N3 and **act 1 mid** at Dusk N4 (bible 4.5), so mid reads in
  front of far and both sit under the N5/N6 ground tiles. Both tile at 640 px (mid edges cut
  through a pier; far edge softened with a 16 px 2 x 2 checker blend). Floor of both layers is
  flat dark from y = 325 (hidden behind ground tiles).
- **Tiles** (`tiles.png`, 8 x 3 cells of 16 px): row 0 = 8 top surfaces (2 px lit lip M5/M4,
  moss underside M3, drips); row 1 = 8 fills (plain, crack, mould, chip, split brick, crack and
  mould, **smith's hammer mark** (the Hal hint from bible 6; use rarely), missing chunk);
  row 2 = one-way platform left, middle, right (6 px plank, rows 0 to 5, iron brackets below on
  the end pieces, transparent below), floor spikes (hazard, Ember red rim, base on rows 13 to 15,
  tips from row 2), bottles, candle, cobweb (hangs from the top-left corner: place it under a
  ceiling), crate. Bricks are a 16 x 8 running bond: fills stack under top surfaces and tile in
  both directions (`mockup_10x4_4x.png`, `in_context_3x.png`). No 47-tile autotile set yet.
- **Portraits** 96 x 96, transparent background, Ink outline except along the bottom edge where
  the bust is cut; eyes on rows 36 to 40; warm key from the left, cool fill from the right.
  Ids are the dialogue speakers: mara, tobin, brenna, ysolde, pip, hal. One neutral pose each;
  the `mood` variants (warm, wry, sad, uneasy) are not made.
- **Title** far: the inn at night in rain; open sky above y = 100 across the top centre (x 200 to 440) for the
  logo. Not a parallax layer, so no value cap; still dark enough for a light logo.

## Per asset (prompt, processing, honest score)

### bg_tavern_far (7.6)
Prompt: "Wide 16:9 game background layer for a 2D side-scrolling pixel art game. Strict side-on
orthographic elevation, flat front view of a back wall, no perspective, no vanishing point, no
floor receding into depth. Hard-edged square pixels (about 4 screen pixels per art pixel),
limited palette, flat cel shading with 3 tones per material, no outlines, no characters, no
people. Subject: the back wall of a crowded old timber-framed coaching inn at night, seen
straight on. Dark oak post-and-beam framing with arched braces over rough plaster, stone footings
along the bottom. From left to right: a plank door with coat hooks and a small leaded window
showing rain streaks against a dark blue night; a long back-bar with shelves of bottles, tankards
and stacked casks, with a round clock high on the wall above it; a wide inglenook stone hearth
with a bright crackling fire and a hanging kettle, a mantel with candles; a stone forge arch
glowing orange; a second small leaded window with rain; a notice board with pinned papers (no
readable writing); a heavy iron-banded cellar door at the far right. Vertical timber posts at the
very left and right edges. Mood: crowded, golden, smoky, creaking, alive. Warm firelight pools,
amber, ember orange and deep brown; shadows are warm dark brown and plum, never pure black;
overall dark and low in contrast except the fire, candles and windows which are the only bright
spots. Avoid: blur, anti-aliasing, gradients, soft airbrush shading, glow haze, 3D render, photo,
painterly, isometric, perspective, text, letters, numbers, watermark, signature, logo, frame,
border, dithering noise."
Processing: `envpix.py bg --ramp H --cap N4 --orphan-passes 2`, then `post_tavern_far.py`
(letter-like marks on two barrel ends flattened, plank floor band drawn).
Scores: palette 8, silhouette 8, technical 7, line 7, cleanliness 6.5, light 7.5, value 8.5,
style 8, originality 8. Weak points: candle light pools are baked as hard orange clusters
(a light pool, but close to a painted glow); some JPEG speckle on posts; art pixels are 2 px
clusters (source grid about 320 px wide); a generic heraldic banner over the hearth.

### bg_tavern_mid (7.7)
Prompt: "Wide 16:9 foreground overlay layer for a 2D side-scrolling pixel art game, on a flat
solid pure magenta (#FF00FF) background that fills everything that is not a prop. Strict side-on
orthographic view, no perspective. Hard-edged square pixels (about 4 screen pixels per art
pixel), limited palette, flat cel shading with 3 tones per material, no outlines, no characters,
no people. Subject: only the foreground silhouettes of an old tavern interior, seen as if very
close to the camera, very dark: a thick heavy oak ceiling beam running across the whole top edge
of the image with two curved wooden braces dropping from it; three iron hanging lanterns on
chains from the beam, each with a small bright warm flame; a few dried herb bundles hanging from
the beam; at the bottom left a squat barrel and the back of a wooden chair; at the bottom right
two stacked barrels. These props are dark near-silhouettes in very dark brown and plum with only
thin warm rim highlights, except the lantern flames which are bright amber and yellow. The middle
of the image, from below the beam down to the barrels, is completely empty flat magenta. Avoid:
blur, anti-aliasing, gradients, glow haze, soft shadows, 3D render, painterly, perspective, text,
letters, numbers, watermark, logo, frame, border, dithering noise, any magenta-coloured objects."
Processing: `envpix.py bg --ramp H --key --silhouette --orphan-passes 2`; top band raised 14 px,
the chair, left barrel and upper right barrel removed to meet the 15% foreground limit.
Scores: palette 8.5, silhouette 8, technical 8, line 7, cleanliness 7.5, light 7, value 8,
style 8, originality 7.5.

### bg_act1_far (7.3)
Prompt (with the act1 mid generation wired in as reference): "Use the reference image only for
its brick style, arch shapes and colours. Make a different image: the far distant background
layer behind it, for a 2D side-scrolling pixel art game. Wide 16:9, strict side-on orthographic
view, flat, no perspective. Hard-edged square pixels (about 4 screen pixels per art pixel),
limited palette, flat cel shading, no outlines, no characters, no creatures, no magenta anywhere.
Subject: deep underground cellar depth. Two overlapping rows of smaller, simpler brick
barrel-vault arches and squat piers far away, drawn as large flat shapes with only a few brick
lines, fading into an opaque near-black plum darkness; the arch openings are solid black-violet
voids. In two of the far arches a tiny distant lantern makes a small warm orange dot. A few faint
olive mould streaks. The whole image is very dark and very low contrast: near-black violet, dark
plum and dark grey-violet only, large calm areas, simple readable silhouettes. The left and right
edges of the image are cut through the middle of a pier so the image repeats sideways. Mood:
damp, cramped, forgotten, uneasy. Avoid: blur, anti-aliasing, gradients, glow haze, fog
gradients, noise, speckle, 3D render, painterly, perspective, text, letters, numbers, watermark,
logo, frame, border, dithering noise, bright colours, magenta."
Processing: `envpix.py bg --ramp M --cap N3 --orphan-passes 2 --no-emissive-windows --only
0E0A12,1C1622,2E2536,1B1A10,36341C,3A1F1A,E0602F,F7A13B,463B4F`, `seamfix.py 16`,
`stain_to_mould.py`.
Scores: palette 7.5, silhouette 7.5, technical 7.5, line 7, cleanliness 6.5, light 6.5,
value 8.5, style 7.5, originality 7. Weak points: brick detail is blotchy at N2/N3; it repeats
the mid layer's arch motif (deliberate for depth, but less varied than the bible's "faint
arches and lantern specks").

### bg_act1_mid (7.4)
Prompt: "Wide 16:9 middle-distance parallax layer for a 2D side-scrolling pixel art game, on a
flat solid pure magenta (#FF00FF) background: everything that is not brickwork or a prop is flat
magenta. Strict side-on orthographic view, flat front elevation, no perspective. Hard-edged
square pixels (about 4 screen pixels per art pixel), limited palette, flat cel shading with 3
tones per material, no outlines, no characters, no creatures. Subject: a row of three old brick
cellar barrel-vault arches standing side by side across the width, squat thick brick piers
between them, rough broken brick edges. The arch openings are empty flat magenta so a deeper
layer shows through. Under the arches: a tall wooden wine rack full of dusty bottles, a pyramid
of stacked casks lying on their sides, a broken crate. Patches of olive-yellow mould and dripping
damp stains on the brick, cobwebs in the arch corners. The left and right edges of the image are
each cut through the middle of a brick pier so the layer can repeat sideways. Colour: dim and low
contrast: muted mauve and plum brick, dark grey-violet mortar, dark olive and muted yellow-green
mould, dark brown wood; nothing brighter than a mid grey-violet. Mood: damp, mouldy, cramped,
dusty, forgotten. Avoid: blur, anti-aliasing, gradients, glow, 3D render, painterly,
perspective, text, letters, numbers, watermark, logo, frame, border, dithering noise, magenta
objects."
Processing: `banded.py --preset act1_mid --key` (stone, wood, mould, glass, web each get their
own 3 to 4 tones by luma rank, capped at Dusk N4), `stain_to_mould.py ... 125`.
Scores: palette 7.5, silhouette 8, technical 7.5, line 7, cleanliness 6.5, light 7, value 8,
style 7.5, originality 7.5. Weak points: a few orange-brown stain clusters left on the lower
piers; some mortar noise.

### tile_act1 (7.7)
Prompt (decorations; stone, planks and spikes are drawn in code for exact tiling): "Pixel art
prop sheet for a 2D side-scrolling game, strict side view, orthographic, hard-edged square
pixels, limited palette, flat cel shading with 3 tones per material, light from directly above,
flat solid pure magenta (#FF00FF) background, no ground shadows. Eight separate small props in
one row, evenly spaced with clear magenta space between them, each drawn as if it were 16 by 16
game pixels, chunky and simple with very few details: 1. a cluster of two dusty dark green wine
bottles, one tipped over; 2. a short melted wax candle on a small iron dish with a small yellow
flame; 3. a grey-white cobweb spanning a corner; 4. a small battered wooden crate with iron
corners; 5. a row of three rusty iron floor spikes on a plank base, with dull red tips; 6. a
small clay jug; 7. a pile of three old skull-free rubble stones with olive mould; 8. a broken
wooden cask stave and hoop. Colour: cold dim cellar: muted mauve-grey stone, dark brown wood,
olive-yellow mould, dull iron; only the candle flame is bright. Avoid: blur, anti-aliasing,
gradients, glow, 3D render, painterly, perspective, isometric, text, letters, numbers, watermark,
logo, frame, border, dithering noise, magenta objects, characters." (The generator returned a
white background; keyed by flood fill.)
Processing: `build_tiles_act1.py`. Bottles, cobweb and crate come from the generation; the candle
was redrawn by hand in code because the 16 px reduction lost the flame.
Scores: palette 8, silhouette 8, technical 8.5, line 7.5, cleanliness 8, light 7, value 8,
style 7, originality 7.5. Weak points: brick faces are flat and regular next to the AI-made
background bricks; the decorations are tiny; no 47-tile terrain set.

### Portraits (one lineup, cropped)
Prompt: "A pixel art character portrait sheet for the dialogue boxes of a 2D game: six separate
head-and-shoulders bust portraits arranged in a neat grid of 3 columns and 2 rows, every portrait
in its own equal cell, all on one flat solid pure green (#00FF00) background with clear green
space between them. Hard-edged square pixels, limited palette, 1-pixel dark outline around each
figure, flat cel shading with 3 tones per material. Identical framing for all six: cropped at
mid-chest, top of the head near the top of the cell, eyes at about 40 percent of the cell height,
each head the same size, each body turned three-quarters towards the right. Identical lighting
for all six: a warm amber firelight key light from the left side, a cool dim blue fill light from
the right, thin warm orange rim light on the left edges. Warm amber, honey and brown palette with
deep plum shadows. Top row, left to right: 1. Mara Vell, the barkeep: a woman in her thirties, a
long dark braid over one shoulder, sleeves rolled, a cream linen shirt and a brown apron, a white
bar towel over her shoulder, a small gold ring on her hand raised to the towel, a dry, guarded
half-smile. 2. Old Tobin, the bard: a thin old man with white stubble and a bald crown with white
tufts, a patched long brown coat, a scarf wound high round his throat, the wooden neck of a
lute-like instrument over his shoulder, kind tired eyes, mouth closed. 3. Brenna Coalhand, the
smith: a broad, strong woman with cropped auburn hair, sleeveless, muscular bare arms, a thick
leather apron, soot smudges on her cheek, a heavy hammer resting on her shoulder, a blunt steady
stare. Bottom row, left to right: 4. Sister Ysolde, the dice-reader: a tall pale woman in a tall
deep hood of dark grey cloth with a deep wine-purple lining, the upper half of her face in
shadow, ivory dice on a cord around her neck, a calm, kind, faintly unsettling smile. 5. Pip, the
pot-boy: a small boy of about ten, freckles, an oversized flat cap and an oversized apron, bright
eyes that catch the light, a cheeky grin, the edge of a wooden tray under his arm. 6. Hal
Coalhand, Brenna's brother: a big weary bearded man in his forties with the same cropped auburn
hair, damp and soot-stained, a heavy leather apron, holding an old iron lantern with a small
flame up near his face. Avoid: blur, anti-aliasing, gradients, soft airbrush shading, glow, 3D
render, photo, painterly, text, letters, names, numbers, watermark, signature, logo, frames,
borders, extra characters, extra fingers, cropped heads, anything bright green on the
characters."
Processing: `portraits.py` (green key, crop sized per head so eyes sit on row 38, box downscale,
master palette plus Hearthlight H1, H2, H5, H6; Flame F4 only for Hal's lantern; Ysolde uses
master plus Velvet V3 and V4 on the hood lining, bible 5.3; Ink outline). Contact sheet:
`cast_contact_4x.png` in each portrait folder.
- mara 8.0: palette 8, silhouette 8 (braid and towel), technical 8.5, line 7.5, clean 7.5,
  light 8, value 8, style 8, originality 8.
- tobin 8.0: scarf high round the throat and the instrument neck read; scarf in Blood F2.
- brenna 7.7: hammer head cut by the frame edge; soot smudge reads; face slightly soft.
- ysolde 8.0: hood plus Velvet lining is the strongest silhouette; the dice on the cord are below
  the crop.
- pip 7.8: cap and apron straps read; small cheek speckle.
- hal 7.6: framed larger than the others (bigger head in the source) and the lantern is cut at
  the right edge; F4/F5 flame is the only emissive in the set.
The main risk across the set is criterion 8: the faces are more rendered (more tones, softer
transitions) than the 48 px sprites will be.

### bg_title_far (7.9)
Prompt: "Wide 16:9 title screen background for a 2D side-scrolling pixel art game. Strict side-on
orthographic view of a building facade, no perspective. Hard-edged square pixels (about 4 screen
pixels per art pixel), limited palette, flat cel shading with 3 tones per material, no
characters, no people. Subject: the Hollow Flagon, a lonely old timber-framed coaching inn on
stone footings at the end of an old muddy road, at night in heavy rain. The inn sits in the lower
two thirds of the image, slightly left of centre: dark oak beams, a steep slate roof with a
crooked chimney trailing smoke, small leaded windows glowing warm amber and gold from the
firelight inside, a hanging inn sign showing only a painted tankard (no lettering) creaking on an
iron bracket, a front door with a warm glow under it. On the right side at ground level, a
slanted wooden cellar hatch door in the stone footings with a single iron lantern burning beside
it. Puddles on the road reflect the warm windows. The upper third of the image, especially the
top centre, is open dark night sky with heavy rain streaks and low clouds and no objects, leaving
clear empty space for a game logo. Colour: cold night in very dark navy blue and slate blue with
diagonal pale blue rain streaks; the only warm colours are the amber windows, the door glow and
the lantern. Mood: welcoming, rainy, lantern-lit, lonely, slightly uncanny. Avoid: blur,
anti-aliasing, gradients, glow haze, soft airbrush, 3D render, photo, painterly, isometric,
perspective, text, letters, numbers, title, logo, watermark, signature, frame, border, dithering
noise."
Processing: `envpix.py bg --ramp H --orphan-passes 1`.
Scores: palette 8, silhouette 8.5, technical 7.5, line 7, cleanliness 7, light 8, value 8,
style 8, originality 8.5. Weak points: the house is drawn with slight three-quarter depth (gables
and roof), not a strict elevation; some purple mixing in the cloud bands.
