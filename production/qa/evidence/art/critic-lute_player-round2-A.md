# Critic verdict: lute_player ("Old Tobin"), round 2, critic A

**Overall: 6.8 / 10. Does not ship** (bar 8.0; no criterion is below 6, and the palette check passes).

Judged independently. Read: art bible Appendix A and Sections 4 to 5.5; the four strips and
`sprite.json`; `scene_1x.png` (judged first, at 1x), `preview_4x.png`, `scene_scale_4x.png`, the
four `*_on_tavern_3x.png` sheets, `contact_all.png`, `raw.jpg`, and the automated
`palette_check.md`. Compared against `newcomer/char_newcomer_idle_strip06.png` and
`cellar_grunt/enemy_cellar-grunt_idle_strip04.png`. I read no other critic notes.

All coordinates are cell pixels (x, y) inside the 96 x 80 cell, origin top left, measured on
`idle-play` frame 0 unless a frame is named. Head-bob frames shift the head by 1 or 2 px; apply
each head fix at the shifted position. Colour IDs are the bible's.

## First read at 1x (as a player)

In `scene_1x.png` I see a small bald old man in a green coat with an orange collar, seated on
something, **pointing to the right** beside the Newcomer. I did not read "lute player" until
I zoomed to 4x. The lute neck is painted in skin tones and ends in pale N7 pegs, so neck and
pegbox read as a forearm with a pale fingertip. The lute body is mid brown on a mid green coat and
disappears. The stool, boots and trousers sink into the dark wall and the wine rug. The face, with
its white moustache and H5 rim, carries well, and the figure reads as a calm patron rather than a
threat. He is a clear, likeable old man. He is not yet clearly a musician.

## Scores

| # | Criterion | Score | Why |
|:-|:-|:-:|:-|
| 1 | Palette discipline | 6.5 | 0 off-palette, binary alpha, one accent ramp (H), 19 colours. But the W ramp does every warm job (skin, lute neck, lute body, hand, stool, boots, patches), so wood and skin are indistinguishable. Two stray Lichen L3 pixels (the heal semantic colour) at (38,54) and (39,54). Trousers are built on N4 Dusk, the background value cap colour. |
| 2 | Silhouette and readability | 6.0 | The seated figure and stool read as a black silhouette. The dominant trait from the brief, the lute, does not: neck and pegbox read as an arm pointing right, and the round body sits inside the coat silhouette with no edge of its own. The silhouette's x extent is 35 to 62 in all 24 frames, so no action reads from the silhouette alone. |
| 3 | Scale, grid and technical fit | 7.0 | Cell 96 x 80, anchor [48,79] and bottom row 79 all correct. Seated height 37 to 39 px is plausible for a 46 px standing patron. Naming fails: `patron_lute-player_pause_strip02.png` holds 4 frames (384 px wide, 4 in `sprite.json`). |
| 4 | Outline and line quality | 7.0 | Clean 1 px Ink outline, consistent steps on the head and shoulder. The neck's outline joins the hand's outline, so nothing separates instrument from arm. The interior N1 lines at x49 and x53 (y66 to 74) sit beside a W1 column at x54 (y64 to 74), making a doubled dark seam down the trousers. The lute's bottom edge runs into the stool leg with no line between them at (45-48,66-67). |
| 5 | Pixel cleanliness | 7.0 | The tool finds no single-pixel clusters. Deliberateness lapses: the L3 pair at (38-39,54); a 5 px H5 bar across the chest at (42-46,58) that reads as a stripe or belt at 1x; a 2 px W4 nub at (47-48,66) under the lute body; and a 3 px N8 streak at (50-52,49) that is the brightest thing on the figure and pulls focus from the rim. |
| 6 | Light, form and material | 6.0 | The top key is consistent and the head rim is good. The coat has 2 tones (L1, L2) and pillows: L1 lines the left edge (x36-37), the right edge (x44-46, y63-71) and the whole hem row y72. Trousers use 2 tones (N4, N5) and the shins are flat. The lute body is flat W3 with no lit soundboard. Wood and skin are the same ramp at the same values, so the materials are not believable as different things. |
| 7 | Value hierarchy in context | 6.5 | H5 rim against the wall is about 8.5:1, and the face draws the eye first, as it should. Measured against the scene background (W1 #3A1F1A, H1 #2A140F, wine rug #4A1420): trousers N4 are 1.4 to 1.7:1, lute W3 2.3:1, coat L2 2.5 to 2.9:1. The lute against the coat is about 1.2:1, separated by hue only. The second place the eye goes is the pale "fingertip" (N7 pegs at (59-60,54)), not the instrument. |
| 8 | Style and set consistency | 7.5 | Same ink weight, flat cluster shading and detail density as the Newcomer and the Cellar Grunt; it belongs in the set. Drift: 19 colours against 14 in each sibling, and the head is 12 px wide (x42-53) against the Newcomer's 9 to 10. That suits an old man but makes him look slightly chibi beside the hero in `scene_scale_4x.png`. |
| 9 | Animation | 6.5 | Counts and timings match the patron row exactly: idle 8 x 150 ms, nod 4 x 120 ms (as talk), flourish 8 frames (gesture 6 to 10). The toe tap (x46-63, y68-79, 13 to 22 px per frame) is a nice secondary motion. But see the four problems listed under this table. |
| 10 | Originality and world fit | 7.5 | A mute bard whose scarf covers his throat is a story-bearing idea and fits the hearthlit hub, with no IP resemblance. Two things undercut it. An N1 "open mouth" pixel sits under the moustache in 22 of 24 frames, which contradicts "lost his voice, mouth closed". And the scarf sits as a collar at shoulder height (y52-55) instead of "wound high round his throat", so the story detail the brief asked for is half there. |

**Mean of the ten criteria: 67.5 / 10 = 6.75, so 6.8.**

The four problems behind criterion 9:

- **The lute body flickers.** In idle f2, f3, f6 and f7 the strumming hand paints a W5/W4 vertical strip over the sound hole at (47-48,59-62). At 1x the body appears to blink from dark to light every second beat. It reads as boiling, not as a strum.
- **The neck is frozen.** The neck and pegbox (x54-62, y52-56) change by 9 px or fewer across all 24 frames, including the flourish.
- **The flourish has no visible flourish.** Its silhouette never leaves x35-62. At 1x it reads as "head lifts, then bows".
- **The head jumps diagonally.** Idle f2 to f3 and f6 to f7 move the head 1 px in x and y at once. The mismatch after the best shift is 6 px on one beat and 14 px on the other, so the two halves of the loop differ.

## Ranked fix list (hand-editable)

1. **Make the neck wood and give it a fretting hand (all 24 frames).** This is the single biggest
   gain, for criteria 2, 6 and 7.
   - Recolour the neck run (52-58, 53-56) from W5/W4 to W2, with a 1 px W3 top edge.
   - Steepen it towards `raw.jpg`. The pegbox should end about 3 px higher, at (58-60, 49-51), so the neck rises at about 35 degrees instead of lying nearly flat at shoulder height.
   - Draw the pegbox in W1/W2 with two W5 peg dots. Delete the N7 pixels at (59,54), (60,54) and (60,55).
   - Add the fretting hand as a 2 x 2 W4/W5 knuckle cluster on the neck at about (55-56, 52-53).
   - Run a 2 px L1/L2 coat cuff behind the hand at (53-54, 54-55), so a sleeve visibly reaches the neck.
2. **Give the lute body a soundboard.**
   - Recolour the face (43-51, 61-63) from W3 to W4, with a W5 highlight at (44-46, 61).
   - Keep W2/W1 for the underside rows 64 to 65.
   - Keep the N2 sound hole (47-48, 61-62) visible in every frame.
   - Put an N1 line at (45-48, 66) to separate the body from the stool leg, and delete the W4 nub at (47-48, 66).
   - Target: at least 2:1 luminance against coat L2.
3. **Re-time the strum so the body stops blinking (idle f2, f3, f6, f7).** Draw the strumming hand as one 3 x 2 W4/W5 cluster that travels down 2 px across the strings, from y58 to y60, at x48-50. Do not paint the vertical W5/W4 strip over (47-48, 59-62).
4. **Close the mouth.** Replace the N1 pixel between the beard greys with N6:
   - idle: f0, f1 and f7 at (50,51); f2 at (50,52); f3, f4 and f5 at (51,51); f6 at (51,52)
   - pause: f0, f1 and f3 at (50,51); f2 at (50,52)
   - nod: f0 at (50,50); f3 at (50,51)
   - flourish: f0 at (50,50); f1, f4, f6 and f7 at (50,51); f2 at (51,51); f3 at (51,50)

   In flourish f3, also fill the transparent gap at (51,51) with N6 and close the outline below it.
5. **Make the flourish a flourish.**
   - In f3 (240 ms), lift the strumming hand off the strings to about (51-53, 55-57) and raise the pegbox 2 px.
   - In f4, sweep the hand down through the strings with one W5 3 x 1 smear, and let the hand overshoot past the knee to x63-64 so the silhouette changes.
   - Keep f5's 360 ms bow; it is a good beat.
   - At least one frame must break the x35-62 bounding box.
6. **Delete the semantic colour misuse.** Change L3 at (38,54) and (39,54) to H4 in all frames.
7. **Kill the chest stripe.** Cut the H5 bar at (42-46, 58) to a 2 px H4 run at (44-45, 58) with L2 either side. It should read as light on the forearm's top edge, not as a belt.
8. **Lift the trousers off the background.**
   - Re-base the trousers on N5, with N4 shadow under the thigh (row 64) and between the legs.
   - Add an N6 light on the top of the thigh at (53-56, 62-63). Keep the H5 knee rim at (56-57, 62-63).
   - Replace the W1 seam column at x54 (y64-74) with N4, so it is not a second dark line beside the N1 at x53.
   - This takes the trousers from about 1.5:1 to about 2.3:1 against the wall.
9. **Un-pillow the coat.**
   - Keep L1 only on the back (left) edge, under the strumming arm (rows 60 to 61), and in a 1 px hem shadow.
   - Recolour the right-edge L1 at (44-46, 63-71) to L2.
   - Break the solid L1 hem row y72 with 2 to 3 px of L2.
10. **Wind the scarf up and give it a tail.** This is the story detail.
    - Add H4/H3 at (45-47, 51) in front of the throat under the beard, so the scarf visibly wraps the neck in every head position.
    - Hang a 2 px wide tail down the chest at (44-45, 56-60) in H3, with an H2 bottom pixel.
11. **Show the stool seat.** Add a 2-row W3/W2 plank edge at (37-47, 72-73) under the coat hem with N1 below it, so the front leg reads as a stool leg rather than a stalk under the lute.
12. **Fix the naming.** Rename `patron_lute-player_pause_strip02.png` to `patron_lute-player_pause_strip04.png`, with its `.import` file, the `sprite.json` `file` entry and the evidence copy.
13. **Separate the boots.** Put an N1 notch at (55, 75-76) in place of the W1, and offset the far boot 1 px back with W2 tops, so the near boot (W3 top) reads as its own shape.
14. **Smooth the head sway.** Avoid the diagonal 1 px jumps at idle f2 to f3 and f6 to f7: move in one axis per frame. Copy f2's head drawing to f6, plus the x offset, so the two "down" beats match.

## What is working

- The head has real appeal: a bushy N7 brow, a two-pixel eye, a white moustache, an H5 rim on the bald crown and a grey fringe at the back.
- The toe tap is good secondary motion and suits a musician keeping time.
- The bow at the end of the flourish (f5, 360 ms) is a charming beat for a man who cannot speak.
- The palette check is clean, and the anchor and canvas are exact.

Fixes 1 to 5 move criteria 2, 6, 7 and 9 by 1 to 2 points each, and would put this asset in reach of 8.0.
