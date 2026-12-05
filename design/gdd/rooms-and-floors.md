# Rooms and Floors

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every hit lands; Every night is a different tale; The dice tell the story (hazard saves)

## Summary

Hand-made side-on room chunks (40 to 80 tiles wide, 22 tall, 16 px tiles) with doors, wave spawning by budget, a platform grammar derived from the player's jump physics, three hazards with saving throws, and the rule each map node uses to pick its room.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` · Key deps: `Enemies, Run Map, d20 Resolution, Game Data`

## Overview

Every combat node on the run map (`run-map.md`) loads one hand-made room chunk. A chunk is a sealed side-on arena: the player enters by a door, the door locks, 1 to 3 waves of enemies spawn from marked points according to a spawn budget, and the exit opens when the last wave dies. Rooms are authored as Godot scenes (geometry, spawn markers, hazards) and indexed in `data/rooms.json` (selection metadata and tuning). The room is chosen when the map is generated, from the run seed, so reloading a save never rerolls it. The prototype room (1280 × 360 px, floor at y = 320) is the template for an 80-tile room.

## Player Fantasy

Each room is a small, readable stage: a cellar hall with barrel racks overhead, a flooded vault with eels in the channels. The player should feel the room is a tool as much as a threat: drop a barrel on a grunt, lure rats over spikes, fight from a platform while the Undertow rises. Aesthetics (MDA): Challenge and Discovery. Autonomy (SDT): the space offers more than one way to fight; Competence: hazards always warn before they bite.

## Detailed Design

### Core Rules

**Dimensions.** Tile = 16 × 16 px. Height = 22 tiles (352 px, rows 0 to 21). Widths: Small 40 tiles (640 px, one screen, no scroll), Medium 60 tiles (960 px), Large 80 tiles (1280 px, the prototype room). Row 0 is ceiling; rows 20 and 21 are floor, so the floor surface sits at y = 320 px (prototype `FLOOR_Y`). Columns 0 and W-1 are walls except at door openings. The 640 × 360 viewport shows the full 352 px height; the camera scrolls horizontally only, and the remaining 8 px band sits under the top HUD strip.

**Doors.** Entry door: a 3-tile-tall opening at the floor of the left wall (column 0) unless the chunk is flagged `flipped`, which mirrors the whole room. Exit door: same on the opposite wall, or on a platform if the chunk marks `exit_elevated` (it must still be reachable without a double jump). On entry the player walks in 2 tiles, the entry door bars close after 0.5 s, and the exit is barred. When the final wave dies: exit bars lift with a bell chime, an arrow points to the exit, coins fly to the player. Walking through the exit completes the node and opens the map screen.

**Room types.**

| Type | Used by | Size pool | Waves |
| - | - | - | - |
| Fight | Fight nodes | S, M, L | 1 to 3 by budget (F1) |
| Elite | Elite nodes | M, L | 1 wave: elite + support budget 6 (about 3 standard adds, as `run-economy.md` and `progression.md` assume) |
| Boss arena | Boss nodes | fixed 50 tiles | Boss only; summons per `enemies.md` |
| Interlude | Event, Merchant, Hearth, Treasure | S | None; one prop (stall, hearth, chest, event figure) |

**Wave spawning.**

1. Room budget `TB` from F1 by map row; first room of the first-ever run (`runs_started == 1`, Act 1 row 1) is scripted: wave 1 = 1 Cellar Grunt, wave 2 = 2 Cellar Grunts (the brief's first minute).
2. Waves `W` from TB (F2); wave budgets split by F3.
3. Composition per wave: repeat { draw an enemy from the act pool by `spawn_weight` among those whose cost ≤ remaining budget and whose caps allow it; subtract cost } until remaining < cheapest cost. A Rat Swarm draw spawns 3 rats (cost 3). Leftover budget is discarded.
4. Caps per wave: at most 2 ranged enemies (Archer, Mould Caster, Choir Wisp, Dice Imp); at most 1 Mould Caster; Eel Lurker only if the room has the `water` tag; wave 1 contains at least one melee enemy.
5. Alive cap: S 5, M 7, L 8 enemies. Spawns beyond the cap queue and appear as enemies die.
6. Spawn points: choose markers at least 96 px (6 tiles) from the player and at least 48 px from any active hazard; prefer markers within 160 px of the camera edges. Each spawn plays the 0.6 s spawn puff (`enemies.md` SPAWNING state); off-screen spawns show an edge arrow.
7. Next wave: 1.6 s after every enemy of the current wave is dead (prototype `WAVE_PAUSE`). If a single enemy survives 10 s, an arrow marks it.
8. Act 1 pool weights: Grunt 40, Rat Swarm 25, Archer 25, Mould Caster 10. Act 2: Thrall 35, Eel 25, Wisp 40. Act 3: Card Knight 35, Dice Imp 30, Archer 15, Wisp 20 (holdovers per `enemies.md`). Weights live in `data/enemies.json` as `spawn_weight`. Expected bodies per Fight room: about 8 in Act 1 (rats), 5 to 6 in Acts 2 and 3; mean about 6, the figure `progression.md` F4 and `run-economy.md` use.
9. Tale hooks (`tales.md`): spawn weight multipliers (Rat Court: Rat Swarm ×2 in Act 1; Drowned Choir: Choir Wisp ×1.5; Dealer's Shadow: Dice Imp ×2 in Act 3); swaps (Ember Wedding: Cellar Grunt to Cinder Guest in Act 1); extra final wave (A Debt Called In: the Debt Collector at the scale in `enemies.md`, spawned 1.6 s after the last wave, budget-free, ignoring the alive cap).

### Platform Grammar

Derived from `player-controller.md` F1 (jump 330 px/s, double jump 290 px/s, gravity 950, fall ×1.35, run 150 px/s, roll 76 px) and the grunt hop (390 px/s). See F4. Tile counts below are at `world_scale` 1.0; if `player-controller.md` R15 sets `world_scale` 2.0 (48 px Newcomer), multiply every grammar limit (gaps, step-ups, tier spacing, headroom) by `world_scale` and round down. These limits are stricter than the controller's absolute maximums (90 px gap, 95 px rise), on purpose.

| Rule | Value | Why |
| - | - | - |
| Max step-up, single jump (mandatory route) | 3 tiles (48 px) | 84% of the 57 px apex |
| Max step-up, double jump (optional areas) | 5 tiles (80 px) | 79% of the 101 px combined apex |
| Max mandatory gap | 4 tiles (64 px) | 66% of the 97 px running jump |
| Max optional gap | 6 tiles | Needs double jump or air dash |
| Platform tiers (surface row) | Tier 1: row 16 or 17; Tier 2: row 12 or 13; Tier 3 (L only): row 8 or 9 | 3 to 4 tiles per tier, so grunts (80 px hop) can follow |
| One-way platform width | 4 to 12 tiles, 1 tile thick | Drop-through (`move_down` + jump) |
| Solid cover blocks | 2 to 4 tiles high | Blocks arrows; grunts hop them |
| Headroom | ≥ 4 tiles between a surface and the tile above | Jumping under platforms |
| Floor coverage | ≥ 60% of the width is continuous ground-level floor | Main fighting space |
| Pits | None in Fight and Elite rooms; Act 2 water channels 2 tiles deep, wadeable at 60% speed | No falling deaths; Pillar 1 |
| Spawn markers | ≥ 6 (S), 8 (M), 10 (L); ≥ 2 floor markers per half; ≥ 1 elevated | Spread spawns |

### Hazards

All hazards hurt enemies too (no save) and trigger an enemy-safe tell identical to the player's. Saves follow `d20-resolution.md` R6: stat per hazard (Wits for traps, Finesse for falling debris), final DC = D + 2 × (act - 1) (F5), D one step (+4) higher in Elite rooms. Roll i-frames avoid hazard damage and call no save. Instances per room: S ≤ 2, M ≤ 3, L ≤ 4. DMG_mult from `enemies.md` F1.

| Hazard | Trigger and tell | Effect on player | Save | Effect on enemies |
| - | - | - | - | - |
| Spike trap (2 to 4 tiles wide) | Timer mode: dormant 2.0 s, warning 0.5 s (tiles rattle, tips show), extended 0.8 s. Plate mode: step, warning 0.5 s, extended 0.8 s, rearm 3.0 s | 12 × DMG_mult, knockback up 200 px/s, once per extension | Wits, D 8, `half` | 12 × DMG_mult |
| Falling barrel (ceiling rack) | Anyone enters the 2-tile zone below, or the rack is hit by an attack or projectile; tell 0.6 s (creak, dust, floor shadow grows) | 18 × DMG_mult | Finesse, D 8, `half` | 30 × DMG_mult and 30 poise points; single use |
| Poison mould (2 to 6 tile patch; Mould Caster patches last 6 s) | Contact; patch glows and drips at all times | Poisoned 3 s at 4 × DMG_mult per s (12 in Act 1); refreshes, never stacks | Wits, D 8, `negate` (no poison); re-check at most once per 1.0 s inside | Poisoned likewise |

Firebolt burns a mould patch away for 10 s. Under "The Ember Wedding" (`tales.md`), Fight rooms in Acts 1 and 2 use the `ember` theme: mould is replaced by braziers and burning floor tiles (4 × DMG_mult per 0.5 s while standing on them; Finesse, D 12, `half`). Every chunk must therefore pass the validator with its mould patches read as ember tiles.

### Room Selection

At map generation (`run-map.md`), every combat node is assigned a `room_id`:

1. Filter `data/rooms.json` by act, type (fight, elite, boss), `min_row ≤ row ≤ max_row`, and Tale exclusions.
2. Exclude rooms already assigned in this run. If none remain, allow the least recently used.
3. Weight by size for the row (F5), times `weight` in the entry, times any Tale multiplier (`tale_weights`, for example Rat Court ×2 for `rats` rooms).
4. Draw from the run's `rooms` stream (`d20-resolution.md` R12); its state is saved at every node, so a reload never changes a room.

Content target: Act 1: 12 Fight, 3 Elite, 1 boss arena (Warden and Rat King share it, with set dressing by Tale), 1 interlude. Act 2: 10, 2, 1, 1. Act 3: 8, 2, 1, 1, plus the Final Hand arena. Rationale: about 3 Fight rooms per act per run (`run-map.md`) with no repeats in a run; Act 1 is replayed most, so it gets most chunks.

### Room Data Format (recommendation)

**Recommended: Godot scenes for geometry plus a JSON index.** Each chunk is a `.tscn` under `res://scenes/rooms/act<N>/` with `TileMapLayer` nodes `Terrain`, `OneWay` and `Water`; `Marker2D` children of `Spawns` (metadata `kind`: floor, elevated, air, water); `EntryDoor` and `ExitDoor` markers; hazard instances under `Hazards`. Selection and tuning stay in `data/rooms.json`, so all balance numbers remain in JSON under `res://data/` as the brief requires. Hazard numbers live in `data/balance.json` under `hazards`.

Rejected: geometry as JSON tile arrays (no visual editor, error-prone hand authoring); pure scenes with metadata on nodes (selection data scattered across scenes, harder to validate and to diff).

```json
{"id": "a1_fight_cask_hall", "act": 1, "type": "fight", "size": "M", "width_tiles": 60,
 "scene": "res://scenes/rooms/act1/a1_fight_cask_hall.tscn", "tags": ["ceiling_racks", "rats"],
 "min_row": 1, "max_row": 6, "weight": 1.0, "flippable": true, "exit_elevated": false}
```

### States and Transitions

LOADING → ENTERING (walk in, door closes 0.5 s) → WAVE_ACTIVE (n) → WAVE_PAUSE (1.6 s) → WAVE_ACTIVE (n+1) ... → CLEARED (exit opens, coins collect; emits `room_cleared(type, act)` for room XP in `progression.md`, the purse in `run-economy.md` and Embers in `meta-progression.md`) → EXITING (map screen). Player death in any state → run ends (`run-economy.md`, `tavern-hub.md`). The run is saved at node entry (`run-map.md`); quitting mid-room resumes at ENTERING with HP as it was on entry.

### Interactions with Other Systems

`enemies.md` supplies cost, caps, tags and stats. `run-map.md` passes act, row and node type, and stores the chosen `room_id`. `d20-resolution.md` resolves hazard saves. `run-economy.md` grants Embers on CLEARED. `tales.md` adds tag weights and hazard swaps. `game-data.md` validates `data/rooms.json`. `combat.md` applies hazard damage through the same damage path as attacks (so i-frames apply).

## Formulas

**F1 Room budget**: `TB(row) = 8 + 2 × (row - 1)`, row 1 to 6. Row 1: 8, row 3: 12, row 6: 18. Elite rooms: support budget 6 (fixed). Rationale: the mean Fight row on a path is about row 3.5, so TB ≈ 13; at a mean cost of 2.35 per draw that is about 6 bodies, the `e` that `progression.md` F4 uses to land level 4, 7 and 9 at the ends of the acts.

**F2 Wave count**: `W = 1 if TB ≤ 7; 2 if 8 ≤ TB ≤ 13; 3 if TB ≥ 14`. Rows 1 to 3 give 2 waves, rows 4 to 6 give 3.

**F3 Wave split**: two waves 45% / 55%; three waves 30% / 33% / 37%; each wave = floor(TB × share), remainder added to the last wave. Example: TB 16 → 4 (floor 4.8), 5 (floor 5.28), 16 - 9 = 7.

**F4 Jump reach**: apex `h = v² / (2g)`: single 330² / 1900 = 57.3 px; double 290² / 1900 = 44.3 px; combined 101.6 px. Running jump distance `d = 150 × (v / g + sqrt(2h / (1.35 g)))` = 150 × (0.347 + 0.299) = 96.9 px. Grunt hop 390² / 1900 = 80 px. Grammar limits apply a safety factor of 0.66 to 0.84 so routes stay forgiving.

**F5 Size weight by row**: rows 1 and 2: S 50, M 40, L 10; rows 3 and 4: S 25, M 50, L 25; rows 5 and 6: S 10, M 40, L 50. Rationale: bigger budgets need bigger rooms (alive caps 5, 7, 8).

**F6 Hazard save chance**: `DC = D + 2 × (act - 1)` (+4 to D in Elite rooms); `p = clamp((21 - DC + mod) / 20, 0.05, 0.95)`. Spikes, Act 1, Wits +0: DC 8, (21 - 8) / 20 = 65%. Spikes in an Act 3 Elite room: D 12, DC 16; Wits +2: 35%.

## Edge Cases

- **Budget too small for any enemy** (leftover 1 in Act 2, where the cheapest costs 2): leftover discarded; a wave with 0 enemies is skipped.
- **All spawn markers within 96 px of the player**: use the farthest marker; never spawn inside the player's hurtbox.
- **Spawn marker inside an active hazard**: skipped by rule 6; if all are, spawn at the nearest safe floor marker.
- **Player leaves through the entry**: impossible; the door is barred after 0.5 s and the player is placed 2 tiles inside.
- **Falling barrel triggered by an enemy above the player**: barrels hurt whoever is below; the tell gives 0.6 s either way.
- **Enemy knocked into spikes**: takes hazard damage; this is intended emergent play.
- **Poison refreshed while poisoned**: duration resets to 3 s; damage per second unchanged.
- **Room pool exhausted** (long Tale-filtered pools): least recently used room is reused; the validator warns if any act has fewer than 4 rooms per type for any Tale.
- **Flipped room with an elevated exit**: flip mirrors the exit too; the validator checks reachability on both orientations.
- **Degenerate: standing on a high platform that enemies cannot reach**: every tier is within grunt hop range and every room has at least one ranged spawn marker that sees each platform.
- **Degenerate: quitting mid-room to escape**: resume restores entry HP and the same seeded waves; no gain except time.

## Dependencies

| Doc | Direction | Contract |
| - | - | - |
| `enemies.md` | Uses | Cost, spawn weights, caps, `requires_tag`, DMG_mult. Enemies lists this doc as its spawner. |
| `run-map.md` | Both | Map passes act, row, type; this doc returns `room_id` at generation. |
| `d20-resolution.md` | Uses | Wits saves; `rooms` RNG stream. |
| `combat.md` | Uses | Damage path, i-frames, knockback. |
| `run-economy.md` | Provides | CLEARED event for room-clear Embers and gold collection. |
| `tales.md` | Used by | `tale_weights`, spawn multipliers and swaps, Collector final wave, `ember` theme. |
| `progression.md`, `meta-progression.md` | Provides | `room_cleared` signal for room XP and Embers. |
| `player-controller.md` | Uses | Reach numbers (F1) and `world_scale`. |
| `events.md` | Provides | Interlude rooms host events; `start_fight` outcomes use Fight selection here. |
| `game-data.md` | Uses | `data/rooms.json` schema; scene path validation. |

## Tuning Knobs

| Knob | File | Default | Safe range | Category |
| - | - | - | - | - |
| `rooms.budget_base` | balance.json | 8 | 6 to 10 | Curve |
| `rooms.budget_per_row` | balance.json | 2 | 1 to 3 | Curve |
| `rooms.wave_pause` | balance.json | 1.6 s | 1.0 to 2.5 | Feel |
| `rooms.spawn_min_distance` | balance.json | 96 px | 64 to 160 | Feel |
| `rooms.alive_cap` (S/M/L) | balance.json | 5 / 7 / 8 | 4 to 10 | Gate |
| `rooms.elite_support_budget` | balance.json | 6 | 4 to 8 | Curve |
| `hazards.spike_damage` | balance.json | 12 | 8 to 16 | Curve |
| `hazards.barrel_damage` | balance.json | 18 | 12 to 24 | Curve |
| `hazards.mould_dps` | balance.json | 4 | 3 to 6 | Curve |
| `hazards.save_d` (spike / barrel / mould / ember) | balance.json | 8 / 8 / 8 / 12 | 8 to 16 | Gate |
| `hazards.elite_d_bonus` | balance.json | 4 | 0 to 4 | Gate |
| `hazards.warning_time` (spike / barrel) | balance.json | 0.5 / 0.6 s | 0.4 to 1.0 | Feel |
| Per-room `weight` | rooms.json | 1.0 | 0 to 3 | Gate |

## Visual/Audio Requirements

Doors need barred and open states plus a bell chime on clear. Each hazard's tell has a sound on its first frame (rattle, creak, drip). Act palettes per `design/art/art-bible.md`.

## Game Feel

The exit opening is the room's release beat: 0.2 s slow-motion on the last kill, then the chime. Spike extension uses a 0.05 s hit-stop when it hits.

## UI Requirements

Wave counter ("Wave 2 / 3") top centre for 2 s at each wave start. Save results show the d20, Wits modifier and DC above the player for 1.0 s. Off-screen spawn and last-enemy arrows at the screen edge.

## Cross-References

`enemies.md`, `run-map.md`, `events.md`, `combat.md`, `d20-resolution.md`, `run-economy.md`, `tales.md`, `game-data.md`, `player-controller.md`.

## Acceptance Criteria

1. Unit test: TB(1..6) returns 8, 10, 12, 14, 16, 18 and W returns 2, 2, 2, 3, 3, 3.
2. Unit test: F3 split of TB 16 into 3 waves returns 4, 5, 7.
3. Unit test (seeded): composition never puts more than 2 ranged enemies or 1 Mould Caster in a wave, and never an Eel in a room without `water`, over 10,000 seeded waves per act.
4. Unit test: on a fixed seed, the same map assigns the same `room_id` to every node across two generations.
5. Editor validator: every chunk passes width (40, 60 or 80), height 22, floor coverage ≥ 60%, mandatory gaps ≤ 4 tiles, step-ups ≤ 3 tiles on the entry-to-exit route, marker counts, headroom ≥ 4; build fails otherwise.
6. Integration test: spikes deal 12 in Act 1 on a failed save, 6 on a success, 0 during a roll.
7. Integration test: the first room of a fresh profile spawns exactly 1 grunt then 2 grunts.
8. Integration test: no enemy spawns within 96 px of the player in 1,000 simulated wave starts.
9. Playtest: in 10 Act 1 rooms, testers use a hazard against enemies at least once in 50% of sessions.
10. Playtest: no tester reports a hazard hit they "did not see coming" more than once per run.

## Open Questions

- Final character collision height (prototype 24 px, art bible 48 to 64 px) may require headroom of collision height + 1 tile; revisit after the art pass.
- Whether interlude rooms are walkable scenes or a framed panel over the map; this doc assumes small walkable scenes.
