# ADR-0004: Seeded RNG with Named Streams

## Status
Proposed (ready for acceptance; the ADR template reserves `Accepted` for the user, or technical-director on the user's explicit confirmation)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
d20 rolls, loot, map and events must not change when a player reloads a save. One run seed derives named `RandomNumberGenerator` streams whose state is saved at every map node, so reloading a node reproduces its outcomes.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | LOW |
| **References Consulted** | `VERSION.md`, `breaking-changes.md` |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | Save, reload, and compare the next 100 values of every stream |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002, ADR-0003 |
| **Enables** | ADR-0005, ADR-0008 |
| **Blocks** | Dice, combat, loot, map generation, events, fortune |
| **Ordering Note** | Must exist before any system draws a random number |

## Context
A single shared generator means any extra roll (a cosmetic spark, an AI decision) shifts every later result, so reloads and seeded runs diverge.

## Decision
- `Rng.begin_run(run_seed: int)` creates streams: `combat`, `loot`, `map`, `events`, `fortune`, `ai`, `room`, `shop`, `dialogue`, `tales`, `cosmetic`. Asking for an unknown name is an error.
- Stream seed = FNV-1a 64 of `"<run_seed>:<stream_name>"`, written in GDScript so it never depends on `String.hash()` staying stable across engine versions.
- At each map node `SaveService` writes, per stream, `seed` and `state` as strings (64-bit values exceed JSON's exact integer range). Restore sets `seed` first, then `state`.
- Content for a node (layout, spawns, chest loot, shop stock, event outcome table) is rolled from its stream when the node is entered, before play, so actions inside a room cannot reroll rewards.
- `cosmetic` feeds particles, pitch variation and other looks only; it must never affect an outcome and is not saved.
- The run seed shows as a short code on the run summary; a typed seed starts an unranked run.

### Implementation Guidelines
- Game code must never call global `randi()`, `randf()`, `randomize()` or `Array.pick_random()`/`shuffle()`; CI greps `src/` for them.
- Systems must receive a stream by injection, never fetch `Rng` themselves.
- Tests must use fixed seeds.

## Alternatives Considered
- **One global RNG**: simplest; any extra call changes everything. Rejected.
- **Stateless per-node seeds (run seed plus node index), nothing saved**: no state to store, but run-long sequences such as a fortune deck lose continuity. Rejected; node-entry pre-rolling gives the same protection.
- **Engine `seed()` global**: same problem as one global RNG. Rejected.

## Consequences
- Positive: reloads are honest; seeds are shareable; bugs reproduce from a seed and a node index.
- Negative: real-time combat rolls inside a room still depend on what the player does, so a replayed fight is not identical. Accepted: determinism is guaranteed at node granularity.

## Risks
- Someone uses `cosmetic` for a gameplay roll. Mitigation: review rule plus a test that runs a node with cosmetic draws added and expects equal outcomes.
- GDScript 64-bit multiply wrap assumed for FNV-1a. Mitigation: unit test against published FNV-1a 64 vectors.

## GDD Requirements Addressed
Foundational, no GDD requirement. Enables d20 resolution, loot, the branching map, events and fortune.

## Validation Criteria
Unit test: save streams, draw N values, restore, draw again, values equal. Integration test: reload at a node yields the same room and loot.

## Engine Verification Notes
- Confirmed: nothing in `breaking-changes.md` or `deprecated-apis.md` touches `RandomNumberGenerator` from 4.4 to 4.7.
- Unverified (pre-cutoff memory, absent from the reference): `RandomNumberGenerator.seed` and `.state` properties and that setting `seed` resets `state`; GDScript integer overflow wrapping on multiply.
