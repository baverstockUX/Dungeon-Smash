# Run Map

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every night is a different tale (primary); The dice tell the story

## Summary

Each act is a seeded branching map of 7 rows plus a boss row, 2 to 4 nodes per row, drawn as a tabletop chart; the player picks a route node by node with keyboard, gamepad, mouse or touch.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` · Key deps: `Rooms and Floors, Events, d20 Resolution, Run Economy, Tales`

## Overview

At the start of each act the game generates a map from the run seed: row 1 is all Fight, row 4 has at least one Treasure, row 7 is all Hearth, and a single Boss sits above. Nodes in between are drawn by weighted roll per act, then repaired and validated against constraints (no two Elites in a row, at least two meaningfully different paths, a Merchant available, enough fights for XP). Edges never cross. Every node's content (room, event) is fixed at generation, so reloading cannot reroll it. The map is shown on one 640 × 360 screen as a chart on the tavern's gaming table, with the player as a miniature.

## Player Fantasy

Planning a night's route over a map spread on a tavern table: "shop first, then the elite while I'm healthy, and the Hearth before the boss." The map is where Autonomy (SDT) lives: each choice trades risk (Elites, relics) against safety (Hearths, Events). Aesthetics (MDA): Challenge (risk planning) and Discovery (what is behind the "?"). It serves Pillar 4: two runs with the same Tale differ in route and rewards.

## Detailed Design

### Core Rules

**Structure.** Rows 1 to 7, each with `n_r` nodes (2 to 4), then a boss row with 1 Boss node. The player starts below row 1 and may enter any row-1 node; afterwards they may only move along an edge to the next row. Every row-7 node connects to the Boss.

**Node types.** Fight, Elite, Event, Merchant, Hearth, Treasure, Boss (contents in `rooms-and-floors.md`, `events.md`, `run-economy.md`, `weapons-and-relics.md`, `enemies.md`).

**Fixed rows (brief).** Row 1: all Fight. Row 4: at least one Treasure. Row 7: all Hearth. Boss row: Boss.

**Row eligibility for weighted nodes (rows 2 to 6, and row-4 nodes after the Treasure).**

| Type | Eligible rows | Act 1 | Act 2 | Act 3 |
| - | - | - | - | - |
| Fight | 2 to 6 | 46 | 42 | 40 |
| Event | 2 to 6 | 24 | 24 | 22 |
| Elite | 3 to 6 | 10 | 13 | 16 |
| Merchant | 3 to 6 | 10 | 10 | 10 |
| Hearth | 3 to 5 | 6 | 7 | 8 |
| Treasure | 2 to 6 | 4 | 4 | 4 |

Ineligible types are removed for a row and the rest renormalised. Rationale: Merchants from row 3 so the player has gold to spend; Hearth never in row 6 because row 7 is all Hearth; Elites start in row 3 so the first two nodes build a level first; Elite weight rises by act as relics matter more.

### Generation Algorithm

Inputs: `run_seed`, `act`, the active Tale (`tales.md`). RNG: the run's `map` stream (`d20-resolution.md` R12); every draw, including retries, continues that one stream, whose state is saved at each node.

1. **Row sizes.** For r = 1 to 7, draw `n_r` from {2: 25, 3: 45, 4: 30}.
2. **Edges (non-crossing staircase).** For each pair of rows (r, r+1) with sizes n and m, nodes ordered left to right: set i = 0, j = 0, add edge (0, 0). While i < n - 1 or j < m - 1: if i = n - 1, j += 1; else if j = m - 1, i += 1; else choose advance i (30), advance j (30) or advance both (40); add edge (i, j). If an advance would give a node a 4th outgoing or incoming edge, advance both instead. This covers every node, keeps edges monotone (never crossing) and caps fan-out and fan-in at 3.
3. **Boss edges.** Every row-7 node links to the Boss.
4. **Fixed types.** Row 1 Fight; row 7 Hearth; in row 4 one node (uniform) becomes Treasure.
5. **Weighted types.** Every unassigned node draws a type from the table above.
6. **Tale pins** (`tales.md` inserted events). Each pin `{event_id, act, rows}` takes an Event node in its row range (leftmost first); if there is none, the leftmost Fight node in range outside row 1 becomes the Event. Never a Treasure, Hearth, Elite or Merchant. Pinned nodes are locked for step 7.
7. **Repair.** For each edge Elite → Elite or Merchant → Merchant, redraw the child excluding that type (up to 5 times, then Fight). If a node has 2 or more children and all share one type, redraw one child once (soft rule, keeps choices meaningful).
8. **Validate** (all must hold):
   - V1 to V3: fixed rows as above.
   - V4: no edge Elite → Elite; no edge Merchant → Merchant.
   - V5: number of start-to-boss paths P ≥ 2, and at least 2 paths whose node-type sequences differ in at least 2 rows.
   - V6: every path has at least 2 combat nodes (Fight or Elite) in rows 1 to 6 (XP floor for `progression.md`).
   - V7: every path has at most 2 Elites.
   - V8: the map has 1 to 3 Elites, 1 to 2 Merchants (in rows 3 to 6), and at most 1 Hearth outside row 7.
   - V9: no crossing edges; fan-out and fan-in 1 to 3.
9. **Retry.** On failure, regenerate from step 1 with the next draws of the `map` stream; at most 50 attempts. After 50, use the act's hand-made fallback map from `data/map_templates.json` (validated offline), then apply step 6.
10. **Tale overrides after validation.** Boss swap (Rat Court: Rat King in Act 1; Coalhand Lantern: Lantern-Keeper in Act 2). Treasure replacement (Founder's Stake: one row-4 Treasure of Act 3 becomes the `deed_room` event); V2 is waived for that act only.
11. **Content assignment.** Each Fight, Elite and Boss node gets a `room_id` (`rooms-and-floors.md`); each Event node gets an `event_id` (`events.md`); each Treasure gets its loot roll (`weapons-and-relics.md`). All use their own named RNG streams, so changing one system's draws never changes the map.

### Seeds

`run_seed` is created when the player arrives at the bar for a night (`d20-resolution.md` R13). Each named stream (`map`, `rooms`, `events`, `loot`, and the others in R12) is seeded once per run by `d20-resolution.md` F6 and continues across acts; stream states are written to the run save at each node. The run summary and pause menu show the seed as an 8-character code. Custom seed entry is a debug option in MVP (open question owned by `d20-resolution.md`).

### Presentation (640 × 360)

- **Look**: a hand-inked chart on the gaming table; node icons are painted tokens, the player is a pewter miniature, travelled edges are inked solid, untravelled edges dotted.
- **Layout**: rows bottom to top. Row y: `y_r = 330 - 38 × r` (row 1 at 292, row 7 at 64), Boss at 26. Node x: `x_i = 250 + (i - (n - 1) / 2) × 110`, jitter ±10 px x and ±4 px y from the map stream. The right panel (x 500 to 636) shows the info card. The whole act fits one screen; no scrolling.
- **Icons**: 20 × 20 px with distinct silhouettes as well as colours (colour-blind safe): Fight crossed swords, Elite horned helm, Event question-marked scroll, Merchant coin purse, Hearth fireplace, Treasure chest, Boss the act boss's silhouette. Tale-pinned nodes carry Tobin's quill. Reachable nodes pulse (1.0 s cycle); visited nodes are stamped.
- **Info card**: type name, one line of description, and for Elites "Guards a relic"; HP, gold, Luck tokens, level and "Act N, Row R" in a top strip.

### Navigation

| Input | Select | Confirm | Inspect any node | Back / pause |
| - | - | - | - | - |
| Keyboard | Left / Right (A / D) cycles reachable nodes | Enter, Space or attack key | Tab toggles a free cursor (arrow keys) | Esc |
| Gamepad | D-pad or left stick left / right | South button | North button toggles free cursor | East exits cursor; Start pauses |
| Mouse | Hover | Click a selected node | Hover any node | Esc |
| Touch | Tap a reachable node (selects, shows card with "Go") | Tap "Go" or tap the node again | Tap any node | Pause button top right |

Default selection: the reachable node with x closest to the player's current node. Touch hit areas are 36 × 36 px (native), larger than the icon. Confirming moves the miniature along the edge (0.4 s), saves the run, then loads the node. Action names come from `input-and-controls.md`.

### Act Transitions

After the Boss dies: boss reward (`weapons-and-relics.md`; boss relics after Acts 1 and 2), Embers (`meta-progression.md`), then "Descend". A 3 s stair transition plays with the title card ("Act 2: The Drowned Cistern"), the player heals 25% of max HP, the next act's map is generated, the flags `act_reached_max` and `last_run.act` are written (`dialogue-and-story.md`), and the run is saved. After the Act 3 Boss the run is won: `hands_won` += 1 (maximum 3) and the player returns to the tavern (`tavern-hub.md`). On a run that starts with `hands_won` = 3, the Act 3 map shows a sealed door above the Boss marked with three dice; after the Champion it opens a Final Hand node (The Croupier, `enemies.md`).

### States and Transitions

GENERATING → SHOWING (input enabled) → MOVING (0.4 s, input locked) → SAVING → IN_NODE → back to SHOWING on completion, or ACT_TRANSITION after the Boss, or RUN_END on death or win.

### Interactions with Other Systems

Rooms (`rooms-and-floors.md`) and Events (`events.md`) receive act and row and return content ids; Tales (`tales.md`) supply pins and weight overrides; Save (`save-and-settings.md`) stores the generated map; HUD (`hud-and-menus.md`) owns shared widgets; `run-economy.md` owns Hearth, Merchant and Treasure contents.

## Formulas

**F1 Type probability**: `P(type | row, act) = w(type, act) / Σ w(eligible, act)`. Example: Act 1 row 2 (Fight, Event, Treasure eligible): Fight 46 / 74 = 62%, Event 32%, Treasure 5%.

**F2 Expected combat nodes per path** (Act 1): row 1: 1; row 2: 0.62; row 3: (46 + 10) / 100 = 0.56; row 4: (1 - 1 / n_4) × 0.56 ≈ 0.37 at n_4 = 3; row 5: 0.56; row 6 (no Hearth): 56 / 94 = 0.60. Sum ≈ 3.7. `enemies.md` F2 and `rooms-and-floors.md` F1 rely on about 3.6.

**F3 Path count**: `paths(node) = Σ paths(parent)` from row 1 (each row-1 node = 1); P = Σ over row 7. Range: 2 (every row width 2, straight edges) to a few hundred. Example: row 1 has 2 nodes; row 2 has 3 nodes with edges (0,0), (0,1), (1,2), so paths = 1, 1, 1; row 3 has 2 nodes with edges (0,0), (1,0), (2,1), so paths = 2, 1 and P over three rows = 3.

**F4 Node position**: `x_i = 250 + (i - (n - 1) / 2) × 110`; for n = 4: 85, 195, 305, 415 px.

**F5 Act-transition heal**: `heal = round(0.25 × max_HP)`; 130 max HP heals 33. Rationale: row 7 Hearth already offers 30% before the boss; 25% after keeps row 1 of the next act fair without erasing the boss's cost.

## Edge Cases

- **50 failed attempts**: fallback template map; logged with the seed for tuning. Target: under 1% of seeds.
- **Row of width 2 feeding width 4**: the staircase gives one parent 2 or 3 children; caps hold.
- **Tale pin with no Event or Fight in its rows**: impossible outside row 1 after step 5 only if every node in range is Treasure, Hearth, Elite or Merchant; then the pin takes any Event node in the act, else the leftmost Fight outside row 1 (matches `tales.md` edge cases). Logged as a data warning.
- **Two pins target the same node**: the second moves to the next row in its range; if none is left, to any Event node in the act.
- **A pin turns a Fight into an Event and breaks V6**: pins are applied before validation, so the map is rejected and regenerated; pinned events are guaranteed on 100% of maps (`tales.md` criterion 7).
- **Player at 0 gold choosing a Merchant**: allowed; Merchant shows items greyed with prices (`run-economy.md`).
- **Quit during MOVING**: the save was not yet written; on resume the player is on the previous node's completed state and chooses again (same map, same contents).
- **Resume mid-node**: re-enters the node with HP at node entry; contents fixed by seed.
- **Degenerate: always taking Events and Hearths to avoid fights**: V6 forces at least 2 combat nodes per path; a low-XP route is legal but leaves the player under-levelled for the Boss, a fair trade.
- **Degenerate: Elite chain for relics**: V4 and V7 cap it at 2 non-adjacent Elites.

## Dependencies

| Doc | Direction | Contract |
| - | - | - |
| `rooms-and-floors.md` | Both | Map passes act, row, type; receives `room_id`. |
| `events.md` | Both | Map passes act and row; receives `event_id`; events may grant map effects ("choose any next-row node"). |
| `d20-resolution.md` | Uses | Named seeded streams (`map`, `rooms`, `events`, `loot`). |
| `run-economy.md` | Both | Merchant, Hearth, Treasure contents; act-transition heal value. |
| `weapons-and-relics.md` | Uses | Treasure, Elite and boss rewards. |
| `enemies.md` | Uses | Boss per act, Final Hand. |
| `tales.md` | Used by | Inserted-event pins, boss swaps, `deed_room` Treasure replacement. |
| `dialogue-and-story.md` | Provides | Writes `act_reached_max`, `last_run.act`; `hands_won` via run end. |
| `meta-progression.md` | Provides | Boss and act completion signals for Embers. |
| `progression.md` | Provides | V6 guarantees the XP floor. |
| `save-and-settings.md` | Uses | Persists map, seed, node, stream states. |
| `input-and-controls.md`, `hud-and-menus.md` | Uses | Actions and shared widgets. |
| `game-data.md` | Uses | `data/map_templates.json` and weights in `data/balance.json`. |

## Tuning Knobs

| Knob | File | Default | Safe range | Category |
| - | - | - | - | - |
| `map.row_size_weights` | balance.json | 2: 25, 3: 45, 4: 30 | each 10 to 60 | Gate |
| `map.type_weights[act]` | balance.json | table above | each ±50% | Gate |
| `map.elite_min_row` | balance.json | 3 | 2 to 4 | Gate |
| `map.max_elites_per_path` | balance.json | 2 | 1 to 3 | Gate |
| `map.min_combat_per_path` | balance.json | 2 | 2 to 4 | Gate |
| `map.max_attempts` | balance.json | 50 | 10 to 200 | Gate |
| `map.act_transition_heal` | balance.json | 0.25 | 0 to 0.5 | Curve |
| `map.move_time` | balance.json | 0.4 s | 0.2 to 0.8 | Feel |

## Visual/Audio Requirements

Parchment chart, painted tokens, pewter miniature, ink edges. Sounds: token slide on move, a soft dice clack on confirm, quill scratch on Tale-pinned nodes.

## Game Feel

The miniature hops along the edge in 0.4 s with a small landing bounce; confirming never takes longer than one press plus 0.4 s.

## UI Requirements

One-screen map, info card, top strip (HP, gold, Luck, level, act and row), legend on the inspect cursor. All node meaning readable without colour.

## Cross-References

`rooms-and-floors.md`, `events.md`, `enemies.md`, `run-economy.md`, `weapons-and-relics.md`, `tales.md`, `d20-resolution.md`, `progression.md`, `save-and-settings.md`, `input-and-controls.md`, `hud-and-menus.md`, `game-data.md`.

## Acceptance Criteria

1. Unit test: over 10,000 seeds per act, every generated map passes V1 to V9, and fewer than 1% use the fallback template.
2. Unit test: the same `run_seed` and act produce an identical map (types, edges, room and event ids) on two runs.
3. Unit test: no generated edge pair crosses (for edges (a, b) and (c, d) between the same rows, a < c implies b ≤ d).
4. Unit test: the measured mean combat nodes per random path in Act 1 is 3.4 to 4.0.
5. Unit test: the Tale pin for an Event in rows 2 to 5 is present on every seed's map for that Tale.
6. Integration test: keyboard, gamepad, mouse and touch can each select and confirm a reachable node, and none can confirm an unreachable one.
7. Integration test: after Boss death the player's HP rises by 25% of max HP (capped at max) and the next act's map loads.
8. Integration test: quitting on the map and reloading shows the same map and position.
9. Screenshot evidence: map screen at 640 × 360 with 4-node rows shows no overlapping icons or labels.
10. Playtest: at least 70% of testers say a route choice in Act 1 was a real decision (post-run question).

## Open Questions

- The 25% act-transition heal is a decision this doc made; `run-economy.md` may move it.
- Custom seed entry for players (shared seeds, daily runs) is not in MVP.
