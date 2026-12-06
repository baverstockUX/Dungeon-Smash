# Critic verdict: environments, tiles and portraits, round 2

Critic: independent art-director review (did not make this art). Date: 2026-12-06.
Standard: `design/art/art-bible.md` Appendix A, Sections 1, 2, 4, 5.1, 6 and 8.2.
Ship rule: overall 8.0 or better, no criterion below 6, palette check passed.
Scored fresh. I did not read the maker notes, the manifest or the round-1 critic file.

## What I looked at

- Every source PNG, through its newest evidence in `production/qa/evidence/art/`: `preview_4x.png` for each
  asset, `composite_ingame_2x.png` (Act 1), `composite_2x.png` (tavern), `tiling_mockup_4x.png`
  (Act 1 tiles), `seam_check_3x.png` (Act 1 mid), `cast_contact_4x.png` (portraits) and
  `palette_check_round2.md`.
- In-engine frames: `ingame_round2/act1_enemy_arena_frame89.png` and `ingame_round2/title_frame119.png`.
- The running game: `autoplay-2026-12-06/contact.png` (00:48) and `tavern/layers_after_x300.png` (00:30).
  `tavern/dialogue.png`, `tavern.png` and the other tavern frames from 23:29 predate the round-2 art
  (23:58). They show an older tavern and an older Mara portrait, so I did not score from them. No
  dialogue screenshot shows the round-2 portraits yet.

Palette check: every asset has 0 off-palette pixels and 0 semi-alpha pixels. Ysolde passes only with
Velvet V3 and V4 allowed, which Section 5.3 permits. Every far and mid layer is under its value cap
apart from light-source colours. **The automated gate passes for all 14 assets. Every failure below
is a judgment failure.**

Criterion 9 (animation) does not apply: all of these assets are stills. Overall is the mean of the
other nine criteria.

## Score table

| Asset | 1 Pal | 2 Read | 3 Tech | 4 Line | 5 Clean | 6 Light | 7 Value | 8 Style | 10 Orig | Overall | Verdict |
|:-|-:|-:|-:|-:|-:|-:|-:|-:|-:|-:|:-|
| bg_title_far | 8 | 9 | 8 | 7 | 7 | 8 | 8 | 7 | 8 | **7.78** | FAIL |
| tile_act1 | 8 | 9 | 6 | 7 | 7 | 7 | 8 | 7 | 7 | **7.33** | FAIL |
| bg_tavern_mid | 8 | 8 | 7 | 7 | 7 | 7 | 7 | 7 | 7 | **7.22** | FAIL |
| portrait_ysolde | 8 | 9 | 7 | 6 | 6 | 7 | 7 | 7 | 8 | **7.22** | FAIL |
| bg_act1_far | 8 | 7 | 8 | 6 | 6 | 6 | 9 | 7 | 7 | **7.11** | FAIL |
| portrait_mara | 8 | 8 | 8 | 6 | 6 | 6 | 8 | 7 | 7 | **7.11** | FAIL |
| bg_tavern_far | 8 | 7 | 7 | 6 | 6 | 6 | 9 | 7 | 7 | **7.00** | FAIL |
| portrait_brenna | 7 | 8 | 8 | 6 | 5 | 6 | 7 | 7 | 7 | **6.78** | FAIL (criterion below 6) |
| portrait_pip | 7 | 7 | 8 | 7 | 6 | 7 | 7 | 5 | 7 | **6.78** | FAIL (criterion below 6) |
| tile_tavern | 7 | 8 | 6 | 7 | 8 | 6 | 7 | 5 | 6 | **6.67** | FAIL (criterion below 6) |
| bg_tavern_near | 7 | 7 | 7 | 6 | 5 | 6 | 7 | 6 | 8 | **6.56** | FAIL (criterion below 6) |
| bg_act1_mid | 7 | 5 | 7 | 6 | 5 | 6 | 7 | 6 | 7 | **6.22** | FAIL (criteria below 6) |
| portrait_tobin | 7 | 7 | 8 | 5 | 4 | 5 | 7 | 6 | 7 | **6.22** | FAIL (criteria below 6) |
| portrait_hal | 7 | 7 | 7 | 5 | 4 | 6 | 7 | 5 | 7 | **6.11** | FAIL (criteria below 6) |

**0 of 14 ship.** The closest are the title backdrop (7.78) and the Act 1 tiles (7.33).

## The failure that runs through the set

Most of these images read as posterised paintings, not hand-cleaned pixel art (Section 6 texture
philosophy; criterion 5). Edges are ragged, clusters are blotchy and change shape every pixel, and
shelf contents, beards and coat folds melt together. This pattern appears in the tavern near layer,
both Act 1 background layers, the tavern far layer and all six portraits.

The tiles look different. They are flat, crisp and clearly hand-made. In the same frame the two
styles clash: crisp tiles sit under smeared walls, which drags down criterion 8 on both sides.

Palette compliance has been solved, so it is no longer the problem. Hand-cleaning now separates these
assets from an 8.

## Per-asset notes and fixes

### bg_title_far: 7.78, FAIL

**Strengths.** This is the strongest asset in the set. It makes the Section 2 menu row exactly: a
warm-windowed Flagon in a cold, wet night. The windows reflect in the puddles, and the sky leaves
clear room for the logo. In engine, runtime rain completes it. The tankard sign and the lamp-lit
cellar hatch at right tell the story (the cellar is where the game goes).

**Problems.** The roof is mottled noise, not slate courses. Single-pixel specks are scattered across
the right-hand field and sky (319 isolated pixels, the most in the set). The left foliage is smeared.

**Fixes.**
1. Re-pixel the roof as deliberate slate rows with a lit top course. Remove the speckle.
2. Delete the stray pink and purple specks in the right field and sky, and the isolated pixels around
   the fence and the dead tree.
3. The lamp beside the cellar hatch reads as yellow-green. Pull it onto the Hearthlight ramp so every
   warm light in the image agrees. Also clean the plaster panels and the left hedge into 2 px+
   clusters.

### tile_act1: 7.33, FAIL

**Strengths.** Readability is the best in the project. The 2 px moss lip makes every collision
surface obvious at 1x. The one-way plank with its lip reads as a platform. The spike rack carries a
correct F3 hazard red.

**Problems.**
- Criterion 3: the sheet is 32 cells, including props. That is not the 47-tile terrain set plus
  8 variants that Section 6 requires. Block sides and ends are hard cuts.
- The brick faces sit close to the lip's value, so the lip is not clearly the brightest band.
- The 1-pixel "/" cracks and cyan drip pixels give 1.65% isolated pixels, the highest of the
  environment assets.

**Fixes.**
1. Complete the 47-tile terrain set: outer and inner corners, wall sides, caps and undersides, plus
   8 variants.
2. Drop the brick fill one value step so the moss lip is unmistakably the brightest band. Give the
   bricks a top-lit face and an under-shadow (3 tones plus highlight), not a flat face with a light
   edge.
3. Replace single-pixel crack and drip marks with 2 px clusters, or remove them.

### bg_tavern_mid: 7.22, FAIL

**What it is.** In practice this is the tavern foreground: beams, three lanterns and herb bundles in
Ink and Soot. That fits the Section 6 tavern row (no mid layer, foreground at 1.25). Its coverage is
well under 15%.

**Fixes.**
1. The three lanterns are identical clones. Vary them (shape, height or chain length) so the
   repetition does not read as copy-paste.
2. Clean the herb bundles into deliberate 2 px silhouettes. Their edges are ragged, and 50 isolated
   pixels is a lot for a sparse layer.
3. The file is named and wired as "mid", but its content is the Section 6 foreground. Either rename it
   and set its scroll factor to 1.25, or record the deviation, so siblings and code agree.

### portrait_ysolde: 7.22, FAIL

**Strengths.** This is the best silhouette of the cast: the hood is unmistakable. It is the only
portrait with a true top key light, with the hood shadowing the face. The two Velvet colours tie her
to the Croupier, which adds story.

**Problems.**
- The face is low and the eyes are hidden, so the 5.1 eye row (36 to 40) is not met. That is
  defensible as a choice, but it is undocumented.
- The dark brown cloak sinks into the dark dialogue panel.

**Fixes.**
1. Add a 1px Ink outer outline and a Hearthlight H5 rim along the top of the hood and shoulders, so
   the cloak separates from the Soot panel.
2. Clean the blotches inside the hood and cloak into 3 tones plus a highlight.
3. Raise the head about 4 px, or show one lit eye or the chin, so her gaze line matches the cast.

### bg_act1_far: 7.11, FAIL

**Strengths.** It does what the spec asks: black depth, faint arches and distant ember specks. It sits
well under the value cap.

**Problems.** The arch stonework is a dissolving posterised edge, not readable masonry. The fills are
flat, with no top light.

**Fixes.**
1. Redraw the arch rings as clean voussoir shapes with consistent curve steps (Section 8.2 clean
   lines). Remove the ragged noise along the top band.
2. Add a faint top-lit band on each arch ring (one tone, within the cap) so the stone has form.
3. Turn two or three of the specks into tiny lantern shapes (2 x 3 px) to match "distant lantern
   specks". Drop the 13 orphan pixels.

### portrait_mara: 7.11, FAIL

**Strengths.** A strong, warm, welcoming read, with a profile and a braid. She matches her in-game
sprite (cream blouse, wine bodice).

**Problems.** The chest and shoulders are orange blotches. The cheek shading is noisy, and the light
comes from the right side, not the top.

**Fixes.**
1. Re-cluster the shading on the blouse, shoulders and face into 3 tones plus a highlight per material
   (skin, linen, wool). Remove the orange spot patches.
2. Re-light from the top: shadows under the chin, nose and braid, with a Hearthlight H5 rim on the
   crown and shoulder.
3. Add a 1px Ink outer outline and smooth the hair contour into consistent steps.

### bg_tavern_far: 7.00, FAIL

**What the player sees.** In engine, this layer is seen only through two small windows, and they show
sky, treeline and rain. The lantern post and signpost, the only story in the layer, are never seen.

**Problems.** The lower half repeats the same puddle band twice, which is visible in the preview.

**Fixes.**
1. Recompose for the window apertures. Put the warm lantern post and the signpost where the windows
   are (around x 32 to 67 and 428 to 463, y 65 to 95), so "cold night outside" carries a warm point.
2. Remove the duplicated puddle band. Mud that is never seen can be simplified.
3. Clean the ragged mud and the wall clusters into 2 px+ shapes.

### portrait_brenna: 6.78, FAIL (criterion 5 below 6)

**Strengths.** A strong dominant trait: red crop and hammer over the shoulder. Distinct from the rest
of the cast.

**Problems.** The arms and shoulders are covered in soot blotches that read as noise. The light comes
from the left.

**Fixes.**
1. Hand-clean the skin, apron and hammer: 3 tones plus a highlight, no speckled soot. If she needs
   soot, give it a deliberate shape.
2. Re-light from the top, with a Hearthlight H5 rim on the hair and shoulders, to match the cast.
3. Add a 1px Ink outer outline, and give the hammer head a clear steel ramp (Ash, Pewter, Bone) so it
   reads as iron, not wood.

### portrait_pip: 6.78, FAIL (criterion 8 below 6)

**Problems.**
- The face uses anime-style large eyes and a cleaner rendering than the rest of the cast. Pip looks
  imported from another game.
- The tray is a brown slab, and the shoulders are blotchy.
- The cap uses Slate and Steel, the Newcomer's tunic colours.

**Fixes.**
1. Bring the face into the cast's proportions and rendering density: smaller eyes, the same
   nose-and-mouth economy as Mara and Brenna.
2. Give the tray a shape: a rim highlight and a tankard or two on it. Clean the shoulder and apron
   blotches.
3. Shift the cap off Steel C3 (to Dusk, or an Oak felt) so Pip never borrows the player's identity
   colour.

### tile_tavern: 6.67, FAIL (criterion 8 below 6)

**Strengths.** The floor's honey lip reads well as a walk surface in engine.

**Problems.**
- The sheet is a minimal 128 x 48 strip, not the 47-tile terrain set.
- The bricks are flat single tones.
- The props (mug, stool, barrel, table) are at placeholder detail. In engine they look tiny and plain
  next to the stools and casks baked into the near layer.
- The tavern is meant to be the most crowded, lived-in place (Section 6 calls for 20 to 30 props).

**Fixes.**
1. Raise the props to the near layer's detail level and scale (the in-engine stool is about half the
   size of the baked bar stools). Add more props toward the 20 to 30 target: tankards, crates, a coat
   rack, a dog bowl.
2. Give the floor boards and bricks 3 tones plus a highlight, and add worn plank seams. Complete the
   terrain set (edges and ends).
3. Use Hearthlight for the lip and the warm highlights, as Section 4.4 sets for the tavern, so the
   floor belongs to the hearth's light.

### bg_tavern_near: 6.56, FAIL (criterion 5 below 6)

**Strengths.** The world fit is excellent: inglenook, Brenna's forge, the clock, a notice board, the
cellar door and shelves of crockery. It is the right warm, crowded home.

**Problems.**
- Execution is a posterised painting. Shelf contents, beams and wall plaster melt into blotches.
- The image ends about 45 px above the floor, leaving a dead, flat brown band behind every patron's
  feet.
- The hearth, the brightest thing in the image, sits directly behind where Tobin stands, so it fights
  the gameplay layer.
- In engine (`layers_after_x300.png`), a notice-board prop overlaps the board painted into the wall.
  That is a placement issue, not an asset issue, but it reads as a mistake.

**Fixes.**
1. Hand-clean the whole layer: crisp beam edges, readable bottles and plates as 2 px+ clusters, wall
   plaster as deliberate texture, no blotches.
2. Extend the wall base down to the floor line (wainscot, settle benches, floor shadow) so there is no
   empty band under the patrons.
3. Drop the hearth's surround and the brightest flame values one step, and let the runtime light carry
   the glow. Patrons standing in front of it should be the brightest, most outlined thing (Section 1).

### bg_act1_mid: 6.22, FAIL (criteria 2 and 5 below 6)

**Readability failure.** The two wine racks are full-height verticals with evenly spaced horizontal
bars. In engine (`act1_enemy_arena_frame89.png` and `contact.png`) they read as ladders or scaffolds.
Section 1 says that if a background element is ever confused with a platform, darken it or remove it.

**Problems.** The masonry is ragged and the mould is smeared in blobs. The arch borders are thick,
uniform dark bands.

**Fixes.**
1. Redesign the wine racks so they cannot read as climbable: diamond lattice or round bottle-ends in
   bins, no continuous rungs. Drop the Oak verticals to Dusk value.
2. Hand-clean the masonry and mould. The mould should be deliberate Cellar Mould ramp drips with
   2 px+ shapes, not smears. Remove the speckled top band.
3. Model the vault with the top key: a lit top on each arch ring and shadow under the soffits. Replace
   the thick uniform arch borders with stepped curves.

### portrait_tobin: 6.22, FAIL (criteria 4, 5 and 6 below 6)

**Problems.** The coat is covered in round leopard-spot blotches. The face is mushy and the eyes
cannot be read. The fiddle scroll reads as a stick.

**Fixes.**
1. Redraw the coat with fold-based shading in 3 Moss tones plus a highlight. Remove the round blobs.
2. Rebuild the face: readable eyes on rows 36 to 40, a clear brow, nose and moustache. The old
   storyteller's expression is the point of the portrait.
3. Make the fiddle legible (scroll curl, pegs, strings catching a Hearthlight highlight). Add a 1px
   Ink outline and a top-edge H5 rim.

### portrait_hal: 6.11, FAIL (criteria 4, 5 and 8 below 6)

**Problems.**
- This is the most painterly and noisiest portrait (23 colours). The beard, hair and cloak are smears.
- The head overfills the frame, and the lantern is cut off at the right edge.
- He faces down-left, while the rest of the cast faces right, toward the dialogue text.

**Fixes.**
1. Flip or redraw Hal to face right, scale the head down to match Mara and Brenna, and bring the
   lantern fully inside the frame.
2. Hand-clean the hair, beard and cloak into deliberate clusters. Cut to about 16 to 18 colours.
3. Keep the lantern as a secondary light, but add a top key and an H5 rim so he follows the cast's
   lighting rule.

## Portraits as a cast

**Distinct members: yes.** Each portrait has one dominant trait that reads at 1x: Mara's braid, Old
Tobin's bald head and fiddle, Brenna's red crop and hammer, Ysolde's hood, Pip's cap and tray, and
Hal's lantern and chain. They also match their in-game sprites where those exist.

**One cast: not yet.** They share a palette, a dark backdrop and a head-and-shoulders crop, but four
things split them:
1. **Rendering density.** There are three hands. Pip is clean with an anime-style face. Mara, Brenna
   and Ysolde are mid-blotchy. Hal and Tobin are heavy painterly smear.
2. **Light direction.** Brenna and Tobin are lit from the left, Mara and Hal from the right, and Ysolde
   from the top. Section 4.6 requires a top key.
3. **Facing.** Hal faces left. Everyone else faces right.
4. **Head scale.** Hal's head fills the frame, while Ysolde's sits low and small.

**Shared fix for the set:** a top key light, a Hearthlight H5 rim on the crown and shoulders, a 1px
Ink outer outline, everyone facing right, heads matched to one size band, and one rendering density
(Mara's, cleaned).

## Gameplay readability in context

- **Act 1** (`contact.png`, `act1_enemy_arena_frame89.png`): the player, enemies, the moss-lipped
  floor and the planks all read well. Characters stand out from the dark vaults. The one real hazard
  to reading is the wine racks that look like ladders (see bg_act1_mid). The busy, mushy mid masonry
  is the next biggest drag.
- **Tavern** (`layers_after_x300.png`, `contact.png`): the patrons read, but they are small, dark
  figures against a dark, busy wall, and the hearth is the brightest thing on screen. The flat band
  under their feet and the double notice board weaken the composition.
- **Title** (`title_frame119.png`): it works. The logo and the menu are both clear.

## Top fixes, in order

1. **Hand-clean every posterised asset into deliberate 2 px+ clusters**, with 3 tones plus a highlight
   per material. This is the single blocker on criterion 5 across 11 assets.
2. **Act 1 wine racks: remove the ladder read**, and darken them.
3. **Portraits: one rendering density**, plus a top key, an H5 rim, a 1px Ink outline, facing right
   and matched head scale. Fix Hal and Tobin first.
4. **Tiles: complete the 47-tile terrain sets**, and bring the tavern props up to the near layer's
   detail and scale.
5. **Tavern near: fill the dead floor band, and drop the hearth one value step** behind the patrons.
