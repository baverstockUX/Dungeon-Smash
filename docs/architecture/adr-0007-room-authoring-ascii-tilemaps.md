# ADR-0007: Room Authoring as JSON ASCII Grids

## Status
Proposed (ready for acceptance; the ADR template reserves `Accepted` for the user, or technical-director on the user's explicit confirmation)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
Rooms must be cheap to author, review and vary. Rooms are JSON files holding ASCII tile grids with spawn and hazard markers, built at runtime into `TileMapLayer` nodes using one `TileSet` per biome, with one-way platforms on their own physics layer.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Physics |
| **Layer** | Feature |
| **Knowledge Risk** | MEDIUM |
| **References Consulted** | `deprecated-apis.md`, `breaking-changes.md`, `modules/ui.md` |
| **Post-Cutoff APIs Used** | None required |
| **Verification Required** | Room build time on a low-end phone; drop-through works |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001, ADR-0003, ADR-0004 |
| **Enables** | Combat rooms, biome art |
| **Blocks** | Room and map epics |
| **Ordering Note** | Biome `TileSet`s must share the atlas role convention |

## Context
Many small combat and platforming rooms across biomes, authored mostly by agents and scripts, varied per run by the `room` stream.

## Decision
- `data/rooms/<biome>/<room_id>.json`: `id`, `biome`, `tags`, `weight`, `spawns` (named groups), and `grid`, an array of equal-length strings. Tiles are 16 px; a screen is 40x22.5 tiles and rooms may be wider.
- Shared legend in `data/rooms/legend.json`: `#` solid, `=` one-way platform, `.` empty, `^` spikes, `P` player spawn, `E` enemy from the biome pool, `1` to `9` named spawn groups, `D` exit, `C` chest.
- `RoomBuilder` (RefCounted) parses the grid into a `RoomLayout` (cells and markers). It is unit-tested without a scene.
- `RoomView` writes the layout to three `TileMapLayer`s: `Terrain` (solid collision), `Platforms` (one-way collision, own physics layer bit), `Decor` (no collision). Hazards and chests are instanced scenes, since they carry behaviour.
- One `TileSet` per biome in `assets/tilesets/<biome>.tres`, all with the same atlas coordinates per role, so the builder is biome-agnostic.
- Drop-through: down plus jump clears the player's platform mask bit for `balance.drop_through_time`.
- Validation at boot: rectangular grid, exactly one `P`, at least one `D`, known characters only; a debug flood fill warns about unreachable exits.

### Implementation Guidelines
- Code must use `TileMapLayer`, never the deprecated `TileMap`.
- Room scripts must never hold layout; layout comes only from JSON.
- A debug `RoomPreview` scene must load any room by id.

## Alternatives Considered
- **Rooms as `.tscn` scenes**: visual editing in Godot, but `TileMapLayer` stores cells as an encoded byte array, so diffs are unreadable and merges collide; agents cannot author it reliably and validation would need a separate pass. Rejected.
- **LDtk or Tiled with an import addon**: good editors, but a new tool and addon need technical-director sign-off and add an import step. Deferred.
- **Fully procedural rooms**: endless variety, weak authored feel for platforming. Rejected.

## Consequences
- Positive: rooms are reviewable text; mirroring and spawn variation are trivial; one validator.
- Negative: no WYSIWYG; decor needs a pass beyond the grid (autotiling) later.

## Risks
- Runtime build cost on Web. Mitigation: build during the room transition fade; measure.
- One-way polygon misconfigured in a biome `TileSet`. Mitigation: integration test builds each biome's test room and checks platform collisions.

## GDD Requirements Addressed
Foundational. Enables melee plus platforming rooms and the branching map in `design/game-brief.md`.

## Validation Criteria
Unit tests for parse and validation; integration test lands the player on a `=` tile and drops through it.

## Engine Verification Notes
- Confirmed: `TileMapLayer` replaced `TileMap` (`deprecated-apis.md`); 4.6 scene tiles rotate like atlas tiles (`modules/ui.md`); 4.7 adds an optional `direction` to `PhysicsServer2D.body_set_shape_as_one_way_collision()` (`breaking-changes.md`), which we do not call.
- Unverified: `TileMapLayer.set_cell()` signature; the `TileData` one-way collision setter; the claim that `.tscn` cell data is an encoded byte array (from memory).
