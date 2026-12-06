# Round 3 character checks (A1): observations, not verdicts

Allowed colours: master 32 plus the M (Cellar Mould) ramp. Each strip: off-palette
opaque pixels, alpha other than 0 or 255, canvas against cell x frames, lone pixels
(no 4-neighbour of the same colour; single-pixel Ink steps, 1 px rims and 2 px eyes
count here, so this column overstates noise), figure height per frame.

| entity | anim | file | size | frames | frame_ms | off-palette | semi-alpha | lone px | heights (px) |
|---|---|---|---|---|---|---|---|---|---|
| newcomer | idle | char_newcomer_idle_strip06.png | 768x80 | 6 | 150,150,150,150,150,150 | 0 | 0 | 266 | 47,48,48,48,47,47 |
| newcomer | run | char_newcomer_run_strip08.png | 1024x80 | 8 | 80,80,80,80,80,80,80,80 | 0 | 0 | 573 | 42,42,43,46,43,43,44,47 |
| newcomer | jump | char_newcomer_jump_strip04.png | 512x80 | 4 | 60,60,80,80 | 0 | 0 | 274 | 42,55,40,42 |
| newcomer | fall | char_newcomer_fall_strip02.png | 256x80 | 2 | 80,80 | 0 | 0 | 140 | 53,53 |
| newcomer | land | char_newcomer_land_strip02.png | 256x80 | 2 | 50,50 | 0 | 0 | 153 | 40,44 |
| newcomer | double_jump | char_newcomer_double-jump_strip04.png | 512x80 | 4 | 60,60,60,60 | 0 | 0 | 184 | 31,31,33,45 |
| newcomer | air_dash | char_newcomer_air-dash_strip03.png | 384x80 | 3 | 40,50,50 | 0 | 0 | 166 | 27,27,42 |
| newcomer | roll | char_newcomer_roll_strip06.png | 768x80 | 6 | 50,45,45,45,45,50 | 0 | 0 | 286 | 26,23,24,28,27,31 |
| newcomer | attack_1 | char_newcomer_shortsword-attack1_strip04.png | 512x80 | 4 | 50,80,80,80 | 0 | 0 | 312 | 50,61,41,41 |
| newcomer | attack_2 | char_newcomer_shortsword-attack2_strip04.png | 512x80 | 4 | 50,80,80,80 | 0 | 0 | 314 | 41,47,50,43 |
| newcomer | attack_3 | char_newcomer_shortsword-attack3_strip05.png | 640x80 | 5 | 80,100,90,90,80 | 0 | 0 | 352 | 40,41,37,40,41 |
| newcomer | heavy | char_newcomer_shortsword-heavy_strip08.png | 1024x80 | 8 | 90,90,80,60,60,120,110,110 | 0 | 0 | 535 | 38,44,60,48,56,35,38,41 |
| newcomer | cast | char_newcomer_cast_strip03.png | 384x80 | 3 | 80,120,150 | 0 | 0 | 242 | 45,46,44 |
| newcomer | hurt | char_newcomer_hurt_strip03.png | 384x80 | 3 | 50,100,100 | 0 | 0 | 173 | 49,49,39 |
| newcomer | death | char_newcomer_death_strip10.png | 1280x80 | 10 | 100,100,100,100,100,100,100,100,100,400 | 0 | 0 | 467 | 46,39,35,35,35,31,24,17,15,15 |
| rat_swarm | idle | enemy_rat_idle_strip04.png | 512x48 | 4 | 150,150,150,150 | 0 | 0 | 194 | 22,24,22,22 |
| rat_swarm | move | enemy_rat_move_strip06.png | 768x48 | 6 | 100,100,100,100,100,100 | 0 | 0 | 305 | 22,24,22,22,22,24 |
| rat_swarm | windup | enemy_rat_windup_strip04.png | 512x48 | 4 | 60,100,100,300 | 0 | 0 | 192 | 20,26,26,26 |
| rat_swarm | attack | enemy_rat_attack_strip04.png | 512x48 | 4 | 70,70,80,80 | 0 | 0 | 165 | 19,19,21,19 |
| rat_swarm | hurt | enemy_rat_hurt_strip02.png | 256x48 | 2 | 80,80 | 0 | 0 | 87 | 20,22 |
| rat_swarm | death | enemy_rat_death_strip07.png | 896x48 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 237 | 20,22,23,23,19,16,17 |
| cellar_grunt | idle | enemy_cellar-grunt_idle_strip04.png | 384x80 | 4 | 150,150,150,150 | 0 | 0 | 147 | 40,40,40,43 |
| cellar_grunt | move | enemy_cellar-grunt_move_strip06.png | 576x80 | 6 | 100,100,100,100,100,100 | 0 | 0 | 258 | 42,43,40,43,40,44 |
| cellar_grunt | windup | enemy_cellar-grunt_windup_strip04.png | 384x80 | 4 | 60,100,100,300 | 0 | 0 | 109 | 25,40,41,41 |
| cellar_grunt | attack | enemy_cellar-grunt_attack_strip04.png | 384x80 | 4 | 70,70,80,80 | 0 | 0 | 149 | 48,25,30,42 |
| cellar_grunt | hurt | enemy_cellar-grunt_hurt_strip02.png | 192x80 | 2 | 80,80 | 0 | 0 | 43 | 40,30 |
| cellar_grunt | death | enemy_cellar-grunt_death_strip07.png | 672x80 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 146 | 43,30,26,20,15,14,14 |
| cellar_archer | idle | enemy_cellar-archer_idle_strip04.png | 384x80 | 4 | 150,150,150,150 | 0 | 0 | 127 | 45,45,45,45 |
| cellar_archer | move | enemy_cellar-archer_move_strip06.png | 576x80 | 6 | 100,100,100,100,100,100 | 0 | 0 | 263 | 45,45,45,45,46,46 |
| cellar_archer | windup | enemy_cellar-archer_windup_strip04.png | 384x80 | 4 | 60,100,100,300 | 0 | 0 | 122 | 48,45,45,45 |
| cellar_archer | attack | enemy_cellar-archer_attack_strip04.png | 384x80 | 4 | 70,70,80,80 | 0 | 0 | 138 | 45,45,45,45 |
| cellar_archer | hurt | enemy_cellar-archer_hurt_strip02.png | 192x80 | 2 | 80,80 | 0 | 0 | 44 | 47,45 |
| cellar_archer | death | enemy_cellar-archer_death_strip07.png | 672x80 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 218 | 36,32,27,22,20,19,18 |
| mould_caster | idle | enemy_mould-caster_idle_strip04.png | 384x80 | 4 | 150,150,150,150 | 0 | 0 | 248 | 46,47,47,46 |
| mould_caster | move | enemy_mould-caster_move_strip06.png | 576x80 | 6 | 100,100,100,100,100,100 | 0 | 0 | 353 | 45,43,45,42,44,45 |
| mould_caster | windup | enemy_mould-caster_windup_strip04.png | 384x80 | 4 | 60,100,100,300 | 0 | 0 | 207 | 43,47,46,47 |
| mould_caster | attack | enemy_mould-caster_attack_strip04.png | 384x80 | 4 | 70,70,80,80 | 0 | 0 | 227 | 41,41,41,42 |
| mould_caster | hurt | enemy_mould-caster_hurt_strip02.png | 192x80 | 2 | 80,80 | 0 | 0 | 66 | 45,43 |
| mould_caster | death | enemy_mould-caster_death_strip07.png | 672x80 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 278 | 46,38,33,23,18,17,16 |
| barrel_brute | idle | enemy_barrel-brute_idle_strip04.png | 640x112 | 4 | 150,150,150,150 | 0 | 0 | 321 | 72,73,73,72 |
| barrel_brute | move | enemy_barrel-brute_move_strip06.png | 960x112 | 6 | 100,100,100,100,100,100 | 0 | 0 | 438 | 67,68,68,67,68,67 |
| barrel_brute | windup | enemy_barrel-brute_windup_strip04.png | 640x112 | 4 | 60,100,100,300 | 0 | 0 | 377 | 60,96,103,103 |
| barrel_brute | attack | enemy_barrel-brute_attack_strip04.png | 640x112 | 4 | 70,70,80,80 | 0 | 0 | 428 | 103,62,64,71 |
| barrel_brute | hurt | enemy_barrel-brute_hurt_strip02.png | 320x112 | 2 | 80,80 | 0 | 0 | 120 | 74,65 |
| barrel_brute | death | enemy_barrel-brute_death_strip07.png | 1120x112 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 486 | 68,50,54,63,33,34,34 |
| cellar_warden | idle | boss_cellar-warden_idle_strip08.png | 2560x224 | 8 | 120,120,120,120,120,120,120,120 | 0 | 0 | 584 | 143,144,144,144,144,144,144,144 |
| cellar_warden | move | boss_cellar-warden_move_strip06.png | 1920x224 | 6 | 100,100,100,100,100,100 | 0 | 0 | 495 | 146,148,148,146,148,146 |
| cellar_warden | windup | boss_cellar-warden_windup_strip04.png | 1280x224 | 4 | 60,120,140,300 | 0 | 0 | 512 | 124,180,194,192 |
| cellar_warden | attack | boss_cellar-warden_attack_strip04.png | 1280x224 | 4 | 70,70,80,120 | 0 | 0 | 455 | 193,114,125,129 |
| cellar_warden | hurt | boss_cellar-warden_hurt_strip02.png | 640x224 | 2 | 80,80 | 0 | 0 | 212 | 167,146 |
| cellar_warden | death | boss_cellar-warden_death_strip08.png | 2560x224 | 8 | 80,80,80,80,80,80,80,500 | 0 | 0 | 461 | 148,134,104,93,91,60,54,53 |

Totals: off-palette 0, semi-alpha 0.

## Volume lock (onion skin)

Spread across the frames of each looping animation: head = top row of the figure;
torso x / y = centroid of the band 25 to 60 % down the figure. The brief's target is
1 px for head and torso. Walk cycles bob by design, so their head spread is shown
for information.

| entity | anim | head spread | torso x spread | torso y spread |
|---|---|---|---|---|
| newcomer | idle | 1 | 2.0 | 1.2 |
| newcomer | run | 5 | 2.5 | 3.3 |
| rat_swarm | idle | 2 | 0.3 | 1.2 |
| rat_swarm | move | 2 | 1.9 | 1.2 |
| cellar_grunt | idle | 3 | 0.2 | 2.4 |
| cellar_grunt | move | 4 | 1.1 | 2.5 |
| cellar_archer | idle | 0 | 1.1 | 0.1 |
| cellar_archer | move | 1 | 0.4 | 0.9 |
| mould_caster | idle | 1 | 0.4 | 0.4 |
| mould_caster | move | 3 | 1.3 | 1.6 |
| barrel_brute | idle | 1 | 0.3 | 1.0 |
| barrel_brute | move | 1 | 1.9 | 0.7 |
| cellar_warden | idle | 1 | 0.7 | 0.3 |
| cellar_warden | move | 2 | 3.1 | 1.6 |

## Rim colour share (idle frame 0, % of opaque pixels)

| entity | rim colour | share |
|---|---|---|
| newcomer | #F2CF8C | 7.5 |
| rat_swarm | #CBBFB8 | 1.9 |
| cellar_grunt | #CBBFB8 | 6.7 |
| cellar_archer | #CBBFB8 | 8.4 |
| mould_caster | #CBBFB8 | 2.5 |
| barrel_brute | #F7A13B | 3.2 |
| cellar_warden | #DCD98E | 2.2 |
