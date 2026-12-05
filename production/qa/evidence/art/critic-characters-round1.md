# Critic Verdicts: Act 1 Characters, Round 1

> **Critic**: independent art critic (art-director agent), not the maker
> **Date**: 2026-12-05
> **Standard**: `design/art/art-bible.md` Appendix A (rubric), Sections 1, 3, 4.1 to 4.6, 5, 8.2
> **Bar**: overall 8.0 or better, no criterion below 6, automated palette check passed
> **Not read**: `assets/art/manifest-characters.md` (maker's self-scores), on instruction

## What was reviewed, and what could not be verified

Reviewed: `lineup_act1_4x.png` and the 4x `contact.png` (plus some `preview_4x.png`) in
`production/qa/evidence/art/<id>_<anim>/` for every animation folder found:

| Entity | Folders found | Frames per strip seen |
|:-|:-|:-|
| newcomer | idle, run, jump, fall, attack_1, attack_2, attack_3, heavy, roll, hurt, death | 4, 6, 2, 2, 4, 4, 4, 4, 4, 2, 4 |
| cellar_grunt | idle, move, windup, attack, hurt, death | 2, 4, 2, 2, 2, 3 |
| cellar_archer | idle, move, windup, attack, hurt, death | 2, 4, 2, 2, 2, 3 |
| mould_caster | idle, move, windup, attack, hurt, death | 2, 4, 2, 2, 2, 3 |
| rat_swarm | idle, move, windup, attack, hurt, death | 2, 4, 2, 2, 2, 3 |
| barrel_brute | idle, move, windup, attack, hurt, death | 2, 4, 2, 2, 2, 3 |
| cellar_warden | idle, move, windup, attack, hurt, death | 2, 3, 2, 2, 2, 3 |

Not found for the Newcomer: air dash (3 frames in 5.5) and the double-jump tuck (4 frames).

Could not verify, and the maker must supply before round 2:
- **Automated check report** (palette, canvas, alpha, naming). The ship rule requires it. I could
  not sample hex values, so criterion 1 is judged by eye; any "looks like" colour note below is
  to be confirmed against the palette check.
- **1x composites over the Act 1 background.** Only 4x previews on a flat Dusk-like fill were
  available; criterion 7 is judged against that fill, not against a real cellar background.
- **Frame timings** (no SpriteFrames data provided). Criterion 9 is judged on frame counts and
  drawing only.
- **Naming and folders.** Sprites live in `assets/art/sprites/`; Section 8.5 puts them in
  `assets/art/characters/newcomer/`, `assets/art/enemies/act1-cellars/` and
  `assets/art/bosses/`, named per 8.4 (for example `enemy_cellar-grunt_tell_strip04.png`). The
  evidence folder names use `windup`/`move`, not the bible's `tell`/`walk`.
- A 1-pixel red mark sits at the bottom centre of every frame. I read it as the contact-sheet
  anchor marker. If it is in the source PNG it is an orphan pixel and must go.

Canvases measured from the previews are all correct: Newcomer 128 x 80, grunt/archer/caster
96 x 80, rat 64 x 32, brute 160 x 112, warden 320 x 224.

## Score table

Criteria: 1 Palette, 2 Silhouette, 3 Scale/technical, 4 Outline, 5 Cleanliness, 6 Light/form,
7 Value in context, 8 Set consistency, 9 Animation, 10 Originality/world fit.
Overall is the mean of all ten (every asset is animated).

| Entity | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | Overall | Verdict |
|:-|-:|-:|-:|-:|-:|-:|-:|-:|-:|-:|-:|:-|
| newcomer | 6 | 8 | 7 | 7 | 6 | 7 | 8 | 6 | 4 | 7 | **6.6** | FAIL (overall; C9 < 6) |
| cellar_grunt | 6 | 6 | 7 | 6 | 4 | 5 | 6 | 6 | 4 | 6 | **5.6** | FAIL (overall; C5, C6, C9 < 6) |
| cellar_archer | 6 | 6 | 7 | 6 | 5 | 5 | 5 | 6 | 5 | 6 | **5.7** | FAIL (overall; C5, C6, C7, C9 < 6) |
| mould_caster | 6 | 6 | 7 | 6 | 5 | 6 | 6 | 6 | 4 | 6 | **5.8** | FAIL (overall; C5, C9 < 6) |
| rat_swarm | 6 | 3 | 6 | 6 | 6 | 5 | 5 | 6 | 4 | 5 | **5.2** | FAIL (overall; C2, C6, C7, C9, C10 < 6) |
| barrel_brute | 7 | 8 | 7 | 7 | 5 | 6 | 7 | 7 | 5 | 7 | **6.6** | FAIL (overall; C5, C9 < 6) |
| cellar_warden | 6 | 7 | 7 | 6 | 3 | 5 | 6 | 6 | 4 | 8 | **5.8** | FAIL (overall; C5, C6, C9 < 6) |

No asset passes. Nothing seen resembles an existing IP; no text, watermark or signature.

---

## Newcomer: 6.6, FAIL

**Strengths.** The amber scarf is the clearest dominant trait in the set and trails correctly in
every sheet (good follow-through). Attack 1 and Attack 2 each have exactly one smear frame and
opposite arcs; Attack 3 reads as a lunge; roll frames 2 and 3 read as a tight ball. Straw rim on
the hair top, Ink outline, warmest figure in the lineup: Principle 3 is met.

**Problems.**
- Frame counts well short of 5.5: idle 4 of 6, run 6 of 8, jump plus fall 4 of 8, Attack 3 4 of
  5, heavy 4 of 8, roll 4 of 6, hurt 2 of 3, death 4 of 10; air dash and double-jump tuck missing.
- Hair colour drifts: near-black in `newcomer_idle`, mid-brown in run, jump, attacks, hurt and
  death. Head size also grows in the attack sheets compared with idle (volume drift above 1 px).
- Hurt frame 1: the face is a blank skin oval with no eye pixels and no brow (AI artefact).
  There is no Candle-flash frame.
- The scarf reads as saturated Gold/Flame orange with red-orange tips, not Honey W5 `#D9A066`.
  Gold F5 is reserved for crit and elite rims (4.3), and the Spark/Gold/Candle trio is reserved
  for d20 moments (Principle 2). Confirm with the palette check.
- Jump frame 2: both hands are raised to the head in a melted cluster; the pose does not read.

**Top 3 fixes.**
1. **Build the missing frames to the 5.5 table.** Idle 6, run 8 (two strides, planted feet),
   jump 8 (rise 2, apex 2, fall 2, land 2), Attack 3 5, heavy 8 with the blade flashing Candle
   on frame 3, roll 6, hurt 3 (frame 1 a full-silhouette Candle flash), death 10 ending kneeling,
   then slumped; add air dash 3 and the double-jump tuck 4. Use the existing keys as key poses and
   draw in-betweens by hand (Appendix B step 4).
2. **Lock the model across every sheet.** Take the idle head and torso as the model and paste
   them into every frame: one hair ramp (Soot/Umbra with a Straw rim, "short cropped dark hair"),
   identical head size (no more than 1 px change). Redraw hurt frame 1's face with two eye
   pixels and a brow line, and redraw jump frame 2's hands as separate 2 px fists.
3. **Recolour the scarf to the Honey ramp.** Use W4 Tan shadow, W5 Honey body, W6 Straw highlight
   and W3 Oak for the deepest folds. Remove any F5 Gold, F6 Spark and red-orange pixels from the
   scarf so it stays out of the crit/d20 vocabulary.

## Cellar Grunt: 5.6, FAIL

**Strengths.** Pear-shaped body with an oversized club: the trait survives the silhouette
test. The windup (club raised behind the head) and the attack smear read.

**Problems.** No head, face or Ember-red eye is legible in any frame; from the side it reads
as a mossy boulder or turtle shell. The body is a camouflage mottle of single-pixel green, brown,
yellow and grey specks: no 2 px clusters, no top-down shading. The tell has 2 frames, no Candle
flash and no clear F3 glint on the club. Idle 2 frames (4 to 6), move 4 (6), attack 2 (3 to 5),
death 3 (6 to 8). Hurt frame 2 is ambiguous about facing.

**Top 3 fixes.**
1. **Replace the mottle with real material ramps.** Skin: 3 Moss/Mould tones plus a highlight
   in large planes, lit from the top (light on head and shoulders, dark under the belly and
   arms). Hide/leather: Oak W2 to W4 in one block. Remove every grey and yellow single pixel;
   minimum cluster 2 px.
2. **Give it a readable head.** A forward-thrust head about 8 px across, low on the shoulders,
   with a 2 px Ember-red F3 eye on the facing side and a Bone N7 rim on the head and shoulder.
   The facing direction must be obvious in every frame, including hurt.
3. **Rebuild the tell and attack to the enemy baseline.** Tell 3 to 4 frames totalling at least
   300 ms: frame 1 a full-silhouette Candle flash, then the club held high with a 2 px F3 glint
   at its head, raised 2 to 4 px further than now. Attack 3 to 5 frames (smear plus 1 to 2
   recovery frames), idle 4 to 6, walk 6, death 6 to 8.

## Cellar Archer: 5.7, FAIL

**Strengths.** Thin vertical body and tall bow: right dominant trait. The draw in windup frame
2 (arrow at the cheek, red eye visible) is the best-read tell among the small enemies.

**Problems.** The bow is drawn in Ink/Soot with no rim, so on the dark background it nearly
vanishes; the dominant trait survives only in a black-silhouette test, not in play. The cloak
is flat olive with white and red single-pixel specks. It shares the same olive hooded cloak as
the Mould Caster, so the two hooded figures are hard to tell apart at 1x in a shared room
(Section 3). Height reads about 40 px, against 44.

**Top 3 fixes.**
1. **Make the bow readable.** Draw the bow limbs in Oak W3 with a W4/W5 top edge and a 1 px Bone
   N7 rim on the outer curve, Ink outline outside. The string can stay 1 px Pewter. Make the
   nocked arrowhead in windup an F3 glint after a 2-frame Candle flash.
2. **Separate it from the caster in colour and shape.** Give the archer a brown leather
   (W2 to W4) jerkin and a short shoulder cape or quiver, not a full olive hood-to-ankle cloak;
   keep the lean, upright vertical. Raise it to 44 px (longer legs).
3. **Clean the cloak and finish the animation set.** Remove the white and red specks; shade the
   cloth in 3 tones plus highlight from the top. Idle 4 to 6, walk 6, tell 3 to 4 (at least
   300 ms), attack 3 to 5 including the release and string recoil, death 6 to 8.

## Mould Caster: 5.8, FAIL

**Strengths.** Hooded triangle with a red eye in the hood shadow; the windup (arms raised with
bony fingers) reads as "casting".

**Problems.** The "glowing spore sacs" do not exist as shapes: there is a yellow-lit smear down
the back of the hood that reads as lit cloth, not sacs. The attack shows the arms forward but
no spore, cast or release shape, so the action does not read in silhouette. Grey blotches on
the robe hem are single-pixel noisy. Same colour family as the archer.

**Top 3 fixes.**
1. **Draw the spore sacs.** 3 or 4 round sacs, 3 to 5 px each, clustered on the shoulders and
   hood, each Ink outlined, filled with Mould M4 to M6 as emissive pixels (4.6 rule 6), with a
   1-pixel highlight. They should pulse brighter in the tell.
2. **Make the cast read.** Tell: Candle flash frame, then the sacs swell 1 to 2 px and brighten
   for at least 300 ms. Attack: the sacs contract and a spore glob leaves the hands (projectile
   with an F3 rim per 4.3, a separate VFX sprite), arms snapping forward 2 to 4 px.
3. **Clean the robe and finish the counts.** Robe in 3 Moss tones plus highlight from the top;
   remove the grey and brown speckle at the hem (or make it 2 px rag shapes). Idle 4 to 6,
   walk 6, tell 3 to 4, attack 3 to 5, death 6 to 8.

## Rat Swarm: 5.2, FAIL

**Strengths.** Correct 10 px height; low horizontal silhouette; Bone-ish top rim.

**Problems.** It is a single rat. The dominant trait is "low horizontal blobs in a pack", and
the asset fails it (criterion 2 below 6). The Ink tail is invisible on the dark background. No
red eye is legible. The grey body is close in value to the background at 1x. Hurt frame 1
(rearing upright) contradicts the low shape language.

**Top 3 fixes.**
1. **Make it a pack.** 4 to 6 rats in one 128 x 48 (maximum) frame, overlapping in 2 to 3 depth
   rows, staggered heights, each rat 10 px; alternate their stride phases so the pack ripples.
   If gameplay wants single rats, that is a design question for the game-designer; the bible
   trait would then need changing by its owner, not by the sprite.
2. **Raise contrast.** Body in Oak/Dark oak (W2 to W3) or Umbra-to-Ash, with a Bone N7 rim along
   the back; a 1 to 2 px F3 eye on every rat; tail in W3 Oak with Ink outline so it reads.
3. **Animate to the baseline and keep it low.** Hurt stays horizontal (squash and slide back
   2 px), tell is a crouch-and-bristle with a Candle flash, attack is a forward lunge of the
   lead rats. Idle 4 to 6, walk 6, tell 3 to 4, attack 3 to 5, death 6 to 8.

## Barrel Brute: 6.6, FAIL

**Strengths.** The best enemy in the set. Walking barrel torso is unmistakable; the Gold F5 rim
correctly marks it as an elite; the windup (barrel heaved overhead with an F3 glint) is the
strongest tell in the set; attack smear is clean.

**Problems.** Skin is mottled with grey stone-like patches that grow between frames: mostly
green in idle, heavily grey in hurt and death (colour boiling). Death frame 3 is a pile of
unreadable clusters. The head is small with a barely visible eye. Tell 2 frames, no Candle
flash; idle 2, walk 4, death 3. About 74 px, against 72.

**Top 3 fixes.**
1. **Fix the skin.** One Moss ramp (L1, L2, L3 or Mould M3 to M5) in 3 tones plus a highlight,
   lit from the top, no grey patches; keep the same pixel map in every frame (copy from idle).
   Pewter belongs only on the barrel hoops.
2. **Extend the tell and the death.** Tell 3 to 4 frames, at least 300 ms: Candle flash, crouch,
   barrel up, hold. Death 6 to 8 frames where the barrel cracks open and the staves fall apart in
   readable 3 to 6 px pieces, not noise. Idle 4 to 6, walk 6, attack 3 to 5.
3. **Strengthen the head.** Enlarge the head by 2 px, push it forward and low, and give it a 2 px
   F3 eye. Trim the figure to 72 px.

## Cellar Warden: 5.8, FAIL

**Strengths.** Best world fit in the set: the key-ring flail, padlock and chain belt tell a
story (the cellars' jailer). Height 145 px is on spec (144); canvas correct; hunched and
forward-leaning. The overhead key-ring windup and the low sweeping smear read well.

**Problems.** The coat, apron and boots are covered in single-pixel speckle (quantisation noise):
criterion 5 is the lowest in the set. The prop is unstable: keys are missing in idle frame 1,
present in idle frame 2, and swap hands between walk frames 1 and 3 and between windup and
attack. In hurt frame 1 the head becomes a flat square box. No 2 px act-colour rim on the head
and shoulders (4.6 rule 3); the light coat swallows any rim. The palette is mostly Bone, Pewter
and Oak, with little Cellar Mould ramp, although boss arenas use the act ramp at its most
saturated. Idle 2 frames, against 8 for bosses; the tell is 2 frames, against a 500 ms minimum
for every special move. Detail density is far above the other enemies, so it looks like a
different hand.

**Top 3 fixes.**
1. **Denoise the whole figure.** Repaint the coat in 3 tones plus highlight (for example Ash N5,
   Pewter N6, Bone N7 with a Candle highlight only on the top plane), the apron in W1 to W3 and
   the boots in W2 to W4, all in clusters of 2 px or more. Mould stains are a few deliberate
   Mould M3 to M5 shapes, not speckle.
2. **Lock the prop and the head.** The key ring stays in one hand (the front hand) in every frame
   of every strip, and the padlock stays at the hip. Redraw hurt frame 1's head from the idle
   model (same mask shape and size, recoiled back 2 to 4 px).
3. **Bring it to the boss baseline.** Idle 8 frames (breathing, key ring swaying); every special
   move with its own tell of at least 500 ms (Candle flash, then the key ring raised and held
   with an F3 glint); a 2 px Mould M5/M6 rim on the head and shoulders; death 6 to 8 frames. Darken
   the coat's average value one step so the rim and the red eyes, not the coat, are the
   brightest points.

---

## Animation readability (all entities)

| Entity | Action reads in silhouette? | Tell readable? |
|:-|:-|:-|
| newcomer | Yes for attacks, roll and run; jump frame 2 and hurt frame 1 do not | n/a (player) |
| cellar_grunt | Club windup yes; hurt facing ambiguous | Partly: pose reads, but 2 frames, no Candle flash, no clear F3 glint |
| cellar_archer | Draw and release yes, but the bow is lost in colour | Best of the small foes; still no Candle flash |
| mould_caster | Windup yes; attack has no cast shape | Weak: nothing glows or swells |
| rat_swarm | Too small and too dark to read at 1x | No: windup is the same as idle |
| barrel_brute | Yes in every frame | Strong (barrel overhead); still needs the flash and 300 ms |
| cellar_warden | Yes, but key-ring popping confuses it | Pose reads; 2 frames cannot carry a 500 ms boss tell |

No enemy shows the Section 4.3 tell sequence (2-frame Candle flash, then F3 glint, held at
least 300 ms). Every enemy strip has the same 2/4/2/2/2/3 counts, which suggests keyframes only,
with no in-betweens.

## Consistency across the set

1. **Rim lights are inconsistent.** Act 1 enemies need a Bone N7 rim (4.6 rule 3): the grunt and
   caster have partial ones, the archer's bow has none, the warden's rim is lost against its own
   coat. Only the brute (Gold, elite) is right.
2. **Detail density varies widely**: rat and archer are sparse, grunt and brute are mottled, and
   the warden is speckled. Pick the brute's barrel staves as the reference for cluster size and
   bring everything to that level.
3. **Archer and caster share a costume and colour.** Two hooded olive figures in one room break the
   "never share a dominant trait" rule in spirit; see the archer fix 2.
4. **Newcomer model drift** (hair colour, head size) between sheets.
5. **Scale is consistent and correct** across the lineup: heights and canvases are on spec, and
   all figures share the same baseline.

## Notes for the bible owner (not asset fixes)

- Section 3 lists no dominant trait for the Cellar Warden; suggest "key ring on a chain" so future
  critics have something to score against.
- Section 4.6 rule 3 says bosses use "the act colour"; Act 1 has no single named rim colour for
  bosses (Bone for grunts, Mould for the ramp). Pin it, for example Mould M6.
