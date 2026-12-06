# Critic verdicts: characters, round 2 (Act 1 set)

Critic: art-director, acting as independent critic. Scored fresh against `design/art/art-bible.md`
Appendix A, sections 1, 3, 4.1 to 4.6, 5 and 8.2. Did not read the maker manifest, maker notes or
the round-1 critic file.

**Looked at:** each `sprite.json`; `lineup_act1_4x.png`, `lineup_act1_on_bg_3x.png`,
`newcomer/contact_all.png`, `newcomer_idle/preview_4x.png`, `newcomer_run/preview_4x.png`,
`ingame_round2/act1_enemy_arena_frame89.png`, `autoplay-2026-12-06/contact.png`,
`check_characters_round2.md`. I also made my own nearest-neighbour close-ups of key frames (idle,
move, windup, attack, hurt, death) for every entity. I measured standing height, baseline and
colour share per frame with a read-only script. Those scratch images are in `/tmp` and are not
evidence.

**Automated check (palette and alpha condition):** 0 off-palette pixels and 0 semi-alpha pixels in
every strip, so the condition is met for all seven. The "lone px" column overstates noise. On the
Newcomer and the Grunt, where I marked them, most are legal single-pixel steps in the Ink outline
and hair highlights, not orphans. I scored pixel cleanliness by eye.

**Ship rule:** overall (mean of 10, all animated) of 8.0 or better, no criterion below 6, and the
palette check passed.

## Score table

| # | Criterion | Newcomer | Cellar Grunt | Cellar Archer | Mould Caster | Rat Swarm | Barrel Brute | Cellar Warden |
|:-|:-|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| 1 | Palette discipline | 8 | 7 | 7 | 8 | 7 | 8 | 7 |
| 2 | Silhouette and readability | 8 | 8 | 7 | 8 | 8 | 9 | 8 |
| 3 | Scale, grid, technical fit | 9 | 9 | 6 | 8 | 8 | 8 | 7 |
| 4 | Outline and line quality | 8 | 7 | 6 | 7 | 7 | 7 | 6 |
| 5 | Pixel cleanliness | 8 | 7 | 6 | 7 | 7 | 8 | 6 |
| 6 | Light, form and material | 7 | 6 | 6 | 6 | 6 | 6 | 6 |
| 7 | Value hierarchy in context | 8 | 7 | 6 | 6 | 7 | 8 | 6 |
| 8 | Style and set consistency | 8 | 7 | 6 | 7 | 7 | 7 | 6 |
| 9 | Animation | 8 | 8 | 6 | 7 | 7 | 7 | 7 |
| 10 | Originality and world fit | 8 | 7 | 7 | 8 | 6 | 8 | 8 |
| | **Overall** | **8.0** | **7.3** | **6.3** | **7.2** | **7.0** | **7.6** | **6.7** |
| | **Verdict** | **PASS** | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |

No criterion is below 6 for any entity, so every FAIL comes from the overall score.

## Newcomer: 8.0, PASS (at the line)

- **Strengths.** Height is exactly 48 px, with the correct 128 x 80 canvas and bottom-centre
  anchor. Every timing in 5.5 is matched; jump, fall and land are split across three strips and
  together give the 8-frame jump. The V silhouette and the trailing Honey scarf read in run, roll
  and every attack. Smears are clear on Attack 1, Attack 2 and Heavy, and the Heavy sword flashes
  Candle on frame 3. Hurt frame 1 is a Candle flash. Master palette only, Straw rim.
- **Notes, not blockers.**
  - The Straw rim is only on the top of the hair. Section 4.6 asks for it on the shoulders and
    outer arm too.
  - The tunic has almost no Damp C4 lights (5.2).
  - In idle, the skin and the scarf share Honey values, so the scarf and the rear arm merge into
    one blob.
  - The Dusk N4 trousers equal the background value cap, so the legs sink against mid layers.
  - Heavy frame 3 is a muddled pose with the head hidden behind the raised arm.
  - Fixing the rim would lift this clear of the line.

## Cellar Grunt: 7.3, FAIL

What works: exact 40 px height. The pear body and club on the shoulder survive the silhouette
test. The tell is good: 560 ms, a Candle flash, then an F3 glint on the raised club. The attack
has its smear.

Fixes:
1. **Shade the body for form, not camouflage.** The Lichen and Mould skin is mottled with M3, M4
   and M5 patches spread across the whole body. Re-shade it as one top-lit volume: light on the
   top of the back and head, M3 on the underside of the belly and arms, and one highlight cluster.
   Add a full Bone N7 rim along the head, hump and the top of the club (4.6.3).
2. **Make the club the oversized feature (Section 3).** The club is about head-sized. Enlarge it
   to roughly 1.5 times the head, and give the wood a clean 3-tone W ramp with its own selective
   interior line.
3. **Hold the Candle flash for 2 frames.** Section 4.3 asks for 2 frames, but only windup frame 1
   is flashed. Flash frames 1 and 2, or confirm with the programmer that the second flash frame
   is runtime modulation.

## Cellar Archer: 6.3, FAIL

What works: the dominant trait from Section 3 (thin vertical body, tall bow) is present. The
masked grey face with a red eye is a good hook. Timings are within baseline.

Fixes:
1. **Fix the height and mass.** The figure is 40 px against a 44 px spec, and about 40% of its
   pixels are Ink. Redraw at 44 px with readable cloth and leather masses: a hood or shoulder
   cape and a quiver. At 1x it should read as a figure, not a stick. Lean it forward and hunch it
   like the other enemies (Section 3).
2. **Lock the bow's shape across frames.** The bow limbs change length and curve frame to frame,
   and the lower limb ends in a spoon-shaped blob in attack frames 2 to 4. Draw the bow as one
   consistent curve with clean 1-2-3 steps that bends only on the draw. Show a nocked arrow with
   an F3 tip during the tell.
3. **Tie it to Act 1 and lift its value.** The body is flat dark brown with no Mould accent and a
   faint rim, so it is the weakest read in the lineup and on the background. Add a full Bone N7
   rim and a light Cellar Mould stain on the cloak, and shade the leather with 3 tones plus a
   highlight from the top.

## Mould Caster: 7.2, FAIL

What works: the hooded triangle with spore sacs is distinctive. The projectile is exactly to 4.3
(a Lichen core with an F3 rim and a round, spiky-edged read). The tell, with arms raised and a
glint, is clear.

Fixes:
1. **Rim and value on the robe.** The robe is M1 and M2 with almost no rim (Bone N7 is 0.9% of
   pixels), so the lower two-thirds sink into the dark background, and only the sacs pop. Add
   the Bone N7 rim along the hood and shoulders, and raise the lit side of the robe to M3 and M4
   with clean fold shapes.
2. **Shrink the eye to 1 to 2 px.** The red eye is a 3 x 5 px block (5.3 allows 1 to 2 px of
   emissive). Make it a sharp 2 px glint under the hood shadow, which will also read as more
   menacing.
3. **Clean up the robe shading and the hit read.** Replace the blotchy M1 and M2 patches with 3
   ordered tones and no pillow shading. Make the hurt pose a visible knock-back (at least 2 px of
   lean); it currently barely changes.

## Rat Swarm: 7.0, FAIL

What works: low horizontal blobs in a pack, exactly the trait in Section 3. Each rat is about
10 px tall, and the canvas is within the small-foe range. Rearing up in the tell reads well, and
the tails give nice secondary shapes.

Fixes:
1. **Separate the rats.** The overlapping bodies merge into one brown lump with no separating
   line. Use the darkest local tone (W1) as a selective interior outline where one rat crosses
   another, and stagger their values so the front rat is lightest.
2. **Use F3 for eyes only.** Red marks sit mid-flank on the rear rats and read as wounds. Keep
   F3 to one 1 to 2 px eye per visible head, and add the Bone N7 rim along the backs (it is 1.2%
   of pixels now).
3. **Give it a world detail and a better death.** Add one Act 1 tie, such as mould-matted fur in
   M3 and M4 or a cork or rag in a mouth. Make the death scatter or flip the rats instead of the
   pile simply flattening.

## Barrel Brute: 7.6, FAIL (closest enemy to passing)

What works: the walking barrel torso is the best silhouette in the set. Height is exactly 72 px.
The Gold F5 elite rim reads in game (autoplay contact). The overhead tell has a clear red diamond
glint.

Fixes:
1. **Add form to the skin.** The green arms and head are flat 2-tone shapes with no top-light
   gradient and no rim on the outer arm. Use 3 tones plus a highlight per material (4.6.2):
   M5 lit tops, M4 mid, M3 undersides. Run the Gold rim down the outer arm as well as across the
   top.
2. **Add a smear frame to the slam (5.4).** No attack frame shows a smear arc or ground-impact
   streak. Add one smear frame on the downswing, with a dust burst at contact.
3. **Steady the volumes.** The idle swells from 72 to 76 px, which reads as boiling, not
   breathing; hold it within 2 px. Separate the near arm from the barrel with a selective dark
   line so the arm does not melt into the staves.

## Cellar Warden: 6.7, FAIL

What works: a strong concept for the world. It is a hunched jailer with a pale mask, red eyes, a
padlock at the belt (a keyhole, not text) and a key-ring flail. Its idle height of 144 px is on
spec. The 620 ms tell with a glint clears the boss rule of 500 ms or more.

Fixes:
1. **Re-render it as hand-placed pixels, not posterised blobs.**
   - The cloak and coat are irregular flat patches with jagged edges and wandering moss spots.
     They read as a downscaled painting and do not match the hand of the smaller sprites.
   - Rebuild the large forms with clean stepped edges and 3 tones plus a highlight per material
     (cloak, leather, mask, iron).
   - Use selective interior lines, and place moss only where it is lit and deliberate.
2. **Lift it off the background.** The cloak is Dusk N4 and Umbra N3, the same values as the
   Act 1 stone, so the body sinks into the arena wall. Darken the cloak toward N2 and N3 with
   lighter lit planes, or shift it toward the W or M ramp. Add the boss rim from 4.6.3: the act
   colour, 2 px thick, on the head and shoulders. There is only a broken 1 px line now.
3. **Fix the volume drift.** Move frames stand 161 to 164 px tall against 143 to 152 px in idle,
   so the boss grows about 12% when it walks. Match the move cycle to the idle's posture and
   height, and check that the key ring keeps a constant size across idle, move and attack.

## Set-level observations

- Only the Newcomer and the Brute reach the bible's light and rim standard in places. Rim lights
  (4.6.3) are the most common shortfall across the enemies, and fixing them lifts criteria 6 and
  7 together.
- The Newcomer, Grunt and Brute look like one hand. The Archer (thinner and lower detail) and the
  Warden (posterised) drift from it.
