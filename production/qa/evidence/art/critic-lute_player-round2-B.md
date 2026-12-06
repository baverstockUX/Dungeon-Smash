# Critic B, round 2: Old Tobin, the lute player (patron_lute-player)

**Verdict: 6.8 / 10. Does not ship (bar 8.0).** No criterion is below 6, and the automated palette check passes
(0 off-palette, binary alpha), so this goes back to clean-up, not a redraw from scratch.

Judged independently: I read Appendix A and art bible sections 1 to 5 and 8.2 to 8.4, the four strips,
`sprite.json`, the evidence renders (scene_1x, scene_scale_4x, preview_4x, the `*_on_tavern_3x` sheets,
contact_all), the automated `palette_check.md` and the concept `raw.jpg`. I did not read any other
critic's file. I also made my own 12x frame zooms, frame diffs, silhouette tests at 1x and 50%, and
contrast measurements against the scene background with PIL.

All coordinates are **cell pixels (x, y)** inside the 96 x 80 cell, origin top left, frames counted from 0.
Palette IDs are from section 4.1 and the H ramp (4.2).

## 1. As a player sees it

In the 640 x 360 scene, Old Tobin reads straight away as **a friendly old man sitting by the hearth**:
white moustache, green coat, orange scarf, a gentle head bob and a tapping toe. He belongs in the room,
and the animation feels alive and cosy, as it should.

What a player does **not** get at 1x is *the bard*. The lute body sits entirely inside the coat mass
in Oak W3, the same brown as the coat patches, the stool and his hands. The neck and his fretting
arm merge into one 2 to 3 px tan diagonal that ends in a Bone blob, so at 1x he looks as though he
is **holding out a stick or pointing** at the Newcomer. The grey trousers (Dusk N4, 1.5:1 against the
wall behind) read as **the back of a chair**, not a leg. The bible's dominant trait for Tobin,
"stooped, with a stringed instrument", is half there: the instrument only shows once you notice the
strum, and the stoop has not survived (the back line at x 35 to 37 is vertical).

## 2. Scores

| # | Criterion | Score | One-line reason |
|:-|:-|:-:|:-|
| 1 | Palette discipline | 7.0 | On palette, one accent ramp, H5 patron rim correct; but the W ramp carries skin, lute, hands, stool, boots and patches, so the hand and instrument cannot separate, and the trousers sit on the background cap value N4 |
| 2 | Silhouette and readability | 6.0 | Seated figure identifiable at 1x and 50%, but the instrument is invisible in silhouette (only 5 px of neck protrudes) and the stoop is missing |
| 3 | Scale, grid and technical fit | 7.0 | Canvas, anchor [48,79], bottom row 79, binary alpha and 38 px seated height all good; the pause strip is misnamed (`strip02` holds 4 frames, breaks 8.4) |
| 4 | Outline and line quality | 6.5 | Clean Ink exterior and consistent head curve; 32 interior Ink pixels in idle frame 0 break the selective-outline rule in 8.2; neck and arm diagonal steps unevenly (2, 3, 2, 2, 3) |
| 5 | Pixel cleanliness | 6.5 | No orphans, clusters 2 px or larger; but the fretting-hand or pegbox blob and the flourish hand-to-throat are ambiguous smudges, and the patches are 3-row stripe bands |
| 6 | Light, form and material | 6.5 | Top key and H5 rim on pate, shoulders and knee are right; but wood and skin share tones, the lute has no lit top plane or strings, and the shins are flat N4 slabs |
| 7 | Value hierarchy in context | 7.0 | The H5 rim reaches 9:1 against the wall, so 4.5 is met; but the coat (2.7:1), lute (2.4:1) and trousers (1.5:1) melt into the wall and carpet, and the eye goes to scarf and beard, not the instrument |
| 8 | Style and set consistency | 7.0 | Same outline weight, rim and palette as the Newcomer beside him; but the figure is boxy where tavern and patron shape language asks for rounds and a prop held near the body, and it drifts from the concept (upright lute, hunch) |
| 9 | Animation | 7.0 | Exact counts and timings (idle 8 x 150, nod 4 x 120 standing in for talk, flourish 8), clean loops, nod and flourish return to idle frame 0 exactly, lovely toe tap; but the strum is a low-contrast 3 to 4 px flicker at 1x and the flourish's big moments are too small to read |
| 10 | Originality and world fit | 7.5 | A mute bard whose flourish ends with his hand at his throat is a real story beat, and the patched coat and wound scarf fit the brief; the beat is just not legible yet |
| | **Overall (mean of 10)** | **6.8** | |

## 3. Evidence behind the scores

### Animation checks (measured)

- **Idle-play loop (8 x 150 ms = 1200 ms).** These are two 4-frame strums. Frames 0 and 1: hand up
  at the neck joint, sound hole N2 visible at (47..48, 61..62). Frame 2: downstroke, hand W5/W4 over
  the hole, with the whole upper body dropping 1 px and leaning 1 px forward. Frame 3: follow-through,
  head back up. Frames 4 to 7 repeat this with the head 1 px further right (I checked: the frame 4
  head is frame 0's head shifted exactly +1 x), which gives a slow sway across the bar. The toe taps
  on the beat with the heel planted: up on frames 0, 1, 4 and 5 (toe rows 73 to 77, x 58 to 61) and
  down on 2, 3, 6 and 7. The stool, far leg and heel never change. **No boiling.** The loop 7 to 0
  is clean (63 px change: hand plus toe).
- **Strum readability.** Each strum changes only about 18 px in the lute band (rows 59 to 66), and
  the moving hand is W4/W5 over a W3 body: about one value step. At 4x it reads as strumming. At 1x it
  reads as a shimmer on his lap.
- **Fretting hand** never moves in any animation. That is acceptable for an idle, but no chord
  change means the left end of the instrument is dead.
- **Nod (4 x 120 ms).** Frame 0 is a 1 px rise (anticipation, top row 41), frames 1 and 2 are a 2 px
  drop with the eye closed, and frame 3 is **identical to idle frame 0** (0 px diff). It matches the
  patron "talk 4 at 120" row, and swapping a nod in for speech suits a voiceless character well.
- **Flourish (120, 80, 80, 240, 160, 360, 140, 120 = 1300 ms).** Frame 0 is the same anticipation as
  the nod, frame 1 the downstroke, frame 3 the fling (hand out to (54..56, 59..60), held 240 ms),
  frames 4 and 5 lute lifted and hand at the throat (42..45, 53..54), with the head bowed and held
  360 ms on frame 5. Frame 6 recovers and frame 7 is **identical to idle frame 0**. The timing is
  musical. The trouble is that the fling only travels 4 px and stays inside the silhouette, and the
  hand at the throat is W5 on H4 scarf, so it reads as a scarf highlight.
- **Pause (120, 300, 300, 160 ms, loop).** The hand lifts off onto the knee and the head dips on
  frame 2. Its frame 0 differs from idle frame 0 by 53 px (the hand jumps), so switching from idle to
  pause pops unless it starts from a matching frame.

### Contrast against the scene (sampled at Tobin's position in scene_1x.png)

The wall behind him is #2A140F / #3A1F1A / #5C3324 and the carpet is #4A1420. Contrast ratios against the median wall:
H5 9.2:1, N7 8.9:1, H4 5.4:1, W4 4.2:1, **L2 coat 2.7:1, W3 lute 2.4:1, N4 trousers 1.5:1**, N1 Ink 1.2:1.
The rim meets 4.5. The masses that carry the instrument and the legs do not.

### Interior Ink (idle frame 0, N1 pixels with no transparent neighbour)

(43,50) nape; (50,51) under the moustache; (49..51,52) chin; (50..52,55) and (50..51,56) between scarf
and arm; (53,61); (49,66..68) and (49,74) coat and leg edge; (53,67..74) leg split; (47,68), (44,70..72)
and (39,74), (45,74) coat and stool; (58,74); (48,75..76). That is 32 in all.

## 4. Ranked fix list (hand-editable)

Fixes 1 to 3 are what move criteria 2, 6 and 7 to 8. On their own they should take the asset to about
7.8 to 8.0. Fixes 4 to 8 provide the margin.

1. **Make the instrument the loudest shape on him (criteria 2, 5, 6, 7, 8).**
   - **Separate the arm from the neck.** The far (fretting) arm should be a sleeve: recolour
     (53..56, 54..56) from W5/W4/W3 to L2 coat with an H5 top rim on row 54 and L1 underneath on row 56.
     Keep the hand as a 2 x 2 W5/W4 grip at (57..58, 53..54). Then run the neck as a **1 px W2 line
     with a W5 top pixel** on through the hand to a W1 pegbox at (60..61, 54..55). Keep the N7 only as
     two peg pixels on top of that pegbox, not as the whole tip, which now reads as a pale hand.
   - **Tilt the neck up** about 30 degrees towards the concept's pose (pegbox ending near (58..59, 48..49),
     level with his chin), so the instrument puts a rising spike into the silhouette that the arm
     cannot be mistaken for. This is one edit on the static neck pixels, copied to all 24 frames.
   - **Push the bowl out of the coat mass.** Add 2 to 3 px of rounded W3/W2 bowl with Ink outline over
     the thigh at (53..55, 60..63), so the lute's curve shows against the grey thigh and in the black
     silhouette.
   - **Give it wood, not skin.** Use a W4 top plane on the bowl's upper curve (row 59) with a 2 px H5
     rim, W3 mid, W2 and W1 underside. Draw **one N6 string line** from the bridge (about (45,63))
     over the sound hole towards the hand. Then **recolour the coat patches** at (38..40, 60..62) and
     (39..41, 68..70) out of the W ramp (H2/H3 to echo the scarf, or L3 over L1), so brown means "lute".
2. **Trousers must stop reading as chair furniture (criteria 1, 6, 7).** Move the shins from N4 base
   to **N5 base, N6 top plane, N4 shadow** (rows 62 to 74, x 50 to 57), and keep the H5 knee rim at
   (56..57, 62..63). This takes them from 1.5:1 to roughly 2.5 to 3:1 against the wall, and keeps them
   above the background cap value. Replace the N1 leg split at (53, 67..74) with W1/N2, and set the near
   shin 1 px forward of the far one so the two legs do not read as parallel table legs.
3. **Restore the stoop (criteria 2, 8).** Round the back into a hump: move the outline at x 37 to 40 up
   from row 53 to row 51 or 52 (Ink at (38,52), (39,51), (40,51)), fill it with L2 and run the H5 rim
   over the curve, and shave the vertical back at (35, 59..62) in by 1 px. Then drop the head 1 px and
   move it 1 px forward in every frame (it is a clean block, so this is a paste offset), so the head
   hangs forward of the shoulders as in the concept.
4. **Make the strum read at 1x (criterion 9).** On the downstroke frames (idle 2 and 6, flourish 1)
   move the hand 1 to 2 px further down (5 to 6 px of travel instead of 3 to 4) and put a 1 px W1 cast
   shadow under it on the bowl. On the up frames, give the hand a 1 px H5 top rim so it lifts off the
   W3 body. When the string line from fix 1 is drawn, break it under the hand on downstroke frames.
5. **Make the flourish beats legible (criteria 9, 10).** On frame 3, fling the hand 2 to 3 px further
   out and up, past the silhouette, to about (58..59, 57..58), with a straight L2 sleeve leading to it.
   On frames 4 and 5, outline the hand at the throat: put an Ink edge on its right side against the
   scarf at (46, 53..54), show the forearm as an L2 diagonal from the elbow at about (44,59) up to the
   hand with an L1 underside, and delete the H5 vertical stripe at (40, 55..56), which reads as a seam.
   The hand at the throat is the best story idea in the asset, so it should be the thing a player
   notices.
6. **Interior Ink to local darks (criterion 4).** Replace the 32 interior N1 pixels listed above with
   the darkest tone of the adjoining material: H2 under the chin and at the scarf joins, L1 at
   coat-to-leg, W1 at coat-to-stool and the leg split, W2 at (53,61). Keep Ink only on the true outer
   contour. Even out the neck diagonal to consistent 2-px steps when you redraw it under fix 1.
7. **Pate and mouth (criteria 6, 10).** The H5 rim plus the W5 band on rows 43 to 45 makes a 3-row light
   cap that reads as ginger hair at 1x. Keep the 1 px H5 rim on row 43, recolour (44..46, 44) and
   (43..44, 45) from W5 to W4, and leave a 2 px W5 shine at (45..46, 45). Change the Ink notch under
   the moustache at (50, 51) to N6 (and its equivalent in nod and flourish frames), so a mute bard's
   mouth reads firmly closed.
8. **Housekeeping (criterion 3).** Rename `patron_lute-player_pause_strip02.png` (and its `.import`)
   to `patron_lute-player_pause_strip04.png` and update `sprite.json`. Either start pause from a frame
   that matches idle frame 3 or 7 or add a 1-frame hand-lift transition, so the 53 px pop on entry
   goes. Note that the `idle` entry in `sprite.json` is an alias of `idle_play`. That is harmless, but
   it should be documented or removed.

## 5. What to keep

The toe tap planted at the heel, the head dip on the downbeat, the slow sway across the bar, the
anticipation rise shared by nod and flourish, both returning exactly to idle frame 0, the held 360 ms
bow, H5 patron rims, the bushy white brow and moustache, and the patched coat. The motion design is
the strongest part of this asset. The drawing of the instrument is what holds it back.
