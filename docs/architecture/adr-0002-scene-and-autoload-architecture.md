# ADR-0002: Scene and Autoload Architecture

## Status
Proposed (ready for acceptance; the ADR template reserves `Accepted` for the user, or technical-director on the user's explicit confirmation)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
Game logic must be unit-testable headless while scenes stay simple. Eight autoloads hold global services, game rules live in RefCounted system classes with injected dependencies, and nodes are thin views; code lives under `src/`.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | HIGH (4.7 typed-return override change) |
| **References Consulted** | `VERSION.md`, `breaking-changes.md`, `current-best-practices.md` |
| **Post-Cutoff APIs Used** | None required; `@abstract` (4.5) optional for system interfaces |
| **Verification Required** | Autoload order boots cleanly; parse check passes on every script |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | None |
| **Enables** | ADR-0003, ADR-0004, ADR-0005, ADR-0006, ADR-0008, ADR-0010 |
| **Blocks** | All gameplay epics |
| **Ordering Note** | Autoload order below is load-bearing |

## Context
A roguelite with d20 rolls, map generation, events, Tales and meta progression has a lot of rule code. Rules inside nodes need a running scene tree to test; rules inside autoloads are global state that tests cannot isolate.

## Decision
Autoloads, in this order (each may use only those above it):
1. `Bus`: signals only, for global events (`run_started`, `node_entered`, `flag_changed`, `player_died`).
2. `GameData`: validated content from `res://data/` (ADR-0003); read-only after boot.
3. `Rng`: named seeded streams (ADR-0004).
4. `Profile`: meta progression, profile flags, settings, in memory.
5. `RunState`: the run in progress (map, node, player build, run flags).
6. `SaveService`: persists `Profile` and `RunState` (ADR-0005).
7. `SceneRouter`: scene changes, transitions, save-at-node hook.
8. `AudioDirector`: music and SFX buses.

Systems (`CombatResolver`, `DiceRoller`, `MapGenerator`, `LootTable`, `EventRunner`, `DialogueSelector`, `ConditionEvaluator`, `TaleTracker`, `MetaProgression`) are `RefCounted` classes with `class_name`, built with their dependencies, e.g. `DiceRoller.new(rng_stream, balance)`. Scene controllers are the composition root: they fetch autoloads and pass them in.

Nodes are views: actors own physics, animation and input reading, call systems for outcomes, and signal up. Direct signals for parent and child; `Bus` only for cross-scene events.

Layout: `src/autoload/`, `src/systems/<domain>/`, `src/actors/`, `src/scenes/<boot|title|tavern|map|room|event|shop>/`, `src/ui/`, `src/util/`.

### Implementation Guidelines
- Systems must never name an autoload; they receive what they need.
- Autoloads must stay thin facades; rules belong in systems.
- Overrides of typed virtuals must have an explicit `return` (4.7 rule).
- Scripts must be parse-checked with the framework script, not `--check-only`.

## Alternatives Considered
- **Logic in autoload singletons**: quick, but global state breaks test isolation. Rejected.
- **Logic in nodes**: idiomatic, but tests need scene trees and timing. Rejected for rules; kept for feel code.
- **ECS addon**: needless dependency for this scale. Rejected.

## Consequences
- Positive: rules test headless in milliseconds; scenes are swappable; save state has one owner (`RunState`).
- Negative: more wiring code in controllers; eight autoloads to document in `CLAUDE.md`.

## Risks
- Autoloads creeping into dumping grounds. Mitigation: code review checks each new autoload function against this ADR.

## GDD Requirements Addressed
Foundational, no GDD requirement. Enables combat, map, events, Tales, dialogue and meta progression systems.

## Validation Criteria
Every system in `src/systems/` has a unit test that constructs it without a scene tree.

## Engine Verification Notes
- Confirmed: typed-return overrides need an explicit `return` in 4.7 (`breaking-changes.md`); `--check-only` fails on valid code naming an autoload, so the parse check is `.claude/scripts/godot-parse-check.gd` (`current-best-practices.md`); `@abstract` exists from 4.5 (`VERSION.md`), syntax unverified.
- Unverified from the reference: `RefCounted`, `class_name` and `[autoload]` registration are pre-cutoff and unchanged as far as the reference shows; it does not document them.
