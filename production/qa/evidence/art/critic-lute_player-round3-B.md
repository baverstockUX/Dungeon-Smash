# Art critic verdict: Old Tobin, the lute player (round 3, critic B)

**Asset:** `assets/art/sprites/lute_player/` (idle-play 8, nod 4, pause 4, flourish 8; cell 96 x 80, anchor [48, 79])
**Judged against:** art bible Appendix A, Sections 1 to 3, 4.1 to 4.6, 5.1 to 5.5, 8.2 and 8.4
**Evidence viewed:** scene_1x.png first, then scene_scale_4x.png, preview_4x.png, the four `*_on_tavern_3x.png`, contact_all.png, raw.jpg, palette_check.md. Frames were also zoomed, diffed and silhouette-tested in PIL. No other critic file was read.
**Date:** 2026-12-06

## Verdict

**Overall 7.6 / 10 (mean 7.55). Does not ship (bar 8.0).** No criterion is below 6 and the automated
palette check passes, so this is a clean-up return, not a redraw. Three targeted edits (ranked fixes 1
to 3) should take it to about 8.0; fix 4 should put it clear of the bar.

Coordinates below are cell coordinates (x, y) inside one 96 x 80 frame, origin top left, frames
counted from 0. Strip x = frame x 96 + x. Frames 4 to 7 of idle-play and frames 2 and 3 of flourish
have the upper body leaned 1 px right; apply the same edits shifted +1 px there.

## How it reads in game (player view)

At 1x beside the Newcomer, near the hearth, he reads at once as a seated old man with a white
moustache, a green coat and a lute. The mood is right for the Hollow Flagon: warm, gentle, a bit
shabby. The idle has real life in it (body sway, head bob on the beat, a tapping toe) and the
flourish (arm out, open palm, hand to heart, small bow) is a lovely bit of mute showmanship.

Three things a player or art director will notice:

1. **The green coat reads as a wingback armchair.** The back is a dead-straight vertical (Ink at
   x 35 from row 53 to row 72) with a rounded top-left corner and a flat horizontal hem (Ink at row
   74, x 39 to 46) standing on a thin leg. At 4x my first read was "old man in a green armchair".
   It also means his dominant trait, *stooped*, is not there: the posture is upright and boxy.
2. **The strum is hard to see.** The strumming hand and the lute face are the same colours (W5 with
   an H5 top). On the downstroke the hand lands on the lute and vanishes, so what reads is a small
   flicker at the lute's left edge rather than a hand crossing the strings.
3. **The coat is a flat green slab.** It is the largest colour mass on the figure (about 300 px a
   frame) and carries only L2 with a few L1 lines, so it has no top-lit form.

## Scores

| # | Criterion | Score | One-line reason |
|:-|:-|:-:|:-|
| 1 | Palette discipline | 7.5 | Clean, one accent ramp, ramps in order; but skin and lute wood use identical steps and the coat has only two |
| 2 | Silhouette and readability | 6.5 | Lute neck survives at 1x and 50%; the stoop does not, and the coat block reads as a chair |
| 3 | Scale, grid and technical fit | 8.5 | Canvas, anchor, binary alpha, strip layout, counts all exact; seated height 36 to 38 suits a 46 px patron |
| 4 | Outline and line quality | 7.5 | Clean Ink outline and good 1:1 neck and string lines; a few Ink interior lines, a wrong-material seam, hatch lines in the bow |
| 5 | Pixel cleanliness | 7.5 | Idle loop is clean; flourish palm has a checker of single pixels and the bow frames carry parallel diagonal lines |
| 6 | Light, form and material | 7.0 | Top key and H5 rim are consistent; coat lacks a third tone and wood is indistinguishable from skin |
| 7 | Value hierarchy in context | 7.5 | H5 rim gives 8.6:1 on the tavern wall; the large warm and green mass sits level with the Newcomer, not under him |
| 8 | Style and set consistency | 8.0 | Same outline weight, cluster size and head scale as the Newcomer; patron rules (H5 rim, no eye glow) met |
| 9 | Animation | 7.5 | Exact counts and timings, rich secondary motion, clean returns to idle 0; strum hand camouflaged, some boil in flourish |
| 10 | Originality and world fit | 8.0 | Belongs in the Flagon; mouth hidden in every frame and the hand-to-heart bow tell his story; nothing resembles existing IP |

## Criterion notes

### 1. Palette discipline (7.5)

- 18 colours: master palette plus H2 to H5 of the Hearthlight ramp only. Rim is H5 as 4.6 asks for
  patrons. No Ember reds, no Gold, no Lichen. Shadows hue-shift correctly (N4 to N5 trousers, H2
  under the chin at row 53).
- Skin (face, hands) and lute body are both W4 with W5 lights and an H5 rim. The lute face band at
  x 48 to 52, rows 58 to 61 is W5, exactly the hand colour. This is a palette choice with a gameplay
  cost (see criteria 6 and 9).
- Coat uses L1 and L2 only (L3 is rightly kept for heal and success semantics), so it has two tones
  where 4.6 asks for three plus a highlight.
- The seam between the two trouser legs is W1 Char (x 54, rows 61 to 74). Interior lines should use
  the darkest tone of the local material (8.2): N3 Umbra here, not an oak tone.
- Minor: N8 Candle on the moustache (x 52 to 53, row 50) is the brightest pixel on the figure and is
  brighter than the Newcomer's Straw rim. Two pixels, but it is also the interactable outline colour.

### 2. Silhouette and readability (6.5)

- Black-silhouette test at 1x: a seated mass with a head and a hooked stick up and to the right. The
  instrument survives only as its neck (x 54 to 61, rows 48 to 58); the round body sits inside the
  outline and is invisible in silhouette. At 50% the neck is a 2 px tick.
- *Stooped* does not read. The back is vertical for 20 rows, the shoulder line is flat and the head
  rides 8 px above it. The patron family is upright and rounded, but Tobin's own trait is the stoop
  and it must win.
- The flat hem at row 74 with a single leg under it (x 36 to 37, rows 75 to 79) completes the
  armchair read.
- Proportion note: floor to knee top is 20 px (knee rim at row 60) where a 46 px man has about 13 to
  14. The tall grey shin column (x 50 to 58, rows 60 to 74) adds to the boxy block on the right.
- The flourish breaks the silhouette well (arm and palm out to x 65 on frames 2 and 3).

### 3. Scale, grid and technical fit (8.5)

- 96 x 80 cells, horizontal strips with no padding, binary alpha, all feet and stool legs on row 79,
  x span 35 to 63 centred on the anchor. Matches the Newcomer's baseline in the scene.
- Naming follows `[category]_[name]_[variant]_[size]` but uses the role (`lute-player`) where the
  bible's patron example uses the character (`patron_mara-vell_...`). Not marked down; flag for the
  producer if names are meant to be character names.

### 4. Outline and line quality (7.5)

- Ink outline is clean, the lute neck is a steady 1:1 diagonal (H5 over W2), the strings are a clean
  1:1 N6 line (47,64) to (50,61). Head curve steps are consistent except the top right, which runs
  1, 2, 1 at (50,43), (51 to 52,44), (53,45).
- Ink used as an interior line: (54,75) between the two boots in most frames, and the finger gaps on
  flourish frame 3 at (58,54), (60,54), (62,54), (61,53), (63,53).
- Flourish frames 4 and 5 draw the returning arm as two or three parallel 2 px L1 diagonals across
  the chest (x 39 to 48, rows 54 to 61). That is the banding 8.2 rules out, and frame 5 holds for
  360 ms.

### 5. Pixel cleanliness (7.5)

- Automated check: zero single-pixel clusters after clean-up. My own 4-connected pass agrees that
  the singles are line pixels (outline steps, neck, strings), not orphans.
- Noise: flourish frame 3 row 55 alternates W5 and H5 single pixels across the palm (x 59 to 63), a
  checker that sparkles at 3x; a 1 px L2 sliver at (44,60) sits between the forearm line and the lute
  rim in idle 0, 1, 4 and 5.
- No AI artefacts: the hands, face and moustache are deliberate. The coat patch boils: 2 x 3 in idle
  (x 38 to 39, rows 59 to 61), 3 x 3 in flourish 2 and 3 (x 38 to 40), different again in flourish 4.

### 6. Light, form and material (7.0)

- Top key is consistent: H5 on the dome, shoulders, lute top, neck and knee; shadows under the
  moustache (H2, row 53), under the lute (W1, rows 66 to 67) and at the hem (L1, rows 72 to 73).
- Skin, hair, scarf, trousers and boots each have three tones plus a highlight. The coat does not:
  L2 everywhere, L1 only as edge and fold lines, so it has no lit upper plane against a shaded lower
  one.
- Wood and skin are not distinguishable: same steps, same rim. Rubric 10 asks for materials that
  are clearly different; here the lute is "a big hand-coloured egg".
- Rim is complete on head, shoulders, lute and knee. The back of the coat below the shoulder
  (x 36, rows 56 to 72) is L1 against Ink, which in the scene sits at 1.2:1 against the W1 wall, so
  the back edge dissolves.

### 7. Value hierarchy in context (7.5)

- Against the actual tavern wall and rug behind him (W1, F1, H1): H5 rim 8.6:1, W4 skin 3.9:1, L2
  coat 2.5:1. He reads well and does not merge.
- He sits level with the player rather than under him: mean luminance 0.134 against the Newcomer's
  0.124, and his brightest pixel (N8) beats the Newcomer's (W6). As the one green mass in the lower
  half of the tavern he draws the eye about as strongly as the player standing next to him. Fine for
  an interactable patron; it would be better a notch quieter (fix 3 does this for free).

### 8. Style and set consistency (8.0)

- Matches the Newcomer in outline weight, 2 px minimum clusters, head scale and flat-colour
  rendering. Patron rules met: H5 rim, no emissive eyes, prop held close.
- He shares the Newcomer's exact lower-body colours (N4 and N5 trousers, W1 to W3 boots). Not a
  rule break, but a deeper trouser tone would help when they stand side by side.

### 9. Animation (7.5)

- Counts and timings match 5.5 exactly: idle-play 8 at 150 ms (patron idle 8 to 12 at 150 to 180),
  nod 4 at 120 ms (the patron *talk* row, a good mute substitute), flourish 8 frames (signature
  gesture 6 to 10). Pause (120, 300, 300, 160) has no bible row.
- Idle-play is two strums per 1200 ms loop with layered secondary motion: hand wind-up on frames 1
  and 5, downstroke on 2 and 6, follow-through on 3 and 7; head dips 1 px on the downbeat; the
  fretting hand shifts up the neck (55 to 56, 54 to 55 moving to 56 to 57, 53 to 54); the toe taps
  (x 60 to 63, rows 73 to 79); the whole upper body sways 1 px between halves. The loop closes
  cleanly (7 to 0 is 181 px, the same as 3 to 4).
- **The strum itself is the weak read.** On the downstroke (idle 2) the hand moves to (46 to 47,
  62 to 64) onto the W5 lute face and disappears; the sleeve that now covers the lute's left lobe
  (x 43 to 45, rows 61 to 63) is the same L2 as the coat, so the lute appears to shrink by about
  8 px instead of an arm crossing it.
- Nod and flourish both end exactly on idle frame 0 (0 px difference), as asked. Their first frame
  is 82 px from idle 1 and up to 224 px from idle 6, so trigger them on the idle 1 to 2 boundary in
  code to avoid a small pop.
- Flourish acting is good (lift, sweep, 240 ms open-palm hold, hand to heart, 360 ms bow, settle),
  but frame 3's palm and the frame 4 and 5 hatching undercut its key poses, and the patch boils.
- Pause loops a hand lift and a head dip every 880 ms, which reads as still playing, not resting.

### 10. Originality and world fit (8.0)

- Clearly a Hollow Flagon regular: patched long coat, white moustache hiding a mouth that never
  opens, scarf at the throat, a modest bow after the flourish. Nothing resembles a published
  character.
- The scarf is the story detail (the lost voice) but it reads at 1x as an orange collar across the
  shoulders (x 38 to 55, rows 51 to 55), and its rim merges with the H5 patron rim. A short hanging
  tail would land the beat and give follow-through.

## What to keep

- Technical setup, timings and the exact return to idle frame 0.
- The idle's sway, head bob, chord change and toe tap: this is the right amount of life for a
  background patron.
- The flourish beat structure and the hand-to-heart bow.
- Face: bald dome with H5 rim, grey tuft, N7 brow, moustache covering the mouth.

## Ranked fix list (hand-editable)

**1. Make him stooped and lose the armchair (criterion 2; also 6).** All 24 frames.
- Upper-back hump: move the back Ink outline from x 35 to x 34 on rows 53 to 60, and to x 33 on
  rows 55 to 58. Fill the new columns with L2, keep the H5 rim only along the top of the curve
  (rows 51 to 55), and keep the L1 inner line one pixel inside the new edge.
- Taper the lower back: move the outline from x 35 to x 36 on rows 66 to 72 so the back is a curve
  that is widest at rows 55 to 58.
- Optional but strongest: drop the head block 1 px and move it 1 px right in the base pose, so the
  head top sits about 5 px above the hump instead of 8. The nod already proves the lower head
  position works (nod 1 head top at row 44).
- Hem: replace the straight Ink hem at row 74 (x 39 to 46) with a ragged drape that hangs lower at
  the back (coat to row 75 at x 36 to 39) and lifts towards the front (row 72 at x 44 to 46). Show
  the stool seat edge under the lifted part (W3 top row, W2 under, x 40 to 47, rows 73 to 74) and
  a second stool leg at x 44 to 45, rows 75 to 79 (W3 and W2, Ink outline).
- Optional proportion fix: lower the knee 3 px (H5 knee rim from row 60 to row 63, shorten the
  shin column to match) so floor to knee is about 17 px.

**2. Separate the hands from the lute, so the strum reads (criteria 1, 6, 9).** All frames.
- Remap the lute body only (x 43 to 55, rows 57 to 67): W5 to W4, W4 to W3, W3 to W2. Leave W1,
  the H5 rim, the N2 sound hole and the N6 strings. Keep 2 or 3 W5 pixels as a specular at
  (48 to 50, 58). Wood is then a step darker than skin.
- Hands keep W5 with an H5 top; change their underside from W1 to W3 ((43 to 44, 59) in idle 0,
  (43 to 44, 58) in idle 1) so they read as rounded skin, not a stripe.
- On the downstroke frames (idle 2, 3, 6, 7; nod 1 and 2; pause 2; flourish 1, 4 and 5) give the
  strumming forearm a 1 px H5 top edge from the elbow at about (41,58) to the wrist at (45,61), and
  an L1 underside one pixel below it. The sleeve then reads as an arm in front of the lute rather
  than the lute losing its left lobe.

**3. Give the coat form (criteria 1, 6, 7).** All frames.
- Make the lower third of the coat L1 fill instead of L2 (x 37 to 46, rows 66 to 72, leaving the
  patch at x 42 to 44, rows 67 to 69 untouched) and put N3 Umbra in the deepest pockets: under the
  lute (x 41 to 47, rows 69 to 72) and along the hem row. Coat becomes L2 lit / L1 shade / N3 deep
  plus the H5 rim, with no L3 needed.
- Add 3 or 4 px of H5 rim down the back edge where the hump catches the key light (x 34, rows 53
  to 56 after fix 1). This also quiets the coat against the player.

**4. Clean the flourish key poses (criteria 4, 5, 9).**
- Frame 3 palm (x 58 to 65, rows 53 to 57): replace the Ink finger gaps at (58,54), (60,54),
  (62,54), (61,53), (63,53) with W3 or transparency; draw a 2 px thumb at (59 to 60, 53) and two
  2 px finger clusters at (61 to 62, 54) and (63 to 64, 54) in W5 with H5 tops; make row 55,
  x 59 to 63 solid W5 with one 2 px H5 at (62 to 63, 55).
- Frames 4 and 5: remove the middle one of the parallel L1 diagonals across the chest (x 39 to 48,
  rows 54 to 61) and draw the arm as one sleeve: L2 with an H5 top edge and a single L1 underside,
  from the shoulder at (41,55) to the hand at (46 to 48, 52 to 54). Put W3 under the hand at row 54
  so it separates from the H3 and H4 scarf.
- Frames 2, 3 and 4: lock the coat patch to the idle shape (x 38 to 39, rows 59 to 61, with (39,60)
  H2); do not let it grow to 3 x 3.

**5. Let the scarf tell the story (criteria 9, 10).** All frames.
- Add a hanging tail: 2 px wide, H4 with an H3 shaded side and H2 underside, from (46 to 47, 55)
  down to row 60, over the coat. Swing it 1 px left on idle 4 to 7 (one frame behind the sway) and
  lift it 1 px on flourish 2 to 3. Raise the scarf 1 px at the jaw (H4 at (46 to 47, 52)) so it is
  visibly wound round the throat rather than lying on the shoulders.

**6. Make pause a rest (criterion 9).** In `sprite.json`, change pause `frame_ms` to
`[120, 300, 900, 160]` so the hand-on-lute, head-down pose holds, or set `loop` to false and hold
frame 2. As it stands the 880 ms loop dips the head again and again.

**7. Move the sound hole off the edge (criteria 2, 6).** The N2 hole at (51 to 52, 59 to 60) sits
2 px from the lute's top-right rim, which, with the neck above it, gives the lute body a faint
bird-head read. Move it to (49 to 50, 61 to 62) and re-run the N6 string line through it from the
bridge at (46 to 47, 65) to the neck at (54,57).

**8. Interior line materials (criterion 4).** Replace the Ink at (54,75) with W1. Replace the W1
seam between the trouser legs (x 54, rows 61 to 74) with N3 Umbra.

**9. Optional polish.** Swap the two N8 pixels on the moustache (52 to 53, 50) for N7 so the player
keeps the brightest highlight in the room; consider an N3 trouser shadow so Tobin's legs are not a
copy of the Newcomer's.

## Expected outcome

Fixes 1 to 3 should lift silhouette to about 7.5, light and form to about 8 and palette to 8,
which takes the mean to about 8.0. Fix 4 should lift outline, cleanliness and animation to 8,
which puts the asset comfortably over the bar. None of the fixes change frame counts, timings
(apart from pause), canvas or anchor.

## Method

- Palette IDs mapped per pixel for every frame; frame-to-frame pixel diffs for all four strips
  (idle steps 27, 143, 98, 178, 25, 142, 98, 181 px); nod 3 and flourish 7 equal idle 0 (0 px).
- Black silhouette at 1x and at 50% box-downscale, all 24 frames.
- WCAG relative-luminance contrast of sprite colours against the colours directly behind Tobin in
  `scene_1x.png` (W1 `#3A1F1A`, F1 `#4A1420`, H1 `#2A140F`).
- Side-by-side with `char_newcomer_idle_strip06.png` frame 0 for scale and style.
