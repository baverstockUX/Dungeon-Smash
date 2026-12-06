# Critic verdict: lute_player (Old Tobin), round 3, critic A

**Overall: 7.4 / 10. Does not ship (bar 8.0).** No criterion is below 6 and the automated palette
check passes, so the asset fails on the overall score only. It goes back to clean-up with the fixes below.

Judged independently. I did not read any other critic file. Sources: the four strips and
`sprite.json` in `assets/art/sprites/lute_player/`; `scene_1x.png` (looked at first, at 1x, as a
player would see it), `preview_4x.png`, `scene_scale_4x.png`, the four `*_on_tavern_3x.png` rows,
`contact_all.png` and the concept `raw.jpg`; the art bible Appendix A, sections 3, 4 and 5 (and 8.2
and 8.4 for criteria 3 and 4); siblings `newcomer`, `cellar_grunt` and `mould_caster`, plus
`portraits/tobin.png`. I measured everything with PIL: palette census, per-frame bounds, frame diffs,
4-connected single pixels, interior Ink, silhouette fills, and luminance contrast against the scene
behind the sprite, which sits at (252, 224) in `scene_1x.png`.

**Coordinates.** All positions are frame-local (x, y) in the 96 x 80 cell. For the strip x, add
96 x the frame index. "f0" means frame 0 of idle_play unless another strip is named.

## First read at 1x (as a player)

An old bald man with a white moustache plays a lute beside the hearth, facing the fire. That much
reads, and he feels like a tavern regular. The problem is that what he sits in reads first as **a
green upholstered armchair**, not a patched long coat on a stool. His back is a straight vertical
edge 21 px tall (x 35, rows 53 to 73), the hem is a straight 10 px line (row 73/74), the coat fill is
flat L2, and one bare wooden stool leg shows beneath it at x 36 to 37. Together those make a chair
back, seat and leg. The second thing a player notices is that he is not visibly strumming. He bobs
and sways, but the hand cannot be seen against the lute.

## What works

- Story detail is good. The scarf is wound up over the throat of a man who lost his voice. His eye
  is closed (a 2 px W1 slit) while he plays and opens (N1 at (51, 48)) during the pause. The flourish
  ends in a hand-on-heart bow held for 360 ms. His mouth is hidden under the moustache, so he
  never looks as if he is singing.
- Technically tidy: 0 off-palette pixels (master 32 plus Hearthlight only), binary alpha,
  canvas 96 x 80, anchor [48, 79], bounding box x 35 to 63 (centre 49), and soles on row 79 in all 24
  frames. Loop seams are clean: nod f3 and flourish f7 are pixel-identical to idle f0, so the
  transitions will not pop.
- The H5 patron rim reaches 8.6:1 against the median background behind him, so he never sinks into
  the wall.
- The head is well built. The crown arc steps cleanly (5, 2, 1, 1), it has three skin tones plus
  the rim, there are white tufts behind the ear (N6/N7 at x 43 to 45), and the brow and moustache
  read as an old man at 1x. Its size matches the Newcomer's head (14 px wide including outline in
  both).
- Seated height of 37 px (36 to 38 across frames) is believable for the 46 px standing figure in
  bible 5.1.

## Scores

| # | Criterion | Score | Why |
|:-|:-|:-|:-|
| 1 | Palette discipline | 7.5 | All on palette with one accent ramp, and every ramp is used in order. But the H ramp does too many jobs: rim, scarf, both coat patches, the hand highlight and the lute highlight. At 1x he is dotted with orange everywhere. The patches (H2/H3) read as ember or rust stains, not cloth. The portrait uses W2/W3 patches. |
| 2 | Silhouette and readability | 6.5 | The black fill reads as a seated figure with a hooked stick (`sil` test, every frame). The dominant trait in section 3 is "stooped, with a stringed instrument". The instrument reads in colour at 1x, but its body sits entirely inside the silhouette, and at 50% it becomes a tan blob. There is no stoop: the back is plumb vertical. The coat reads as a chair. The action (strumming) is not readable from the silhouette or the colour at 1x. |
| 3 | Scale, grid and technical fit | 8.0 | Canvas, anchor, binary alpha, equal strips, frame counts and `sprite.json` timings are all exact. There are no mixels. Naming and documentation notes are listed separately (not scored). |
| 4 | Outline and line quality | 7.0 | The Ink outline is clean, the neck diagonals are consistent and the head arc is good. But the coat is drawn with ruler-straight runs (21 px vertical at x 35, 10 px horizontal at row 74), which go against the tavern's "rounds and sagging curves". The shoulder is a bevel (a run of 4, then 1, 1, 1 from (38, 50) to (35, 53)), not a curve. There is no Ink sole on row 79: the boots and stool legs end on W1/W3, while the Newcomer, Cellar Grunt and Mould Caster all end on a solid N1 row 79. There is one interior Ink pixel at (54, 75) between the boots (bible 8.2: interior lines use the local dark, never Ink). |
| 5 | Pixel cleanliness | 7.5 | Hand-made, with no AI artefacts and no banding. There are small amounts of noise: a stray W5 at (51, 61) under the sound hole; one-pixel L2 slivers at (44, 60) and (43, 61) caught between an L1 line and the lute rim (idle f0, f4, nod f3, flourish f6 and f7); and an H5/W5 checker on the open hand in flourish f3 at (59 to 63, 55), with single H5 fingertips at (59, 54), (61, 54) and (63, 54). |
| 6 | Light, form and material | 7.0 | The top key is consistent and the rim sits on top and hearth-side edges as 4.6 asks. The coat, his largest material, has only two tones (L1, L2) plus the rim, and no light tone, so it is a flat slab. The stool has only two tones. Skin (W4/W5) and lute (W3/W4/W5) share the same ramp **and the same values** where they touch, so the hand vanishes into the lute. |
| 7 | Value hierarchy in context | 7.5 | Meets 4.5: the rim is 8.6:1 and the Ink outline is complete. But the saturated L2 coat block is the loudest shape on him, so the eye goes to the coat, then the lute, then the face. It should go face, then hands and lute. The coat also competes with the Newcomer standing beside him. |
| 8 | Style and set consistency | 7.5 | Same outline, rim and cluster style as the siblings, and the head scale matches. It drifts in three ways: the boxy coat is the Act 1 "squat rectangle" shape family rather than the patron "upright, rounded" one; there is no Ink sole row (all three siblings have one); and the coat is a brighter L2 green than the portrait's dark L1 coat. |
| 9 | Animation | 7.0 | Counts and timings sit inside the patron ranges: idle 8 x 150, nod 4 x 120, signature gesture 8 frames over 1300 ms. Feet stay planted (stool and heel static, the toe taps 1 to 2 px). Seams are clean. But the strum, the whole point of idle_play, is illegible at 1x: the hand is a 2 x 2 to 3 x 3 W5/H5 blob moving across a W4/W5 lute (f0 at (43 to 45, 57 to 59), f2 at (46 to 47, 62 to 63)). The sway slides rows 50 to 57 right by 1 px but leaves rows 58 and below in place, which cuts a 1 px notch into the back at row 57/58 in idle f4 to f7 and flourish f2 and f3. Nothing follows through: the scarf and coat never react. The forward patch grows from 5 to 9 px in flourish f2 to f5, which boils. |
| 10 | Originality and world fit | 8.5 | Clearly the hub's old mute bard. He faces the hearth, sits in the warm palette and carries his story through the scarf, closed eye and bow. He does not resemble any published character, and there is no text or mark. |

**Overall: 74.0 / 10 = 7.4.**

## Ranked fix list (hand-editable)

Fixes 1 to 4 are the ones that move the score. I expect them to bring it to about 8.0 to 8.2. Fixes
5 to 9 are polish. Apply every coat or stool change to all 24 frames: the coat and stool are
static apart from the sway, so a fix drawn once in f0 can be copied into each frame.

1. **Turn the armchair back into a stooped man in a long coat** (criteria 2, 4, 7, 8).
   - *Back:* replace the plumb outline at x 35 (rows 53 to 73) with a convex stoop. Outline at x 36
     on row 52, x 35 on row 53, x 34 on rows 54 to 58 (the hump between the shoulder blades), x 35
     on rows 59 to 63, x 36 on rows 64 to 68, and x 37 on rows 69 to 72 (the lower back tucking
     into the seat). Fill new interior pixels with L1, the back faces away from the light. Re-run
     the H5 rim along the new top curve only, rows 50 to 54.
   - *Hem:* replace the straight hem (L1 row 73, Ink row 74, x 37 to 46) with a sagging, uneven one.
     The coat tail hangs lowest at the back, to row 75 at x 36 to 39, over the stool's back leg. It
     rises to row 74 at x 40 to 43 and to row 73 at x 44 to 46, with one 1 px fray step at x 42. A
     chair back does not hang over its own leg, so this alone breaks the chair read.
   - *Stool seat:* show it. Draw a 2 px plank, row 72 in W4 and row 73 in W3, with W5 on its lit
     front corner. It should show at x 46 to 49 (between the hem and the far shin) and 1 px past
     the coat tail at the back. Splay the back leg: x 38 to 39 on rows 74 to 76, then x 37 to 38 on
     rows 77 to 79. Separate the front leg (x 47 to 48) from the boots with Ink at x 49 on rows 75
     to 78. At present it merges into the far boot from row 75 down.
   - *Near arm:* give it a shape inside the green mass. Upper arm as an L2 band from the shoulder
     (x 41 to 45, row 55) down to the elbow (x 39 to 41, rows 60 to 62). Forearm running up and
     right over the lute's top-left rim to the hand. L1 underside lines on both, as the local dark
     (not Ink), and the existing vertical L1 at x 39 (rows 55 to 61) reworked into the elbow
     curve. This splits the coat into body and arm.

2. **Make the strum visible** (criteria 2, 6, 9).
   - Carve a darker channel where the hand travels. Inside the lute strum zone (x 43 to 49,
     y 57 to 64), step the wood down one tone, W5 to W4 and W4 to W3. Keep the lute's top-right
     (x 49 to 53, rows 57 to 58) at W5 so the body still reads as top-lit.
   - Put a 1 px W2 contour under and behind the hand at every strum position, plus a 1 to 2 px L1
     cuff at the wrist. For f0 that is the cuff at (42, 58 to 59) and W2 at (43 to 45, 60). For f2
     it is the cuff at (45, 61 to 62) and W2 at (46 to 47, 64).
   - Lengthen the travel so the strum crosses the strings. On the up-strum (f0, f4) the knuckles
     should break the lute's top edge at row 56. On the down-strum (f2, f6) the hand should reach
     row 64, past the bridge line at (46 to 47, 65). The hand is W5 with a W4 underside and a single
     H5 knuckle on top. Then skin sits two steps above the wood under it, not one.

3. **Give the coat its third tone and quieten it** (criteria 6, 7, 1).
   - Add L3 as the light tone just under the H5 rim: (37 to 38, 52), (37 to 39, 53) and the top
     of the sleeve at (41 to 45, 55). Keep each cluster 2 px or more.
   - Widen the L1 shadow on the back half from the single column at x 36 to x 36 to 38, on rows 58
     to 72. The coat then turns from a lit front to a shadowed back (L1/L2/L3 plus H5), its overall
     value drops towards the portrait's dark L1 coat, and the face and lute take back first read.

4. **Re-make the patches as cloth and lock their shape** (criteria 1, 5, 9).
   - Recolour the two H2/H3 patches, at (38 to 39, 59 to 61) and (42 to 44, 67 to 69), to the
     portrait's W2/W3. Make each a crisp 3 x 3 square: W3 fill, a W2 bottom row, and one W4
     top-left pixel for the top light. Optionally add one L1 stitch pixel at a corner. They will
     then read as sewn patches rather than embers.
   - Use exactly the same patch in every frame. In flourish f2 to f5 the forward patch at x 38 to
     40, rows 59 to 61, currently grows to 9 px. Copy the f0 patch over it, shifted only by the
     sway offset.

5. **Remove the sway notch** (criteria 9, 4). In idle f4 to f7 and flourish f2 and f3, the back
   outline on rows 53 to 57 is at x 36, while rows 58 and below stay at x 35. Either keep the coat
   back static (copy columns x 35 to 37, rows 50 to 73, from f0 into those frames, so only the
   head, scarf and arms sway) or carry the 1 px shift down to row 63 and blend it back with a 2 px
   run. Fix 1 already moves this edge, so redo the sway on the new curve.

6. **Ground the feet like the siblings** (criteria 4, 8).
   - Recolour row 79 to N1 under the stool legs (x 36 to 37) and the boots (x 48 to 62) in all
     frames. The W1 now on row 78 becomes the sole.
   - Change the interior Ink at (54, 75) to W1.
   - Split the merged 15 x 5 boot slab: a W1 line at x 54 on rows 76 to 78, the far boot
     (x 49 to 53) dropped to W1/W2, and the near boot (x 55 to 62) kept at W2/W3 so it leads.

7. **Make the near shin read as a leg, not a post** (criterion 2). The near shin is a plumb 4 x 14
   N5 bar at x 55 to 58, rows 60 to 73. Angle it forward by 1 px over its length (x 55 to 58 on
   rows 62 to 67, x 56 to 59 on rows 68 to 73) so it leads into the tapping toe. Add a W1 crease
   under the knee at (55 to 57, 62). Add one N6 light column at x 57 on rows 63 to 70 for
   roundness. Do not add more H5 here, the figure has enough.

8. **Small clean-ups** (criterion 5).
   - (51, 61): W5 to W4.
   - (44, 60) and (43, 61): L2 to L1, in idle f0 and f4, nod f3 and flourish f6 and f7.
   - Flourish f3 open hand: make row 55 solid W5 across x 59 to 63, make the fingertips at
     (59, 54), (61, 54) and (63, 54) W5, and keep H5 on the top-right fingertip (63, 54) only.
     That removes the checker.

9. **Optional, to reach 8+ on animation:** add a 2 to 3 px scarf tail at the back of the neck
   (H3/H4 at about x 37 to 39, rows 53 to 56). It should lag the head by one frame: it drops on
   idle f3 and f7, after the f2 and f6 head dips. This is the follow-through the rubric asks for
   at 10, and it adds life cheaply.

## Notes for the lead (not scored)

- **The manifest row is stale and does not match the files.** `assets/art/manifest-characters.md`
  (the `lute_player` section) says seated height 43 px; the files measure 37. It lists
  `pause_strip02` at [420, 420]; the file is `pause_strip04` at [120, 300, 300, 160]. It lists nod at
  [120, 120, 240, 160]; `sprite.json` has 4 x 120. It has no flourish row. Its ramp list does not
  match the pixels: it claims coat L1/L2/L3, scarf H3/F5/F6, lute H2/H3/H4, trousers N3/N4/N5 and
  an N2 sole, but the pixels are coat L1/L2, scarf H2/H3/H4, lute W1 to W5, trousers N4/N5/N6 and
  no N2 sole. Anyone wiring animations from the manifest would load a file that does not exist.
  `sprite.json` is correct.
- **Naming.** Bible 8.4 names patrons by character (`patron_mara-vell_idle_strip10.png`). This set
  is `patron_lute-player_*`. Either rename to `patron_old-tobin_*` or record the role name as an
  approved exception.
- **Scarf colour versus the portrait.** The portrait's scarf is gold (F5); the sprite's is orange
  (H3/H4). I would keep the sprite's orange. A gold or Honey scarf would sit too close to the
  Newcomer's amber scarf, his dominant trait, and section 3 forbids two characters in one room
  sharing a dominant trait. If anything, the portrait is the one to adjust.

## Measurements (for re-check)

- Colour census, all 24 frames, 18 colours: L2 3227, N1 2830, W1 1684, W4 1429, W2 1419, W3 1372,
  L1 1314, N5 1248, H5 1038, N4 792, N7 466, W5 464, H3 413, H2 411, N6 394, H4 325, N2 96,
  N8 48. There is no L3 anywhere.
- Bounds: x 35 to 63 in all frames except flourish f2 (to 65) and f3 (to 64). Top row 42 to 44.
  Bottom row 79.
- Contrast against the median background behind the sprite in `scene_1x.png`: H5 8.6:1, N7 8.4:1,
  W4 3.9:1, L2 2.5:1, N5 2.5:1.
- Pixels changed between consecutive idle frames: 27, 143, 98, 178, 25, 142, 98 and 181. Idle f0 to
  f3 differ from f4 to f7 by 108 to 117 px, all within x 35 to 56, y 43 to 58 (the sway).
