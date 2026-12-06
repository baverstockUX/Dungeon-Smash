# Critic verdict: characters, round 3 (independent, scored fresh)

Critic: art-director role (independent; did not make this art). Date: 2026-12-06.
Standard: `design/art/art-bible.md` Appendix A, with sections 1, 3, 4.1 to 4.6, 5 and 8.2.
Ship rule applied: overall (mean of the 10 criteria, all assets animated) of 8.0 or better,
no criterion below 6, automated palette check passed.

Evidence looked at: `lineup_act1_4x.png`, `lineup_act1_on_bg_3x.png`, each entity's
`contact_all.png`, Newcomer run and attack 1 `preview_4x.png`, 8x to 10x crops of each idle
frame 0 taken from the shipped strips in `assets/art/sprites/`, every `sprite.json`, and
`check_characters_round3.md`. Manifest, maker notes and earlier critic files were not read.

**Automated condition (from `check_characters_round3.md`):** 0 off-palette pixels and 0
semi-transparent pixels in every strip. Canvases match the cell size times the frame count.
That condition passes for all seven entities. Each verdict below fails on score.

## Summary

| Entity | 1 Pal | 2 Sil | 3 Scale | 4 Line | 5 Clean | 6 Light | 7 Value | 8 Set | 9 Anim | 10 World | Overall | Verdict |
|:-|-:|-:|-:|-:|-:|-:|-:|-:|-:|-:|-:|:-|
| newcomer | 7 | 7 | 8 | 7 | 7 | 6 | 7 | 7 | 7 | 7 | **7.0** | FAIL |
| cellar_grunt | 7 | 7 | 8 | 7 | 6 | 5 | 7 | 6 | 6 | 6 | **6.5** | FAIL (criterion 6 below 6) |
| cellar_archer | 7 | 6 | 7 | 6 | 5 | 5 | 6 | 6 | 6 | 6 | **6.0** | FAIL (5 and 6 below 6) |
| mould_caster | 6 | 7 | 8 | 6 | 6 | 5 | 6 | 6 | 6 | 6 | **6.2** | FAIL (6 below 6) |
| rat_swarm | 6 | 6 | 7 | 6 | 5 | 5 | 6 | 6 | 6 | 5 | **5.8** | FAIL (5, 6 and 10 below 6) |
| barrel_brute | 7 | 6 | 8 | 6 | 6 | 5 | 7 | 6 | 6 | 6 | **6.3** | FAIL (6 below 6) |
| cellar_warden | 6 | 7 | 8 | 5 | 5 | 4 | 7 | 5 | 6 | 6 | **5.9** | FAIL (4, 5, 6 and 8 below 6) |

What passes across the set: the technical gates. Heights match 5.1 (Newcomer idle 47 to 48,
Grunt 40, Archer 45 against a spec of 44, Caster 46 to 47, Brute 72, Warden 144). Canvases,
anchors, naming, binary alpha and the 5.5 frame counts and timings all pass. Every enemy has
the two Candle flash frames and then a hold of at least 300 ms (the Warden holds 620 ms, the
boss minimum is 500). Ink outlines are present, and every figure clears 3:1 against the Act 1
background in the 3x composite.

The set fails on the same thing in every entity: **criterion 6, light, form and material**. The
enemies are flat posterised slabs, often with one ramp shading the whole figure. Their rims
are partial, and materials are not told apart. That one problem also costs points on
criteria 5 and 8. No asset is close to the 8 bar. The Newcomer is closest at 7.0.

## newcomer: 7.0, FAIL

- **1 Palette 7.** Uses only the master palette, as required. The tunic is C2 and C3 with a
  few C5 Frost pixels, but no C4 Damp light, which 5.2 asks for (idle frame 0 has no `#4C7F94`
  at all). The trousers are Dusk N4, the background value cap, so they sink into backdrops.
- **2 Silhouette 7.** The trailing scarf is the dominant trait, and it reads at 1x. In idle the
  scarf tail sticks out at hand height and reads as a second arm. The upward V of the
  shoulders is weak because skin, scarf and rim are one warm block.
- **3 Scale 8.** 48 px tall, 128 x 80 canvas, bottom-centre anchor, binary alpha.
- **4 Line 7.** The outline is clean. The rim on the hair crown is broken into a dotted row.
- **5 Clean 7.** There are a few single-pixel specks at the belt, the hand and the sword grip.
- **6 Light 6.** Skin (Tan, Honey), scarf (Honey) and rim (Straw) all come from the W ramp,
  so the materials merge. The tunic has 2 tones, not 3 tones plus a highlight.
- **7 Value 7.** Pops over Act 1. It is still not the eye's first stop: the Brute's Gold rim
  and the light Mould greens are brighter (Principle 1 wants the player brightest).
- **8 Set 7. 9 Anim 7.** Frame counts and timings are exact, and the scarf follows through
  well. The attack smear frames read and the roll ball is tight. The run figure shrinks to
  42 to 47 px, a 5 px head spread, so the body squashes between strides. **10 World 7.**

Top 3 fixes:
1. Separate the warm materials. Darken skin to W3/W4, keep the scarf on W5 with a W4
   shadow, and keep Straw W6 for the rim only, so the scarf no longer reads as an arm.
2. Give the tunic its full ramp: C2 shadow, C3 mid, C4 light and a C5 top highlight, lit from
   above. Lift the trousers off Dusk N4 to N5 Ash with an N3 shadow, so the legs read against
   the background.
3. Lock the run volume: keep the figure 46 to 48 px and the head bob to 2 px or less. Clean the
   single-pixel specks and the dotted rim on the hair crown.

## cellar_grunt: 6.5, FAIL

- 1 Pal 7: Mould ramp with Oak club, Bone rim and F3 eye, all as the bible asks. 2 Sil 7: the
  pear body and oversized club survive the silhouette test. 3 Scale 8: 40 px, 96 x 80.
- 4 Line 7. 5 Clean 6: a lone highlight blob on the belly and stray club pixels.
- **6 Light 5:** the body, arms and feet are all one green ramp, with the feet the same green
  as the body. The belly has a shine blob rather than a top key. The Bone rim covers only the
  club and the back.
- 7 Value 7. 8 Set 6. 9 Anim 6: windup frame 1 jumps to a crouched horizontal pose and then
  snaps upright with the club raised, which reads as a pop rather than anticipation. The idle
  torso bobs 2.4 px vertically (looks like boiling). 10 World 6: a generic goblin; nothing
  says "cellar" except the colour.

Top 3 fixes:
1. Re-shade on a top key: light on the head, shoulders and top of the club, shadow under
   the belly and arms. Use 3 tones plus a highlight per material, and remove the belly
   shine blob.
2. Separate materials. Give the feet and loincloth their own ramp (W2/W3 leather), and give
   the club a wood ramp distinct from the leather.
3. Rework windup frames 1 and 2 so they lead into the raised-club pose (a crouch with the
   club already going back). Damp the idle bob to 1 px.

## cellar_archer: 6.0, FAIL

- 1 Pal 7. **2 Sil 6:** the tall bow reads, but section 3 asks for a *thin vertical body*. This
  one is a bulky hunched mass with a quiver as wide as the torso.
- 3 Scale 7: 45 px against a spec of 44. 4 Line 6: interior Ink lines through the cloak.
- **5 Clean 5:** the cloak is a patchwork of small Mould, Oak and Ash clusters, so at 1x it
  boils into camouflage noise.
- **6 Light 5:** no consistent key. The grey face and hands are flat Ash. Rim only on the
  quiver and hood tip.
- 7 Value 6: muddy mid values, and the face disappears. 8 Set 6. 9 Anim 6: the attack frames
  barely change the pose, so the release does not read. 10 World 6.

Top 3 fixes:
1. Rebuild the body as a narrow vertical shape about 12 to 14 px wide, with the quiver tucked
   behind the body inside the silhouette. Keep the tall bow as the one big feature.
2. Merge the cloak into 2 or 3 large clusters on one ramp with a top key. Give the face and
   hands a lit plane and a clear 2 px F3 eye.
3. Give the attack a clear draw (string back to the cheek) and a release (string snaps, arm
   recoils), with an arrow showing an F3 rim.

## mould_caster: 6.2, FAIL

- **1 Pal 6:** this is the rubric's own 6: one ramp (Mould) does every job, robe, hood,
  hands-adjacent and sacs alike. The projectile in attack frame 2 reads pale yellow; any F3
  rim is too faint to see at 4x, which falls short of the rim 4.3 asks for.
- 2 Sil 7: the hooded triangle with spore sacs reads. 3 Scale 8. 4 Line 6: the sacs have no
  separating line from the robe. 5 Clean 6.
- **6 Light 5:** the sacs are meant to glow (4.6 rule 6 allows step 5 or 6 in shadow). They are
  shaded like the robe, so nothing is emissive. Bone rim only on the hood edge (2.5 % of
  pixels).
- 7 Value 6: sacs and robe sit in one value band. 8 Set 6. 9 Anim 6: the windup arms-up pose is
  good, but the idle hardly moves. 10 World 6.

Top 3 fixes:
1. Make the spore sacs emissive: M6 or Lichen L3 cores with an M5 ring, clearly lighter than
   a robe pushed down to M2 to M4, so the dominant trait glows.
2. Add the full Bone N7 rim on the hood, shoulders and outer arm, and shade the robe from
   above, with dark at the hem.
3. Give the projectile a clear 1 px Ember red F3 rim and a jagged edge (4.3). Add a sac pulse
   to the idle loop.

## rat_swarm: 5.8, FAIL

- 1 Pal 6: a dark-green Mould rat over an Oak rat. Rim Bone on 1.9 % of pixels only.
- **2 Sil 6:** two overlapping rats fuse into one lump. Section 3 asks for "low horizontal
  blobs in a pack", and two is a weak pack. The green rat with its long single-pixel tail
  reads as a lizard.
- 3 Scale 7: the 128 x 48 canvas is in range, and the 22 px clump is acceptable for a swarm.
- 4 Line 6 and **5 Clean 5:** the tails and whiskers are 1 px strands below the 2 px cluster
  minimum.
- **6 Light 5:** the green rat is almost all shadow tone. 7 Value 6: the green rat sinks into
  the dark floor. 8 Set 6. 9 Anim 6. **10 World 5:** generic.

Top 3 fixes:
1. Show 3 or 4 rats, separated by gaps or an Ink line, at different heights, so the pack
   reads as several horizontal blobs at 1x.
2. Give every rat the same believable fur ramp (Oak/Ash, with mould patches as an accent
   only). Light the backs from above, and give each a 1 px Bone rim along the spine.
3. Thicken the tails to 2 px at the root, tapering to 1 px, and drop the stray whisker
   pixels.

## barrel_brute: 6.3, FAIL

- 1 Pal 7: the Gold F5 elite rim is correct for an elite. Mould skin and Ash hoops.
- **2 Sil 6:** "walking barrel torso" reads as a barrel worn on the back like a turtle shell.
  In windup frames 3 and 4 the raised fists and head make three green lumps in a row, which
  reads as a multi-headed silhouette.
- 3 Scale 8: 72 px, 160 x 112. 4 Line 6. 5 Clean 6.
- **6 Light 5:** the arm in front is one flat light-green slab covering half the body. The barrel
  staves have no top key, and the rim is on the top only, with uneven thickness.
- 7 Value 7. 8 Set 6. 9 Anim 6: the windup reads but the anatomy breaks. Hoop flying off in
  death is a nice beat. 10 World 6.

Top 3 fixes:
1. Make the barrel *the torso*: head and arms coming out of the barrel's top and sides, legs
   below. It should not be a pack on the back.
2. Redraw the windup so both fists rise above a clearly separate head, with the barrel
   tilting back as the weight shift.
3. Shade the staves as wood under a top key (W1 to W4 with a W5 lip on the top hoop). Break up
   the arm slab with form shading, and give the Gold rim a steady 1 px along the head,
   shoulders and outer arm.

## cellar_warden: 5.9, FAIL

- 1 Pal 6: mostly neutrals and Oak. The Act 1 Mould ramp appears only as one lichen patch and
  the rim. Boss arenas want the act ramp at its most saturated (section 2).
- 2 Sil 7: hunched hooded giant with a key ring, 2.5 times the Newcomer's height. The
  silhouette is good.
- 3 Scale 8: 144 px, 320 x 224. **4 Line 5:** interior Soot slabs act as outlines, and the
  outline steps unevenly along the cloak hem.
- **5 Clean 5:** these are the AI posterisation artefacts the rubric names. The brown body
  looks melted, with no readable arm or hand anatomy. The padlocks are pale shapes floating
  on the cloak, and the face is a grey slab with a 1 px red line.
- **6 Light 4:** no coherent key. Light grey planes are scattered over the cloak, and the brown
  body has random light patches. The M6 rim is placed but barely visible against the
  Bone/Pewter cloak. Cloth, leather, skin and iron are not told apart.
- 7 Value 7: big and bright enough, but the light cloak competes with the face. **8 Set 5:**
  large flat cel planes, unlike the clustered pixel work of the smaller sprites. 9 Anim 6:
  idle 8 x 120 ms exact, and the 620 ms windup tell is good. Move torso drifts 3.1 px.
  10 World 6: the jailer's keys and padlocks are a good story hook, but they are drawn too
  vaguely to land.

Top 3 fixes:
1. Repaint the forms with a single top key: cloak Ash to Dusk with Bone on the hood top only,
   a darker body, and a readable arm, hand and key ring. Use 3 tones plus a highlight per
   material, and no random light patches.
2. Push the Act 1 colour: Mould ramp moss and damp on the cloak and boots, and a 2 px M5/M6
   rim on the head and shoulders against a darker hood so it actually reads.
3. Give the face a clear plane with 2 px F3 emissive eyes. Draw the padlocks and keys as
   deliberate iron props (N5 to N7 with an Ink line), attached to the belt or chain rather than
   floating on the cloak.
