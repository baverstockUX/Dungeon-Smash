# Art manifest: characters (A1)

Producer A1, round 3, 2026-12-06. Game files under `assets/art/sprites/<id>/` (one horizontal strip per animation plus `sprite.json`, read by `SpriteLibrary`). **Ids, file names, cells, anchors, frame counts and timings are unchanged from round 2** (sprite.json rewritten with the same values). Evidence per animation under `production/qa/evidence/art/<id>_<anim>/`: `raw.jpg`, the strip, `preview_4x.png` on Umbra N3, `contact.png` (4x, Dusk baseline guide outside the sprite), `anim_4x.gif` at the `frame_ms` timings. Per entity `production/qa/evidence/art/<id>/contact_all.png` and `model_sheet_raw.jpg`. Line-ups `lineup_act1_{1x,4x}.png` and over the Act 1 far and mid layers `lineup_act1_on_bg_{1x,3x}.png`. Checks `production/qa/evidence/art/check_characters_round3.md`: 0 off-palette, 0 semi-transparent pixels, every canvas equals cell x frames, plus heights, onion-skin spreads and rim share.

## Generation record

- **Round 3: 3 generations of the 40 allowed**, all for the Cellar Archer (flow `Ay2WVHoMn4j9cDIiTjGq`, gpt-image-2.5-sunburst, `generations_count` 1): R3-1 model sheet (text to image, node `yOo2vZz299gxPcKnpOl7`), R3-2 tell and attack and R3-3 hurt and death (edits with `connect_from` R3-1). Log: `assets/art/_wip/a1_r3/gens_r3.log`. Every other entity reuses its round 2 generations (ids in the tables). No retries, no failures. No names of games, studios or artists in any prompt.

## Pipeline (reproducible): `assets/art/_wip/a1_r3/build_r3.py <id>` then `evidence_r3.py` and `manifest_r3.py`

1. `tools/asset-pipeline/matpix.py` runs on the round 2 raws with the round 2 sheet settings (`a1_r2/specs.py`), but with **marker ramps**: each material renders in unique intermediate colours, and the source's selective interior lines in a marker of their own (new optional `lock_colours` key; the CLI is unchanged). The material map is therefore exact.
2. `tools/asset-pipeline/volshade.py` (new) re-shades each material as a **top-lit volume**: a vertical run term (lit top, mid, shadow at the bottom of each run, smoothed across columns so no stair bands follow the outline) plus a Lambert term on a smoothed height field; quantised to the material's ramp from `a1_r3/cfg/<id>.json` (3 tones plus a highlight), clusters of 1 px merged, source lines kept, optional selective lines between materials, a fresh 1 px Ink outline, then the **rim**: 1 px (boss 2 px) inside the outline on up- and side-facing edges of the upper figure, in the act's rim colour, lone rim pixels dropped. CLI: `volshade.py shade CONFIG IN OUT --frames N`.
3. Per-entity hand fixes in code (`a1_r3/hooks.py`, `a1_r3/archer.py`): see each entity. Every idle is volume-locked: frames shifted so the torso centroid matches frame 0 (spreads in the check file).
4. Round 2 effects re-applied on final colours: Candle flash on windup frames 1 and 2 for every enemy (bible 4.3 asks for 2 frames), F3 glint frame, smears, orb.

## Scoring key

Own honest scores against Appendix A, criteria in order: P palette, S silhouette, T scale/technical, O outline, C cleanliness, L light/form, V value, St set consistency, A animation, Or originality. By my reading only the Newcomer clears 8.0; the Brute is closest of the enemies. The critics decide.

## newcomer (The Newcomer (player, 46 px))

Score **8.1** (P8.5 S8 T9 O8 C8 L7.5 V8 St8 A8 Or8).

Cell 128 x 80, anchor [64, 79] (feet, bottom centre). Shading config `assets/art/_wip/a1_r3/cfg/newcomer.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `char_newcomer_idle_strip06.png` | 6 | 6.67 | [150, 150, 150, 150, 150, 150] | True | `tOxoGN0Yb4lfzeQWt6lj` (R2-3) | row of 6 idle breathing frames, sword sheathed, narrow Honey scarf tails with fold stripes |
| run | `char_newcomer_run_strip08.png` | 8 | 12.5 | [80, 80, 80, 80, 80, 80, 80, 80] | True | `u8e9nYYpZ0mPmNUQzcwj` (R2-4) | two rows of 4: 8-frame run cycle (contact, down, passing, up per leg), scarf streaming back |
| jump | `char_newcomer_jump_strip04.png` | 4 | 14.29 | [60, 60, 80, 80] | False | `qv3RxgiA4PYIJvjWz7ym` (R2-5) | two rows of 4: crouch, take-off, rise, apex tuck; fall x2 legs extending, land x2 squash |
| fall | `char_newcomer_fall_strip02.png` | 2 | 12.5 | [80, 80] | True | `qv3RxgiA4PYIJvjWz7ym` (R2-5) | two rows of 4: crouch, take-off, rise, apex tuck; fall x2 legs extending, land x2 squash |
| land | `char_newcomer_land_strip02.png` | 2 | 20.0 | [50, 50] | False | `qv3RxgiA4PYIJvjWz7ym` (R2-5) | two rows of 4: crouch, take-off, rise, apex tuck; fall x2 legs extending, land x2 squash |
| double_jump | `char_newcomer_double-jump_strip04.png` | 4 | 16.67 | [60, 60, 60, 60] | False | `UiTxZ1lTPGxyjJpX30uZ` (R2-9) | row of 6 roll (dive, tucked ball turning, exit crouch), row of 3 air dash, row of 4 double-jump flip |
| air_dash | `char_newcomer_air-dash_strip03.png` | 3 | 21.43 | [40, 50, 50] | False | `UiTxZ1lTPGxyjJpX30uZ` (R2-9) | row of 6 roll (dive, tucked ball turning, exit crouch), row of 3 air dash, row of 4 double-jump flip |
| roll | `char_newcomer_roll_strip06.png` | 6 | 21.43 | [50, 45, 45, 45, 45, 50] | False | `UiTxZ1lTPGxyjJpX30uZ` (R2-9) | row of 6 roll (dive, tucked ball turning, exit crouch), row of 3 air dash, row of 4 double-jump flip |
| attack_1 | `char_newcomer_shortsword-attack1_strip04.png` | 4 | 13.79 | [50, 80, 80, 80] | False | `HczprWWIMMZfbttsDyMw` (R2-6) | two rows of 4: slash 1 (wind-up, downward slash, follow-through, guard); slash 2 (low guard, rising slash, sword high, guard) |
| attack_2 | `char_newcomer_shortsword-attack2_strip04.png` | 4 | 13.79 | [50, 80, 80, 80] | False | `HczprWWIMMZfbttsDyMw` (R2-6) | two rows of 4: slash 1 (wind-up, downward slash, follow-through, guard); slash 2 (low guard, rising slash, sword high, guard) |
| attack_3 | `char_newcomer_shortsword-attack3_strip05.png` | 5 | 11.36 | [80, 100, 90, 90, 80] | False | `3wX9eKU7kDMcZc0FEyKU` (R2-8) | row of 5 lunge thrust (pull-back, lunge, held lunge, recover x2) and row of 3 cast (gather at chest, palm thrust, hold) |
| heavy | `char_newcomer_shortsword-heavy_strip08.png` | 8 | 11.11 | [90, 90, 80, 60, 60, 120, 110, 110] | False | `ltxlB8at6DXE2oJFE4tS` (R2-7) | two rows of 4: two-handed overhead heavy chop, 8 frames from crouch wind-up to recovery |
| cast | `char_newcomer_cast_strip03.png` | 3 | 8.57 | [80, 120, 150] | False | `3wX9eKU7kDMcZc0FEyKU` (R2-8) | row of 5 lunge thrust (pull-back, lunge, held lunge, recover x2) and row of 3 cast (gather at chest, palm thrust, hold) |
| hurt | `char_newcomer_hurt_strip03.png` | 3 | 12.0 | [50, 100, 100] | False | `t21eeoRQftD3zi3jfyiX` (R2-10) | row of 2 hurt (struck, stagger) and 8 death (buckle, kneel, topple, lie still) |
| death | `char_newcomer_death_strip10.png` | 10 | 7.69 | [100, 100, 100, 100, 100, 100, 100, 100, 100, 400] | False | `t21eeoRQftD3zi3jfyiX` (R2-10) | row of 2 hurt (struck, stagger) and 8 death (buckle, kneel, topple, lie still) |

Round 2 pixels kept (it passed at 8.0). Change: the Straw W6 rim now runs inside the outline on the head, the back of the hair, the shoulders and the outer arm in every upright frame (art bible 4.6 rule 3), not only on top of the hair (rim share in idle frame 0: 7.5 % of pixels). Nothing else was touched. Still weak, as the critic noted: few Damp C4 lights on the tunic, the idle scarf and rear arm share Honey values, Heavy frame 3 hides the head.

## cellar_grunt (Cellar Grunt (40 px))

Score **7.6** (P8 S8 T8 O8 C7.5 L7.5 V7.5 St7.5 A7.5 Or7).

Cell 96 x 80, anchor [48, 79] (feet, bottom centre). Shading config `assets/art/_wip/a1_r3/cfg/cellar_grunt.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_cellar-grunt_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `Dso53Nx7qfQWf1IsGFFM` (R2-11) | row of 4 idle breathing frames, then 6-frame walk cycle |
| move | `enemy_cellar-grunt_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `Dso53Nx7qfQWf1IsGFFM` (R2-11) | row of 4 idle breathing frames, then 6-frame walk cycle |
| windup | `enemy_cellar-grunt_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `rugqZH27Hr0IiFTSi36m` (R2-17) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| attack | `enemy_cellar-grunt_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `rugqZH27Hr0IiFTSi36m` (R2-17) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| hurt | `enemy_cellar-grunt_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `3I7hSRgcZ988E9YfbFRH` (R2-18) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |
| death | `enemy_cellar-grunt_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `3I7hSRgcZ988E9YfbFRH` (R2-18) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |

Re-shaded as one top-lit volume per material: M5 on the head, hump and top of the belly, M4 mid, M3 under the belly, an M6 highlight cluster on the crown; the club is a clean W2 to W4 ramp with a W5 highlight. Bone N7 rim on head, hump and the top of the club. Club scaled 1.4 times about the hand (about 1.5 heads, Section 3). Candle flash now on windup frames 1 and 2 (bible 4.3), then the F3 glint frame. Eye 2 px. Weak: the arm over the belly is no longer drawn (the source mottle carried it; the new volume shading does not), so the body reads as one smooth pear; the enlarged club makes the bounding box 40 to 44 px in idle and walk (body still 40).

## cellar_archer (Cellar Archer (44 px))

Score **7.5** (P8 S8 T8 O7.5 C7 L7.5 V7.5 St7.5 A7 Or7.5).

Cell 96 x 80, anchor [48, 79] (feet, bottom centre). Shading config `assets/art/_wip/a1_r3/cfg/cellar_archer.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_cellar-archer_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `lU2PtQe0YjomPK4LKpCT` (R3-1) | t2i: hunched hooded poacher, mouldy cape, quiver, tall bow; row of 4 idle, row of 6 walk |
| move | `enemy_cellar-archer_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `lU2PtQe0YjomPK4LKpCT` (R3-1) | t2i: hunched hooded poacher, mouldy cape, quiver, tall bow; row of 4 idle, row of 6 walk |
| windup | `enemy_cellar-archer_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `HkmwFBa3EWi49XQUPVwc` (R3-2) | Change: 3 tell frames (reach to quiver, nock and half draw, full draw with red glint on the tip), 4 attack frames (release, follow-through, lower, idle) |
| attack | `enemy_cellar-archer_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `HkmwFBa3EWi49XQUPVwc` (R3-2) | Change: 3 tell frames (reach to quiver, nock and half draw, full draw with red glint on the tip), 4 attack frames (release, follow-through, lower, idle) |
| hurt | `enemy_cellar-archer_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `Jgr71vfEUMvrh7auLV7H` (R3-3) | Change: 2 hurt frames (struck, stagger), 7 death frames (buckle, drop bow, fall forward, lie still) |
| death | `enemy_cellar-archer_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `Jgr71vfEUMvrh7auLV7H` (R3-3) | Change: 2 hurt frames (struck, stagger), 7 death frames (buckle, drop bow, fall forward, lie still) |

New model (R3-1 to R3-3): a hunched, forward-leaning poacher in a deep Mould-ramp hood and ragged cape with M5 and M6 mould stains, W-ramp leather jerkin and quiver with Bone fletchings, Soot to Dusk legs, Ash face, 2 px F3 eye. Standing height 45 px with the bow (44 at the hood), was 40; Ink share is far lower (cloth and leather masses instead of limbs). The generated bow is removed and one code-drawn bow (43 px, the same parabola every frame) is placed at the grip: rest bend 3 px, half draw 4, full draw 5 with the string pulled 11 px to the cheek, a nocked arrow with an F3 head on tell frames 2 to 4 and a Candle glint on frame 4; the release frame has a Candle and Straw streak. Weak: the hurt frames had no bow in the source, so the bow is placed at the leading hand; flash frames show small gaps between bow and body; death keeps the generated (cleaned) bow lying on the ground.

## mould_caster (Mould Caster (46 px))

Score **7.6** (P8 S8 T8 O7.5 C7.5 L7.5 V7.5 St7.5 A7.5 Or8).

Cell 96 x 80, anchor [48, 79] (feet, bottom centre). Shading config `assets/art/_wip/a1_r3/cfg/mould_caster.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_mould-caster_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `fnzHgdOjiW40OhOZ6EXk` (R2-13) | row of 4 idle breathing frames, then 6-frame walk cycle |
| move | `enemy_mould-caster_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `fnzHgdOjiW40OhOZ6EXk` (R2-13) | row of 4 idle breathing frames, then 6-frame walk cycle |
| windup | `enemy_mould-caster_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `2jb9Sa0OIFdDTa0JpvqI` (R2-21) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| attack | `enemy_mould-caster_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `2jb9Sa0OIFdDTa0JpvqI` (R2-21) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| hurt | `enemy_mould-caster_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `6YFaA7H5zzkIgcJrCfXI` (R2-22) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |
| death | `enemy_mould-caster_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `6YFaA7H5zzkIgcJrCfXI` (R2-22) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |

Robe re-shaded M2 to M4 from the top (lit hood and shoulders at M4, hem in M2), Bone rim on the hood and shoulders; spore sacs stay emissive (M4 to M6) and get an M2 selective line where they meet the robe, so they no longer melt into the hood. Eye cut from 3 x 5 to a 2 px glint under the hood. Hurt: frame 1 leans back 4 px, frame 2 3 px (knock-back). Weak: the robe folds are broad and the sacs still dominate the upper silhouette.

## rat_swarm (Rat Swarm (a pack of 3, 22 px))

Score **7.3** (P8 S7.5 T7.5 O7 C7 L7 V7 St7.5 A7 Or7.5).

Cell 128 x 48, anchor [64, 47] (feet, bottom centre). Shading config `assets/art/_wip/a1_r3/cfg/rat_swarm.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_rat_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `J5eMtZ9NpTc8NxUS7GMC` (R2-14) | row of 4 idle breathing frames, then 6-frame walk cycle |
| move | `enemy_rat_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `J5eMtZ9NpTc8NxUS7GMC` (R2-14) | row of 4 idle breathing frames, then 6-frame walk cycle |
| windup | `enemy_rat_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `uipBf9YhlX3culYwmi6w` (R2-23) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| attack | `enemy_rat_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `uipBf9YhlX3culYwmi6w` (R2-23) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| hurt | `enemy_rat_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `TJSjqhxXgTeaoE2Jp0VI` (R2-24) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |
| death | `enemy_rat_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `TJSjqhxXgTeaoE2Jp0VI` (R2-24) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |

The front rat (lowest, right-most body) keeps warm W fur and is the lightest; the rats behind are recoloured to mould-matted fur one step darker on the M ramp (M1 to M4), with an M1 selective line where the front rat's back crosses them (Act 1 tie and separation in one). F3 only on eyes: red pixels away from a snout are removed and each eye is 2 px. Bone rim along the backs. Death: from frame 3 the pack splits, the front rat sliding forward and the rear rats back, each with its own outline. Weak: the front/rear split is a geometric estimate (half ellipse), so the boundary is not always where a hand would put it; the rear rats are dark against the Act 1 floor.

## barrel_brute (Barrel Brute, Act 1 elite (72 px))

Score **7.8** (P8 S9 T8 O8 C7.5 L8 V8 St7.5 A7.5 Or8).

Cell 160 x 112, anchor [80, 111] (feet, bottom centre). Shading config `assets/art/_wip/a1_r3/cfg/barrel_brute.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_barrel-brute_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `iX74TYTaLKundkhgUUhC` (R2-15) | row of 4 idle breathing frames, then 6-frame walk cycle |
| move | `enemy_barrel-brute_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `iX74TYTaLKundkhgUUhC` (R2-15) | row of 4 idle breathing frames, then 6-frame walk cycle |
| windup | `enemy_barrel-brute_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `nTmUxa7sT2RQIIQnBcJB` (R2-25) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| attack | `enemy_barrel-brute_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `nTmUxa7sT2RQIIQnBcJB` (R2-25) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| hurt | `enemy_barrel-brute_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `lsuntVMzvNOTnRC3fvUP` (R2-26) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |
| death | `enemy_barrel-brute_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `lsuntVMzvNOTnRC3fvUP` (R2-26) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |

Skin re-shaded M3 to M5 with an M6 highlight from the top; barrel and hoops lit as one cylinder (W1 to W4); a W1 selective line where the near arm crosses the barrel. Gold F5 elite rim on the barrel top, head and down the outer arm. Idle held at 72 to 73 px (was 72 to 76). Slam: attack frame 1 carries a tapered Candle and Bone crescent from overhead to the ground in front, frame 2 a dust burst (Bone and Pewter puffs) at contact. Eye 2 px; stray F3 marks removed. Weak: the barrel's stave grain is gone (smooth wood); the windup's raised fists read a little like extra heads.

## cellar_warden (The Cellar Warden, Act 1 boss (144 px))

Score **7.5** (P8 S8 T8 O7.5 C7.5 L7.5 V8 St7 A7.5 Or8).

Cell 320 x 224, anchor [160, 223] (feet, bottom centre). Shading config `assets/art/_wip/a1_r3/cfg/cellar_warden.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `boss_cellar-warden_idle_strip08.png` | 8 | 8.33 | [120, 120, 120, 120, 120, 120, 120, 120] | True | `GaAEyFPAPsDTXHBxsKa5` (R2-16) | row of 8 idle frames (breathing, key ring swaying in the front hand) |
| move | `boss_cellar-warden_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `3RqKVyh9t4bufQcEXVGq` (R2-28) | two rows of 4: 6-frame heavy walk, 2 hurt frames |
| windup | `boss_cellar-warden_windup_strip04.png` | 4 | 6.45 | [60, 120, 140, 300] | False | `OwiWdE3ViyuTr0XJ1be2` (R2-27) | two rows of 4: tell (crouch, swing the key ring back, overhead, overhead with red glint), slam attack (smash down with smear, impact, drag, recover) |
| attack | `boss_cellar-warden_attack_strip04.png` | 4 | 11.76 | [70, 70, 80, 120] | False | `OwiWdE3ViyuTr0XJ1be2` (R2-27) | two rows of 4: tell (crouch, swing the key ring back, overhead, overhead with red glint), slam attack (smash down with smear, impact, drag, recover) |
| hurt | `boss_cellar-warden_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `3RqKVyh9t4bufQcEXVGq` (R2-28) | two rows of 4: 6-frame heavy walk, 2 hurt frames |
| death | `boss_cellar-warden_death_strip08.png` | 8 | 7.55 | [80, 80, 80, 80, 80, 80, 80, 500] | False | `qVJrocHoLjUSsh7bkS9R` (R2-29) | two rows of 4: 8-frame death (stagger, kneel, fall, lie still, keys dropped) |

Material map majority-smoothed and specks merged before shading, so the forms are clean stepped shapes, not posterised blobs. Coat re-shaded Soot N2 (hem), Umbra N3, Ash N5 lit planes and a Pewter N6 highlight on the shoulders, so it no longer sits at the stone's Dusk value; moss only in deliberate patches on the lit upper cloak. 2 px M6 act-colour rim on head and shoulders. Walk frames scaled to the idle's height (146 to 148 px, were 161 to 164; the key ring scales with them); idle breathing held to 143 to 144 px (was 143 to 152). Weak: the coat folds are now broad and plain; the leather coat keeps some irregular tone bands; the eyes are small for a boss.

## lute_player (Old Tobin playing the lute, tavern patron, seated 36 px)

Round 4 (final clean-up pass before the play test), not yet re-scored. Round 3 scored **7.4** and **7.6** from two independent critics (`production/qa/evidence/art/critic-lute_player-round3-A.md` and `-B.md`); round 4 applies their shared fix list: stooped back instead of the armchair read, hands separated from the lute, a third coat tone, a clean flourish, and the quick wins listed under Flow.

Who: Old Tobin, the bard who lost his voice (`design/gdd/dialogue-and-story.md`), so he plays and never sings (mouth hidden under the moustache, no open-mouth frame). Look matched to `assets/art/portraits/tobin.png`: bald crown, white tufts above the ears, bushy white moustache, scarf wound high, patched moss coat with brown patches. **Discrepancies for the lead:** the portrait shows a fiddle with a scroll; the sprite has a small round-backed lute with a bent-back pegbox (bible 5.3 says "a lute-like stringed instrument"). The portrait's scarf is gold (F5); the sprite's is Hearthlight orange (H3/H4), kept so it does not echo the Newcomer's amber scarf. `tavern-hub.md` seats Tobin in a rocking chair turning Ledger pages; this asset is him on a stool with the lute, so code or design must pick where it is used. File names use the role (`patron_lute-player_*`) where bible 8.4's example uses the character name; rename to `patron_old-tobin_*` or record the exception.

Cell 96 x 80 (patron canvas, bible 5.1), anchor [48, 79]: soles and stool legs end on row 78 with a solid Ink sole row on 79; figure inside x 33 to 63 (x 33 to 63 in every frame, the flung hand included). Faces right, towards the hearth; the H5 rim is on the top edges and on the hearth (right) side only. Seated height 36 px (35 in head-dip frames, 37 in the nod lift and flourish lift); floor to knee top 17 px. Stooped: the back slopes from the back of the neck (row 50) out to a hump at x 33 (rows 56 to 59) and tucks in to x 37 (rows 66 to 70); the head sits forward of the hump. Head about 14 px wide including outline, the same as the Newcomer's (see `scene_scale_4x.png`).

| Animation | File | Frames | fps | frame_ms | Loop | What moves |
|:-|:-|:-|:-|:-|:-|:-|
| idle_play | `patron_lute-player_idle-play_strip08.png` | 8 | 6.67 | [150 x 8] | True | two strums per loop: hand wound up (frames 1, 5), up-strum above the bowl (0), mid (4), down-strum across the strings (2, 6), follow-through to row 65 (3, 7); head and scarf sway 1 px towards the hearth on frames 4 to 7 (the coat and back edge never move); head dips 1 px on each down-strum (2, 6); the scarf tail follows the sway and the dip one frame late; chord change on the fret hand (2, 3, 6, 7); front toe lifts 1 then 2 px (0, 1 and 4, 5) and taps down on the strum |
| nod | `patron_lute-player_nod_strip04.png` | 4 | 8.33 | [120, 120, 120, 120] | False | head lifts 1 px, then bows 1 px with the face tilting down while the hand strums down; frame 3 is identical to idle_play frame 0. Play once when the player comes in range, then return to idle_play |
| pause | `patron_lute-player_pause_strip04.png` | 4 | 2.70 | [120, 300, 900, 160] | True | strumming stops, eye opens, the strum hand lifts off the strings and opens palm out ("wait"); frame 2 (hand raised, head down 1 px) holds 900 ms so the pose reads as a rest |
| idle | same file as idle_play | 8 | 6.67 | [150 x 8] | True | alias so `SpriteLibrary.make_sprite()` starts the strum loop by itself |
| flourish | `patron_lute-player_flourish_strip08.png` | 8 | 6.15 | [120, 80, 80, 240, 160, 360, 140, 120] | False | signature gesture: wind-up, big strum, the arm swings out with a W5 smear while the neck lifts, open palm held out (240 ms), hand to the scarf at his throat, bow (360 ms), back to the strings; frame 7 is identical to idle_play frame 0 |

Colour ramps used (master palette plus the Hearthlight ramp H2 to H5 only, 19 colours; no F5, F6, W6, no H1 or H6): Ink N1 outline; skin W3/W4/W5 with an H5 crown rim; hair and moustache N6/N7 (no N8); scarf H2/H3/H4 with H5 on its lit top; coat L1/L2/L3 with the H5 rim on the hump and N3 in the pockets under the lute (L3 only as the light tone under the rim and along the sleeve top); patches W2/W3/W4 (fixed 3 x 3 squares, identical in all 24 frames); lute body W2/W3/W4 with a 3 px W5 shine, W1 underside and bridge, H5 rim, N2 sound hole, N6 string; neck and pegbox H5/W2/W1 with W4 pegs; strumming hand W5 with an H5 knuckle rim and a W3 underside, L1 cuff; trousers N3/N4/N5/N6 with an H5 knee rim; boots W1/W2/W3/W4; stool W2/W3/W4 with a W5 front corner on the seat. The open eye's pupil is a 1 px Ink dot (pause only).

Flow and generation ids: flow `sMiRN36RoKFbnS09qoAh` (the portrait flow P3). Reference node `6jekct6MOIqMOdEksKkP` = portrait sheet generation `LxaL3d6YPAv8OeWlBI4n` pinned with `creative_add_flow_asset_node`. One `creative_generate_image` call, gpt-image-2.5-sunburst, `generations_count` 2, node `331TrQm16sjCBs3AAmfN`: **L-2 `tNe48FBv3ywoKVH4fWbg`** (used as the tracing guide in round 1; magenta background) and L-1 `2LuzGV38NuLhAlJM8jsK` (unused: white background). **2 generations of the 20 allowed**, none since. Log `assets/art/_wip/lute/gens.log`; full prompt `assets/art/_wip/lute/prompt.txt`.

Flow (reproducible: `python3 assets/art/_wip/lute/evidence4.py` builds the strips and `sprite.json` from `tobin4.py` into this folder, then all evidence):
1. Every part is a hand-placed palette-letter layer in cell coordinates (`_wip/lute/tobin4.py`): one static BODY layer (stooped coat, stool, both legs), the near thigh, lute bowl, neck, fret arm, upper arm, scarf, scarf tail, head, and per-pose forearm and hand layers. Frames are rigid offsets and pose swaps only, so head, coat, lute and stool volumes are identical in every frame.
2. Round 4 changes: stooped back with an H5 rim and L3 under it on the hump; sagging hem that hangs to row 74 at the back over a 2 px stool seat (W4 top, W2 under) that shows 2 px past the coat tail and again in front; two splayed stool legs, the front one split from the far boot by Ink; knee 3 px lower; lute body one step darker than the hands; sound hole moved to (49..50, 61..62) with the string run through it; strum hand W5/H5 with a W3 underside, a 1 px cast shadow on the lute, an L1 cuff, and on downstrokes an H5 forearm top with L1 under it, entering the bowl over its top-left rim so the lute's left edge stays visible; strum travel from row 56 (wind-up) to row 65 (follow-through); coat lower third L1 with N3 pockets; flourish palm solid (no Ink finger gaps or checker) and the hand-to-throat arm a single sleeve; scarf tail 2 px wide that lags one frame; pause frame_ms [120, 300, 900, 160]; solid Ink row 79 under boots and stool legs; no Ink as an interior line except the stool leg and boot split and the open eye; moustache N8 to N7.
3. A 1 px Ink N1 outline is added outside the silhouette only; enclosed transparent pockets take the local fill, 1 px Ink pockets take the darkest neighbouring fill (bible 8.2), and a clean-up pass merges any single-pixel colour cluster into its neighbours.
4. Checks (`production/qa/evidence/art/lute_player/palette_check.md`): 0 off-palette pixels with the H ramp, alpha 0 or 255 only, every canvas equals cell x frames, 0 single-pixel colour clusters (8-connected, Ink excluded) in all 24 frames, bottom row 79 in every frame, nod frame 3 and flourish frame 7 equal idle_play frame 0 (0 px difference).

Evidence `production/qa/evidence/art/lute_player/`: `raw.jpg` (L-2), `raw_alt_unused.jpg` (L-1), the four strips and `sprite.json`, `preview_4x.png` (idle_play frame 0 on the tavern near background crop with floor tiles, hearth side to the right), `preview_4x_n3.png` (on Umbra N3), `contact_all.png` (all 24 frames, 6x), `idle_play_4x.gif`, `nod_4x.gif`, `pause_4x.gif`, `flourish_4x.gif` (4x on the tavern crop at the frame_ms timings), `<anim>_on_tavern_3x.png` rows, `scene_1x.png` and `scene_scale_4x.png` (with the Newcomer for scale), `palette_check.md`.

## Notes for code

- Anchor = feet at bottom centre of every cell; art faces right. No cell, anchor or file name changed in round 3.
- `SpriteLibrary` reads only `fps` and ignores `frame_ms`; per-frame durations need `frame_ms` (SpriteFrames `add_frame(anim, tex, duration)` with duration = frame_ms / average).
- Every enemy's windup now flashes Candle on frames 1 and 2 (was frame 1 only); frame 4 is the F3 glint, hold it for the rest of the tell.
- Cellar Archer: the bow's grip sits 22 px above the feet; the arrow should spawn at about (anchor x + 21, anchor y - 22) on attack frame 1, where the streak starts. The body is wider (hood and cape, about 32 px) than round 2's 19 to 23 px.
- Barrel Brute attack frame 2 has a dust burst baked in at ground level in front; a runtime dust VFX would double it.
- Cellar Warden walk is 10 % smaller than round 2 (matches the idle); a hurtbox sized from the old walk frames is too tall.
- lute_player: cell 96 x 80, anchor [48, 79], faces right (towards the hearth). Play `nod` once (non-looping) when the player enters range, then `idle_play`; use `pause` (looping) while his dialogue is open. `idle` is an alias of `idle_play`. Every frame stays inside x 31 to 65 of the cell.
