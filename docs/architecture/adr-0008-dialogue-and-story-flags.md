# ADR-0008: Dialogue Selection and Story Flag Registry

## Status
Proposed (ready for acceptance; the ADR template reserves `Accepted` for the user, or technical-director on the user's explicit confirmation)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
Tavern banter, events and Tales need lines that react to story and run state without repeating. Dialogue is JSON lines chosen by priority and conditions, with once-only and cooldown rules, and every story flag is declared in a registry, `data/flags.json`.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core |
| **Layer** | Feature |
| **Knowledge Risk** | LOW (pure GDScript) |
| **References Consulted** | `breaking-changes.md`, `modules/ui.md` |
| **Post-Cutoff APIs Used** | None; inline icons would use the 4.7 `RichTextLabel` image parameters |
| **Verification Required** | None beyond unit tests |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002, ADR-0003, ADR-0004, ADR-0005 |
| **Enables** | Events, Tales, shop unlocks (shared condition evaluator) |
| **Blocks** | Tavern hub, events, Tales epics |
| **Ordering Note** | `flags.json` before any content that sets a flag |

## Context
Story flags will be read and written by dialogue, events, Tales and meta progression. Unregistered string flags rot: a typo silently reads as false.

## Decision
- `flags.json` entries: `id`, `scope` (`profile` or `run`), `type` (`bool` or `int`), `default`, `description`. `FlagStore` reads and writes through the registry, rejects unknown ids and wrong types, and emits `Bus.flag_changed`. Profile values live in `Profile`, run values in `RunState`.
- `dialogue.json` lines: `id`, `context` (for example `tavern_enter`), `speaker`, `text`, `priority`, `weight`, `conditions`, `once` (`ever` or `run`), `cooldown` (`{"runs": n}` or `{"visits": n}`), `sets` (flag operations).
- Conditions are JSON, not strings: `all`, `any`, `not`, and leaves such as `{"flag": "met_bard", "eq": true}`, `{"run": "gold", "gte": 50}`, `{"meta": "runs_completed", "gte": 1}`. Run and meta keys come from a whitelist exposed by `RunState.query()` and `Profile.query()`.
- `DialogueSelector.pick(context, speaker)`: filter eligible lines, keep the highest priority, break ties by weight using the `dialogue` stream. History (`count`, `last_run`, `last_visit`) is kept in `profile.dialogue_history`.
- Validation: every condition names a registered flag or whitelisted key; every context has at least one unconditional line so selection never comes back empty.
- One `ConditionEvaluator` serves dialogue, events, Tales and unlocks.

### Implementation Guidelines
- Code must never read or write a flag that is not in `flags.json`.
- Conditions must never be evaluated with `Expression` or string parsing.

## Alternatives Considered
- **`Expression` strings**: compact, but cannot be validated at boot and run arbitrary code if modded. Rejected.
- **Dialogue addon or Ink**: richer branching, but a new dependency (technical-director sign-off) and our lines are mostly barks. Deferred.
- **Free-form flag strings**: no registry to maintain; typos fail silently. Rejected.

## Consequences
- Positive: typos caught at boot; lines vary without repeating; one condition language.
- Negative: JSON conditions are wordier than an expression language.

## Risks
- Priority inflation hides lines. Mitigation: a debug report counting how often each line is eligible across seeded simulated visits.

## GDD Requirements Addressed
Foundational. Enables story flags, events, Tales and tavern dialogue in `design/game-brief.md`.

## Validation Criteria
Unit tests: priority order, once and cooldown rules, unknown flag rejected, empty-context validation error.

## Engine Verification Notes
- Confirmed: 4.7 renamed `RichTextLabel` image parameters to `width_unit` / `height_unit` (`breaking-changes.md`); relevant only if lines embed icons.
- Unverified: none used beyond core GDScript `Dictionary` and `Array`.
