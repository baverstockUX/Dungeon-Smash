# Art manifest: characters (A1)

Producer A1, round 2, 2026-12-06. Game files under `assets/art/sprites/<id>/` (one horizontal strip per animation plus `sprite.json`, read by `SpriteLibrary`). Evidence per animation under `production/qa/evidence/art/<id>_<anim>/`: `raw.jpg` (the generator preview the strip came from), the processed strip, `preview_4x.png` on Umbra N3 #2E2536, `contact.png` (frames side by side, 4x, Dusk baseline guide drawn outside the sprite), `anim_4x.gif` at the `frame_ms` timings. Per entity `production/qa/evidence/art/<id>/contact_all.png` (every animation) and `model_sheet_raw.jpg`. Line-up `production/qa/evidence/art/lineup_act1_{1x,4x}.png` and over the Act 1 far and mid layers `lineup_act1_on_bg_{1x,3x}.png`. Automated checks `production/qa/evidence/art/check_characters_round2.md`: 0 off-palette pixels, 0 semi-transparent pixels, every canvas equals cell x frames.

## Generation record

- Flow `Ay2WVHoMn4j9cDIiTjGq`, model gpt-image-2.5-sunburst, `generations_count` 1 every time. **Round 2: 29 generations of the 60 allowed** (Newcomer 10 including 2 idle tests, enemy model rows 6, enemy action rows 13). No retries, no failures. Full log with node, session and reference ids: `assets/art/_wip/a1_r2/gens_r2.log`.
- Newcomer: R2-1 is an edit of the round 1 model sheet (node `nwl1gUblFd8KxpDlODcO`); R2-3 (node `auN35qofoae8Mn6O5LdI`) became the pinned reference, passed as `connect_from` to R2-4 to R2-10. Enemies: each model row (sheet a, text to image) is the `connect_from` reference for that enemy's action rows.
- Prompt = "Change: <row below>" + "Preserve: identity, outfit, colours, proportions, pixel style, background" + the chunky block (`assets/art/_wip/prompts/r2/chunky_block.txt`; the enemies use `flat_block.txt`) + the subject block (`prompts/r2/<id>_subject.txt`) + `style_tail.txt` (style, magenta background, negatives). No names of games, studios or artists.
- Root cause of round 1's mottle: the generator drew at high detail and the downscale averaged it into speckle. Round 2 asks for chunky, low-resolution pixel art with few flat shapes and three tones per material, so the source already sits near the target resolution.

## Pipeline (reproducible)

`tools/asset-pipeline/matpix.py` (new, material-aware): median filter at source resolution; CIELAB classification of every pixel into the entity's materials (`assets/art/_wip/a1_r2/<id>.json`: reference colours and a palette ramp per material); per-block majority vote (Ink and emissive win ties); tones from each material's median lightness, majority-smoothed, top light; 2 px minimum clusters; selective interior outline; Ink outer outline (drawn outside thin materials such as blades and bows); flat-run rim light in the bible's rim colour; island removal; optional head lock (a hand-drawn model head pasted on every upright Newcomer frame). Scale per sheet from a reference frame's height or from the median area of the torso material. `sprite_strip.py` now attaches detached fragments (orbs, sparks) to the nearest figure in x and y, and matpix keeps row membership from the row's first figure (an orb between rows no longer merges the rows). `pixelize.py` is unchanged.

`assets/art/_wip/a1_r2/build.py <id>` runs matpix on every sheet in `specs.py`, cuts the animations, applies the effects (Candle flash frame, F3 glint star, crescent smear, streak, orb), writes the strips, `sprite.json` and the evidence. `evidence_r2.py` writes the checks, line-up and contact sheets; `manifest_r2.py` writes this file.

## Scoring key

Own honest scores against Appendix A, criteria in order: P palette, S silhouette, T scale/technical, O outline, C cleanliness, L light/form, V value, St set consistency, A animation, Or originality. None reaches the 8.0 ship bar by my own reading except the Newcomer's palette and silhouette lines; the critics decide.

## newcomer (The Newcomer (player, about 46 px))

Score **7.8** (P8.5 S8 T8 O7.5 C7.5 L7.5 V8 St8 A7.5 Or8).

Cell 128 x 80, anchor [64, 79] (feet, bottom centre). Config `assets/art/_wip/a1_r2/newcomer.json`.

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

Fixed since round 1: frame counts now meet art bible 5.5 (idle 6, run 8, roll 6, attack 3 5, heavy 8, hurt 3 with a Candle flash frame, death 10); the scarf is Honey W5 with Tan shadow and Straw tips (no Gold); one hand-drawn model head (`newcomer_head_hand.png`, Dusk hair, Straw rim) is pasted on every upright frame, so hair colour and head size no longer drift; mottle gone (median filter, per-material ramps, 2 px clusters). New: land, double_jump, air_dash. Weak: the run is a 4-pose cycle drawn twice (frames 4 to 7 near copies of 0 to 3); death holds two frames; the attack stances are 41 to 43 px against 46 idle; tumbling frames (roll, hurt, death) keep their own head, 2 to 3 px larger than the model head.

## cellar_grunt (Cellar Grunt (40 px))

Score **7.2** (P8 S7.5 T7.5 O7 C7.5 L7 V7.5 St7.5 A6.5 Or7).

Cell 96 x 80, anchor [48, 79] (feet, bottom centre). Config `assets/art/_wip/a1_r2/cellar_grunt.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_cellar-grunt_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `Dso53Nx7qfQWf1IsGFFM` (R2-11) | row of 4 idle breathing frames, then 6-frame walk cycle |
| move | `enemy_cellar-grunt_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `Dso53Nx7qfQWf1IsGFFM` (R2-11) | row of 4 idle breathing frames, then 6-frame walk cycle |
| windup | `enemy_cellar-grunt_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `rugqZH27Hr0IiFTSi36m` (R2-17) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| attack | `enemy_cellar-grunt_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `rugqZH27Hr0IiFTSi36m` (R2-17) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| hurt | `enemy_cellar-grunt_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `3I7hSRgcZ988E9YfbFRH` (R2-18) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |
| death | `enemy_cellar-grunt_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `3I7hSRgcZ988E9YfbFRH` (R2-18) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |

Single club-carrying silhouette, Mould M3 to M5 skin with Bone rim on top. Tell: Candle flash, wind-up, club overhead, then the F3 glint frame held 300 ms (the generated sparkle plus a 2 px F3 star at the club's top). Attack frame 1 carries a tapered Candle and Bone crescent. Weak: the club-back tell pose is low and wide, so the flash frame reads as a crouch; the head is small for 40 px; idle breathing is subtle (four near frames).

## cellar_archer (Cellar Archer (44 px))

Score **6.8** (P8 S6.5 T7 O7 C7 L6.5 V7 St7 A6.5 Or7).

Cell 96 x 80, anchor [48, 79] (feet, bottom centre). Config `assets/art/_wip/a1_r2/cellar_archer.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_cellar-archer_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `80LnyCB24fxefubPxvPG` (R2-12) | row of 4 idle breathing frames, then 6-frame walk cycle |
| move | `enemy_cellar-archer_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `80LnyCB24fxefubPxvPG` (R2-12) | row of 4 idle breathing frames, then 6-frame walk cycle |
| windup | `enemy_cellar-archer_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `2llPWHYN8toeu9gMQOh4` (R2-19) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| attack | `enemy_cellar-archer_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `2llPWHYN8toeu9gMQOh4` (R2-19) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| hurt | `enemy_cellar-archer_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `EY1aZVqYgzCboFJKgft2` (R2-20) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |
| death | `enemy_cellar-archer_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `EY1aZVqYgzCboFJKgft2` (R2-20) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |

Slender leather-clad archer with a Honey and Tan bow on the front side; the bow is present in every frame (round 1 lost it). Distinct from the caster in silhouette (thin, vertical bow line) and colour (brown and grey, against the green hooded caster). Weak: the body is only 19 to 23 px wide, so the face and quiver are 2 to 3 px details; the drawn bowstring is lost in processing (a thin pale line in the source), and the tell glint sits on the bow tip rather than an arrowhead; attack frames 3 and 4 bend the bow into short pieces.

## mould_caster (Mould Caster (46 px))

Score **7.0** (P8 S7.5 T7 O7 C7 L6.5 V6.5 St7.5 A6.5 Or7.5).

Cell 96 x 80, anchor [48, 79] (feet, bottom centre). Config `assets/art/_wip/a1_r2/mould_caster.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_mould-caster_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `fnzHgdOjiW40OhOZ6EXk` (R2-13) | row of 4 idle breathing frames, then 6-frame walk cycle |
| move | `enemy_mould-caster_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `fnzHgdOjiW40OhOZ6EXk` (R2-13) | row of 4 idle breathing frames, then 6-frame walk cycle |
| windup | `enemy_mould-caster_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `2jb9Sa0OIFdDTa0JpvqI` (R2-21) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| attack | `enemy_mould-caster_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `2jb9Sa0OIFdDTa0JpvqI` (R2-21) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| hurt | `enemy_mould-caster_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `6YFaA7H5zzkIgcJrCfXI` (R2-22) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |
| death | `enemy_mould-caster_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `6YFaA7H5zzkIgcJrCfXI` (R2-22) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |

Hooded robe with glowing Mould sacs (emissive M4 to M6); arms raised for the tell, the glint is a 3 px F3 star on the top sac. Attack frame 2 throws a Mould orb with an F3 rim. The hurt recoil is scaled on its own (it was drawn larger). Weak: the robe is dark M1 to M3 and close in value to the Act 1 walls; the eye is a 3 x 4 F3 patch, larger than the bible's 1 to 2 px eye; walk cycle bobs little.

## rat_swarm (Rat Swarm (a pack of 3, about 22 px))

Score **6.3** (P8 S6 T6.5 O6.5 C6 L6 V6.5 St7 A6 Or6.5).

Cell 128 x 48, anchor [64, 47] (feet, bottom centre). Config `assets/art/_wip/a1_r2/rat_swarm.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_rat_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `J5eMtZ9NpTc8NxUS7GMC` (R2-14) | row of 4 idle breathing frames, then 6-frame walk cycle |
| move | `enemy_rat_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `J5eMtZ9NpTc8NxUS7GMC` (R2-14) | row of 4 idle breathing frames, then 6-frame walk cycle |
| windup | `enemy_rat_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `uipBf9YhlX3culYwmi6w` (R2-23) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| attack | `enemy_rat_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `uipBf9YhlX3culYwmi6w` (R2-23) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| hurt | `enemy_rat_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `TJSjqhxXgTeaoE2Jp0VI` (R2-24) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |
| death | `enemy_rat_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `TJSjqhxXgTeaoE2Jp0VI` (R2-24) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |

Now a pack of three overlapping rats as one sprite (round 1: one rat). Cell changed to 128 x 48, anchor [64, 47] (was 64 x 32); sprite.json updated. Idle and walk rows are scaled separately (the walk row was drawn smaller). Weak: at 22 px the three bodies merge into one brown mass with three heads, tails and F3 eyes; the eyes are 2 to 3 px blobs; the tell reads mostly through the flash and the snout glint.

## barrel_brute (Barrel Brute, Act 1 elite (72 px))

Score **7.4** (P8 S8 T7.5 O7 C7.5 L7.5 V7.5 St7.5 A6.5 Or7.5).

Cell 160 x 112, anchor [80, 111] (feet, bottom centre). Config `assets/art/_wip/a1_r2/barrel_brute.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `enemy_barrel-brute_idle_strip04.png` | 4 | 6.67 | [150, 150, 150, 150] | True | `iX74TYTaLKundkhgUUhC` (R2-15) | row of 4 idle breathing frames, then 6-frame walk cycle |
| move | `enemy_barrel-brute_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `iX74TYTaLKundkhgUUhC` (R2-15) | row of 4 idle breathing frames, then 6-frame walk cycle |
| windup | `enemy_barrel-brute_windup_strip04.png` | 4 | 7.14 | [60, 100, 100, 300] | False | `nTmUxa7sT2RQIIQnBcJB` (R2-25) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| attack | `enemy_barrel-brute_attack_strip04.png` | 4 | 13.33 | [70, 70, 80, 80] | False | `nTmUxa7sT2RQIIQnBcJB` (R2-25) | row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2) |
| hurt | `enemy_barrel-brute_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `lsuntVMzvNOTnRC3fvUP` (R2-26) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |
| death | `enemy_barrel-brute_death_strip07.png` | 7 | 7.95 | [80, 80, 80, 80, 80, 80, 400] | False | `lsuntVMzvNOTnRC3fvUP` (R2-26) | row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still) |

Mould-skinned brute wearing a hooped barrel, Gold F7A13B elite rim on the barrel top. Tell: Candle flash, fists raised, then a 3 px F3 star on the top fist held 300 ms (the generated red sparkle also stays on the chest). Death sheds staves and a hoop. Weak: no smear on the slam; hurt frame 1 and the first death frames are drawn a little smaller than the idle (scale set from the hurt frame); the barrel's grain is two flat tones.

## cellar_warden (The Cellar Warden, Act 1 boss (144 px))

Score **7.3** (P8 S8 T7.5 O7 C7 L7 V7.5 St7.5 A7 Or7.5).

Cell 320 x 224, anchor [160, 223] (feet, bottom centre). Config `assets/art/_wip/a1_r2/cellar_warden.json`.

| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |
|:-|:-|:-|:-|:-|:-|:-|:-|
| idle | `boss_cellar-warden_idle_strip08.png` | 8 | 8.33 | [120, 120, 120, 120, 120, 120, 120, 120] | True | `GaAEyFPAPsDTXHBxsKa5` (R2-16) | row of 8 idle frames (breathing, key ring swaying in the front hand) |
| move | `boss_cellar-warden_move_strip06.png` | 6 | 10.0 | [100, 100, 100, 100, 100, 100] | True | `3RqKVyh9t4bufQcEXVGq` (R2-28) | two rows of 4: 6-frame heavy walk, 2 hurt frames |
| windup | `boss_cellar-warden_windup_strip04.png` | 4 | 6.45 | [60, 120, 140, 300] | False | `OwiWdE3ViyuTr0XJ1be2` (R2-27) | two rows of 4: tell (crouch, swing the key ring back, overhead, overhead with red glint), slam attack (smash down with smear, impact, drag, recover) |
| attack | `boss_cellar-warden_attack_strip04.png` | 4 | 11.76 | [70, 70, 80, 120] | False | `OwiWdE3ViyuTr0XJ1be2` (R2-27) | two rows of 4: tell (crouch, swing the key ring back, overhead, overhead with red glint), slam attack (smash down with smear, impact, drag, recover) |
| hurt | `boss_cellar-warden_hurt_strip02.png` | 2 | 12.5 | [80, 80] | False | `3RqKVyh9t4bufQcEXVGq` (R2-28) | two rows of 4: 6-frame heavy walk, 2 hurt frames |
| death | `boss_cellar-warden_death_strip08.png` | 8 | 7.55 | [80, 80, 80, 80, 80, 80, 80, 500] | False | `qVJrocHoLjUSsh7bkS9R` (R2-29) | two rows of 4: 8-frame death (stagger, kneel, fall, lie still, keys dropped) |

Gaoler in a mouldy coat with a ring of keys; the keys stay in the front hand in every frame (round 1 swapped hands). Idle 8 at 120 ms; boss rim is 2 px M6. Tell (special attack): Candle flash, swing back, overhead, then a 4 px F3 star on the keys held 300 ms, 620 ms in total (bible: 500 ms or more). Slam frame 1 carries a large tapered crescent. Weak: one special move only (the bible asks a tell per special: more specials need more rows); coat folds are broad flat shapes, a little plain at 144 px; the death's final frames keep the bent key ring as a small grey tangle.

## Notes for code

- Anchor = feet at bottom centre of every cell; `SpriteLibrary.offset()` handles it. Art faces right.
- `SpriteLibrary` reads only `fps` (frames / total time) and ignores `frame_ms`, so uneven timings play evenly: the tell's 300 ms glint frame plays at the average rate. To honour the bible's timings, set per-frame durations from `frame_ms` (SpriteFrames `add_frame(anim, tex, duration)` with duration = frame_ms / average).
- The Candle flash frames (hurt frame 1, windup frame 1) and the F3 tell glint (last windup frame) are now baked into the strips. A runtime hit flash on top is optional.
- Non-looping animations hold their last frame; the windup's last frame is the glint, hold it for the rest of the tell.
- Rat swarm cell changed from 64 x 32 to 128 x 48 (anchor [64, 47]); hurtboxes sized from the old cell need widening. All other cells and anchors are unchanged. File names gained frame counts (for example `enemy_cellar-grunt_idle_strip04.png`); code reads them from sprite.json.
- Extra Newcomer animations `land`, `double_jump`, `air_dash` are available; unused names are harmless.
