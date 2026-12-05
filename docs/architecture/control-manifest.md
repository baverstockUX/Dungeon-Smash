# Control Manifest: Last Orders

> **Manifest Version:** 2026-12-05
> **Owner**: Technical Director
> **Applies to**: everything under `src/`, `data/`, `tests/`
> **Source**: `docs/architecture/architecture.md` (section numbers below refer to it) and the ADRs in `docs/architecture/`

Flat rules for programmers. "Must" rules are required in every story; "Never"
rules are rejected at review. A story that needs to break a rule raises it
with the lead-programmer first, who escalates to the technical director.

---

## Foundation and Core (autoloads, data, save, RNG)

**Must**

1. Keep to the eight autoloads: `GameData`, `Rng`, `Bus`, `SaveService`, `Profile`, `RunState`, `SceneRouter`, `AudioDirector`. An autoload is a thin `Node` that owns one `RefCounted` model (`GameDb`, `RngStreams`, `SaveStore`, `ProfileData`, `RunData`). (Section 3)
2. Name model classes differently from autoload nodes; a `class_name` that equals an autoload name does not compile.
3. Validate every data file through `DataValidator` at boot and report errors in the `DATA ERROR [file] path id=...: message` format from `game-data.md`. Debug builds refuse to start a run while errors exist.
4. Convert JSON numbers to `int` after validation for every integer field; JSON numbers arrive as floats.
5. Write 64-bit integers (run seed, every `RandomNumberGenerator` state) to JSON as decimal strings. JSON doubles lose precision above 2^53. (Section 9)
6. Draw every random number from a named stream in `RngStreams` (stream names from d20 R12). Seed streams with `StableHash` (FNV-1a), never with `hash()` or `String.hash()`.
7. Save only through `SaveService.request_save(reason)` at the GDD trigger points; do all file access through `FilePort` so the store is testable with an in-memory fake. (Section 9)
8. Check the `bool` returned by `FileAccess.store_*` (4.4 and later) and treat `false` as a failed write.

**Never**

9. Never add a ninth autoload or a static variable that holds game state.
10. Never call `randi()`, `randf()`, `randi_range()` or a fresh `RandomNumberGenerator.new()` in gameplay code; a draw outside `RngStreams` breaks seed reproduction.
11. Never write `user://` files directly or write outside the ADR-0005 atomic sequence (`.tmp`, check the `bool`, read back, current to `.bak`, `.tmp` into place).
12. Never rename a shipped content id; retire it with `"deprecated": true`.

## Feature systems (gameplay, run, narrative, meta)

**Must**

13. Implement every GDD rule in a `RefCounted` class whose dependencies (`GameDb`, `RngStreams`, models, other systems) arrive through `_init()` or a `setup()` call. Systems must be constructible in a unit test with no scene tree.
14. Read every gameplay number from `GameDb` (balance sections in `data/balance/<section>.json`, or content files). The only literals allowed in rules code are 0, 1, -1 and array indices.
15. Apply data effects through `EffectRegistry` and evaluate data conditions through `ConditionEvaluator`. Each owning system registers its effect handlers at boot with a parameter schema the validator can check.
16. Route every damage event through `Hurtbox.hurt(hit)` to `Health.apply(hit)`; roll exactly one `RollResult` per swing and apply it to every target that swing hits (d20 R4).
17. Change `RunData.phase` only in `RunFlow`; views report intent (`node_chosen`, `room_cleared`, `player_died`) and `RunFlow` decides.
18. Run gameplay logic in `_physics_process` at 60 ticks per second and implement hit-stop with `CombatClock` scaled delta.
19. Mark abstract bases with `@abstract` (4.5 and later), for example `EnemyBrain`, and give every override of a typed method an explicit `return` (4.7 rule).

**Never**

20. Never let a Feature system import a view class, read an autoload, or call `get_node()`, `get_tree()` or `$`.
21. Never change `Engine.time_scale` for hit-stop or slow motion.
22. Never let two Feature systems call each other in a cycle; Tavern Hub and Meta Progression share state only through `Profile`.

## Presentation (scenes, views, UI, rendering)

**Must**

23. Change scenes only with `SceneRouter.go(scene_id)`; pass state only through `RunState` and `Profile`. Composition roots (top-level scene scripts) are the only code that reads autoloads. (Section 6.3)
24. Set collision layers and masks from the named constants in `PhysicsLayers` matching the table in section 8.4; layer bit numbers are fixed once shipped.
25. Read input through `InputService` actions and `InputFrame`, never raw keys or buttons. Identify input devices by event type or `InputEvent.DEVICE_ID_MOUSE` / `DEVICE_ID_KEYBOARD`, never `device == 0` (4.7).
26. Put HUD, overlays and the fader on `CanvasLayer`s (layers 10, 20 and 100) so `CanvasModulate` and lights do not touch them.
27. Use `Parallax2D` for backdrops, `TileMapLayer` for tiles, `CPUParticles2D` for particles, and whole-pixel line widths (4.7 lines have no antialiasing feather).
28. Give every interactive `Control` a focus neighbour path and an accessible name; the UI must work with keyboard, gamepad and touch alone (4.6 dual focus).
29. Keep every frame inside the section 11 budgets: at most 8 visible `PointLight2D` on web, 12 live enemies, 40 projectiles, no new `Array` or `Dictionary` per tick in motors, brains or hit tests.

**Never**

30. Never pass parameters through `SceneRouter`, scene metadata, or loose variables on autoload nodes.
31. Never use `TileMap`, `ParallaxBackground`, `ParallaxLayer`, `GPUParticles2D`, `LightOccluder2D` shadows or normal maps in MVP content.
32. Never use a Forward+ or Mobile only feature; the renderer is `gl_compatibility` on every platform.
33. Never place art off the 1x pixel grid: no fractional sprite scale, no smoothing filter on canvas textures.

## Engine API discipline

34. Check `docs/engine-reference/godot/` before using any engine API. An API listed as unverified in section 14 gets a note in the story and a check on the pinned editor before the story closes.
35. Use typed GDScript everywhere: typed variables, typed `Array[T]` and `Dictionary[K, V]`, typed signal connections (`signal_name.connect(callable)`), never string `connect()`.

## Tests and delivery

36. Write the unit test before the system (Logic stories) in `tests/unit/<system>/`; build data with `tests/helpers/data_factory.gd`; no file I/O in unit tests.
37. Integration tests load `tests/fixtures/data/` only; the one exception is `tests/integration/data/test_game_data_valid.gd`, which loads the real `res://data/`.
38. Run `godot --headless --path . --import` on a fresh clone, then the gdUnit4 command from section 12; exit 101 (orphan nodes) counts as a failure.
39. Never disable, skip or weaken a failing test to pass CI.
40. Every player-observable story closes with a retained screenshot in `production/qa/evidence/`, taken from a launched build, and the browser build is checked at least once per milestone.
