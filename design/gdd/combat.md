# Combat

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every hit lands (primary); The dice tell the story (crits and fumbles per swing)

## Summary

The player's offence and the damage rules in both directions: per-weapon light combos and heavy attacks (timings, damage, knockback, lunge, hit-stop), spells and mana, the damage formula with stat scaling and d20 crits, enemy hit reactions, damage the player takes, invulnerability, arrow cutting and hit feedback.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` · Key deps: `Player Controller`, `d20 Resolution`, `Enemies`, `Weapons and Relics`

## Overview

Combat is real-time melee with one spell slot. Each weapon has a light combo (2 to 5 hits) and one heavy attack, every move split into startup, active and recovery. A hit lands whenever the active hitbox overlaps an enemy hurtbox; a d20 rolled on the first active frame (`design/gdd/d20-resolution.md`) decides whether it is a crit, a normal hit or a fumble. Damage scales with the weapon's stat weights. Enemies stagger and fly back on hit unless their poise holds. The Shortsword's numbers are the feel prototype's: times and damage unchanged, distances, speeds and knockback doubled for the 48 px Newcomer (`player-controller.md` R15); the other four weapons are tuned against it by damage per second (F4). This doc is the single owner of every weapon's move data (R6) and every spell's numbers (R7); `weapons-and-relics.md` owns weapon identity, traits, tiers, unlocks and acquisition and quotes this doc for numbers.

## Player Fantasy

"Every swing has weight and every crit is a little celebration." Hits freeze the world for a heartbeat, enemies flinch and skid, and a natural 20 shakes the screen in gold. The player should feel that reading a tell and striking first is always rewarded, and that the dice add spice, not chaos.

## Detailed Design

### Core Rules

**R1. Move phases.** Startup (no hitbox), active (hitbox live, lunge applied on first frame, d20 rolled on first frame), recovery (no hitbox; jump or dash cancels). Movement during attacks is in `design/gdd/player-controller.md` R10.

**R2. Light combo.** Attack input from neutral starts hit 1. Attack input during active or recovery of light hit n (not startup) queues hit n+1. A queued hit starts on the first frame of recovery (recovery is skipped). If recovery ends with nothing queued, the combo resets. After the last hit the combo always resets; the next input starts hit 1.

**R3. Heavy attack.** Heavy input from neutral only (not during a light combo). One hit, bigger knockback, more stagger.

**R4. Hits.** Each swing damages each enemy at most once (a hit list per swing). There is no target cap. Hits apply on the frame of overlap; hitboxes are rectangles mirrored by facing.

**R5. The roll.** One d20 per swing (d20-resolution.md R4). Crit: damage x2, knockback x1.5, hit-stop x2.5, shake +4 px. Fumble: damage x0.5, knockback 0, no stagger, no hit-stop, no shake. The roll is consumed even if the swing hits nothing.

**R6. Weapon move table** (canonical for all five weapons; times in s; knock in px/s as (x away from player, y); hitbox w x h px; offset from feet (x forward, y up negative); stop = hit-stop s; shake in screen px (not doubled); lunge px/s). Distances, knockback and lunges are the prototype-scale values doubled for the 48 px Newcomer.

| Weapon | Move | Start | Active | Recov | Dmg | Knock | Hitbox | Offset | Stop | Shake | Lunge |
| - | - | - | - | - | - | - | - | - | - | - | - |
| Shortsword | L1, L2 | 0.05 | 0.08 | 0.16 | 10 | 220, -120 | 64 x 44 | 32, -28 | 0.045 | 1.5 | 120 |
| Shortsword | L3 | 0.08 | 0.10 | 0.26 | 20 | 480, -300 | 72 x 52 | 36, -30 | 0.08 | 3.0 | 220 |
| Shortsword | Heavy | 0.26 | 0.12 | 0.34 | 35 | 640, -380 | 88 x 60 | 40, -32 | 0.11 | 5.0 | 300 |
| Warhammer | L1 | 0.14 | 0.10 | 0.26 | 18 | 340, -180 | 76 x 52 | 38, -30 | 0.07 | 2.5 | 100 |
| Warhammer | L2 | 0.18 | 0.12 | 0.40 | 30 | 600, -360 | 88 x 60 | 42, -32 | 0.11 | 4.5 | 180 |
| Warhammer | Heavy | 0.40 | 0.14 | 0.42 | 60 | 840, -480 | 104 x 68 | 44, -34 | 0.14 | 7.0 | 240 |
| Twin Daggers | L1 to L4 | 0.04 | 0.06 | 0.12 | 6 | 120, -60 | 52 x 40 | 26, -28 | 0.03 | 1.0 | 100 |
| Twin Daggers | L5 | 0.06 | 0.08 | 0.24 | 16 | 400, -260 | 60 x 48 | 30, -28 | 0.07 | 2.5 | 200 |
| Twin Daggers | Heavy | 0.18 | 0.10 | 0.28 | 26 | 520, -240 | 68 x 44 | 34, -26 | 0.09 | 3.5 | 360 |
| Spear | L1, L2 | 0.07 | 0.08 | 0.18 | 11 | 260, -80 | 96 x 28 | 52, -28 | 0.045 | 1.5 | 80 |
| Spear | L3 | 0.10 | 0.10 | 0.30 | 20 | 520, -200 | 108 x 32 | 58, -28 | 0.08 | 3.0 | 180 |
| Spear | Heavy | 0.30 | 0.14 | 0.36 | 34 | 680, -240 | 128 x 32 | 68, -28 | 0.11 | 5.0 | 260 |
| Spear | Pogo (air, `move_down` + attack) | 0.04 | 0.15 | 0.10 | 12 | 0, 240 | 40 x 32 | 0, 16 | 0.045 | 1.5 | none; on hit vertical velocity set to -600 |
| Oak Staff | L1, L2 | 0.06 | 0.08 | 0.18 | 7 | 200, -100 | 60 x 44 | 30, -28 | 0.04 | 1.2 | 80 |
| Oak Staff | L3 | 0.09 | 0.10 | 0.28 | 14 | 440, -280 | 68 x 52 | 34, -30 | 0.07 | 2.5 | 160 |
| Oak Staff | Heavy (Staff Sweep) | 0.28 | 0.12 | 0.36 | 26 | 600, -400 | 92 x 60, mirrored behind as well | 42, -32 | 0.10 | 4.5 | 220 |

Weapon identity (rationale for each row is the DPS table in F4; traits are owned by `weapons-and-relics.md`): Shortsword is the prototype baseline with no specialty. Warhammer trades speed for the biggest single hits, knockback and stagger, scales on Might only, and slows the run to 270 px/s while equipped. Twin Daggers hit five times (five crit chances per combo) with short reach and light knockback, scale on Finesse, and widen crit range by 1. Spear reaches 50% further (96 px against 64 px) for about 8% less DPS; its Pogo (new row, to be confirmed in a feel pass) bounces the player and refreshes the double jump on hit. Oak Staff is weak in melee (65% of baseline DPS) but grants spell power +50% (Q 0.5 in F2) and restores 2 mana per melee hit. Stat weights per weapon (F1): Shortsword Might 0.5 / Finesse 0.5; Warhammer Might 1.0; Twin Daggers Finesse 1.0; Spear Finesse 0.6 / Might 0.4; Oak Staff Wits 1.0. Weapon acquisition, tiers, forge upgrades and swap rules are in `design/gdd/weapons-and-relics.md`.

**R7. Spells.** One slot. Mana max per F3, regenerates 5 per second at all times, including during casts. Cast input with enough mana enters Cast (player-controller.md); mana is spent when the cast completes; a dash during cast cancels it with no mana spent. Damaging spells roll one d20 at the moment damage is created (Firebolt at launch, Frost Nova at release).

| Spell | Cost | Cast time | Effect |
| - | - | - | - |
| Firebolt | 25 | 0.20 s | Projectile 600 px/s, 16 px radius, 1.5 s life (900 px), base damage 22, knock (300, -120), stops on first enemy or wall; counts as fire damage |
| Frost Nova | 40 | 0.30 s | Circle radius 112 px on the player, base damage 14, freezes enemies 1.2 s (no knockback); bosses are slowed 50% for 1.2 s instead |
| Ward | 35 | 0.15 s | Shield absorbing 20 x SP damage, lasts 5 s or until used up |
| Blink | 20 | instant | Teleport 160 px in input direction (facing if none), stopping at the first solid tile; 0.15 s invulnerable |

This table is the only spell table; spells have no cooldown beyond their cast time and mana cost. `weapons-and-relics.md` owns where scrolls come from.

**R8. Enemy hit reactions.** On a non-fumble hit: enemy flashes white 0.12 s; velocity set to the final knockback (F5); stagger points added (F6). If the enemy's poise breaks (or it has poise 0) it enters stagger for F5's time: its current wind-up or attack is cancelled and its attack cooldown is set to at least 0.35 s (prototype). Poise, knock multiplier and damage-taken multiplier per enemy are in `design/gdd/enemies.md`. Fumbles still deal damage and flash, nothing else.

**R9. Damage to the player.** Enemy attacks deal their authored damage (enemies.md) through F7. A hit applies only if the player is not invulnerable. Ward absorbs first; a hit fully absorbed by Ward gives 0.4 s invulnerability and no stun or knockback. A hit that reaches HP triggers Hurt (player-controller.md R11), hit-stop 0.09 s, shake 5 px and a red puff. There is no contact damage from touching enemies unless an enemy authors a body attack.

**R10. Invulnerability sources.**

| Source | Duration |
| - | - |
| Ground roll | 0.28 s (full roll) |
| Air dash | 0.10 to 0.14 s (player-controller.md F3) |
| After taking damage | 0.8 s |
| After a Ward-absorbed hit | 0.4 s |
| Blink | 0.15 s |
| Last Stand perk trigger | 1.0 s (`design/gdd/progression.md`) |

Overlapping sources do not add; the longest remaining time applies.

**R11. Arrow cutting.** Any enemy projectile flagged `cuttable` (arrows, thrown bottles; not spell blasts or Mould spores) is destroyed when its centre is inside an active player hitbox: pale blue spark and a "tink" sound. It works for light and heavy moves of every weapon, regardless of the d20 result (the roll decides damage, never whether a hit lands). The Deflection perk reflects instead (progression.md).

**R12. Hit feedback.**
- **Hit-stop**: the whole game world freezes (UI and audio continue) for the move's stop value; crit x2.5; capped at 0.30 s. A new hit-stop during one replaces the remaining time only if longer (never summed).
- **Shake**: amplitude in px added per hit, capped at 8 px, halving every 0.06 s. Scaled by the Screen Shake setting (0 to 100%) in `design/gdd/hud-and-menus.md`.
- **Flash**: enemy sprite pure white for 0.12 s.
- **Sparks**: normal hit pale yellow; hit while a temporary damage buff is active pale blue; crit gold spark plus a 12-particle gold puff plus the crit text; fumble shows no spark, only grey "Fumble..." text.
- **Text**: crit and fumble text per d20-resolution.md R10, shown for 0.8 s (`hud-and-menus.md` rule 4) and rising 12 px (art bible section 7).

### States and Transitions

Attack and Cast are states of the player controller (`design/gdd/player-controller.md`). Combat adds these per-swing sub-states:

| Swing state | Enters | Exits |
| - | - | - |
| Startup | Input accepted | Active after `startup` s |
| Active | Startup ends: lunge, d20 roll, hit list cleared | Recovery after `active` s |
| Recovery | Active ends | Next light hit (queued), neutral after `recovery` s, or cancel by jump or dash |

Enemy reaction states (owned by enemies.md, triggered here): Normal, Staggered, Frozen, Dead.

### Interactions with Other Systems

- **d20** gives crit, normal or fumble and the natural per swing or damaging spell.
- **Enemies** supply hurtboxes, poise, `knock_mult`, `damage_taken_mult`, attack damage and `cuttable` projectiles; receive `take_hit(damage, knock, stagger_points)`.
- **Progression** receives `enemy_killed(enemy_id)` for XP; supplies perk modifiers.
- **Weapons and Relics** select the move table row set and supply damage, crit and spell modifiers.
- **Run Economy** (`design/gdd/run-economy.md`) receives `enemy_killed` for gold drops.
- **HUD** shows HP, mana, spell icon, crit and fumble text, optional damage numbers.

## Formulas

### F1. Outgoing damage

`D = clamp(round(B x S x (1 + P) x G x R x T), 1, 999)`; `S = 1 + 0.10 x (w_M x M + w_F x F + w_W x W) + h x 0.05 x M`; `G = 1 + 0.15 x tier`

| Symbol | Type | Range | Description |
| - | - | - | - |
| B | int | 6 to 60 | Move base damage (R6) |
| w_M, w_F, w_W | float | 0 to 1, sum 1 | Weapon stat weights (R6) |
| M, F, W | int | -1 to +5 | Might, Finesse, Wits modifiers |
| h | int | 0 or 1 | 1 for heavy attacks (shared brief: Might boosts heavies) |
| S | float | 0.85 to 1.75 | Stat scale |
| P | float | -0.25 to +1.00 (clamped) | Sum of percentage bonuses: perks, relics, event conditions, Fortune boons and banes |
| G | float | 1.00 to 1.45 | Weapon tier factor, tier 0 to 3 (`weapons-and-relics.md`; Hearth, Whet, Brenna's Masterwork). Outside the P cap on purpose |
| R | float | 0.5, 1.0, 2.0 (2.5 with Brutal Critical; fumble 1.0 with Graceful Recovery) | d20 result multiplier |
| T | float | 0.5 to 1.5 | Enemy damage-taken multiplier (enemies.md) |
| D | int | 1 to 999 | Damage dealt |

Output range: minimum 1 (clamped: Dagger hit 6 x 0.9 x 0.75 x 0.5 x 0.5 = 1.0); unclamped maximum 60 x 1.75 x 2.0 x 1.45 x 2.5 x 1.5 = 1142 (Warhammer heavy, Might +5, all bonuses, tier 3, Brutal crit, weak enemy), clamped to 999. No enemy authors T above 1.0 at launch (`enemies.md`), so the practical maximum is 761.

Example: Shortsword L3, tier 0, Might +2, Finesse +1, one Keen Edge (+8%), crit, T 1.0. S = 1 + 0.10 x (0.5 x 2 + 0.5 x 1) = 1.15. D = round(20 x 1.15 x 1.08 x 1.0 x 2.0) = round(49.68) = 50. Second example: Warhammer heavy, Might +3, tier 1, no bonuses, normal roll: S = 1 + 0.30 + 0.15 = 1.45; D = round(60 x 1.45 x 1.15) = round(100.05) = 100; a crit gives 200.

### F2. Spell damage and power

`SP = (1 + 0.10 x W) x (1 + Q)`; `D_spell = clamp(round(B_spell x SP x R x T), 1, 999)`

| Symbol | Type | Range | Description |
| - | - | - | - |
| W | int | -1 to +5 | Wits modifier |
| Q | float | 0 to 1.0 | Spell power bonuses (Oak Staff 0.5, relics) |
| SP | float | 0.9 to 3.0 | Spell power (also scales Ward absorb) |
| B_spell | int | 14 or 22 | Frost Nova or Firebolt base |

Example: Oak Staff, Wits +3, Firebolt, normal roll: SP = 1.3 x 1.5 = 1.95; D = round(22 x 1.95) = 43. Ward absorbs 20 x 1.95 = 39.

### F3. Mana

`mana_max = 100 + 10 x W + 20 x s_DR + m_relic`; `cost = ceil(base_cost x max(0.5, 1 - 0.2 x s_AE - c_relic))`; regen 5 per second

| Symbol | Type | Range | Description |
| - | - | - | - |
| W | int | -1 to +5 | Wits modifier |
| s_DR | int | 0 to 2 | Deep Reserves stacks |
| s_AE | int | 0 to 2 | Arcane Echo stacks |
| m_relic | int | 0 or 15 | Scholar's Spectacles (`weapons-and-relics.md`) |
| c_relic | float | 0 or 0.25 | Bottomless Flask |
| mana_max | int | 90 to 205 | Bar size |

Example: Wits +2, one Deep Reserves: 140 mana. Firebolt with one Arcane Echo costs ceil(25 x 0.8) = 20; sustained rate one every 4 s.

### F4. Damage per second (tuning reference)

`DPS = sum(B_hits) / (sum(startup + active of hits 1..n-1) + startup + active + recovery of hit n)`

| Weapon | Combo cycle | Combo damage | Light DPS | Heavy DPS | Ratio to Shortsword |
| - | - | - | - | - | - |
| Shortsword | 0.13 + 0.13 + 0.44 = 0.70 s | 40 | 57.1 | 48.6 | 1.00 |
| Warhammer | 0.24 + 0.70 = 0.94 s | 48 | 51.1 | 62.5 | 0.89 light |
| Twin Daggers | 4 x 0.10 + 0.38 = 0.78 s | 40 | 51.3 (55.1 with crit 19-20) | 46.4 | 0.94 (both with expected crits, F3 of d20-resolution.md) |
| Spear | 0.15 + 0.15 + 0.50 = 0.80 s | 42 | 52.5 | 42.5 | 0.92 |
| Oak Staff | 0.14 + 0.14 + 0.47 = 0.75 s | 28 | 37.3 | 34.2 | 0.65 |

Rule: at stats +0, every melee weapon except the Staff stays within 85% to 100% of the Shortsword's light DPS; the Shortsword's lead is paid for by lacking a specialty. A full Shortsword combo (40) kills a 40 HP Cellar Grunt from the prototype.

### F5. Knockback and stagger time

`K = K_move x k_R x k_E`; `t_stagger = 0.22 + |K| / 2800`

| Symbol | Type | Range | Description |
| - | - | - | - |
| K_move | vector | (120, -60) to (840, -480) | Move knockback |
| k_R | float | 0, 1.0, 1.5 | Fumble, normal, crit |
| k_E | float | 0 to 1.0 | Enemy knock multiplier (bosses 0) |
| t_stagger | float | 0.22 to 0.74 s | Stagger duration when poise breaks |

The divisor doubled with the knockback values (48 px scale), so stagger times are the prototype's. Output range: 0.22 s (k_E 0) to 0.22 + 1451/2800 = 0.74 s (Warhammer heavy crit, k_E 1). Example: Shortsword L3 normal on a grunt: |(480, -300)| = 566; t = 0.22 + 0.20 = 0.42 s.

### F6. Poise

`points = B x (h ? 1.5 : 1) x (crit ? 2 : 1) x (fumble ? 0 : 1)`; staggers when accumulated points reach `poise`; accumulator resets on stagger or after 2.0 s without a hit. Poise 0 means every non-fumble hit staggers. Frost Nova adds 30 points and freezes on break. Example: an elite with poise 60 (actual values in enemies.md): Warhammer heavy normal gives 90 points, staggers in one hit; Shortsword combo gives 40, does not.

### F7. Damage taken

`D_in = max(1, round(E x (1 - min(DR, 0.5)) x V))` after Ward absorption

| Symbol | Type | Range | Description |
| - | - | - | - |
| E | int | 5 to 60 | Enemy attack damage (enemies.md) |
| DR | float | 0 to 0.5 | Damage reduction (Shrug It Off 0.10 per stack, relics) |
| V | float | 0.5 or 1.0 | Saving throw half on success (d20-resolution.md R6) |
| D_in | int | 1 to 60 | HP lost |

Example: Cellar Grunt club 15, one Shrug It Off: round(15 x 0.9) = round(13.5) = 14 (half rounds away from zero).

## Edge Cases

- **Swing hits two enemies**: one roll applies to both; each takes its own D using its own T.
- **Enemy dies mid-combo**: remaining hits whiff; the combo continues normally.
- **Lunge into a wall**: velocity is clipped by collision; no damage to the player.
- **Crit and fumble pity on a whiffed swing**: the roll still counts (d20-resolution.md edge cases).
- **Two hits in one frame on the player**: the first applies; 0.8 s invulnerability blocks the second.
- **Hit-stop while the player is hurt in the same frame as dealing a crit**: the longer hit-stop wins (crit 0.2 s against hurt 0.09 s).
- **Firebolt launched into a wall at point blank**: spawns, collides on its first frame, deals no damage; mana is spent.
- **Frost Nova on an enemy mid-attack**: frozen enemy's hitbox is disabled for the freeze.
- **Blink into a gap with no floor**: allowed; the player falls normally.
- **Ward cast while Ward is active**: the new shield replaces the old (no stacking); timer resets.
- **Damage below 1 after multipliers**: clamped to 1.
- **Arrow inside the hitbox of a fumbled swing**: cut.
- **Enemy at 1 HP hit by a fumble**: dies (half of any damage is at least 1).

## Dependencies

| System | Direction | Nature |
| - | - | - |
| `design/gdd/player-controller.md` | depends on | Attack and Cast states, lunge, Hurt, i-frames |
| `design/gdd/d20-resolution.md` | depends on | Attack roll per swing and spell |
| `design/gdd/enemies.md` | bidirectional | Enemy HP, poise, knock and damage multipliers, attack damage, cuttable projectiles |
| `design/gdd/weapons-and-relics.md` | bidirectional | Weapon identity and acquisition there; move tables here; relic modifiers into P, Q, DR |
| `design/gdd/progression.md` | bidirectional | Perk modifiers in; kill events out |
| `design/gdd/run-economy.md` | depended on by | Kill events for gold |
| `design/gdd/events.md` | depended on by | Events may grant temporary buffs into P |
| `design/gdd/hud-and-menus.md` | depended on by | HP, mana, crit text, shake setting, damage numbers |
| `design/gdd/input-and-controls.md` | depends on | `attack`, `heavy`, `cast` actions |
| `design/gdd/game-data.md` | depends on | `data/weapons.json` (move tables), `data/spells.json`, `data/balance.json` section `combat` |

## Tuning Knobs

| Knob | File | Default | Safe range | Affects |
| - | - | - | - | - |
| Move rows (R6) | `data/weapons.json` | table | DPS within F4 rule | Weapon feel |
| `stat_scale_per_point` | `data/balance.json` combat | 0.10 | 0.06 to 0.15 | Stat impact on damage |
| `heavy_might_bonus` | same | 0.05 | 0 to 0.10 | Might on heavies |
| `bonus_cap_pct` | same | 1.00 | 0.6 to 1.5 | Build ceiling |
| `dr_cap` | same | 0.5 | 0.3 to 0.6 | Tankiness ceiling |
| `crit_stop_mult` / `stop_cap` | same | 2.5 / 0.30 | 1.5 to 3 / 0.2 to 0.4 | Crit punch |
| `shake_cap` / `shake_half_life` | same | 8 px / 0.06 s | 4 to 12 / 0.04 to 0.1 | Screen motion |
| `stagger_base` / `stagger_per_knock` | same | 0.22 / 2800 | 0.15 to 0.3 / 2000 to 4000 | Lock-down |
| `tier_damage_step` | same | 0.15 | 0.10 to 0.20 | Value of weapon tiers (G in F1) |
| `poise_reset_s` | same | 2.0 | 1.0 to 3.0 | Elite pressure |
| Spell rows (R7) | `data/spells.json` | table | cost 15 to 50 | Spell economy |
| `mana_base` / `mana_per_wits` / `mana_regen` | `data/balance.json` combat | 100 / 10 / 5 | shared brief values | Cast rate |

## Visual/Audio Requirements

Each weapon needs distinct whoosh and impact sounds; crit adds a bright ring, fumble a dull clunk. Swing arcs: white for light hits, amber for finishers and heavies (prototype).

## Game Feel

Hit-stop, flash and spark must land on the same frame as damage. The Shortsword values must not drift from the prototype without a feel pass.

## UI Requirements

Mana bar under HP; spell icon greyed when mana is short. Optional damage numbers (off by default). See `design/gdd/hud-and-menus.md`.

## Cross-References

`prototypes/feel-room-concept/player.gd` (ATTACKS, take_damage), `prototypes/feel-room-concept/enemy.gd` (take_hit stagger rule).

## Acceptance Criteria

1. Shortsword L1, L3 and Heavy reproduce the prototype's startup, active, recovery, damage and hit-stop exactly, and exactly twice its knockback, hitbox, offset and lunge values (data test).
2. Pressing attack during L1 active starts L2 on the first recovery frame; pressing during L1 startup does nothing.
3. A full Shortsword combo at stats +0, no perks, no crits or fumbles deals 40 to a target with T 1.0 in 0.70 s plus or minus 1 frame.
4. F1 unit tests: the worked examples return 50 and 100; minimum case returns 1; P above 1.0 is clamped; tier 3 multiplies by exactly 1.45.
5. A crit swing deals exactly double the normal damage (before rounding), 1.5x knockback and 2.5x hit-stop, and shows gold crit text.
6. A fumble deals half damage, applies no knockback, does not interrupt an enemy wind-up and triggers no hit-stop.
7. Each light DPS in F4 at stats +0 matches the table within 1 DPS (data test).
8. An arrow overlapping an active hitbox is destroyed on every weapon and move, including on fumbles.
9. After taking a hit the player takes no damage for 0.8 s; during a roll no damage is taken.
10. A Ward-absorbed hit causes no HP loss, no stun and 0.4 s invulnerability.
11. Mana never exceeds F3's maximum; casting with less mana than the cost does nothing and plays a fizzle sound.
12. Simultaneous hit-stops never exceed 0.30 s.

## Open Questions

- Air attacks use the ground move table; should a dedicated downward strike exist? Playtest after Act 1.
- Should spells be able to crit-chain with relics? Owned by weapons-and-relics.md.
