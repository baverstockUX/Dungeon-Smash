# Round 2 character checks (A1): observations, not verdicts

Allowed colours: master 32 plus the M (Cellar Mould) ramp. Every strip is
checked for off-palette opaque pixels, alpha other than 0 or 255, canvas
size against cell x frames, and lone pixels (no 4-neighbour of the same colour).

| entity | anim | file | size | frames | frame_ms | off-palette | semi-alpha | lone px |
|---|---|---|---|---|---|---|---|---|
| newcomer | idle | char_newcomer_idle_strip06.png | 768x80 | 6 | 150,150,150,150,150,150 | 0 | 0 | 216 |
| newcomer | run | char_newcomer_run_strip08.png | 1024x80 | 8 | 80,80,80,80,80,80,80,80 | 0 | 0 | 509 |
| newcomer | jump | char_newcomer_jump_strip04.png | 512x80 | 4 | 60,60,80,80 | 0 | 0 | 252 |
| newcomer | fall | char_newcomer_fall_strip02.png | 256x80 | 2 | 80,80 | 0 | 0 | 127 |
| newcomer | land | char_newcomer_land_strip02.png | 256x80 | 2 | 50,50 | 0 | 0 | 134 |
| newcomer | double_jump | char_newcomer_double-jump_strip04.png | 512x80 | 4 | 60,60,60,60 | 0 | 0 | 158 |
| newcomer | air_dash | char_newcomer_air-dash_strip03.png | 384x80 | 3 | 40,50,50 | 0 | 0 | 157 |
| newcomer | roll | char_newcomer_roll_strip06.png | 768x80 | 6 | 50,45,45,45,45,50 | 0 | 0 | 265 |
| newcomer | attack_1 | char_newcomer_shortsword-attack1_strip04.png | 512x80 | 4 | 50,80,80,80 | 0 | 0 | 294 |
| newcomer | attack_2 | char_newcomer_shortsword-attack2_strip04.png | 512x80 | 4 | 50,80,80,80 | 0 | 0 | 294 |
| newcomer | attack_3 | char_newcomer_shortsword-attack3_strip05.png | 640x80 | 5 | 80,100,90,90,80 | 0 | 0 | 322 |
| newcomer | heavy | char_newcomer_shortsword-heavy_strip08.png | 1024x80 | 8 | 90,90,80,60,60,120,110,110 | 0 | 0 | 486 |
| newcomer | cast | char_newcomer_cast_strip03.png | 384x80 | 3 | 80,120,150 | 0 | 0 | 219 |
| newcomer | hurt | char_newcomer_hurt_strip03.png | 384x80 | 3 | 50,100,100 | 0 | 0 | 157 |
| newcomer | death | char_newcomer_death_strip10.png | 1280x80 | 10 | 100,100,100,100,100,100,100,100,100,400 | 0 | 0 | 416 |
| rat_swarm | idle | enemy_rat_idle_strip04.png | 512x48 | 4 | 150,150,150,150 | 0 | 0 | 189 |
| rat_swarm | move | enemy_rat_move_strip06.png | 768x48 | 6 | 100,100,100,100,100,100 | 0 | 0 | 303 |
| rat_swarm | windup | enemy_rat_windup_strip04.png | 512x48 | 4 | 60,100,100,300 | 0 | 0 | 205 |
| rat_swarm | attack | enemy_rat_attack_strip04.png | 512x48 | 4 | 70,70,80,80 | 0 | 0 | 162 |
| rat_swarm | hurt | enemy_rat_hurt_strip02.png | 256x48 | 2 | 80,80 | 0 | 0 | 72 |
| rat_swarm | death | enemy_rat_death_strip07.png | 896x48 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 252 |
| cellar_grunt | idle | enemy_cellar-grunt_idle_strip04.png | 384x80 | 4 | 150,150,150,150 | 0 | 0 | 139 |
| cellar_grunt | move | enemy_cellar-grunt_move_strip06.png | 576x80 | 6 | 100,100,100,100,100,100 | 0 | 0 | 202 |
| cellar_grunt | windup | enemy_cellar-grunt_windup_strip04.png | 384x80 | 4 | 60,100,100,300 | 0 | 0 | 99 |
| cellar_grunt | attack | enemy_cellar-grunt_attack_strip04.png | 384x80 | 4 | 70,70,80,80 | 0 | 0 | 126 |
| cellar_grunt | hurt | enemy_cellar-grunt_hurt_strip02.png | 192x80 | 2 | 80,80 | 0 | 0 | 49 |
| cellar_grunt | death | enemy_cellar-grunt_death_strip07.png | 672x80 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 155 |
| cellar_archer | idle | enemy_cellar-archer_idle_strip04.png | 384x80 | 4 | 150,150,150,150 | 0 | 0 | 110 |
| cellar_archer | move | enemy_cellar-archer_move_strip06.png | 576x80 | 6 | 100,100,100,100,100,100 | 0 | 0 | 231 |
| cellar_archer | windup | enemy_cellar-archer_windup_strip04.png | 384x80 | 4 | 60,100,100,300 | 0 | 0 | 111 |
| cellar_archer | attack | enemy_cellar-archer_attack_strip04.png | 384x80 | 4 | 70,70,80,80 | 0 | 0 | 129 |
| cellar_archer | hurt | enemy_cellar-archer_hurt_strip02.png | 192x80 | 2 | 80,80 | 0 | 0 | 63 |
| cellar_archer | death | enemy_cellar-archer_death_strip07.png | 672x80 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 209 |
| mould_caster | idle | enemy_mould-caster_idle_strip04.png | 384x80 | 4 | 150,150,150,150 | 0 | 0 | 205 |
| mould_caster | move | enemy_mould-caster_move_strip06.png | 576x80 | 6 | 100,100,100,100,100,100 | 0 | 0 | 301 |
| mould_caster | windup | enemy_mould-caster_windup_strip04.png | 384x80 | 4 | 60,100,100,300 | 0 | 0 | 199 |
| mould_caster | attack | enemy_mould-caster_attack_strip04.png | 384x80 | 4 | 70,70,80,80 | 0 | 0 | 165 |
| mould_caster | hurt | enemy_mould-caster_hurt_strip02.png | 192x80 | 2 | 80,80 | 0 | 0 | 92 |
| mould_caster | death | enemy_mould-caster_death_strip07.png | 672x80 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 202 |
| barrel_brute | idle | enemy_barrel-brute_idle_strip04.png | 640x112 | 4 | 150,150,150,150 | 0 | 0 | 265 |
| barrel_brute | move | enemy_barrel-brute_move_strip06.png | 960x112 | 6 | 100,100,100,100,100,100 | 0 | 0 | 338 |
| barrel_brute | windup | enemy_barrel-brute_windup_strip04.png | 640x112 | 4 | 60,100,100,300 | 0 | 0 | 393 |
| barrel_brute | attack | enemy_barrel-brute_attack_strip04.png | 640x112 | 4 | 70,70,80,80 | 0 | 0 | 346 |
| barrel_brute | hurt | enemy_barrel-brute_hurt_strip02.png | 320x112 | 2 | 80,80 | 0 | 0 | 102 |
| barrel_brute | death | enemy_barrel-brute_death_strip07.png | 1120x112 | 7 | 80,80,80,80,80,80,400 | 0 | 0 | 364 |
| cellar_warden | idle | boss_cellar-warden_idle_strip08.png | 2560x224 | 8 | 120,120,120,120,120,120,120,120 | 0 | 0 | 782 |
| cellar_warden | move | boss_cellar-warden_move_strip06.png | 1920x224 | 6 | 100,100,100,100,100,100 | 0 | 0 | 747 |
| cellar_warden | windup | boss_cellar-warden_windup_strip04.png | 1280x224 | 4 | 60,120,140,300 | 0 | 0 | 593 |
| cellar_warden | attack | boss_cellar-warden_attack_strip04.png | 1280x224 | 4 | 70,70,80,120 | 0 | 0 | 546 |
| cellar_warden | hurt | boss_cellar-warden_hurt_strip02.png | 640x224 | 2 | 80,80 | 0 | 0 | 236 |
| cellar_warden | death | boss_cellar-warden_death_strip08.png | 2560x224 | 8 | 80,80,80,80,80,80,80,500 | 0 | 0 | 585 |

Totals: off-palette 0, semi-alpha 0.
