# Player Controller

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every hit lands (crisp, readable, fair movement and avoidance)

## Summary

How the Newcomer moves: run, jump with coyote time and a jump buffer, variable jump height, one double jump, drop through one-way platforms, a ground roll with invulnerability frames, one air dash per airtime, and the hurt and death states. Baseline numbers are the proven constants from `prototypes/feel-room-concept/player.gd`, rescaled to the art bible's 48 px Newcomer (every distance, speed and acceleration doubled; every time unchanged).

> **Quick reference**: Layer: `Core` · Priority: `MVP` · Key deps: `Input and Controls`, `Game Data`

## Overview

The player controller is a `CharacterBody2D` driven by a single state machine. It reads actions (never devices) from `design/gdd/input-and-controls.md`, reads every number from `data/balance.json` section `player`, and exposes its state to Combat (attacks, casting, damage intake) and the HUD. The prototype answered "is moving and fighting in one room fun for 60 seconds?" with yes; this document turns its constants into data, adds the stat hooks (Finesse on roll and dash), a death sequence and a locked state for menus, and bakes in the final character scale (R15). Wall jumps, ledge grabs, swimming and ladders are out of scope.

## Player Fantasy

"I am quick, light on my feet and always in control." Movement should feel snappy (full speed in about a tenth of a second), forgiving at the edges (coyote time, buffered jumps), and expressive (short hops, double jumps, rolling through a club swing). When the player is hit, it is because they misread a tell, never because the controls ate an input.

## Detailed Design

### Core Rules

All distances in px and speeds in px/s at the final scale: a 24 x 48 px body (the 48 px Newcomer of `design/art/art-bible.md` 5.1, 16 px tiles, 640 x 360 viewport). Every distance, speed and acceleration is the prototype value (12 x 24 px body) doubled; times in seconds are the prototype's, unchanged. There is no scale knob.

**R1. Horizontal movement.** Target velocity = input axis x `run_speed` (300). On ground, velocity moves toward target at `ground_accel` 2800 px/s² when input is held, `ground_friction` 3200 px/s² when released. In air, `air_accel` 2000 and `air_friction` 1000. Facing follows input except during Attack, Cast and Hurt.

**R2. Gravity.** 1900 px/s² while rising, x1.35 (`fall_gravity_mult`) while falling, capped at `max_fall` 840 px/s.

**R3. Jump.** Pressing jump sets a buffer of 0.12 s. A buffered jump fires when the player is on the floor or within coyote time (0.1 s after leaving a floor without jumping): vertical velocity becomes -660. Firing clears the buffer and coyote time.

**R4. Variable height.** Releasing jump while rising multiplies vertical velocity by `jump_cut` 0.45.

**R5. Double jump.** One air jump, velocity -580, refreshed on landing. It fires from the buffer when coyote time has expired. A puff of dust marks it.

**R6. Drop-through.** Holding down while a buffered jump fires and standing on a one-way platform drops instead of jumping: one-way collision is disabled for 0.22 s and the body is nudged 4 px down. On solid floor, down plus jump is a normal jump.

**R7. Ground roll.** Dash input on the floor starts a roll: horizontal speed 540 x `dash_speed_mult` (F2) for 0.28 s, facing set to input direction if any, invulnerable for the full 0.28 s, gravity applies (a roll can carry off a ledge). Cancels Attack and Cast.

**R8. Air dash.** Dash input in the air, if not used this airtime: horizontal speed 760 x `dash_speed_mult` for 0.14 s, vertical velocity held at 0, invulnerable for `air_dash_iframes` (F3, base 0.10 s). Refreshed on landing. Cancels Attack and Cast.

**R9. Dash cooldown.** 0.35 s measured from the start of a roll or air dash (as in the prototype), giving at least 0.07 s of vulnerability between chained rolls. No stat or perk may reduce it below `roll_time` + 0.07 s; this is the guard against permanent invulnerability. Finesse and perks improve dash *speed*, not cooldown.

**R10. Attacking movement.** During Attack the body keeps gravity; horizontal velocity eases toward input x 300 x 0.2 at 1920 px/s² (ground friction x 0.6). Each swing's lunge sets horizontal velocity on its first active frame (values in `design/gdd/combat.md`). Jump is locked in startup and active, allowed in recovery (it cancels the attack). Dash cancels any phase.

**R11. Hurt.** On taking damage (rules in `design/gdd/combat.md`): invulnerable 0.8 s, stunned 0.25 s (no input), velocity set to (360 away from the source, -320), current attack, cast and dash cancelled. During stun horizontal velocity decays at 1000 px/s². The sprite blinks (hidden every other 60 ms) while invulnerable, except while rolling.

**R12. Death.** When HP reaches 0 the controller enters Dead: inputs ignored, gravity and ground friction apply, the body falls flat. After `death_delay` 1.5 s the controller emits `player_died`, and the run-end sequence (bell, fade, return to the bar) is run by `design/gdd/run-map.md` and `design/gdd/tavern-hub.md`. A perk that prevents death (Last Stand, `design/gdd/progression.md`) is checked before Dead is entered.

**R13. Locked.** During level-up choices, roll panels, dialogue, map screens and pause, the tree is paused and the controller ignores input. On unlock, buffers and timers resume from their paused values; held-jump state is re-read so a jump released during the pause cuts correctly.

**R13b. Hub mode.** In the tavern, `attack`, `heavy`, `cast` and `dash` are ignored; run, jump, double jump and drop-through work (`design/gdd/tavern-hub.md`).

**R14. Collision.** Body 24 x 48 px (3 tiles tall), origin at the feet, floor snap 8 px. Layers: 1 solid, 2 one-way platforms, 3 player, 4 enemies. The player does not collide with enemies (walks through them) and takes no contact damage unless an enemy authors a body attack (`design/gdd/enemies.md`).

**R15. Scale (decided 2026-12-05).** The game uses the art bible's 48 px Newcomer. The prototype's numbers were doubled once, here and in every doc that quotes world distances (`combat.md`, `enemies.md`, `rooms-and-floors.md`, `tavern-hub.md`, `weapons-and-relics.md`, `run-economy.md`), so the jump arc is identical to the prototype in body heights and seconds. The former `world_scale` knob is removed: the numbers in this doc are final. Screen-space values (UI, camera shake, viewport) are not world distances and were not doubled. The first feel pass at this scale must confirm the numbers (Open Questions).

### States and Transitions

| State | Entered when | Leaves to |
| - | - | - |
| Idle | On floor, no input | Run (input), Rise (jump), Fall (floor lost), Attack, Cast, Roll, Hurt, Locked |
| Run | On floor, input held | Idle, Rise, Fall, Attack, Cast, Roll, Hurt, Locked |
| Rise | Vertical velocity below 0 | Fall (velocity 0 or more), Attack, Cast, AirDash, Rise (double jump), Hurt |
| Fall | Airborne, velocity 0 or more | Idle or Run (landing), Rise (coyote or double jump), Attack, Cast, AirDash, Hurt |
| Attack | Attack or heavy input (combat.md) | Idle, Run or Fall (recovery ends), Rise (jump in recovery), Roll or AirDash, Hurt |
| Cast | Spell input with enough mana | Idle, Run or Fall (cast ends), Roll or AirDash (cancel, no mana spent), Hurt |
| Roll | Dash on floor, cooldown 0 | Run (at roll end, velocity facing x 300), Fall (off ledge), Hurt (only after i-frames, never during) |
| AirDash | Dash in air, unused | Fall (at end, horizontal facing x 300), Hurt (after 0.10 s i-frames) |
| Hurt | Damage taken while not invulnerable | Idle or Fall (stun ends), Dead (HP 0) |
| Dead | HP 0 and no death prevention | Terminal; emits `player_died` after 1.5 s |
| Locked | Tree paused by UI | Previous state on unpause |

Frame priority: Dead, Locked, Hurt stun, dash input, ongoing dash, attack or cast input, horizontal movement, jump and drop-through, gravity.

### Interactions with Other Systems

- **Input** (`design/gdd/input-and-controls.md`): actions `move_left`, `move_right`, `move_down`, `jump`, `dash`, `attack`, `heavy`, `cast`, `interact`.
- **Combat** (`design/gdd/combat.md`) owns attack data, damage intake and i-frame checks; the controller owns phase timing and movement during attacks.
- **Progression** (`design/gdd/progression.md`): Finesse modifier and Light Feet stacks feed F2, F3; max HP from level.
- **Weapons and Relics** (`design/gdd/weapons-and-relics.md`): relics may add `dash_speed_bonus`.
- **HUD** (`design/gdd/hud-and-menus.md`): reads HP, dash cooldown and state.
- **Rooms** (`design/gdd/rooms-and-floors.md`): authors gaps and platforms within the reach numbers in F1.

## Formulas

### F1. Movement reach (derived, used by room authors)

`h_jump = v_j² / (2g)`; `t_up = v_j / g`; `t_down = sqrt(2 h / (g x m_fall))`; `reach_x = run_speed x (t_up + t_down)`

| Symbol | Type | Range | Description |
| - | - | - | - |
| v_j | float | 580 to 660 | Jump (660) or double jump (580) speed |
| g | float | 1900 | Rising gravity |
| m_fall | float | 1.35 | Fall multiplier |
| h_jump | float | 23.2 to 203.2 px | Height gained |
| reach_x | float | about 194 px | Horizontal distance over a flat full jump |

Values: full jump 660²/3800 = 114.6 px (2.4 body heights, 7.2 tiles), apex at 0.347 s, falls back in 0.299 s, airtime 0.646 s, reach 300 x 0.646 = 193.8 px. Double jump adds 580²/3800 = 88.5 px (total 203.2 px, 4.2 body heights). Tap jump (cut on first frame): 297²/3800 = 23.2 px. Full speed in 300/2800 = 0.107 s; stop in 300/3200 = 0.094 s. Terminal fall speed reached after 840²/(2 x 2565) = 137.5 px of fall. Room rule: a required gap is at most 180 px wide or 190 px high; the margin covers input timing (`rooms-and-floors.md` applies a stricter grammar).

### F2. Dash speed multiplier

`dash_speed_mult = clamp(1 + 0.04 x F + 0.12 x s + r, 0.96, 1.40)`; roll distance = 540 x 0.28 x mult; air dash distance = 760 x 0.14 x mult

| Symbol | Type | Range | Description |
| - | - | - | - |
| F | int | -1 to +5 | Finesse modifier |
| s | int | 0 to 2 | Light Feet perk stacks |
| r | float | 0 to 0.2 | Relic bonuses |
| dash_speed_mult | float | 0.96 to 1.40 | Clamped; the cap stops rolls crossing whole arenas |

Output: roll 145.2 to 211.7 px; air dash 102.1 to 149.0 px. Example: Finesse +3, one Light Feet stack: 1 + 0.12 + 0.12 = 1.24; roll covers 151.2 x 1.24 = 187.5 px in the same 0.28 s.

### F3. Air dash invulnerability

`air_dash_iframes = min(0.14, 0.10 + 0.01 x max(F, 0))`

| Symbol | Type | Range | Description |
| - | - | - | - |
| F | int | -1 to +5 | Finesse modifier |
| air_dash_iframes | float | 0.10 to 0.14 s | Capped at the dash length 0.14 s |

Example: Finesse +2 gives 0.12 s of the 0.14 s dash.

### F4. Roll invulnerability share (guard)

`iframe_share = roll_time / max(dash_cooldown, roll_time + 0.07)` = 0.28 / 0.35 = 0.80. Range 0 to 0.80 by construction; any knob change that would push it above 0.80 is rejected at data load (`design/gdd/game-data.md`).

## Edge Cases

- **Jump pressed during attack startup**: buffered for 0.12 s; fires if recovery begins in that window (cancelling the attack), else it is dropped.
- **Walk off a ledge then double jump**: inside coyote time the ground jump (-660) fires and the double jump is still available; after coyote time the double jump fires.
- **Roll off a ledge**: roll continues for its full time with gravity; coyote time counts from the frame the floor is lost; air dash is available after the roll ends.
- **Dash pressed while stunned**: ignored; not buffered.
- **Hit during air dash after i-frames end** (0.10 to 0.14 s): Hurt interrupts the dash.
- **Drop-through while an enemy stands below**: allowed; no collision with enemies.
- **Drop-through on a one-way platform directly above another**: collision returns after 0.22 s, by which time the body has fallen about 66 px (4 px nudge plus 0.5 x 2565 x 0.22²), so a lower one-way platform closer than that is skipped. Rooms must space stacked one-way platforms at least 72 px apart (`rooms-and-floors.md` uses 5 tiles, 80 px).
- **Ceiling hit while rising**: vertical velocity becomes 0; Fall begins.
- **HP reaches 0 during hit-stop**: Dead is entered when hit-stop ends; inputs during hit-stop are ignored.
- **Two hits on the same frame**: the first applies and starts 0.8 s invulnerability; the second is ignored.
- **Pause during roll**: Locked freezes the roll timer and i-frames; both resume exactly.
- **Falling below the room's kill line** (only if `design/gdd/rooms-and-floors.md` uses pits): 10% max HP damage (rounded, can kill), respawn at the last floor position held for 0.5 s, 0.8 s invulnerable.
- **Touch input releasing jump on the same frame as press**: treated as a tap jump (23.2 px). Input owns minimum hold rules.

## Dependencies

| System | Direction | Nature |
| - | - | - |
| `design/gdd/input-and-controls.md` | depends on | Actions and touch mapping |
| `design/gdd/game-data.md` | depends on | `data/balance.json` section `player`; load-time guard F4 |
| `design/gdd/combat.md` | depended on by | Attack phases, damage intake, i-frames, hit-stop |
| `design/gdd/progression.md` | depends on | Finesse, Light Feet, max HP, Last Stand |
| `design/gdd/weapons-and-relics.md` | depends on | Relic dash bonus |
| `design/gdd/enemies.md` | depended on by | Player hurtbox, i-frame windows to design tells around |
| `design/gdd/rooms-and-floors.md` | depended on by | Reach numbers F1, platform spacing |
| `design/gdd/hud-and-menus.md` | depended on by | Locked state, HP, death sequence hand-off |
| `design/gdd/run-map.md` | depended on by | `player_died` ends the run |

## Tuning Knobs

All in `data/balance.json`, section `player`. Safe ranges keep the prototype feel; values outside need a new feel pass.

| Knob | Default | Safe range | Affects |
| - | - | - | - |
| `run_speed` | 300 | 260 to 360 | Pace, jump reach |
| `ground_accel` / `ground_friction` | 2800 / 3200 | 2000 to 4800 | Snappiness |
| `air_accel` / `air_friction` | 2000 / 1000 | 1200 to 2800 / 600 to 1800 | Air control |
| `gravity` / `fall_gravity_mult` / `max_fall` | 1900 / 1.35 / 840 | 1600 to 2400 / 1.0 to 1.6 / 720 to 1040 | Weight |
| `jump_velocity` / `double_jump_velocity` | -660 / -580 | -600 to -760 / -500 to -660 | Heights (F1) |
| `jump_cut` | 0.45 | 0.3 to 0.6 | Short-hop control |
| `coyote_time` / `jump_buffer` | 0.10 / 0.12 | 0.06 to 0.15 | Forgiveness |
| `drop_through_time` | 0.22 | 0.15 to 0.3 | Drop reliability |
| `roll_speed` / `roll_time` | 540 / 0.28 | 440 to 640 / 0.22 to 0.34 | Dodge distance and window |
| `air_dash_speed` / `air_dash_time` | 760 / 0.14 | 600 to 900 / 0.10 to 0.20 | Air mobility |
| `dash_cooldown` | 0.35 | roll_time + 0.07 to 0.6 | Dodge spam (guard F4) |
| `hurt_invuln` / `hurt_stun` | 0.8 / 0.25 | 0.6 to 1.2 / 0.15 to 0.4 | Recovery after a hit |
| `hurt_knock` | (360, -320) | 240 to 480 each | Hit readability |
| `death_delay` | 1.5 | 1.0 to 2.5 | Death beat |

## Visual/Audio Requirements

Dust puffs on roll start, double jump and landings from more than 80 px. Distinct sounds for jump, double jump, roll, air dash and hurt. Hurt blink at 60 ms.

## Game Feel

Input to visible motion within 1 frame at 60 fps. Landing must not lose horizontal speed. Hit-stop on hurt is 0.09 s with 5 px shake (combat.md).

## UI Requirements

Dash cooldown is not shown (0.35 s is shorter than a glance); HP bar per `design/gdd/hud-and-menus.md`.

## Cross-References

`prototypes/feel-room-concept/player.gd` (all baseline constants); shared brief stats (Finesse on roll and dash).

## Acceptance Criteria

1. A held full jump from flat ground peaks at 114.6 px plus or minus 2 px, at 0.347 s plus or minus 1 frame (automated test with fixed 60 Hz steps).
2. A double jump at apex reaches 203 px plus or minus 4 px total.
3. A jump pressed 0.10 s after walking off a ledge fires a full jump; at 0.12 s it fires the double jump instead.
4. A jump pressed 0.10 s before landing fires on the landing frame.
5. Releasing jump after 1 frame peaks below 28 px.
6. A roll at Finesse +0 covers 151 px plus or minus 4 px and the player cannot be damaged on any frame of it.
7. Holding dash produces rolls no closer than 0.35 s apart, with a vulnerable window of at least 0.07 s between them.
8. Air dash is usable once per airtime and refreshes on landing; it is invulnerable for 0.10 s at Finesse +0 and 0.14 s at Finesse +4.
9. Down plus jump on a one-way platform drops through; on solid floor it jumps.
10. After a hit the player ignores input for 0.25 s and takes no further damage for 0.8 s.
11. At HP 0 the controller emits `player_died` exactly 1.5 s later and accepts no input meanwhile.
12. A data file with `dash_cooldown` below `roll_time + 0.07` fails validation with a named error.
13. The data file has no `world_scale` key; a `data/balance.json` containing one fails validation with "unknown key world_scale" (guards against the retired knob).

## Open Questions

- Add a dash input buffer (0.1 s) like the jump buffer? `input-and-controls.md` already buffers dash for 0.15 s; confirm in the next feel pass.
- Feel pass at the 48 px scale: rooms are now 2.1 s (Small) to 4.3 s (Large) of running wide, half the prototype's crossing time. Confirm the doubled numbers feel like the prototype; owner Christian.
