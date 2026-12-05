# Critic Verdicts: Environments, Title and Portraits (Round 1)

> **Critic**: independent art critic (art-director agent), 2026-12-05
> **Standard**: `design/art/art-bible.md` Appendix A, with sections 1, 2, 4, 5.1, 6 and 8.2
> **Bar**: overall 8.0 or better (mean of criteria 1-8 and 10 for still assets), no criterion below 6, automated palette check passed
> **Not read**: `assets/art/manifest-environments.md` (maker's self-scores), as instructed

## Inputs and limits

- Viewed raw files at 1x and the 4x previews in `production/qa/evidence/art/<asset_id>/preview_4x.png` for:
  `bg_tavern_far`, `bg_tavern_mid`, `bg_act1_far`, `bg_act1_mid`, `bg_title_far`, `tile_act1`,
  `portrait_mara`, `portrait_tobin`, `portrait_brenna`, `portrait_ysolde`, `portrait_pip`.
- **No tiling mock-up was found** for `tile_act1` (tried several file names; I have no directory listing). Tiling was judged from the 4x sheet only.
- **No automated check report** (palette, canvas, alpha, naming) was supplied. The ship rule's palette condition is therefore **unverified** for every asset. Colour IDs below are by eye, not by measurement.
- **No in-game composite** (character sprite over background) was supplied, so criterion 7 is judged by reasoning against the value caps, not observed.
- Portraits were found by name (`mara`, `tobin`, `brenna`, `ysolde`, `pip`). Any other file in `assets/art/portraits/` was not reviewed.
- Criterion 9 (animation) does not apply; every asset here is still.

## Score table

| Asset | C1 Pal | C2 Sil | C3 Tech | C4 Line | C5 Clean | C6 Light | C7 Value | C8 Set | C10 World | Overall | Verdict |
|:-|-:|-:|-:|-:|-:|-:|-:|-:|-:|-:|:-|
| bg_tavern_far | 7 | 7 | 6 | 6 | 6 | 6 | 6 | 7 | 7 | **6.44** | FAIL |
| bg_tavern_mid | 7 | 7 | 6 | 7 | 6 | 7 | 6 | 7 | 6 | **6.56** | FAIL |
| bg_act1_far | 6 | 6 | 4 | 5 | 4 | 6 | 8 | 6 | 6 | **5.67** | FAIL (C3, C4, C5 below 6) |
| bg_act1_mid | 6 | 7 | 6 | 6 | 6 | 7 | 4 | 7 | 7 | **6.22** | FAIL (C7 below 6) |
| tile_act1 | 7 | 7 | 4 | 7 | 7 | 7 | 6 | 7 | 7 | **6.56** | FAIL (C3 below 6) |
| bg_title_far | 8 | 8 | 7 | 7 | 6 | 8 | 7 | 8 | 9 | **7.56** | FAIL (closest) |
| portrait_mara | 7 | 6 | 7 | 5 | 6 | 6 | 8 | 8 | 7 | **6.67** | FAIL (C4 below 6) |
| portrait_tobin | 7 | 6 | 6 | 5 | 7 | 6 | 8 | 8 | 8 | **6.78** | FAIL (C4 below 6) |
| portrait_brenna | 7 | 8 | 7 | 5 | 6 | 6 | 8 | 8 | 8 | **7.00** | FAIL (C4 below 6) |
| portrait_ysolde | 6 | 8 | 7 | 5 | 7 | 6 | 7 | 7 | 8 | **6.78** | FAIL (C4 below 6) |
| portrait_pip | 7 | 6 | 7 | 5 | 7 | 6 | 8 | 7 | 6 | **6.56** | FAIL (C4 below 6) |

**Result: 0 of 11 pass.** Shared across every file: names break 8.4 (`far.png`, `mara.png` instead of `bg_tavern_far_640x360.png`, `portrait_mara-vell_neutral_96x96.png`), which keeps C3 below 8 on every asset.

---

## bg_tavern_far (assets/art/backgrounds/tavern/far.png)

**What works.** The room is crowded and warm, the brown and amber harmonies are what Section 2 asks for, and the hearth with its cauldron is a strong focal point. The clock (hands won change the clock) and the notice board give it story hooks.

**Problems.**
- **Wrong layer.** Section 6 says the tavern far layer is "night road and rain seen through windows (0.15)", and the back wall, shelves and hearth are the *near background at 1.0, drawn darker*. This file is the near background, plus a floor. The bottom 98 px is a painted plank floor, which belongs to the gameplay layer. At 0.15 scroll it would slide against the real floor.
- **Painted glow.** Every wall sconce has an orange smear painted onto the timber around it. Rule 4.6.5 says no glow goes into source files.
- **Value.** The chimney stone, mantel and plaster panels look lighter than the Ash N5 cap for a near background. About 13 candle flames, the brightest pixels in the image, sit at patron head height (rows 140 to 220).
- **Noise.** There is single-pixel speckle in both windows and in the bottle clutter on the shelves. The clock rim and arch braces have uneven curve steps.
- **Missing set pieces.** The dice alcove and the inglenook from Section 6 are missing. The fleur-de-lis banner is generic real-world heraldry, not the Flagon's own device.

**Top 3 fixes.**
1. **Split and re-layer.** Make `bg_tavern_far_640x360.png` the rainy night road, visible only through the two windows. Make `bg_tavern_near_640x360.png` the back wall, shelves and hearth. Delete the plank floor band (rows ~262 to 360) and leave the floor to gameplay tiles.
2. **Value pass.** Remove the painted orange halos around the sconces; light comes from runtime PointLight2D. Bring the chimney stone, mantel and plaster down to Ash N5 or darker. Cut the lit candles from ~13 to ~5, keeping none in rows 140 to 220 where patron heads and Hearthlight rims sit.
3. **Clean-up and identity.** Merge the shelf clutter into 2 px+ clusters and remove the window speckle. Even out the curve steps on the clock and arches. Replace the fleur-de-lis with a Flagon device such as a tankard crest. Add the dice alcove for Ysolde's table.

## bg_tavern_mid (assets/art/backgrounds/tavern/mid.png)

**What works.** The beam, braces, herb bundles and three lanterns read clearly as silhouettes, and they cover under 15% of the screen.

**Problems.**
- Section 6 gives the tavern no mid layer. This is the foreground (1.25) and should be named so.
- The barrel cut off at the bottom-right corner (~78 x 68 px) can hide the whole 48 px Newcomer for as long as they stand there. In a hub with a mostly static camera, that breaks the 0.3 s hide rule.
- The barrel is cut at the right edge with nothing matching at the left edge, so wrapping shows a seam.
- The beam has mottled N2/N3 single-pixel texture where the rule asks for flat Ink/Soot silhouettes. There are stray orange pixels on the barrel's left edge, and an Ink notch inside each lantern flame that reads as a hole.

**Top 3 fixes.**
1. Delete the corner barrel. If the bottom edge needs dressing, use chair-back silhouettes no taller than 40 px and no wider than 32 px, spaced so the player is never fully covered.
2. Flatten the beam, braces and herbs to N1 and N2 only, in 2 px+ clusters. Remove the orange stray pixels on the barrel and the black notch in each lantern flame.
3. Rename to `bg_tavern_fg_640x360.png` and check the left and right edges wrap cleanly (no element crossing an edge).

## bg_act1_far (assets/art/backgrounds/act1/far.png)

**What works.** The value placement is correct: the whole layer sits at or under Dusk N4, so it will stay behind gameplay. The barrel-vault rhythm suits the Cellars.

**Problems.**
- The upper arcade (rows ~25 to 100) is a mosaic of 1, 2 and 3 px blocks, a mixel-heavy downscale from a misdetected grid. There is a stray vertical bar at top centre (~x 340, rows 0 to 15), and arch edges step unevenly.
- About 20 warm rust-orange drips go against 4.4 (Act 1 shadows are cool mauve) and against the "make it cold" design test.
- The bible asks for "distant lantern specks"; there is one.
- The detail level is far below the crisp mid layer, so the two do not read as one set.

**Top 3 fixes.**
1. Re-downscale from source with correct grid detection, or redraw the upper arcade at 1:1, so every cluster is on one pixel grid. Remove the stray bar at top centre and all orange single-pixel specks.
2. Recolour the rust drips to Cellar Mould M2 and M3, keeping every non-light pixel in N1 to N4 and M1 to M3.
3. Add 4 to 6 distant lantern specks (2 x 2 H4/H5 with a 1 px H6 core) deep in the arch openings. Optionally add a 2 x 2 ordered-dither fog band behind the lower arches for depth. Confirm a seamless 640 px wrap.

## bg_act1_mid (assets/art/backgrounds/act1/mid.png)

**What works.** The wine rack, cask pyramid, broken crate, cobwebs and moss make it clearly the Cellars, and the materials (stone, wood, glass, moss) are distinct.

**Problems.**
- **Value (fails 4.5).** The stone is around Ash N5 and lighter, the brick patches are Tan/Oak, and the barrel hoops are Honey. All of these are well above the Dusk N4 cap for a mid layer.
- **Outlines.** The barrels, rack and crate have dark outlines; parallax layers take none (8.2).
- **False platform.** The cask pyramid has a flat lit top at mid-screen height, so at 0.35 scroll it reads as a platform. Section 6 puts cask stacks on the near layer (0.7).
- **Palette.** The moss is master-palette green rather than the Cellar Mould ramp. The orange brick patches warm the shadows.
- **Width.** The layer is 640 px wide; mid layers should tile at 1280.

**Top 3 fixes.**
1. Remap the stone to Umbra N3 and Dusk N4 (nothing above N4 except light sources). Take the brick patches to Dusk and Umbra, and the barrel hoops to Dark oak W2 and Oak W3.
2. Remove the outlines from the barrels, rack and crate. Then move the cask pyramid to the near layer, or break its top into a shadowed, irregular silhouette so it cannot read as a ledge.
3. Repaint the moss with Cellar Mould M2 to M4 and replace the orange brick patches with mauve shadow. Extend to 1280 px with seamless edges.

## tile_act1 (assets/art/tiles/act1/tiles.png)

**What works.** This is the cleanest asset in the batch. The 2 px Cellar Mould lip on the ground reads instantly as walkable, the stone has bevelled, top-lit blocks, there is no Ink outline on the tiles, and the cracks are few and deliberate.

**Problems.**
- **Incomplete set.** It is one strip of ground or wall plus a plank. There are no corners, inner corners, end caps, single-tile pillars, 1-tile ledges or variants; Section 6 requires 47 tiles plus 8 variants.
- **Red bottles.** The red bottles look like Ember red F3, which 4.3 reserves for hostile tells and projectiles. On the gameplay layer that is a false threat cue.
- **Mixed contents.** Props (bottles, candle, cobweb, crate) share the tile sheet.

**Top 3 fixes.**
1. Build the full 47-tile terrain set plus 8 variants, with the M5/M6 lip only on top-facing edges and lipless wall tiles. Make the one-way plank exactly 6 px thick with lip and end caps. Supply a tiling mock-up.
2. Recolour the bottles away from F3 (Wine F1 or Moss dark L1 glass with a Damp glint).
3. Move the props to a separate `prop_cellars_*` sheet, and name the tiles `tile_cellars_ground_16.png`.

## bg_title_far (assets/art/backgrounds/title/far.png)

**What works.** This one is nearly there. The Flagon at night in rain, with warm windows against a cold street, is exactly the Section 2 menus row. The tankard sign, chimney smoke, wet-road reflections and the lantern-lit cellar hatch (a hint of the descent) add story.

**Problems.**
- **Baked rain.** The rain is painted in as static 1 px streaks. Frozen rain reads as scratches, and the narrative plan has hands won change the weather. This is from the session checkpoint, not the bible: "hands won change the tavern (rain, clock, dawn)". Baked rain blocks that.
- **Noise.** The cloud bands are blotchy mixed clusters, and the ground and grass carry single-pixel noise.
- **No room for the menu.** There is no calm zone for the logo and menu text; rain and cloud contrast run across the whole sky.
- **Perspective.** The right wing recedes in slight three-quarter perspective rather than strict side-on.

**Top 3 fixes.**
1. Remove the rain from the source image. Deliver rain as a runtime particle or animated overlay so it can stop for later story states.
2. Clear a logo and menu zone (for example the upper-right sky, about 240 x 120 px) using flat Deep C1 and Slate C2 with at most a 2 x 2 ordered dither, so Candle N8 text reads.
3. Clean the clouds into 2 px+ clusters, remove the ground and grass speckle, flatten the right wing to side-on, and rename to `bg_title_far_640x360.png`.

## Portraits (assets/art/portraits/*.png)

**Shared strengths.** All five are 96 x 96 head-and-shoulders portraits on the same Umbra backdrop, in the same three-quarter turn to the right, with the same warm sepia grade. The face is always the brightest area (good criterion 7), and eye lines sit on or near rows 36 to 40.

**Shared failures.**
- **No outline.** None has a 1 px Ink N1 outer outline. The shadow sides of hair, shoulders and hood dissolve into the backdrop. 8.2 requires an Ink outline on characters, and criterion 4's floor of 6 is "Ink outline present". If portraits are meant to be exempt, the bible should say so. As written, this fails every portrait.
- **Side light.** The key light comes from screen-left on all five. 4.6.1 says never from the left or right, so art can be mirrored without the light flipping. Dialogue portraits will often be mirrored.
- **Speckle and hands.** Painterly single-pixel speckle in skin and hair, against the 2 px minimum cluster in 5.4. Mushy, merged-finger hands on Mara and Brenna. Stray single red and green pixels in Mara's and Brenna's hair.
- **Incomplete deliverable.** One expression each; 5.4 requires 4 expressions, a 2-frame blink and a 3-frame mouth overlay. Names also break 8.4.

**Top 3 fixes, shared (apply to every portrait).**
1. Add a 1 px Ink N1 outer outline wherever the figure meets the backdrop, using selective interior lines inside.
2. Relight from the top, slightly towards the camera, with a top-edge Hearthlight H5 rim. Remove the strong screen-left key so mirrored portraits stay consistent.
3. Clean-up pass. Remove the single-pixel speckle and stray coloured pixels, rebuild hands as deliberate 2 px+ clusters, and keep each material to 3 tones plus 1 highlight. Rename to `portrait_<name>_<expression>_96x96.png`.

**Per-character fixes (the dominant trait from Section 3 must read).**
- **Mara.** Make the bar towel over the shoulder unmistakable (a flat Bone or Candle shape with a fold). Make the gold ring Gold F5 and visible.
- **Tobin.** Bring the stringed instrument's neck and pegs into frame on the left; it is currently an unreadable dark blob. Lower the eye line from about row 34 into rows 36 to 40.
- **Brenna.** The hammer reads well. The fixes are the shared three and the hand.
- **Ysolde.** The hood lining shows three or more purple tones. 5.3 allows exactly V3 and V4, so remove the lighter highlight purple. Show the dice on a cord at the chest. Her flatter, more graphic rendering is slightly off the others; add a little interior form to the hood.
- **Pip.** Add the light-catching eyes from the brief: open the eyes and give each a Candle catchlight. Bring the tray rim into frame at the bottom edge.

**Do they look like one cast?** Yes. Framing, backdrop, grade, facing and rendering density all match, so they read as one hand. Ysolde (flatter) and Pip (softer, slightly anime-leaning face) drift a little. The bigger risk is the opposite: they are too alike. Four of five have mid-brown hair, the same Tan skin ramp and brown clothing, so at dialogue speed they are told apart mostly by prop. Give each a distinct value and colour key from the existing palette: Mara's braid near-black W1/N2, Brenna's hair copper with grey soot, Tobin's already-distinct grey, Pip's cap as the only round dark shape. The W1 to W6 ramp also allows more variation in skin tone across the cast.

---

## Will gameplay read in front of these backgrounds?

- **Tavern: marginal.** The Steel-blue Newcomer will pop against the brown room on hue. Patrons, though, are Oak and Hearthlight-rimmed figures over an Oak and Hearthlight wall, so they depend on value alone. Their H5 rims and the Candle interactable outline will compete with the ~13 candle flames at head height. The dark floor band helps the feet, but it should not be in this layer. Fix with the tavern_far value pass and by deleting the foreground barrel.
- **Act 1: not yet.** The far layer is fine. The mid layer's Ash stone is the same value as the gameplay tile stone, so background vaults and walkable walls merge into one plane. The cask pyramid looks like a ledge. The orange brick patches and rust drips sit near the Ember red tell colour, which weakens the warning read on enemy eyes and tells. Darkening the mid layer to the N4 cap is the single most important environment fix in this batch.
- **Tile sheet.** The ground lip reads well. The red bottles are a false threat cue on the gameplay layer.
- **Title.** No gameplay. Menu and logo text need the calm zone described above.

## Highest-leverage fixes across the batch

1. Darken `bg_act1_mid` to the Dusk N4 cap, strip its outlines, and move or break up the cask pyramid. This is the only hard value-rule failure and the biggest gameplay-readability risk.
2. Add an Ink outline and a top key light to all five portraits. One rule-level change lifts the whole cast.
3. Re-layer the tavern to match the Section 6 table: far = rainy road through the windows, near = darkened back wall, no painted floor, no painted glow, fewer candles. Delete the foreground barrel.
4. Rebuild `bg_act1_far` on a single pixel grid with cold drips and lantern specks.
5. Complete the 47-tile Cellars set and take Ember red off the props.
6. Title: move the rain to runtime and clear a menu zone. This alone likely takes it to 8.

Also needed before round 2: the automated palette and naming check report, a tiling mock-up for `tile_act1`, and an in-game composite with the 48 px Newcomer and one patron or Act 1 enemy over each background.
