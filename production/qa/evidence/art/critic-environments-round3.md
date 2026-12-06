# Critic verdict: environments, tiles and portraits, round 3

Critic: art-director (independent; did not make this art). Date: 2026-12-06.
Standard: `design/art/art-bible.md` Appendix A, sections 1, 2, 4, 5.1, 6, 8.2.
Ship rule: overall 8.0 or better (still assets: mean of criteria 1-8 and 10), no criterion below 6,
automated palette check passed.

## Evidence used

- Current assets, md5-checked equal to the round-3 evidence copies (all 14 files match).
- `tile_act1/composite_ingame_2x.png` and `composite_source_2x.png` (640x360 room, tiles, Newcomer, Cellar Grunt).
- `tile_tavern/composite_2x.png` (640x360 tavern, all layers, tiles, Newcomer).
- `tile_act1/tiling_mockup_4x.png`, `tile_tavern/tiling_mockup_4x.png`.
- `bg_act1_mid/seam_check_3x.png`, `bg_act1_far/tiled_twice_1x.png`.
- `portrait_*/cast_contact_4x.png`, `dialogue_panel_mock_2x.png`.
- `palette_check_round3.md`: every asset 0 off-palette and 0 semi-alpha (Ysolde 0 with her Velvet V3/V4
  allowance); every background layer within its value cap except listed light-source pixels.
- My own 3x-4x nearest-neighbour crops of act1 mid, tavern near, title far, both tile sheets, and a
  portrait grid with eye-row guides at rows 36 and 40.
- Not read: the environment manifest, maker notes and earlier critic files.

Title-screen in-context frame is round 2 (`ingame_round2/title_frame119.png`); the asset has the same
look, so I used it for logo-space and menu-overlap checks only.

## Score table

Columns: 1 Palette, 2 Silhouette/readability, 3 Scale/technical fit, 4 Outline/line, 5 Pixel cleanliness,
6 Light/form/material, 7 Value hierarchy in context, 8 Style/set consistency, 10 Originality/world fit.
Criterion 9 (animation) does not apply: all assets are stills.

| Asset | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 10 | Overall | Verdict |
|:-|-:|-:|-:|-:|-:|-:|-:|-:|-:|-:|:-|
| bg_act1_far | 7 | 8 | 8 | 8 | 7 | 6 | 8 | 7 | 6 | 7.22 | FAIL |
| bg_act1_mid | 7 | 7 | 6 | 7 | 6 | 6 | 8 | 7 | 7 | 6.78 | FAIL |
| tile_act1 | 8 | 8 | 7 | 7 | 6 | 7 | 8 | 7 | 7 | 7.22 | FAIL |
| bg_tavern_far | 7 | 6 | 8 | 6 | 7 | 5 | 8 | 6 | 5 | 6.44 | FAIL (criterion below 6) |
| bg_tavern_mid (foreground) | 8 | 7 | 6 | 7 | 7 | 7 | 8 | 7 | 7 | 7.11 | FAIL |
| bg_tavern_near | 7 | 6 | 7 | 4 | 4 | 5 | 6 | 5 | 8 | 5.78 | FAIL (criteria below 6) |
| tile_tavern | 7 | 8 | 7 | 7 | 5 | 6 | 7 | 6 | 7 | 6.67 | FAIL (criterion below 6) |
| bg_title_far | 8 | 9 | 8 | 6 | 6 | 8 | 8 | 7 | 9 | 7.67 | FAIL |
| portrait_mara | 8 | 8 | 9 | 8 | 7 | 7 | 8 | 8 | 7 | 7.78 | FAIL |
| portrait_tobin | 7 | 7 | 8 | 7 | 5 | 6 | 7 | 7 | 7 | 6.78 | FAIL (criterion below 6) |
| portrait_brenna | 8 | 8 | 8 | 7 | 6 | 7 | 7 | 8 | 8 | 7.44 | FAIL |
| portrait_ysolde | 9 | 9 | 6 | 8 | 6 | 7 | 7 | 8 | 8 | 7.56 | FAIL |
| portrait_pip | 7 | 9 | 8 | 8 | 5 | 6 | 8 | 8 | 8 | 7.44 | FAIL (criterion below 6) |
| portrait_hal | 7 | 8 | 6 | 7 | 5 | 7 | 7 | 7 | 7 | 6.78 | FAIL (criterion below 6) |

Result: 0 of 14 pass. Palette check passes for all 14; the failures are about drawing quality and fit
to the bible, not palette compliance. Nearest to passing: Mara (7.78), title (7.67), Ysolde (7.56).

## Gameplay readability in context

- **Act 1 room.** It reads well. The Newcomer (warm skin, Steel tunic) and the Cellar Grunt (Lichen)
  stand out clearly against the purple dark. The mossy lit lip marks every collision surface, and the
  one-way plank and the red-tipped spike trap are unambiguous. The background stays under the N4 cap.
  Two problems: the gameplay bricks and the mid-layer bricks use the same course size and pattern, so
  the two layers are told apart only by value. Also, the room has no torch pool, so the act's mood row
  ("sparse wall torches in warm pools; high contrast at torches") is missing. The whole screen is one
  mauve value band, which makes it dim and earthy without the uneasy warm-against-cold contrast.
- **Tavern room.** The floor lip reads well and the Newcomer reads, mostly by hue. The near layer is a
  mid-value, high-texture field right behind the hero: posterised blotches at the same value as the
  hero's shadow side. It competes with the player instead of stepping back. The table and stool on the
  floor are thin and could be mistaken for platforms; make sure either that they collide or that they
  sit visibly behind the lip.
- **Title.** The inn is a strong focal shape, and the dark sky leaves room for the logo. The menu
  buttons sit over the busy lower-right fence and mud.

## Portraits as a cast

**One cast:** yes. They share the 1px Ink outline (checked: every edge pixel is N1), a consistent H5
rim along the top and outer edges, a 3/4 view facing right, a bust crop and one warm skin ramp. They
read as one family of art.

**Distinct members:** mostly yes, carried by props and silhouette: Mara's braid and bodice, Tobin's
bald head and yellow scarf, Brenna's hammer and bare shoulders, Ysolde's pointed velvet-lined hood,
Pip's cap and tankard tray, Hal's hood, beard and lantern.

Cast-level weaknesses:
1. Two of six are dark hooded figures (Ysolde, Hal) with the same pointed-hood silhouette. At 1x in the
   dialogue panel the hood shape is the first read for both.
2. Detail density is uneven. Mara and Brenna are smooth; Tobin, Pip and Hal have mottled "camouflage"
   clothing that looks like leftover quantisation from a painted source.
3. The eye line drifts between about row 33 (Hal) and row 47 (Ysolde), against a 5.1 spec of rows 36-40.
   Cycling between speakers in the panel will make the face jump.
4. Hal has no row in the 5.1 patron roster (Pip, Tobin, Mara, Ysolde, Brenna), so his role and height
   are not specified anywhere I was given.

## Fixes for each FAIL (three most important)

### bg_act1_far (7.22)
1. Add 2-3 faint warm lantern pools: H2/H3 clusters around the existing specks, under the N4 cap except
   the specks. This gives Act 1 its warm-against-cold depth.
2. Push it further back and make it different from the mid layer. It is currently a regular two-tier
   arcade (another mid layer). Drop to one fainter tier of arches dissolving into Ink, as the bible's
   "black depth with faint arches" asks.
3. Give the arch voussoirs a top-lit tone and an underside shadow (top key per 4.6), so the arches have
   form rather than flat outlines.

### bg_act1_mid (6.78)
1. Widen to 1280 px, as section 6 requires for mid layers. At 640 px with three identical arches the
   repeat is obvious within one screen.
2. Remove the large dark "camouflage" blotches across the brickwork, and replace the identical T-shaped
   moss stamps with 3-4 varied Cellar Mould growths. Add Mould ramp staining at the bases so the layer
   carries the act's dominant ramp, not only neutrals.
3. Fix the ragged stepped top edge, which reads as a ruined battlement floating over the far layer:
   either a clean vault ceiling line or a fade to Ink.

### tile_act1 (7.22)
1. Clean the single-pixel cracks, specks and corner orphans (0.84% isolated) into 2px or larger clusters
   or remove them (8.2: no orphans).
2. Differentiate the gameplay brick from the background brick: larger or rougher block shape and a
   2-tone face with a top highlight, so the gameplay layer reads by shape as well as value.
3. Confirm that the sheet contains the full 47-tile terrain set plus 8 variants (section 6). The
   mock-up only shows straight runs, corners and a pillar. Add inner-corner and slope-cap coverage if
   missing.

### bg_tavern_far (6.44)
1. Paint the night road: replace the empty two thirds of flat horizontal stripes with a cobbled road,
   puddle reflections of the lit windows, and the street lamps in H5/H6.
2. Redraw the clouds: the flat lozenges with dithered fringes should become layered Deep/Slate cloud
   banks with stepped edges, matching the title screen's sky (the same street, seen from inside).
3. Add rain in source or confirm a runtime rain layer covers it. The bible's far row is "night road and
   rain".

### bg_tavern_mid, the foreground layer (7.11)
1. Rename and re-slot it as the tavern foreground (scroll 1.25). Section 6 gives the tavern no mid
   layer; the file name is misleading for scene setup.
2. Make the spiky hanging pods read as something: hop bundles, drying herbs or hams. At 1x they read as
   pinecones or leaves.
3. Remove the stray pixel near (580, 78) and the other isolated pixels (0.33%).

### bg_tavern_near (5.78)
1. Hand-clean the whole layer. It is a posterised painting: blotchy clusters, wobbly edges, a clock
   with no hands, melted shelf objects and an illegible board on the right. Redraw the key shapes (bar,
   hearth, shelves, forge corner, windows) with straight timber lines, consistent curve steps and 2px+
   clusters (section 6: "hand-cleaned, not painted").
2. Separate the materials: wood (W ramp, grain along the length), stone (N-ramp blocks), iron (N1-N3
   with a Pewter highlight), each with 3 tones plus a highlight under a top key. At present every
   material has the same blotch treatment.
3. Quieten the band directly behind the gameplay floor (roughly the bottom 120 px), with flatter, darker
   values and less texture, so the Newcomer and patrons own the contrast there (Principle 1).

### tile_tavern (6.67)
1. Remove the random Flame/Hearth-orange single bricks and the 1px vertical stripes in the tile body.
   They read as glitches.
2. Decide the material and draw it: timber floorboards over stone footings, as the inn is described. At
   present it reads as dark brick. Give it plank grain with a W2/W3 face and a W1 seam.
3. Bring the tile body's detail level up to the props on the same sheet (tankards, barrel, crates are
   clean). The tile body looks like it came from a different hand.

### bg_title_far (7.67)
1. Clean the window interiors: the flame-like blotches in every pane should become a flat H5 glow with
   H6 mullion-lit edges and a single silhouette or two.
2. Straighten the half-timber lines and the roof edges, where the curve steps are inconsistent, and
   regularise the slate rows (stripy noise at 3x).
3. Calm the lower-right fence and mud under the menu buttons, with fewer isolated highlights, so the
   menu reads cleanly over it.

### portrait_mara (7.78)
1. Clean the blotchy highlights on the blouse and sleeves into 2-3 deliberate folds.
2. Add one story detail (a ledger pencil behind the ear, a ring of keys, a bar cloth) to lift
   criterion 10 above "generic barmaid".
3. Strengthen the top key on the face: add a clear underside-of-chin shadow and a cheek plane.

### portrait_tobin (6.78)
1. Replace the camouflage mottling on the green coat with a Moss-ramp fold structure: 3 tones plus a
   highlight, top-lit.
2. Redraw the object in his hand so it reads at 1x (lute or fiddle neck, pipe, whatever it is meant to
   be). At present the hand and object merge into a brown tangle.
3. Clear the isolated pixels (1.88%) across the face and scarf.

### portrait_brenna (7.44)
1. Separate the hammer haft from her right shoulder and upper arm. The tan blob on the right edge reads
   as neither.
2. Tidy the noisy apron buckles and strap highlights into clean 2px clusters.
3. Lower the eye line slightly into the middle of rows 36-40 (it currently sits at the top edge), and
   give the large bare-skin area one more form tone so it does not read flat.

### portrait_ysolde (7.56)
1. Move the face up so the eyes sit on rows 36-40 (they sit at about row 46-47). This is a 5.1 spec miss.
2. Smooth the mottled hood interior into a Soot/Umbra fold structure. Keep the V3/V4 lining edge,
   which is the strongest colour read in the cast.
3. Add a little more value to the face plane (one lighter step on the cheek), so that the face carries
   at 1x against the dark hood and panel.

### portrait_pip (7.44)
1. Remove the grey and lavender patches on the shirt. Use a Bone/Pewter fold structure with top
   light.
2. Clear the face noise and the isolated pixels (1.87%). A child's face needs the simplest planes in
   the cast.
3. Keep the tray and tankards exactly as they are: this is the cast's clearest prop read.

### portrait_hal (6.78)
1. Raise the eye line into rows 36-40 (it is at about row 33). Also record Hal in the 5.1 patron roster
   so his scale and role are specified.
2. Replace the blue-grey camouflage on the cloak and the streaky beard noise with clean fold and lock
   clusters.
3. Change the silhouette away from Ysolde's: hood down, a different hood shape, or a hat. Two pointed
   dark hoods in a six-person cast weaken the "distinct members" read.

## Observations for the producer (not verdicts on the art)

- Every asset passed the automated palette and alpha check. The common failure is criterion 5 (pixel
  cleanliness) on assets with a painted origin (`raw.jpg` present): tavern near, title, all six
  portraits, tavern far. Quantisation alone does not reach the bible's "hand-cleaned" bar. A manual
  cleanup pass is the shared fix.
- The hand-built assets (act1 tiles, act1 far, tavern foreground, the tile-sheet props) are clean but
  plain: they lose points on light, form and world fit rather than on noise.
