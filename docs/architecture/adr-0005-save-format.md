# ADR-0005: Save Format and Atomic Writes

## Status
Proposed (ready for acceptance; the ADR template reserves `Accepted` for the user, or technical-director on the user's explicit confirmation)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
The game saves at every map node on desktop and in the browser, where `user://` is IndexedDB. Two versioned JSON files, `user://profile.json` and `user://run.json`, are written atomically through a temp file and rename with a `.bak` fallback.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM (Web persistence behaviour) |
| **References Consulted** | `VERSION.md`, `breaking-changes.md`, `current-best-practices.md` |
| **Post-Cutoff APIs Used** | `FileAccess.store_string()` returns `bool` (4.4) |
| **Verification Required** | Browser tab closed one second after a save keeps the save |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002, ADR-0004 |
| **Enables** | Meta progression, story flags, settings |
| **Blocks** | Save and continue, tavern hub unlocks |
| **Ordering Note** | Schema version 1 is frozen at first public build |

## Context
A crash or closed tab mid-write must not corrupt progress. Meta progression and the run in progress have different lifetimes.

## Decision
- `profile.json`: `schema_version`, `meta` (unlocks, currencies, stats), `flags` (profile scope, ADR-0008), `dialogue_history`, `settings` (audio, scaling, bindings), `last_concluded_run_id`.
- `run.json`: `schema_version`, `run_id`, `run_seed` (string), `rng` streams (ADR-0004), `map`, `node_index`, `status`, player build, inventory, run flags, Tale progress.
- **Write**: serialise; write `<name>.tmp`, fail if `store_string()` returns `false`; close; delete old `.bak`; rename target to `.bak`; rename `.tmp` to target.
- **Read**: try target, then `.bak`, then a complete `.tmp`; each must parse and pass validation. A recovery shows a short notice.
- **Versions**: `SaveMigrations` holds one function per step (v1 to v2 and so on). A file newer than the build is never overwritten; the player sees a message.
- **Run end** is idempotent: write `run.json` with `status: "ended"`; apply rewards to the profile and set `last_concluded_run_id`; save profile; delete `run.json`. On boot an ended run already credited is deleted, otherwise credited then deleted.
- **Web**: `user://` is IndexedDB behind the Emscripten file system. The engine syncs after files close. At boot, if `OS.is_userfs_persistent()` is false (private browsing, blocked storage), settings show "progress will not be kept". We do not call `FS.syncfs` through `JavaScriptBridge` by default: it can race the engine's own sync. If the tab-close test loses data, add one guarded flush behind `OS.has_feature("web")` with a single in-flight flag.
- `SaveService` takes a `FileStore` dependency so unit tests run in memory.

### Implementation Guidelines
- Code must never write a save file in place.
- Every save change must bump `schema_version` and add a migration with a test.

## Alternatives Considered
- **`ConfigFile` or `store_var` binary**: compact, but opaque to debugging and to agents. Rejected.
- **One file for everything**: a corrupt run would take meta progress with it. Rejected.
- **Browser `localStorage` via `JavaScriptBridge`**: size limits, Web-only code path. Rejected.

## Consequences
- Positive: corruption-resistant; human-readable; desktop and Web share one path.
- Negative: two renames per save; migrations to maintain.

## Risks
- Rename semantics differ by platform (Windows will not rename onto an existing file). Mitigation: the delete-then-rename order above; tested on Windows and Web.
- IndexedDB sync lag. Mitigation: the tab-close test and the guarded flush fallback.

## GDD Requirements Addressed
Foundational. Satisfies "save at each map node" from `design/game-brief.md`; enables meta progression and story flags.

## Validation Criteria
Unit tests: round trip, truncated file falls back to `.bak`, migration v1 to v2, ended-run idempotency. Manual: Web tab-close test with evidence in `production/qa/evidence/`.

## Engine Verification Notes
- Confirmed: `FileAccess.store_*` return `bool` since 4.4 (`breaking-changes.md`).
- Unverified (not in the reference): `OS.is_userfs_persistent()`; `DirAccess.rename_absolute()` overwrite behaviour per platform; when the Web build syncs IndexedDB after a close; whether `FS.syncfs` from `JavaScriptBridge.eval()` is safe alongside the engine.
