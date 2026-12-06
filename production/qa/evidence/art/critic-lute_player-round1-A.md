# Critic verdict: Old Tobin, lute player (patron), round 1, critic A

Critic: independent senior pixel-art critic (did not make this art). Date: 2026-12-06.
Standard: `design/art/art-bible.md` Appendix A, with sections 4.1 to 4.6 and 5.1 to 5.5.

Evidence looked at: the three shipped strips in `assets/art/sprites/lute_player/` and
`sprite.json`; `preview_4x.png`, `contact_all.png`, `idle_play_on_tavern_3x.png`,
`nod_on_tavern_3x.png`, `scene_1x.png`, `scene_scale_4x.png` and `palette_check.md` in this
folder; my own 10x crops of every frame, a black silhouette pass, per-frame pixel diffs, a
same-colour orphan count and a side-by-side with `char_newcomer_idle_strip06.png` frame 0.
The Tobin portrait (`portrait_tobin/preview_4x.png`) was glanced at for costume agreement only.

All coordinates below are **cell coordinates (x, y) inside the 96 x 80 cell, idle frame 0**
unless another frame is named. Colour IDs are from bible 4.1 and 4.2.

**Automated condition:** 0 off-palette and 0 semi-alpha pixels in all three strips; master 32
plus Hearthlight (H) only; canvas, cell count and anchor [48, 79] correct. The automated
condition passes. The asset fails on score.

## Scores

| # | Criterion | Score |
|:-|:-|-:|
| 1 | Palette discipline | 6 |
| 2 | Silhouette and readability | 6 |
| 3 | Scale, grid and technical fit | 6 |
| 4 | Outline and line quality | 7 |
| 5 | Pixel cleanliness | 6 |
| 6 | Light, form and material | 6 |
| 7 | Value hierarchy in context | 6 |
| 8 | Style and set consistency | 6 |
| 9 | Animation | 6 |
| 10 | Originality and world fit | 7 |
| | **Overall (mean of 10)** | **6.2** |

**Verdict: FAIL** (below 8.0; no criterion below 6, so it returns to clean-up, not redesign).

What already works and must be kept: the clean Ink N1 outline; a correct patron rim group (H5);
a hunched, inward, absorbed pose that suits a man who now only plays; the toe tap on the near
foot (lifted on idle frames 0, 1, 4, 5, planted on 2, 3, 6, 7, so two taps per 1200 ms loop);
the strum hand travelling 3 px from the top of the body to the sound hole; the 1 px dip on
frames 2 and 6 landing with the down-stroke; nod frame 0 matching idle frame 7 within 2 px.
The costume agrees with the portrait (bald crown, grey side hair, white moustache, green
patched coat, gold scarf). Mouth is closed under the moustache as briefed.

## Per-criterion notes

### 1. Palette discipline: 6
- The scarf is painted in **Gold F5** (36 px) and **Spark F6** (7 px at (41..45, 46..47)).
  Both are semantic colours in 4.3 (crit, natural 20, elite rim). On a patron they say "elite"
  or "crit", and F5 sits right against the H5 rim, so at 1x the shoulders read as a pulsing
  elite rim that does not pulse.
- Three warm ramps do overlapping jobs in the upper body: F5/F6 scarf, H2/H3/H4 lute body, W4
  to W6 skin, H5 rim. Hue and value are so close that scarf, lute, hands and crown merge into
  one orange mass from y 38 to y 63.
- **Straw W6**, the Newcomer's rim colour (5.3: "the only Straw rim"), is used as a scalp
  highlight at (45..47, 39) and (44..45, 40), directly inside the H5 rim. At 1x the crown reads
  as a 2 px Straw plus H5 band, which is the player's signature.
- The lute body (a wooden object) uses the H accent ramp while its neck uses W1 to W3. Same
  material, two ramps.

### 2. Silhouette and readability: 6
- In the black silhouette the only instrument cue is a club-shaped knob (the pegbox, 5 px wide
  at (57..61, 43..47)) poking up beside the head. The lute body sits wholly inside the torso
  and thigh mass, so the dominant trait ("a lute-like stringed instrument") depends on colour,
  not shape. At 1x in `scene_1x.png` the neck reads as a wooden spoon or cudgel.
- The coat back is a straight vertical edge 24 px long (x 31 to 33, y 50 to 74) topped by a
  rounded hump with a rim. Together with the floor-length hem it reads as a **green wingback
  armchair**, not as a coat on a seated man (very clear in `scene_scale_4x.png`).
- Below the thigh slab there are four vertical pegs at 1x: two stool legs (x 33..34, x 42..44),
  the far shin (x 49..53) and the near shin (x 56..61). The lower half reads as furniture.

### 3. Scale, grid and technical fit: 6
- Canvas 96 x 80, anchor (48, 79), feet on row 79, binary alpha: all correct.
- **The figure is oversized.** Seated height including the stool is 43 px (top row 37). A
  46 px patron (5.1) sitting on a knee-high stool should stand about 36 to 38 px. Head to seat
  underside here is 32 px against roughly 25 expected, and the thigh is 18 px long
  (x 43 to 61), as long as the Newcomer's whole leg. Standing, this Tobin would be about 54 to
  56 px, taller than the 48 px hero. In `scene_scale_4x.png` his seated crown is only 4 px
  below the standing Newcomer's. Width is 35 px against the hero's 22.
- Naming: the bible names the character Tobin; `patron_lute-player_*` is acceptable but a
  `patron_tobin_*` name would match 5.1 and the portrait folder.

### 4. Outline and line quality: 7
- Ink outline is consistent and closed, with decent curve steps on the crown and lute.
- Double-width Ink gaps between the shins (x 47..48 and x 54..55, y 70..73) and between the
  boots (x 38 and x 54, y 74..78) read as holes, not as overlap lines.
- Jaggy on the shin front: rim is at x 61 for y 65..68, steps in to x 60 at y 69, then back out
  to x 61 at y 70. A notch below the knee that has no anatomical reason.

### 5. Pixel cleanliness: 6
Same-colour single pixels that are not part of a deliberate 1 px rim diagonal:
Pewter (51, 45) at the moustache tip; Honey (43, 40) on the scalp; Moss dark L1 at (41, 49),
(45, 54) and (39, 69); H3 at (47, 51) and (44, 52) inside the scarf; H2 at (44, 61) and
(52, 62) inside the lute; W2/W3 specks at (61, 44) and (61, 45) on the pegbox. The hair at
the back of the head mixes N8, N7 and N6 in a 2 x 3 area (x 41..43, y 41..45): three
colours in six pixels is noise at 1x.

### 6. Light, form and material: 6
- **The brightest pixels in the sprite (Spark F6) are directly under the chin**, at
  (41..45, 46..47). With a top key light (4.6.1) the underside of the jaw and the throat must
  be in shadow. This one cluster contradicts the whole lighting model.
- Rim (H5) runs along the crown, the shoulder top down to (32, 51), the fret hand, the front
  of the lute, the top of the thigh and the front of the shin, then **wraps under the toe**:
  (62, 74), (63, 75), (64, 76) on lifted-toe frames and the sole end at (64, 77) on planted
  frames. That lights the underside of the boot. Meanwhile the coat back (x 31..33,
  y 52..74) has no rim at all, so the rim is front-only and the sprite looks side-lit from
  the right; it will flip wrongly when mirrored.
- Coat: L1/L2/L3 are used in order, but y 54 to 73 is a 10 x 20 flat field of L2 with one L1
  fold line. The patches are 2 x 2 W3/W2 dots at (34..35, 52..53) and (36..37, 67..68); they
  read as dirt, not sewn patches.
- Face: flat Tan W4 with a 2 px Oak W3 eye at (49..50, 42); no shadow under the brow or at the
  cheek, so the face has no top-lit form and the eye nearly vanishes at 1x.
- Trousers N3/N4/N5 are a clean 3-tone set, and the lute body has a proper top-left H4 light
  and lower-left H2 shadow. Those parts are fine.

### 7. Value hierarchy in context: 6
- Against the tavern, the scarf plus lute is the brightest, most saturated mass on the floor
  line and pulls the eye ahead of the Newcomer standing beside him (`scene_scale_4x.png`). A
  patron should sit under the player, with the eye going to face and hands.
- The trousers are Dusk N4 (relative luminance about 0.050) in front of Dark oak W2 wainscot
  (about 0.048): effectively 1:1, held apart only by the outline and the front rim. The lower
  body sinks; the upper body shouts.

### 8. Style and set consistency: 6
Outline weight, rim approach and detail density match the Newcomer well. Proportions do not:
he is roughly 15 to 20% larger than the hero, the thigh is twice the length the set implies,
and the scarf reads as a gold breastplate where the portrait shows a wound, striped scarf.

### 9. Animation: 6
- Idle: 8 frames at 150 ms is inside the patron spec (8 to 12 at 150 to 180). But frames 3 to
  5 are frames 7, 0, 1 with rows 37 to 63 slid 1 px right: a rigid translation, not a lean.
  Head, shoulders and waist move together; nothing drags or overlaps.
- The fret hand never changes, so the left hand is a clamp for the whole loop.
- The toe rim spike flickers on and off with the tap (see criterion 6) and is the most
  visible motion at 1x, ahead of the strum.
- Nod: head-only translate of 1 then 2 px down and 1 px forward (top row 37, 38, 39, 38). No
  tilt, no anticipation lift, and both hands freeze, so the music visually stops for a nod.
  Nod frame 3 is 153 px different from idle frame 0 (closest is idle frame 2), so returning
  to idle at frame 0 pops.
- Pause: two frames at 420 ms toggling. The arm is a straight 20 px tube with no elbow from
  shoulder to an open hand at x 63; it reads as pointing at the player rather than "wait".
- Spec gaps against 5.5: no signature gesture of 6 to 10 frames; no talk set (acceptable for a
  mute character only if the nod is formally recorded as his substitute).

### 10. Originality and world fit: 7
He belongs in the tavern and the costume follows the brief: patched long coat, lute, scarf.
The story detail that matters (the scarf hiding a ruined voice, wound high round the throat)
does not land, because the scarf reads as a flat gold bib below the moustache. Nothing
resembles existing IP; no text or marks.

## Ranked fix list (do in this order)

1. **Rescale to spec (criteria 3, 8, 2).** Target seated height 37 to 38 px (top row 41 or
   42) and width no more than 28 px. Shorten the thigh from 18 px to about 11: move the knee
   and the whole near shin and boot block left 7 px so the shin front sits at x 54, and slide
   the far shin and boot left with it. Thin the thigh from 6 rows (y 63..69) to 4 and raise
   the stool seat to y 67. Take 2 rows out of the torso by making the lute body 7 rows tall
   instead of 9 (drop two of its H3 middle rows). Apply the same edit to all 14 frames.
2. **Rebuild the scarf in Hearthlight and put it in shadow under the chin (1, 6, 7, 10).**
   Replace every F5 with H4 and every F6 with H5, and use H5 only on the top pixel row of each
   wrap. Paint the row directly under the jaw (y 46, x 41..48) in H2 and the row below in H3.
   Add two 1 px H2 diagonal wrap lines, from about (37, 47) to (44, 50) and from (40, 49) to
   (46, 52), to match the striped wraps on the portrait. Raise the top of the scarf 1 row so it
   meets the jaw at (44..49, 45) and add a 2 x 3 knot tail (H3 body, H2 bottom row) hanging at
   (45..46, 51..53). The scarf must read as wound cloth, not a bib.
3. **Lute body to wood, and draw it as a lute (1, 2).** Remap the body H2 to W2, H3 to W3,
   H4 to W4, with a 2 px W5 highlight top-left; keep H5 only as the rim on its upper right
   edge. Put a 1 px W1 line where the scarf meets the lute top (y 54..55, x 44..52). Add a
   2 x 1 W1 bridge under the sound hole at (48..49, 61). Replace the 5 px knob pegbox at
   (57..61, 43..47) with a 2 x 3 W2 block bent back towards Tobin at about 60 degrees off the
   neck, with a 2 px N7 peg row along its top edge, and lengthen the neck 2 px so the pegbox
   clears the head silhouette by at least 3 px.
4. **Fix the rim (6).** Remove H5 from (62, 74), (63, 75), (64, 76) and from the sole end at
   (64, 77) on frames 2, 3, 6, 7; repaint with W2 boot and N1 outline so the rim stops at the
   top of the boot (y 73). Add a 1 px H5 rim along the upper back of the coat, from (32, 52)
   down to about (31, 58), and nothing below the waist. Fix the shin notch: set the rim at
   (61, 69) and outline at (62, 69).
5. **Break the armchair silhouette (2).** Push the coat back out 1 px at y 50..56 (hunch),
   pull it in 1 px at y 60..63 (waist over the stool), and flare the hem out 1 px at y 70..74
   with a 2 px notch at (34..35, 74). Let the stool seat show 2 px behind the coat at
   (30..31, 70) in W4 over W3 with an N1 outline, so the stool exists in silhouette.
6. **Real patches and coat form (6).** Replace the 2 x 2 dots with 3 x 3 patches: W3 body, a
   W4 top row (top light), a W2 bottom row, and one L1 stitch pixel at a corner, at
   (33..35, 52..54) and (35..37, 66..68). Add a second L1 fold from (36, 58) down to
   (38, 70) to break the flat L2 field.
7. **Clean the head (1, 5, 6).** Scalp W6 at (45..47, 39) and (44..45, 40) becomes W5. Make
   the eye a 2 px W1 closed-eye line at (49..50, 42) (absorbed, eyes shut while playing) and
   add a 2 px W3 shadow under the brow at (47..48, 43) and a W3 cheek line at (46..47, 44).
   Reduce the back hair to two tones: N7 body, N6 lower edge; remove the N8 pixels at (42, 41),
   (43, 41), (42, 42) and the Pewter at (51, 45) (make it N7).
8. **Orphan sweep (5).** Merge into the surrounding colour: (43, 40), (41, 49), (45, 54),
   (39, 69), (47, 51), (44, 52), (44, 61), (52, 62), (61, 44), (61, 45). Re-run the
   same-colour single-pixel count; only rim diagonals should remain.
9. **Inner gaps (4).** Close the 2 px Ink columns between the shins (x 47..48 and x 54..55,
   y 70..73) to 1 px N1 plus 1 px N3; do the same between the boots at x 38 and x 54.
10. **Warm and lift the trousers (7, 6).** Per 4.4, tavern shadows use W1, W2, H1, H2: change
    the trouser shadow N3 to H2 or W1 and the thigh top plane rows to N5 for 2 rows, so the
    legs separate from the W2 wainscot by value, not only by the rim.
11. **Idle into a lean, with drag (9).** On the sway frames move the waist 0 px, shoulders
    1 px, and head 1 px one frame later than the shoulders (shoulders move on frame 2, head on
    frame 3; return the same way on frames 6 and 7). Give the new scarf tail a 1 frame lag
    behind the shoulders. Shift the fret hand 1 px along the neck on frames 2 and 6 as a chord
    change.
12. **Nod with tilt and music (9).** Frame 1: head up 1 px (anticipation). Frame 2: moustache
    and nose down 2 px while the crown drops 1 (a forward tilt), chin into the scarf. Frame 3:
    settle. Keep the strum hand and toe tap running by copying them from idle frames 0 to 3,
    and make nod frame 3 equal to idle frame 0 so the return does not pop.
13. **Pause as a gesture, and the missing set (9).** Bend the pause arm: elbow at about
    (45, 55), forearm angled up 2 px, open palm at about (58, 50), and make it 4 frames (lift,
    hold, hold with a 1 px palm tilt, lower) at 120, 300, 300, 160 ms. Add the 5.5 signature
    gesture: an 8-frame flourish at 120 ms in which the strum hand sweeps out to x 66 and back,
    the head lifts 1 px and the scarf tail trails. Record the nod as his talk substitute in the
    sprite notes for art-director sign-off.

If fixes 1 to 5 land cleanly I would expect criteria 1, 2, 3, 6 and 7 to reach 7 to 8, which
puts the asset in reach of the 8.0 bar once the animation work (11 to 13) is done.
