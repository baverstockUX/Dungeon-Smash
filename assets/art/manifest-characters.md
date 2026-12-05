# Art manifest: characters (A1)

Producer A1, 2026-12-05. Game files under `assets/art/sprites/<id>/` (strips plus `sprite.json` read by `SpriteLibrary`). Evidence per animation under `production/qa/evidence/art/<id>_<anim>/` (`raw.jpg` generator preview, processed strip, `preview_4x.png` on Umbra N3, `contact.png` frame sheet with the anchor marked, `anim_4x.gif` at the sprite.json timings); per entity `production/qa/evidence/art/<id>/contact_all.png` and `model_sheet_raw.jpg`; scale line-up `production/qa/evidence/art/lineup_act1_{1x,4x}.png`.

## Generation record

- Flow `Ay2WVHoMn4j9cDIiTjGq`, model gpt-image-2.5-sunburst, `generations_count` 1 every time. **34 generations used of 45** (Newcomer 10, enemy model sheets 6, enemy action rows 18). No retries, no failures.
- Newcomer reference: the existing model sheet, generation `cii5Bop6HxVc4z71688h`, node `nwl1gUblFd8KxpDlODcO`, pinned and passed as `connect_from` to every Newcomer edit. Each enemy sheet node was passed as `connect_from` to that enemy's three action rows.
- Every prompt = "Change: <row below>" + "Preserve: identity, outfit/body, colours, proportions, pixel style, magenta background" + the Appendix B style block (`assets/art/_wip/prompts/style_block.txt`) + the subject block (`assets/art/_wip/prompts/<id>_subject.txt`) + "Background: flat solid pure magenta #FF00FF" + the Appendix B negatives. Sheets used text-to-image with the same blocks.
- Previews fetched one generation per call come back at 1024 x 576 (four per call gives 512 x 288). Three generations ignored the magenta instruction and came back on white; the pipeline keys either.

## Pipeline (reproducible)

`tools/asset-pipeline/sprite_strip.py` (new; imports `pixelize.py`) turns one generated row into one strip: border flood-fill keying (magenta or white, plus enclosed backdrop pockets such as the gap inside a bow), figure separation by connected components with per-figure label masks (a neighbour's club never leaks into a cell), fixed scale per row, palette quantise (redmean, or CIELAB with `--lab`), mode downscale, emissive preservation (Ember red eyes survive), 2 px minimum clusters, optional majority smoothing for big figures, Ink outline, rim light, island removal, feet on the baseline, torso centroid on the anchor x. `pixelize.py components` now never merges two full figures that sit a pixel apart (its CLI is unchanged). Scale per row: the Newcomer from body height and pose; enemies from silhouette area relative to the model sheet (`48/40/44/46/72/144 px` targets from art bible 5.1). Exact per-animation arguments: see "Settings" per entity.

## Scoring key

Own honest scores against Appendix A, criteria in order: P palette, S silhouette, T scale/technical, O outline, C cleanliness, L light/form, V value, St set consistency, A animation, Or originality. None of these reaches the 8.0 ship bar by my own reading; the critics decide.

## newcomer (The Newcomer)

Score **7.0** (P7 S8 T7 O6 C6.5 L6.5 V7.5 St7.5 A6 Or8).

Cell 128 x 80, anchor [64, 79] (feet, bottom centre; torso centred on x).

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `char_newcomer_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `fFpjlP13DMMy2Ct7D6Wk` | row of 4 idle breathing frames, sword sheathed at left hip, scarf tails drifting |
| run | `char_newcomer_run_strip06.png` | 6 | 12.5 | [80, 80, 80, 80, 80, 80] | True | `cQj4vZsIunF1sryBVhas` | row of 6 run-cycle frames (contact, down, passing x2), scarf streaming back |
| jump | `char_newcomer_jump_strip02.png` | 2 | 16.67 | [60, 60] | False | `oIYAJ824q00i2qTWHV7h` | row of 4 airborne frames: take-off, tuck (jump = frames 1-2) |
| fall | `char_newcomer_fall_strip02.png` | 2 | 12.5 | [80, 80] | True | `oIYAJ824q00i2qTWHV7h` | same row: falling, legs extending, scarf flaring up (fall = frames 3-4) |
| roll | `char_newcomer_roll_strip04.png` | 4 | 14.29 | [50, 90, 90, 50] | False | `TSqTju376KMewy4UOk7g` | row of 4: dive, tight ball, ball inverted, crouch exit |
| attack_1 | `char_newcomer_shortsword-attack1_strip04.png` | 4 | 13.79 | [50, 80, 80, 80] | False | `yU9Ht84q8OG79SgKDRSk` | row of 4: wind-up behind shoulder, downward slash with flat cream crescent smear, follow-through, guard |
| attack_2 | `char_newcomer_shortsword-attack2_strip04.png` | 4 | 13.79 | [50, 80, 80, 80] | False | `tfe5DiIa3oEaKXzvqahR` | row of 4: low guard, rising back-hand slash with crescent smear, sword high, guard |
| attack_3 | `char_newcomer_shortsword-attack3_strip04.png` | 4 | 9.09 | [80, 100, 130, 130] | False | `GPLlBWzhJnSN7btjq8bl` | row of 4: crouched pull-back, lunge thrust with horizontal streak smear, held lunge, recovery |
| heavy | `char_newcomer_shortsword-heavy_strip04.png` | 4 | 5.56 | [170, 90, 120, 340] | False | `YStCeeoY1VGpIkPAwuXy` | row of 4: two-handed overhead wind-up, bright blade at top, chop with crescent smear, impact crouch |
| cast | `char_newcomer_cast_strip03.png` | 3 | 8.57 | [80, 120, 150] | False | `LujT5qQVWCutyqPuKjQp` | row of 3: gather light at chest, palm thrust with cream spark, hold |
| hurt | `char_newcomer_hurt_strip02.png` | 2 | 8.0 | [100, 150] | False | `IeEIoYl6uzsnSHGx2xIJ` | row of 6: hurt x2 (struck, stagger) then death x4 (hurt = frames 1-2) |
| death | `char_newcomer_death_strip04.png` | 4 | 4.0 | [150, 200, 250, 400] | False | `IeEIoYl6uzsnSHGx2xIJ` | same row: knees buckle, kneel, fall forward, face down (death = frames 3-6) |

Settings: master palette only, `--torso 2F5470,4C7F94,1F3550 --keep-ink --rim F2CF8C`; scales idle 0.144, run 0.2, jump/fall 0.156, roll 0.15, attack_1 0.178, attack_2 0.176, attack_3 0.218, heavy 0.188, cast 0.143, hurt/death 0.204.

Known weaknesses: (1) frame counts follow this task (idle 4, run 6, roll 4, attack_3 4, heavy 4, hurt 2, death 4), below art bible 5.5 (6, 8, 6, 5, 8, 3, 10); totals for attacks, heavy, roll and hurt keep the 5.5 windows, so per-frame times are longer. (2) Every frame is a separate generated key pose, no hand-drawn in-betweens, so small volume drift between frames (head 1 px) and some boiling in the hair and belt. (3) The scarf quantises to Gold F5 with Flame F4 shadow, not Honey W5: Honey made it read as skin; Gold is otherwise reserved for crit and elite rims, so a critic may mark it. (4) Interior lines stay Ink (the selective-outline pass muddied a 48 px figure). (5) Hair reads cool purple-black in some sheets, warm brown in others. (6) Locomotion has the sword sheathed at the hip; no per-frame hand anchor. Strongest: run, roll, attack_1 and attack_2 smears, jump/fall scarf follow-through.

## cellar_grunt (Cellar Grunt (40 px))

Score **6.6** (P7 S7 T7 O6 C6 L6 V7 St7 A6 Or7). Model sheet generation `eS3XAfHuchoTivhu9mmv` (text to image, 3 poses: idle, move, attack), raw in `production/qa/evidence/art/cellar_grunt/model_sheet_raw.jpg`.

Cell 96 x 80, anchor [48, 79] (feet, bottom centre; torso centred on x).

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_cellar-grunt_idle_strip02.png` | 2 | 3.33 | [300, 300] | True | `Y9ZF116vbELJBO6lIU4A` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| move | `enemy_cellar-grunt_move_strip04.png` | 4 | 10.0 | [100, 100, 100, 100] | True | `Y9ZF116vbELJBO6lIU4A` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| windup | `enemy_cellar-grunt_windup_strip02.png` | 2 | 4.44 | [150, 300] | False | `5j2dPfNxdtwXYTTVgVKl` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| attack | `enemy_cellar-grunt_attack_strip02.png` | 2 | 9.09 | [70, 150] | False | `5j2dPfNxdtwXYTTVgVKl` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| hurt | `enemy_cellar-grunt_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `zEgbS8iTnPd7Obo8QxG9` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |
| death | `enemy_cellar-grunt_death_strip03.png` | 3 | 4.62 | [100, 150, 400] | False | `zEgbS8iTnPd7Obo8QxG9` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |

Settings: Cellar Mould ramp, `--lab 1 --cluster --emissive B3322F --rim CBBFB8 --remap CBBFB8:8A8638,F4EDE1:CBBFB8,D9A066:B07444`, scales 0.252 / 0.184 / 0.211. Weak: busy mould blotches on a small body, small head reads weakly; sackcloth Tan is warm for Act 1. Club tell has a 1 px red glint only.

## rat_swarm (Rat Swarm, one rat (10 px))

Score **6.5** (P7 S7 T7 O6 C6 L5.5 V6.5 St7 A6 Or7). Model sheet generation `zVDIstpOhvkupYTD9U5c` (text to image, 3 poses: idle, move, attack), raw in `production/qa/evidence/art/rat_swarm/model_sheet_raw.jpg`.

Cell 64 x 32, anchor [32, 31] (feet, bottom centre; torso centred on x).

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_rat_idle_strip02.png` | 2 | 3.33 | [300, 300] | True | `V6uD1zZCrcT8MwFRtBIH` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| move | `enemy_rat_move_strip04.png` | 4 | 14.29 | [70, 70, 70, 70] | True | `V6uD1zZCrcT8MwFRtBIH` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| windup | `enemy_rat_windup_strip02.png` | 2 | 5.0 | [150, 250] | False | `yd8UWFzg18yGmqojWBNU` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| attack | `enemy_rat_attack_strip02.png` | 2 | 9.09 | [70, 150] | False | `yd8UWFzg18yGmqojWBNU` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| hurt | `enemy_rat_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `IZzDcLIRAATS8wKfdn9o` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |
| death | `enemy_rat_death_strip03.png` | 3 | 4.62 | [100, 150, 400] | False | `IZzDcLIRAATS8wKfdn9o` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |

Settings: M ramp, `--lab 1 --cluster --rim CBBFB8 --remap 988C94:6A5E6E,CBBFB8:988C94`, cell 64 x 32 (bible small-foe range), scales 0.151 / 0.103 / 0.110. One rat per sprite; code spawns the pack of 3. Weak: at 10 px the tail is a 1 px Ink line and the mould patches are 1 to 2 px; the windup squeak reads mostly through pose.

## cellar_archer (Cellar Archer (44 px))

Score **7.1** (P7.5 S8 T7.5 O6.5 C6.5 L6 V7 St7.5 A6.5 Or8). Model sheet generation `Etff3nSGsZ21jcuAmDf1` (text to image, 3 poses: idle, move, attack), raw in `production/qa/evidence/art/cellar_archer/model_sheet_raw.jpg`.

Cell 96 x 80, anchor [48, 79] (feet, bottom centre; torso centred on x).

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_cellar-archer_idle_strip02.png` | 2 | 3.33 | [300, 300] | True | `FHHFrB8nFe1heJhTUTic` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| move | `enemy_cellar-archer_move_strip04.png` | 4 | 10.0 | [100, 100, 100, 100] | True | `FHHFrB8nFe1heJhTUTic` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| windup | `enemy_cellar-archer_windup_strip02.png` | 2 | 2.67 | [300, 450] | False | `NbZV3Aa9HLrOViEicl9i` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| attack | `enemy_cellar-archer_attack_strip02.png` | 2 | 9.09 | [70, 150] | False | `NbZV3Aa9HLrOViEicl9i` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| hurt | `enemy_cellar-archer_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `odm1SaLe6XgkrEXpEzFd` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |
| death | `enemy_cellar-archer_death_strip03.png` | 3 | 4.62 | [100, 150, 400] | False | `odm1SaLe6XgkrEXpEzFd` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |

Settings: M ramp, `--lab 1 --cluster --emissive B3322F --rim CBBFB8`, scales 0.159 / 0.156 / 0.171. Tall bow survives as a thin Ink and Oak line; draw and release read well. The released arrow is the game's projectile, not baked in. Weak: cloak blotches, bow string is 1 px.

## mould_caster (Mould Caster (46 px))

Score **7.2** (P7.5 S8 T7.5 O6.5 C6.5 L6.5 V7.5 St7.5 A6 Or8). Model sheet generation `fcky9cQM20uY9AD6Wggb` (text to image, 3 poses: idle, move, attack), raw in `production/qa/evidence/art/mould_caster/model_sheet_raw.jpg`.

Cell 96 x 80, anchor [48, 79] (feet, bottom centre; torso centred on x).

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_mould-caster_idle_strip02.png` | 2 | 3.33 | [300, 300] | True | `Aoyp2SdyBrPhk0QEfD7M` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| move | `enemy_mould-caster_move_strip04.png` | 4 | 10.0 | [100, 100, 100, 100] | True | `Aoyp2SdyBrPhk0QEfD7M` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| windup | `enemy_mould-caster_windup_strip02.png` | 2 | 2.0 | [400, 600] | False | `IxQfNT9VmjfnjqUwMoSp` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| attack | `enemy_mould-caster_attack_strip02.png` | 2 | 9.09 | [70, 150] | False | `IxQfNT9VmjfnjqUwMoSp` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| hurt | `enemy_mould-caster_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `JWo5G8mXaQVyZWZx2Oh5` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |
| death | `enemy_mould-caster_death_strip03.png` | 3 | 4.62 | [100, 150, 400] | False | `JWo5G8mXaQVyZWZx2Oh5` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |

Settings: M ramp, `--lab 1 --cluster --emissive B3322F,DCD98E,B8B254 --rim CBBFB8`, scales 0.192 / 0.157 / 0.177. Spore sacs keep M5/M6 as emissive. The spore burst puffs from the generation were smaller than the figure filter and are not baked into attack (leave the burst to VFX). Weak: hood shadow and sacs merge at 46 px.

## barrel_brute (Barrel Brute, Act 1 elite (72 px))

Score **7.4** (P7.5 S8.5 T7.5 O7 C6.5 L7 V7.5 St7.5 A6.5 Or8). Model sheet generation `xqJG1eAaRI5PREw8bonu` (text to image, 3 poses: idle, move, attack), raw in `production/qa/evidence/art/barrel_brute/model_sheet_raw.jpg`.

Cell 160 x 112, anchor [80, 111] (feet, bottom centre; torso centred on x).

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_barrel-brute_idle_strip02.png` | 2 | 3.33 | [300, 300] | True | `3PGzAZUhUM7Ye2Rr6FQC` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| move | `enemy_barrel-brute_move_strip04.png` | 4 | 10.0 | [100, 100, 100, 100] | True | `3PGzAZUhUM7Ye2Rr6FQC` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| windup | `enemy_barrel-brute_windup_strip02.png` | 2 | 2.86 | [300, 400] | False | `AlKNNYWSGMB3Kxqtf9dn` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| attack | `enemy_barrel-brute_attack_strip02.png` | 2 | 9.09 | [70, 150] | False | `AlKNNYWSGMB3Kxqtf9dn` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| hurt | `enemy_barrel-brute_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `mnaQ9TFSks5A2xUPPoZA` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |
| death | `enemy_barrel-brute_death_strip03.png` | 3 | 4.62 | [100, 150, 400] | False | `mnaQ9TFSks5A2xUPPoZA` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |

Settings: M ramp, Gold F5 elite rim, `--lab 1 --cluster --smooth 1 --remap CBBFB8:8A8638,F4EDE1:CBBFB8`, scales 0.364 / 0.281 / 0.369. Dominant trait (walking barrel) clear at 1x. Barrel Slam tell = windup (barrel overhead). Barrel Roll and Charge have no dedicated rows (not in the six required animations).

## cellar_warden (The Cellar Warden, Act 1 boss (144 px))

Score **6.9** (P7 S8 T7.5 O6.5 C6 L6.5 V7 St7 A6.5 Or8). Model sheet generation `6JyfB86XrJ9Dba8fWsYs` (text to image, 3 poses: idle, move, attack), raw in `production/qa/evidence/art/cellar_warden/model_sheet_raw.jpg`.

Cell 320 x 224, anchor [160, 223] (feet, bottom centre; torso centred on x).

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `boss_cellar-warden_idle_strip02.png` | 2 | 3.33 | [300, 300] | True | `xjIqWKEucwPEFXAdOJb0` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| move | `boss_cellar-warden_move_strip03.png` | 3 | 10.0 | [100, 100, 100] | True | `xjIqWKEucwPEFXAdOJb0` | row of 6 (warden 5): idle x2 (breathing), then move cycle x4 (warden x3) |
| windup | `boss_cellar-warden_windup_strip02.png` | 2 | 3.33 | [250, 350] | False | `3Bw4C4OmuR9BFr9F5W8z` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| attack | `boss_cellar-warden_attack_strip02.png` | 2 | 9.09 | [70, 150] | False | `3Bw4C4OmuR9BFr9F5W8z` | row of 4: wind-up x2 (second frame carries a small red glint on the weapon), attack x2 (strike with flat cream crescent smear, impact) |
| hurt | `boss_cellar-warden_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `MVLYvhK2J4Xs82YK2LPP` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |
| death | `boss_cellar-warden_death_strip03.png` | 3 | 4.62 | [100, 150, 400] | False | `MVLYvhK2J4Xs82YK2LPP` | row of 5: hurt x2 (recoil, stagger), death x3 (collapse to lying flat) |

Settings: M ramp, Bone rim 2 px (`--rim-width 2`), redmean quantise, `--cluster --smooth 1 --remap B07444:988C94,D9A066:CBBFB8,85502F:6A5E6E` (mauve coat; Lab and plain quantising both turned it tan), scales 0.535 / 0.49 / 0.629. The attack row's swoosh touched the next figure: I drew a 5 px magenta separating line on the preview (`raw_separated.png` in evidence; `raw_original.jpg` beside it). Only Key Ring Sweep is drawn; Keg Toss, Shoulder Charge and Lockdown have no rows. Weak: coat texture noise at 144 px, coat value is high for a figure this large.

## Notes for code

- Anchor = feet at bottom centre of every cell; `SpriteLibrary.offset()` already handles it. Art faces right.
- `sprite.json` adds `frame_ms` per animation (art bible 5.5 timings). `SpriteLibrary` ignores it and uses the uniform `fps` (frames / total time); to honour uneven timings, set per-frame durations from `frame_ms`.
- Non-looping animations (jump, roll, attacks, heavy, cast, hurt, death, windup, attack) should hold their last frame; enemy windup holds its last frame for the rest of the tell.
- Hit flash (Candle) and the enemy tell flash are runtime modulation, not baked in.
- Newcomer body heights per animation are 43 to 48 px (poses), cell 128 x 80. Hurtboxes per art bible 5.1 scale.
