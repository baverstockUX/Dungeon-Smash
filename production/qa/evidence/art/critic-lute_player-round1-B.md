# Critic B, round 1: Old Tobin, the tavern lute player

Asset: `assets/art/sprites/lute_player/` (idle-play 8 frames, nod 4, pause 2; cell 96 x 80, anchor [48, 79]).
Evidence judged: `scene_1x.png` first, then `preview_4x.png`, the three `*_on_tavern_3x.png` strips and
`scene_scale_4x.png`, plus frame-by-frame crops, diffs, silhouettes and luminance measurements made
from the source strips with PIL. Rubric: art bible Appendix A; references to sections 1 to 5 and 8.

**Verdict: FAIL. Overall 6.2 / 10** (bar 8.0). Two criteria sit below the floor of 6 (silhouette, and
scale and technical fit), so the asset fails the ship rule independently of the mean.

## First read, at 1x, as a player

In `scene_1x.png` I see a small seated old man with a green back, a white beard and a bright orange
chest, next to the Newcomer. I do not see a lute. The bowl of the instrument is the same orange
family as the scarf, the strumming hand and the rim, so the whole front of the figure fuses into one
orange ball; the neck and pegbox are Char and Dark oak against a Char and Dark oak wall and vanish
(measured contrast W1 against the wall behind him 1.0:1, W2 1.4:1). The one thing that should
identify Tobin, "stooped, with a stringed instrument", is the thing that does not survive 1x. He
also reads as nearly as tall as the standing hero and brighter than the hero, which pulls the eye
off the player.

At 4x the drawing is pleasant: a nice profile with a bald pate, heavy white brows and a moustache
hiding a closed mouth, a patched green coat, a foot that taps in time and a head that bobs on the
down-strum. The intent is right; the colour plan and the proportions defeat it.

## Scores

| # | Criterion | Score | Short reason |
|:-|:-|:-:|:-|
| 1 | Palette discipline | 6.0 | On palette, one accent ramp (H). But Gold F5, Spark F6 and Candle N8 all appear together (the d20 trio, Principle 2); Gold F5 is the elite rim colour and here fills the scarf; Straw W6 (player-only rim, 5.3) lights the pate; scarf, lute, hand and rim all sit in one orange band, so ramps are not doing separate material jobs. |
| 2 | Silhouette and readability | 5.5 | Stoop reads. The instrument does not: the bowl sits entirely inside the torso outline and the neck reads as a raised club or ladle in the solid silhouette at 1x and 50%. Dominant trait half present. |
| 3 | Scale, grid and technical fit | 5.5 | Canvas, anchor, strip layout and binary alpha correct, no mixels. But seated height is 43 px (crown on row 37) against a 46 px standing spec, implying a standing figure of about 57 to 60 px; crown to seat is 33 px against the Newcomer's crown to belt of 25 px; the visible thigh (20 px) equals the hero's whole leg. Boots stop on row 78, one row above the anchor row, while the stool reaches row 79. File names use the role, not the character (8.4). |
| 4 | Outline and line quality | 6.5 | Clean Ink outer line, steady curve steps on the head and lap. Interior Ink lines where 8.2 requires the local darkest tone (2 px Ink between the shins); pegbox drawn as a rounded blob; the H5 rim on the scarf's top edge is invisible against the F5 fill beside it. |
| 5 | Pixel cleanliness | 6.5 | No orphans (automated: 0 single-pixel clusters), no banding. Hands are unshaped 3 x 3 blobs with no fingers or outline; coat patches read as dirt stains; the 2 px W3 eye is lost in the W4 face at 1x. |
| 6 | Light, form and material | 6.0 | Top key mostly consistent (pate, shoulder, lap top lit). Coat back is a flat L2 slab (x32 to 41, y57 to 73) with almost no form; scarf and lute share one ramp so cloth and wood are not distinguishable; boots are W1 with no light step; seven materials against the 4-material guide in 5.4. Rim incomplete on the back and absent on the neck and pegbox. |
| 7 | Value hierarchy in context | 6.0 | Pops off the wall (H5 rim 8.7:1). But Tobin's 90th-percentile luminance in the scene is 0.38 against the Newcomer's 0.22, so a patron outshines the player; inside the figure the brightest cluster is the F6 scarf band, so the eye lands on his collar, not his face or his lute. |
| 8 | Style and set consistency | 6.5 | Same outline weight, rim habit and chunk size as the Newcomer and the tavern. Drifts from its own sources: the portrait and the raw concept show a 3/4 view, an ochre striped scarf wound at the throat, a brown wooden lute with a bent-back pegbox and brown trousers; the sprite turns the scarf into a bib, the lute orange and the figure into a larger man than the hero. |
| 9 | Animation | 6.5 | Idle 8 x 150 ms is in spec (5.5: patrons 8 to 12 at 150 to 180). Good rhythm: hand down, head dip and toe down all land on frames 2 and 6, and the loop seam (7 to 0) is the same size as 3 to 4, so it cycles cleanly. But the strum is unreadable at 1x (hand W5 against scarf F5 is 1.1:1), it travels only 3 px, the fretting hand never moves, there is no cloth follow-through, and the sway is a rigid 1 px slide of rows 37 to 58 that shears the back at row 58/59. No 6 to 10 frame signature gesture; nod timing (120, 120, 240, 160 = 640 ms) is 33% off the talk spec of 4 x 120. |
| 10 | Originality and world fit | 7.0 | Belongs in the Hollow Flagon; the scarf high on the throat and the closed mouth are the right story hooks for a bard who lost his voice. Not yet beyond the generic "old tavern bard": nothing in the motion tells the lost-voice story. No IP resemblance, no text or marks. |
| | **Overall (mean of 10)** | **6.2** | |

## Ranked fix list

Coordinates are cell-local (x 0 to 95 left to right, y 0 to 79 top to bottom), taken from frame 0 of
`idle-play`. Apply each fix to every frame of all three strips, allowing for the existing offsets:
in idle-play frames 3 to 6 rows 37 to 58 sit 1 px to the right, and in frames 2 and 6 the head
(rows 37 to 46) sits 1 px lower; nod and pause move the head by up to 1 px right and 2 px down.

### 1. Separate the lute from the scarf (criteria 1, 2, 6, 7; the biggest single gain)

a. **Recolour the lute bowl to Oak**, as in the raw concept. Bowl pixels rows 55 to 63, x43 to 53:
   H4 `#E07B23` to W4 `#B07444`; H3 `#A84A18` to W3 `#85502F`; H2 `#5E2A12` to W2 `#5C3324`.
   Add a W5 `#D9A066` highlight arc 1 px thick along the bowl's upper-left edge (y56 x46 to 49,
   y57 x44 to 45). Keep the H5 rim on its right edge (x52 to 53, y55 to 58) and the N2 soundhole
   (x48 to 49, y59 to 60). Add a 2 x 1 W1 `#3A1F1A` bridge at x47 to 48, y62.

b. **Shrink the scarf to a wrap at the throat.** Keep scarf only on rows 46 to 49. Remove every
   F6 Spark pixel (y46 x42 to 45; y47 x41 to 43) and every F5 Gold pixel (rows 46 to 52, x38 to 49).
   Repaint the scarf in the Hearthlight ramp only: top row H5 `#FFB54D`, fill H4 `#E07B23`, two
   diagonal H3 stripes 2 px wide (at about x43 to 44 and x47 to 48, rows 47 to 49) echoing the
   portrait's stripes, H3 underside on row 49. That removes the d20 trio and the elite Gold from a
   patron, and drops the brightest cluster on the figure from 0.77 to 0.55 luminance.

c. **Fill the freed chest (rows 50 to 54, x43 to 50) with the open coat front**: L2 `#4F6B2E`
   with an L1 `#25381F` shadow column 2 px wide at x48 to 49 under the chin. The strumming hand and
   the new wooden bowl then sit against dark green: hand W5 against L2 is about 3:1, bowl W4
   against L2 is about 1.8:1 with a hue break, where today both are near 1:1 against orange.

### 2. Make the neck and pegbox read (criteria 2, 7, 10)

a. **Recolour the neck** (the W1 and W2 diagonal from x52, y54 up to x58, y45): core W3
   `#85502F`, a 1 px W5 line along its upper-left (lit) side, W2 on its underside. W5 against the
   wall is about 4:1 instead of 1.0:1.

b. **Redraw the pegbox** (currently a rounded W2 blob at x57 to 61, y43 to 47) as a lute pegbox
   bent sharply back: a W3 block 2 px thick running from the neck top at x58, y44 back to the right
   and down to x61, y47 (about 100 degrees to the neck), Ink outlined, W2 underside, with two Bone
   N7 `#CBBFB8` peg nubs of 1 x 2 px standing on its top edge at x59 and x61, y42 to 43. The bent
   pegbox is the lute's signature shape and is what turns the stick into an instrument.

c. **Flatten the neck to about 35 degrees and lengthen it by 2 to 3 px** so the pegbox ends near
   x63, clear of the head and the lap, breaking the silhouette on the right at head height.

d. Optional: a 1 px N6 `#988C94` string line from the bridge through the soundhole and up the
   neck centre, visible only in the gaps between the hands.

### 3. Fix scale and proportion (criteria 3, 8, 7)

a. **Shorten the trunk by 4 to 5 rows.** After fix 1c the chest band rows 50 to 54 is coat only;
   delete 4 of those rows and drop everything above them (head, scarf, shoulders, fretting hand,
   neck, pegbox) by 4 rows, so the crown moves from row 37 to row 41 or 42. Target seated height
   37 to 38 px and crown to seat about 28 px, below the Newcomer's 25 px crown to belt plus a stoop.

b. **Shorten the thigh by 4 columns.** Delete columns x56 to 59 across the trouser block (rows 62
   to 73) and slide the knee, shin, rim and boot (x60 to 65, rows 62 to 78) 4 px left. Visible
   thigh drops from 20 px to 16 px and the lap stops reading as a grey bench; the lute's bowl then
   becomes the forward-most mass of the upper body.

c. **Plant the boots.** Boot bottoms are Ink on row 78 (x47 to 58) with row 79 empty under them.
   Move the boot block (rows 74 to 78, x46 to 65) down 1 row so the soles sit on row 79, the anchor
   row, level with the stool feet (x33 to 34 and x43 to 44 on row 79).

### 4. Make the strum readable (criterion 9, then 2)

a. **Draw the strumming forearm** as the pause strip already does: in idle-play the green sleeve
   (x38 to 45, y53 to 56) merges into the coat body. Give it an L1 underside on row 57 from x38 to
   x45, a 1 px L1 separation line at x37 from y53 to y56, and an H5 rim on its top edge, ending in a
   cuff at the hand.

b. **Shape the hand** (W5 at x45 to 48, y53 to 55): 2 px W5 knuckle row, W4 underside, Ink on its
   lower and outer edge only; one W4 pixel pair to suggest the thumb.

c. **Double the strum travel**: rest pose hand at y52 to 54 above the soundhole, down-strum (frames
   2 and 6) at y58 to 60 below it, crossing the soundhole. On frames 2 and 6 draw the hand as a
   2 x 5 vertical W5/W4 smear (5.4: one smear per swing) and return to the compact hand on frames 3
   and 7.

d. **Move the fretting hand** (W5 at x53 to 55, y50 to 52): slide it 2 px along the neck towards
   the body on frames 2 to 3 and 6 to 7 (a chord change), so both hands play.

### 5. Add secondary motion and fix the sway shear (criterion 9)

a. **Scarf tail**: hang a 2 px wide H4 tail with an H3 underside from the knot at about x40, y49
   down the back of the shoulder to y56, outside the coat edge. Shift it with the sway one frame
   late (frames 4 to 7 instead of 3 to 6) so it trails.

b. **Coat hem**: on frames 4 and 5 move the two lowest back-hem pixels (x31 to 32, y73 to 74) 1 px
   right to echo the sway.

c. **Shear**: on frames 3 to 6 rows 37 to 58 move right by 1 px but rows 59 to 61 do not, so the
   waist tuck at x32 to 33 vanishes and the back steps. Either also shift rows 59 to 61 by 1 px
   (whole trunk sways from the seat) or shift only rows 37 to 50 (head and shoulders lean, trunk
   stays). The second reads more like an old man rocking.

### 6. Line clean-up (criteria 4, 5)

a. Interior Ink between the shins, x54 to 55 on rows 70 to 77 (2 px wide), and between seat and
   far shin, x47 to 48 on rows 70 to 73: reduce each to 1 px and recolour from N1 Ink to N3 Umbra
   `#2E2536`, the trousers' darkest tone (8.2: interior lines never Ink).

b. Stool: the seat (W4 and W3 at x41 to 45, y70 to 71) reads as a block. Widen it to x39 to 46,
   W4 top row, W2 underside row, and make the front leg 2 px (W3 lit side, W2 shade) splaying 1 px
   outward at y78 to 79.

c. Eye: replace the 2 px W3 eye at x50 to 51, y42 with W1 `#3A1F1A` (Char) so it survives 1x under
   the Bone brow (x50 to 52, y41).

### 7. Coat form, patches and rim (criterion 6)

a. Add two L1 drape folds 2 px wide down the coat back, from y60 to the hem, at about x35 to 36 and
   x39 to 40, each stepping 1 px outward every 4 rows. Keep the L1 band along the hem.

b. Patches (W2/W3 at x34 to 35, y52 to 53 and x37 to 38, y67 to 68) read as stains. Redraw each as
   a 3 x 3 W4 square with a W2 bottom and right edge (lit from the top), like the raw concept.

c. Extend the H5 rim down the hunched back from y50 to y56 (x31 to 32) and along the top edge of
   the neck and pegbox (4.6 rule 3: top and outer edges, top of the held object).

d. Boots: add a W2 top row with one W3 highlight pair on the near toe so the leather has a lit step.

### 8. Palette semantics (criterion 1)

a. Pate highlight W6 Straw (x45 to 47, y39; x44 to 45, y40) to W5 Honey or H6 `#FFE8B0`. Straw is
   the player's rim colour (5.3).

b. Lichen L3 (heal and success semantic, 4.3) on the shoulder (x36 to 40, y48; x37 to 40, y49) and
   cuff (x42 to 44, y53): keep it only on row 48 as the moss highlight, change row 49 and the cuff
   to L2.

### 9. Animation set completeness (criteria 9, 10)

a. **Signature gesture missing** (5.5 asks every patron for one of 6 to 10 frames). Suggested 8
   frames at about 120 ms: a final flourish strum with the hand sweeping out and up (one smear), a
   hold, then the hand rising to touch the scarf at his throat, a small closed-mouth smile and
   shrug, and back to the strings. This is the beat that tells the lost-voice story and would lift
   criterion 10 towards 9.

b. **Nod** is his stand-in for talk: either retime to 4 x 120 ms or record the 240 ms hold as a
   deliberate deviation in the spec. Let the scarf compress by 1 row on the deepest nod frame (frame
   2) so the chin pushes into it instead of overlapping it.

### 10. Naming (criterion 3)

Rename to the character, per 8.4 and its example `patron_mara-vell_idle_strip10.png`:
`patron_old-tobin_idle-play_strip08.png`, `patron_old-tobin_nod_strip04.png`,
`patron_old-tobin_pause_strip02.png`, and update `sprite.json` and the folder to match.

## Expected outcome

Fixes 1 to 4 address the reasons this fails at 1x (instrument invisible, figure oversized, strum
unreadable). With those done I would expect criteria 2, 3 and 7 to reach 7.5 to 8 and the overall
to land around 7.5; fixes 5 to 9 are what take it over 8.0.
