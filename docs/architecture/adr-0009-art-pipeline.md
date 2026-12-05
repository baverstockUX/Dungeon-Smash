# ADR-0009: Art Pipeline and Character Animation

## Status
Proposed (ready for acceptance; the ADR template reserves `Accepted` for the user, or technical-director on the user's explicit confirmation)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
AI-generated art must become consistent 640x360 pixel art, and the game must run before art exists. A Python script downscales and palette-quantises sprites into sheets, Godot imports them with nearest filtering and no mipmaps, characters use `AnimatedSprite2D` with `SpriteFrames`, `AnimationPlayer` times hitboxes, and missing assets fall back to procedural placeholders.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Animation |
| **Layer** | Presentation |
| **Knowledge Risk** | MEDIUM |
| **References Consulted** | `breaking-changes.md`, `current-best-practices.md` |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | Hitbox active frames line up with sprite frames at 60 physics ticks |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001, ADR-0003 |
| **Enables** | Character, enemy and biome art |
| **Blocks** | Combat feel epic (hitbox timing) |
| **Ordering Note** | Placeholders first so combat work never waits on art |

## Context
Raw AI images are large, soft, off-palette and inconsistent. Combat feel depends on hitboxes matching the drawn swing.

## Decision
- `tools/asset-pipeline/process_sprites.py` (Python 3.11+, Pillow, pinned in `requirements.txt`): read `assets/raw/` (has `.gdignore`); key out the background; crop; downscale to the target frame height with area resampling; threshold alpha at 50%; quantise to the biome palette in `assets/palettes/` with no dithering; optional 1 px outline; pack strip sheets. Writes `assets/sprites/<category>/<name>.png` and `<name>.sheet.json` (frame size, pivot, animations with frames, fps, loop) plus a provenance sidecar (source tool and prompt). Output is deterministic.
- Import: nearest filter (project default, ADR-0001), lossless, mipmaps off, saved as the default Texture preset so every `.import` agrees.
- `SpriteFramesBuilder` (system) builds `SpriteFrames` from the sheet JSON with `AtlasTexture` regions, cached per path. Characters play locomotion on `AnimatedSprite2D`.
- Attacks: each attack's active window (`active_start`, `active_end` in frames) lives in `weapons.json` / `enemies.json`. `AttackAnimationBuilder` makes an `Animation` per attack that sets the sprite frame and toggles the hitbox shape, so frame and hitbox share one clock. `AnimationPlayer` runs in physics process mode.
- Fallback: if a sheet or texture is missing, the builder makes `SpriteFrames` from generated `Image`/`ImageTexture` coloured shapes sized from data, with the entity's initials. Hitbox logic runs unchanged. Missing assets are listed in the data error overlay (ADR-0003).

### Implementation Guidelines
- Hitbox timings must come from data, never be keyed by hand in the editor.
- Placeholder shapes must use filled rects, not `draw_line` outlines.
- Raw AI images must never be imported by Godot.

## Alternatives Considered
- **`AnimationPlayer` only, with `Sprite2D` frames**: one system, but locomotion becomes verbose. Rejected.
- **Hand-keyed hitboxes in `.tscn`**: visual, but not data-driven and invisible to balance review. Rejected.
- **Aseprite pipeline**: excellent for hand art; we start from AI images. Can join later via the same sheet JSON.

## Consequences
- Positive: consistent palette and scale; combat is playable on day one; art can be swapped without code.
- Negative: AI output still needs a human cleanup pass for readability at 32 px.

## Risks
- Quantisation muddies small details. Mitigation: per-asset target height and palette override in the sheet config.
- Licence of AI output. Mitigation: provenance sidecars reviewed before release.

## GDD Requirements Addressed
Foundational. Enables melee combat feel and character presentation in `design/game-brief.md`.

## Validation Criteria
Unit test: builder output for a fixture sheet; placeholder path when the file is absent. Visual: screenshot of a swing with hitbox debug shapes in `production/qa/evidence/`.

## Engine Verification Notes
- Confirmed: 4.7 draws `CanvasItem` lines without the antialiasing feather, so lines look thinner (`breaking-changes.md`), hence filled placeholders; `Animation.length` metadata change is C# only.
- Unverified: `AnimationMixer.callback_mode_process` physics value; `Animation.add_track` / `track_insert_key`; `SpriteFrames.add_frame`; the import keys `mipmaps/generate` and `compress/mode`. All pre-cutoff, not in the reference.
