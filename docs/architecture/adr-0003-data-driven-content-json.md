# ADR-0003: Data-Driven Content in JSON

## Status
Proposed (ready for acceptance; the ADR template reserves `Accepted` for the user, or technical-director on the user's explicit confirmation)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
Gameplay values and content must live outside code. All content is JSON in `res://data/`, loaded and validated once at boot by `GameData`, with errors shown in a debug overlay and integer fields cast with `int()` because JSON numbers arrive as `float`.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM |
| **References Consulted** | `VERSION.md`, `breaking-changes.md`, `current-best-practices.md` |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | JSON files are present and readable in exported Web and desktop builds |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 |
| **Enables** | ADR-0004, ADR-0006, ADR-0007, ADR-0008, ADR-0009 |
| **Blocks** | Combat, loot, map, events, Tales, dialogue epics |
| **Ordering Note** | Validator ships with the first data file, not later |

## Context
The coding standards require data-driven gameplay values. Content will be authored largely by agents and scripts, reviewed as diffs, and tuned often.

## Decision
- Files: `balance.json`, `weapons.json`, `relics.json`, `enemies.json`, `rooms/<biome>/*.json`, `events.json`, `tales.json`, `dialogue.json`, `perks.json`, `spells.json`, `consumables.json`, `fortune.json`, `flags.json`, plus `controls.json` (ADR-0006).
- Each file is `{"schema": <int>, "entries": [...]}` (`balance.json` is one object). Every entry has a unique snake_case `id`.
- Loading: `FileAccess.get_file_as_string()` then `JSON.new().parse()` so the error line is reported.
- Validation in a `DataValidator` RefCounted: required keys, types, ranges, enums, and cross-references (an enemy drop names a real relic; a condition names a flag in `flags.json`). Errors are `{file, path, message}` records.
- Integers: JSON numbers come back as `float`. Fields the schema marks `int` are checked to be whole and cast with `int()` once at load; systems never see the float. Values past 2^53 (seeds, RNG state) are stored as strings (ADR-0004).
- Debug builds: boot continues and a `DataErrorOverlay` (CanvasLayer, F9 toggles) lists every error. Release builds: a broken entry is dropped and logged; a broken `balance.json` stops at an error screen.
- Export presets list `data/*` in the non-resource include filter so the files ship whatever the editor classifies them as.

### Implementation Guidelines
- Code must never hardcode a tunable number; add it to `balance.json`.
- Systems must read content through `GameData` getters by id, never parse files themselves.
- Every new file must have a validator before content is added.

## Alternatives Considered
- **Custom `Resource` classes in `.tres`**: typed, inspector editing, native ints. But `.tres` diffs are noisier, agents author them less reliably, and cross-file validation still has to be written. Rejected for content; `.tres` stays for TileSets and themes.
- **CSV for balance**: good for spreadsheets, weak for nested data. Rejected.
- **No validation, fail at use**: typos surface mid-run. Rejected.

## Consequences
- Positive: diffable, tool-friendly, moddable later; one validator catches broken references at boot.
- Negative: no inspector editing; hand-written schemas; the float-to-int cast is a rule people must remember.

## Risks
- Validator drifting from use. Mitigation: unit tests feed each validator good and bad fixtures in `tests/fixtures/data/`.
- Files missing from an export. Mitigation: smoke test reads one entry per file in the exported Web build.

## GDD Requirements Addressed
Foundational, no GDD requirement. Satisfies the data-driven rule in `.claude/docs/coding-standards.md`; enables every content system.

## Validation Criteria
A deliberately broken fixture produces the expected error records; boot time for all data stays under 200 ms on desktop.

## Engine Verification Notes
- Confirmed: no 4.5 to 4.7 breaking change touches `JSON` or `FileAccess` reads in `breaking-changes.md`; `FileAccess.store_*` returning `bool` (4.4) matters only for writes (ADR-0005).
- Unverified: whether 4.7 exports `.json` as a resource without an include filter (hence the filter); `JSON.get_error_line()` and `get_error_message()` names; that `JSON.parse` returns every number as `float` (well known pre-cutoff behaviour, not documented in the reference).
