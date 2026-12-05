# Last Orders: Technical Architecture

> **Status**: Draft (Technical Director, 2026-12-05)
> **Engine**: Godot 4.7 (pinned; installed editor version NOT DETERMINED, see `docs/engine-reference/godot/VERSION.md`)
> **Language**: GDScript, static typing everywhere
> **Design source**: `design/gdd/systems-index.md` and the 18 GDDs it lists
> **Companion**: `docs/architecture/control-manifest.md` (the rules programmers follow day to day). ADRs are written separately under `docs/architecture/`.

This document is the map. It says where every system lives, what it exposes,
which data it owns, how scenes follow each other, how state crosses scene
boundaries, and what the browser build may spend. It builds on decisions
already taken and does not reopen them: Compatibility renderer everywhere,
640 x 360 base viewport, code in `src/`, content in `res://data/*.json`, the
eight autoloads listed in section 3, rooms as JSON ASCII grids, dialogue and
events as JSON with a closed effect vocabulary, and systems as plain
`RefCounted` classes with injected dependencies.

---

## 1. Principles

1. **Systems are data plus rules; nodes are views.** Every rule in a GDD is
   implemented in a `RefCounted` class that can be constructed in a unit test
   with `new()` and an injected `GameDb`, `RngStreams` and model objects. Nodes
   read input, call a system, and draw the result.
2. **Content is data.** Enemies, rooms, relics, events, Tales, dialogue and every
   tuning number come from `res://data/`. Code registers behaviour ids (AI
   brains, effect types, condition operators); data selects them.
3. **One source of truth per value.** Persistent meta lives in `Profile`; the
   live run lives in `RunState`; everything else is derived or transient.
4. **Scenes receive nothing.** Scene changes carry no parameters. A scene reads
   what it needs from `RunState` / `Profile` in its composition root.
5. **Determinism.** Every random draw comes from a named stream in `Rng`, so a
   run seed reproduces map, rooms, loot, events and rolls on every platform.
6. **Web parity.** The browser build (no threads, WebGL 2) is the lowest common
   denominator. A feature that cannot run there is desktop polish only and must
   degrade without changing gameplay.

---

## 2. Layering and dependency direction

```text
Presentation   src/ui, src/scenes (views, screens, HUD)
     |  reads models, calls systems, listens to signals
Feature        src/gameplay, src/run, src/narrative, src/meta
     |  pure RefCounted systems; depend only on Core and Foundation
Core           src/core/rules (conditions, effects), src/core/rng, src/core/data
     |
Foundation     src/core/save, src/core/bus, src/core/router, src/input, src/audio
```

Dependencies point downwards only. A Feature system never imports a view
class; a Core class never imports a Feature class (effects reach Feature code
through the `EffectRegistry`, where each Feature registers its own handlers at
boot). The two circular reads in the systems index (Tavern Hub and Meta
Progression) are broken as the index says: both read and write through
`Profile`, never through each other.

---

## 3. Autoloads

Exactly eight, in this load order. An autoload is a thin `Node` that owns one
`RefCounted` model and exposes it. Autoload node names must not equal any
`class_name` (Godot refuses a class that hides an autoload), so the model
classes have different names.

| # | Autoload | Script | Owns (model class) | Responsibility |
|---|----------|--------|--------------------|----------------|
| 1 | `GameData` | `src/core/data/game_data_autoload.gd` | `GameDb` | Load and validate all JSON at boot; typed lookup (`enemy(id)`, `room(id)`, `balance(section)`); debug hot reload |
| 2 | `Rng` | `src/core/rng/rng_autoload.gd` | `RngStreams` | Named seeded `RandomNumberGenerator` streams; `get_state()` / `set_state()` for saves |
| 3 | `Bus` | `src/core/bus/bus.gd` | none | Cross-cutting signals only (section 3.1) |
| 4 | `SaveService` | `src/core/save/save_service_autoload.gd` | `SaveStore` | Atomic write, backup, recovery, migration, coalesced save requests |
| 5 | `Profile` | `src/core/profile/profile_autoload.gd` | `ProfileData` | Embers, forge, unlocks, stats, story flags, settings |
| 6 | `RunState` | `src/run/run_state_autoload.gd` | `RunData` | Current run: seed, map, act, row, node, phase, hp, gold, weapon, relics, level, Tale, node_state |
| 7 | `SceneRouter` | `src/core/router/scene_router.gd` | `SceneCatalogue` | Scene changes by id with fade; no payloads |
| 8 | `AudioDirector` | `src/audio/audio_director.gd` | `AudioCues` | Bus volumes, music crossfade, pooled SFX players |

Composition roots (the root script of each top-level scene) are the only code
that reads autoloads. They pass the models into systems through constructors.

### 3.1 `Bus` signals (the complete list; adding one needs lead-programmer sign-off)

| Signal | Emitted by | Typical listeners |
|--------|-----------|-------------------|
| `run_started(run_id: int)` | RunFlow | AudioDirector, stats |
| `run_ended(outcome: StringName)` | RunFlow | Results screen, AudioDirector |
| `node_entered(node_type: StringName)` | RunFlow | AudioDirector, HUD |
| `node_completed(node_type: StringName)` | RunFlow | SaveService trigger, HUD |
| `flag_changed(flag: StringName, value: Variant)` | FlagStore | Tavern views, Tale tracker |
| `settings_changed(key: StringName)` | SettingsApplier | AudioDirector, HUD, accessibility |
| `input_scheme_changed(scheme: StringName)` | InputService | Prompt glyphs, TouchControls |
| `hit_stop_requested(duration_s: float)` | HitFeedback | CombatClock |
| `camera_shake_requested(amplitude: float, duration_s: float)` | HitFeedback | RoomCamera |
| `roll_presented(result: RollResult)` | D20 callers | Roll text, roll panel, SFX |
| `toast_requested(text: String)` | anyone | Toast layer |
| `save_failed(reason: StringName)` | SaveService | Toast layer |
| `data_reloaded(file: String)` | GameData (debug) | Open screens refresh |

Everything else is a direct signal from a node or system to its owner.

---

## 4. Module map

One module per system in `design/gdd/systems-index.md`. "Signals" lists the
module's own signals; `Bus` signals it emits are marked `Bus.`.

| # | System | Folder | Public API classes | Signals | Data it owns |
|---|--------|--------|--------------------|---------|--------------|
| 1 | Input and Controls | `src/input/` | `InputService` (applies bindings to `InputMap`, tracks active scheme), `InputFrame` (per physics tick snapshot: move axis, buffered presses), `BindingTable`, `TouchControls` (Control view), `PromptGlyphs` | `Bus.input_scheme_changed` | `data/controls.json`, `balance.input` |
| 2 | Game Data Loader | `src/core/data/` | `GameDb` (`load_from_dir`, `load_from_dicts`, typed getters), `DataValidator` (five passes), `SchemaTable`, `DataError` | `GameDb.reloaded`, `Bus.data_reloaded` | The envelope and validation rules for every file; the `data/balance/<section>.json` layout (section 4.1) |
| 2a | Rules vocabulary (shared) | `src/core/rules/` | `ConditionEvaluator`, `EffectRegistry`, `EffectContext` | none | Condition and effect schemas (handlers registered by owners) |
| 3 | Player Controller | `src/gameplay/player/` | `PlayerMotor` (pure kinematics: run, jump, coyote, buffer, dash, drop through), `PlayerParams`, `PlayerBody` (CharacterBody2D view), `PlayerAnimator` | `PlayerBody.landed`, `.jumped`, `.dashed` | `balance.player` |
| 4 | d20 Resolution | `src/gameplay/dice/` | `D20` (`roll_attack`, `roll_check`, `roll_save`, `roll_fortune`), `RollResult`, `LuckPool`, `RollModifiers` (crit range, advantage sources), `FortunePity` | `D20.roll_resolved`, `Bus.roll_presented` | `balance.d20`, `balance.luck`, `data/fortune.json` (shared with Tavern) |
| 4a | Random streams | `src/core/rng/` | `RngStreams`, `StableHash` (FNV-1a, platform independent) | none | Stream names from d20 GDD R12 |
| 5 | Combat | `src/gameplay/combat/` | `AttackRunner` (startup, active, recovery from weapon data), `DamageCalc`, `HitInfo`, `Health`, `Hitbox` (Area2D), `Hurtbox` (Area2D), `HitFeedback`, `CombatClock` (hit-stop scaled delta), `SpellCaster` | `Health.changed`, `Health.died`, `Hurtbox.hurt(hit)`, `AttackRunner.phase_changed` | `balance.combat`, `data/spells.json` |
| 6 | Enemies and AI | `src/gameplay/enemies/` | `EnemyBrain` (`@abstract` base), `BrainRegistry` (ai id to brain), `EnemyBody` (CharacterBody2D view), `EnemyFactory`, `Telegraph` | `EnemyBody.killed`, `EnemyBrain.attack_started` | `data/enemies.json` |
| 7 | Rooms and Floor Generation | `src/gameplay/rooms/` | `RoomParser` (grid to `RoomLayout`), `RoomLayout`, `RoomBuilder` (layout to TileMapLayers and markers), `RoomPicker` (weighted, `rooms` stream), `WaveDirector`, `RoomView` | `WaveDirector.wave_started`, `.room_cleared` | `data/rooms.json`, tile sets in `assets/tiles/` |
| 8 | Run Map | `src/run/map/` | `MapGenerator` (seed plus act rules to graph), `MapGraph`, `MapNode`, `MapView` | `MapView.node_chosen` | `data/acts.json` |
| 9 | Events and Skill Checks | `src/run/events/` | `EventPicker`, `EventRunner` (option availability, costs, checks, outcomes), `EventView` | `EventRunner.outcome_applied` | `data/events.json` |
| 10 | Character Progression | `src/run/progression/` | `Progression` (xp, level, stat modifiers), `PerkOffer` (`perks` stream) | `Progression.levelled_up` | `data/perks.json`, `balance.progression` |
| 11 | Weapons and Relics | `src/run/build/` | `WeaponCatalogue`, `RelicSet` (owned relics and their state), `RelicHooks` (dispatch: `on_attack_roll`, `on_hit`, `on_kill`, `on_room_cleared`, `on_node_entered`), `ModifierStack` | `RelicSet.relic_added`, `.relic_triggered` | `data/weapons.json`, `data/relics.json` |
| 12 | Run Economy | `src/run/economy/` | `Wallet`, `MerchantStock`, `HearthOptions`, `TreasureRoll`, `Belt` (consumables) | `Wallet.changed`, `Belt.changed` | `data/consumables.json`, `balance.economy` |
| 13 | Tavern Hub | `src/meta/tavern/` | `TavernDirector` (who is present, Pip offer, door state), `TavernView` | `TavernDirector.cellar_door_opened` | Tavern presence rules (in `balance.ui` or a GDD named section) |
| 14 | Dialogue and Story Flags | `src/narrative/dialogue/`, `src/narrative/flags/` | `FlagStore` (typed facade over `ProfileData.flags`, validated against `flags.json`), `DialogueRunner`, `LineSelector`, `DialogueView` | `DialogueRunner.line_shown`, `.finished`, `Bus.flag_changed` | `data/flags.json`, `data/dialogue/*.json` |
| 15 | Tales | `src/narrative/tales/` | `TaleCatalogue` (unlock, offer), `TaleRules` (run effects, boss overrides, room tags, extra events), `TaleTracker` (completion) | `TaleTracker.tale_completed` | `data/tales.json` |
| 16 | Meta Progression | `src/meta/progression/` | `EmberLedger` (accrual and banking), `Forge`, `Unlocks` | `ProfileData.embers_changed` | `data/forge.json`, `balance.meta` |
| 17 | Save and Settings | `src/core/save/`, `src/core/profile/`, `src/core/settings/` | `SaveStore`, `SaveCodec` (canonical JSON), `Migrations`, `ProfileData`, `SettingsApplier` | `Bus.save_failed`, `Bus.settings_changed` | `user://profile.json`, `user://run.json` and their `.tmp` / `.bak` (section 9) |
| 18 | HUD and Menus | `src/ui/` | `Hud`, `RollPanel`, `RollText`, `PauseMenu`, `SettingsScreen`, `RebindScreen`, `ToastLayer`, `Fader`, `UiTheme` (`assets/ui/theme.tres`) | per screen (`closed`, `confirmed`) | `balance.ui` |
| 19 | Bosses | `src/gameplay/enemies/bosses/` | `BossBrain` (extends `EnemyBrain`), `BossPhases`, `BossIntro` | `BossPhases.phase_changed` | boss entries in `data/enemies.json` |
| 20 | Audio | `src/audio/` | `AudioDirector` (autoload), `AudioCues` (cue id to stream), `SfxPool` | none | `data/audio.json` (proposed; not yet in the game-data file list) |
| 21 | Accessibility | `src/ui/accessibility/` | `AccessibilityApplier` (text scale, palette swap, shake and hit-stop multipliers), accessible names on Controls | none | settings keys owned by Save |

Run orchestration (not a GDD system, but needed): `src/run/flow/` holds
`RunFlow` (start run, enter node, complete node, end run; the only class that
moves `RunData.phase`) and `RunFactory` (new run from Profile plus Tale plus
Fortune result).


### 4.1 As built by the foundation layer (2026-12-05)

The foundation layer is implemented; `docs/architecture/foundation-api.md` is the
exact reference. Where it differs from the text above or from an ADR:

- **Balance is one file per section, not one `balance.json`.** Each section
  lives in `data/balance/<section>.json` with the envelope
  `{"schema_version": 1, "<section>": {...}}`, so programmers working in
  parallel never edit the same file. Sections: `player`, `combat`, `d20`,
  `luck`, `progression`, `economy`, `meta`, `ui`, `input`, `enemies`, plus
  `debug` (hot reload and overlay knobs from `game-data.md`) and `settings`
  (settings defaults and save knobs from `save-and-settings.md`).
  `GameDb.balance(section)` and the typed helpers (`balance_int`,
  `balance_float`, ...) read them. Every mention of `balance.json` elsewhere
  means this folder.
- **Envelope** follows `game-data.md` (`{"schema_version": 1, "<type>": [...]}`),
  not ADR-0003's `{"schema": ..., "entries": ...}`. `controls.json` and
  `fortune.json` are single-object documents. Dialogue is
  `data/dialogue/<speaker_id>.json` with the list key `dialogue`.
  `data/audio.json` (list key `cues`) now exists.
- **Schemas** live one per type in `src/core/data/schemas/<type>_schema.gd`
  (a `schema()` dictionary and an optional `check()` rules pass), registered in
  `SchemaTable.SCRIPTS`.
- **`InputService` is not an autoload.** The live instance is
  `SceneRouter.input_service`; the router feeds it every input event and
  re-emits its scheme changes as `Bus.input_scheme_changed`. The router also
  owns the persistent overlay shell (fader, debug data error overlay).
- **Names**: ADR-0005's `FileStore` is `FilePort`; the module map's
  `Migrations` is `SaveMigrations`. Save files are `<name>.json`,
  `<name>.json.tmp` and `<name>.json.bak` under `user://`.
- **RNG streams** are the nine from d20 R12 (`map`, `rooms`, `loot`, `perks`,
  `attack`, `checks`, `fortune`, `events`, `ai`) plus an unsaved, clock-seeded
  `cosmetic` stream; ADR-0004's older list is superseded by the GDD. Stream
  seeds are the full 64-bit FNV-1a value.
- **Not built yet** (left to their feature owners): `InputFrame`,
  `BindingTable`, `PromptGlyphs`, `FlagStore`, `RunFlow`, `CombatClock`
  (hit-stop), `ToastLayer`, the settings screen, release-build fatal data
  screen, and the per-type rules passes that need design numbers (Fortune
  band coverage, act room coverage).
---

## 5. `src/` folder tree

Scenes live next to their scripts. File and folder names are snake_case;
`class_name` is PascalCase.

```text
src/
├── app/
│   ├── boot.tscn / boot.gd            # first scene: load data, load save, apply settings
│   └── composition.gd                 # helpers that build systems from autoload models
├── core/
│   ├── bus/bus.gd
│   ├── data/
│   │   ├── game_data_autoload.gd
│   │   ├── game_db.gd
│   │   ├── data_validator.gd
│   │   ├── schema_table.gd
│   │   └── data_error.gd
│   ├── rules/
│   │   ├── condition_evaluator.gd
│   │   ├── effect_registry.gd
│   │   └── effect_context.gd
│   ├── rng/
│   │   ├── rng_autoload.gd
│   │   ├── rng_streams.gd
│   │   └── stable_hash.gd
│   ├── save/
│   │   ├── save_service_autoload.gd
│   │   ├── save_store.gd
│   │   ├── save_codec.gd
│   │   ├── migrations.gd
│   │   └── file_port.gd               # thin I/O seam, faked in unit tests
│   ├── profile/
│   │   ├── profile_autoload.gd
│   │   └── profile_data.gd
│   ├── settings/settings_applier.gd
│   └── router/
│       ├── scene_router.gd
│       └── scene_catalogue.gd         # scene id to res path, one table
├── input/
│   ├── input_service.gd
│   ├── input_frame.gd
│   ├── binding_table.gd
│   ├── prompt_glyphs.gd
│   └── touch_controls.tscn / touch_controls.gd
├── gameplay/
│   ├── player/  player.tscn, player_body.gd, player_motor.gd, player_params.gd, player_animator.gd
│   ├── combat/  hitbox.tscn, hitbox.gd, hurtbox.tscn, hurtbox.gd, attack_runner.gd, damage_calc.gd,
│   │            hit_info.gd, health.gd, hit_feedback.gd, combat_clock.gd, spell_caster.gd, projectile.tscn
│   ├── dice/    d20.gd, roll_result.gd, luck_pool.gd, roll_modifiers.gd, fortune_pity.gd
│   ├── enemies/ enemy.tscn, enemy_body.gd, enemy_brain.gd, brain_registry.gd, enemy_factory.gd,
│   │            telegraph.gd, brains/ (one file per ai id), bosses/ (boss_brain.gd, boss_phases.gd, ...)
│   └── rooms/   combat_room.tscn, combat_room.gd, room_parser.gd, room_layout.gd, room_builder.gd,
│                room_picker.gd, wave_director.gd, room_camera.gd, hazards/ (spikes.tscn, ...)
├── run/
│   ├── run_state_autoload.gd
│   ├── run_data.gd
│   ├── flow/       run_flow.gd, run_factory.gd
│   ├── map/        run_map.tscn, map_view.gd, map_generator.gd, map_graph.gd, map_node.gd
│   ├── events/     event_screen.tscn, event_view.gd, event_picker.gd, event_runner.gd
│   ├── economy/    merchant.tscn, hearth.tscn, treasure.tscn (+ views), wallet.gd, merchant_stock.gd,
│   │               hearth_options.gd, treasure_roll.gd, belt.gd
│   ├── progression/ progression.gd, perk_offer.gd, level_up_panel.tscn
│   ├── build/      weapon_catalogue.gd, relic_set.gd, relic_hooks.gd, modifier_stack.gd
│   └── results/    run_results.tscn, run_results.gd
├── narrative/
│   ├── flags/      flag_store.gd
│   ├── dialogue/   dialogue_runner.gd, line_selector.gd, dialogue_box.tscn, dialogue_view.gd
│   ├── tales/      tale_catalogue.gd, tale_rules.gd, tale_tracker.gd
│   └── ending/     ending.tscn, ending.gd
├── meta/
│   ├── tavern/     tavern.tscn, tavern_view.gd, tavern_director.gd
│   └── progression/ ember_ledger.gd, forge.gd, unlocks.gd
├── ui/
│   ├── title/      title_screen.tscn, title_screen.gd
│   ├── hud/        hud.tscn, hud.gd, roll_text.gd
│   ├── roll_panel/ roll_panel.tscn, roll_panel.gd
│   ├── menus/      pause_menu.tscn, settings_screen.tscn, rebind_screen.tscn (+ scripts)
│   ├── common/     fader.tscn, toast_layer.tscn, data_error_overlay.tscn
│   └── accessibility/ accessibility_applier.gd
└── audio/
    ├── audio_director.gd
    ├── audio_cues.gd
    └── sfx_pool.gd

data/                 # res://data, one file per content type (game-data.md section 1)
assets/               # art, audio, fonts, tiles (TileSet .tres per act), ui theme
tests/
├── helpers/data_factory.gd
├── fixtures/data/    # minimal valid content set
├── unit/<system>/    # pure RefCounted tests, no file I/O
└── integration/<system>/
addons/gdUnit4/
```

---

## 6. Scenes and flow

### 6.1 Scene catalogue (ids used with `SceneRouter.go(id)`)

| Scene id | Path | Composition root reads |
|----------|------|------------------------|
| `boot` | `src/app/boot.tscn` | nothing (it fills the autoloads) |
| `title` | `src/ui/title/title_screen.tscn` | `Profile`, `RunState.has_run()`, `GameData.error_count()` |
| `tavern` | `src/meta/tavern/tavern.tscn` | `Profile`, pending run seed, Tale offers |
| `run_map` | `src/run/map/run_map.tscn` | `RunState` (map seed, visited, act, row) |
| `combat_room` | `src/gameplay/rooms/combat_room.tscn` | `RunState.node_state` (room id, kind fight or elite) |
| `boss_room` | `src/gameplay/rooms/combat_room.tscn` with boss mode from `node_state` | same, kind boss |
| `event` | `src/run/events/event_screen.tscn` | `RunState.node_state` (event id, pre-rolled dice) |
| `merchant` | `src/run/economy/merchant.tscn` | `RunState.node_state` (stock, prices, haggle state) |
| `hearth` | `src/run/economy/hearth.tscn` | `RunState.node_state` |
| `treasure` | `src/run/economy/treasure.tscn` | `RunState.node_state` |
| `run_results` | `src/run/results/run_results.tscn` | `RunState.last_result` (kept in memory after `run.json` is deleted) |
| `ending` | `src/narrative/ending/ending.tscn` | `Profile` flags |

`boss_room` reuses the combat room scene; the boss arena is just a room with
`kind: boss` in `rooms.json`.

### 6.2 Flow

```text
boot ──> title ──(New night)──> tavern ──(cellar door: run start save)──> run_map
          │                                                                │
          └─(Continue the night)─> run_map  (phase on_map)                 │ node chosen: node_entered save
                                 └> node scene (phase node_entered)        v
                                                     ┌──────── combat_room | boss_room | event | merchant | hearth | treasure
                                                     │                │ node completed: on_map save
                                                     │                v
                                                     │          run_map (next row; after an act boss, next act)
                                                     │
              death or abandon ─────────────────────>│──> run_results ──> tavern
              act 3 boss beaten ──> ending (when the story calls for it) ──> run_results ──> tavern
```

`RunFlow` decides every transition; views only report intent (`node_chosen`,
`room_cleared`, `player_died`, `left_shop`). `SceneRouter.go(id)` fades out
(0.25 s), frees the old scene, instantiates the new one, waits one frame, fades
in. Input is blocked during the fade. Pause and overlays (pause menu, settings,
roll panel, dialogue box, level-up panel) are `CanvasLayer` children of the
current scene, never separate routed scenes.

### 6.3 How state passes between scenes

- **Only through `RunState` and `Profile`.** `SceneRouter.go()` takes an id and
  nothing else. Before routing, `RunFlow` writes everything the next scene
  needs into `RunData` (for example `node_state.room_id`), then saves when the
  save table says so, then routes.
- A scene's composition root builds its systems from the models in `_ready()`
  and writes results back to the models before asking `RunFlow` to move on.
- Nothing is stored on `SceneRouter`, on autoload nodes as loose variables, or in
  static variables. Transient UI state that must survive an overlay (scroll
  position, selected tab) stays in the overlay's owner scene.
- Combat room internals (enemy hp, wave index) are never persisted: the GDD
  restarts a combat room from wave one on resume.

---

## 7. Room build pipeline

Rooms are authored as text in `data/rooms.json` so they can be written and
reviewed without the editor.

**Authoring format** (proposed; `design/gdd/game-data.md` section 2 still lists
`scene` as a res path and must be updated to this by the owner of
`rooms-and-floors.md`):

```json
{
  "schema_version": 1,
  "legend": {
    "#": {"tile": "solid"},   "=": {"tile": "oneway"},  ".": {"tile": "air"},
    "^": {"tile": "air", "marker": "hazard", "hazard_id": "spikes"},
    "P": {"tile": "air", "marker": "player_spawn"},
    "D": {"tile": "air", "marker": "exit"},
    "1": {"tile": "air", "marker": "spawn", "spawn_point": "1"},
    "L": {"tile": "air", "marker": "light", "light_id": "torch"}
  },
  "rooms": [
    {"id": "cellar_03", "act": 1, "kind": "fight", "weight": 10, "tags": ["cellar"],
     "tileset": "act1", "backdrop": "cellar_far",
     "grid": ["########...", "#P......1..", "..."],
     "waves": [{"delay_s": 0.5, "spawns": [{"enemy_id": "cellar_grunt", "count": 2, "spawn_point": "1"}]}]}
  ]
}
```

**Stages**

1. **Validate** (`DataValidator`, boot): grid is rectangular; every character is
   in the legend (room-level `legend` overrides allowed); exactly one
   `player_spawn`; at least one `exit` for non-boss rooms; every `spawn_point`
   referenced by a wave exists; width 40 to 200 tiles, height at least 23 rows
   (360 px / 16 px rounded up); `tileset` and `backdrop` ids resolve.
2. **Parse** (`RoomParser.parse(room_def) -> RoomLayout`, pure): produces a
   `Dictionary[Vector2i, StringName]` of tile kinds, typed marker lists, pixel
   bounds. Fully unit tested; no nodes.
3. **Build** (`RoomBuilder.build(layout, target: RoomView)`): fills three
   `TileMapLayer` nodes: `Solid` (physics layer `world_solid`), `OneWay`
   (physics layer `world_oneway`, one-way collision set on the TileSet), and
   `Decor` (no collision). Terrain autotiling for visual edges runs over the
   `Solid` cells. Markers become instanced scenes (hazards, exit door, lights)
   or `Marker2D` spawn points. Camera limits come from the layout bounds.
   Budget: 50 ms on the web build for the largest room; it runs once behind
   the fade.
4. **Populate**: `WaveDirector` (pure) emits spawn requests per wave from
   `waves`; `EnemyFactory` instances `enemy.tscn` with the brain from
   `BrainRegistry`.
5. **Clear**: `WaveDirector.room_cleared` lets `RunFlow` complete the node.

One TileSet resource per act lives in `assets/tiles/act<n>_tileset.tres`; the
mapping from tile kind (`solid`, `oneway`) to atlas or terrain id is a small
table in that act's entry of `data/acts.json` or a sidecar in `assets/tiles/`,
never in code.

---

## 8. Combat entity composition

### 8.1 Player (`src/gameplay/player/player.tscn`)

```text
Player (CharacterBody2D, player_body.gd)      layer: player_body  mask: world_solid, world_oneway
├── Visual (Node2D, flipped by facing)
│   └── Sprite (AnimatedSprite2D)             48 px tall character, origin at feet
├── Body (CollisionShape2D, capsule)
├── Hurtbox (Area2D, hurtbox.gd)              layer: player_hurtbox  mask: none  (monitorable only)
│   └── CollisionShape2D
├── AttackPivot (Node2D, flipped by facing)
│   └── Hitbox (Area2D, hitbox.gd)            layer: player_hitbox  mask: enemy_hurtbox (monitoring only, off between active frames)
│       └── CollisionShape2D                  size and offset set per attack from weapons.json
├── InteractSensor (Area2D)                   layer: none  mask: interactable, pickup
└── LightAnchor (Node2D)                      optional lantern PointLight2D
```

`player_body.gd` owns no rules. Each physics tick: build `InputFrame`, call
`PlayerMotor.step(frame, floor_state, clock_delta) -> MotorOutput` (velocity,
state, events), apply with `move_and_slide()`, then `AttackRunner.step()` toggles
the hitbox for active frames. Drop through one-way platforms by clearing the
`world_oneway` mask bit for a short, data-driven time.

### 8.2 Enemy (`src/gameplay/enemies/enemy.tscn`)

Same shape: `CharacterBody2D` (layer `enemy_body`, mask world layers), `Visual`,
`Body`, `Hurtbox` (layer `enemy_hurtbox`), `AttackPivot/Hitbox` (layer
`enemy_hitbox`, mask `player_hurtbox`), `ContactHitbox` (always-on enemy hitbox
for contact damage), and a `TelegraphMarker`. The brain is a `RefCounted`
`EnemyBrain` subclass chosen by the `ai` id; the body passes it a read-only
`EnemySenses` struct (player position, on floor, wall ahead, ledge ahead) and
applies its `EnemyIntent`.

### 8.3 Hits

- `Hitbox` carries a `swing_id` and a reference to its owner's `AttackRunner`.
  On `area_entered` it reports the `Hurtbox` to the runner, which de-duplicates
  per swing (one hit per target per swing) and asks `DamageCalc` for a
  `HitInfo` using the swing's single `RollResult` (d20 R4: one roll per swing).
- `Hurtbox.hurt(hit)` is the only path to `Health.apply(hit)`. Invulnerability
  windows live in `Health`.
- `HitFeedback` turns a `HitInfo` into `Bus.hit_stop_requested` and
  `Bus.camera_shake_requested`, scaled by the accessibility multipliers.
- Hit-stop is applied by `CombatClock`, which scales the delta given to combat
  entities. `Engine.time_scale` is never changed (it would also slow UI tweens
  and audio).

### 8.4 2D physics layer table

Set the names in `project.godot` under `layer_names/2d_physics`. Numbers are
fixed once shipped.

| Bit | Name | Who is on it | Who masks it |
|-----|------|--------------|--------------|
| 1 | `world_solid` | `Solid` TileMapLayer, solid props | player_body, enemy_body, projectiles |
| 2 | `world_oneway` | `OneWay` TileMapLayer, platforms | player_body, enemy_body |
| 3 | `player_body` | Player CharacterBody2D | pickups, interactables (sensors) |
| 4 | `enemy_body` | Enemy CharacterBody2D | none (bodies pass through each other and the player) |
| 5 | `player_hurtbox` | Player Hurtbox | enemy_hitbox, hazard, enemy projectiles |
| 6 | `enemy_hurtbox` | Enemy Hurtboxes | player_hitbox, player projectiles |
| 7 | `player_hitbox` | Player attack Hitbox, player spells | (masks 6) |
| 8 | `enemy_hitbox` | Enemy attacks, contact hitboxes, enemy projectiles | (masks 5, and 1 for projectiles to despawn on walls) |
| 9 | `hazard` | Spikes, traps, boss AoE | (masks 5) |
| 10 | `pickup` | Gold, xp orbs, consumables | (masks 3) |
| 11 | `interactable` | Doors, chests, NPCs, exit | player InteractSensor masks 11 |
| 12 | `camera_zone` | Camera limit and trigger zones | player InteractSensor |

Rule: every `CollisionObject2D` sets its layer and mask from these named
constants (`PhysicsLayers.PLAYER_HURTBOX`), never literal numbers.

---

## 9. Save timing and persistence

The design record is `design/gdd/save-and-settings.md`; this section maps it to
code.

**File set.** Persistence follows ADR-0005 (save format), which implements the
brief's two-file decision: `user://profile.json` (meta, flags, dialogue
history, settings, `last_concluded_run_id`) and `user://run.json` (the run
snapshot), each written atomically through a `.tmp` file with a `.bak`
fallback. `Profile` serialises to the first and `RunState` to the second.
The Save GDD instead describes one envelope file (`save.json` holding `meta`,
`flags`, `settings` and `run`) so that banking Embers and clearing the run are
one all-or-nothing write. The two-file design meets the same requirement by
idempotency: run end writes `profile.json` with Embers banked and
`last_concluded_run_id` set, then deletes `run.json`; on load, a `run.json`
whose `run_id` equals `last_concluded_run_id` is discarded, so a crash between
the two steps never banks twice or resurrects a finished run. The GDD's file
table (`save.json`, `save.prev.json`, quarantine files, SHA-256 checksum) needs
updating to match; flagged in section 15.

**When.** `SaveService.request_save(reason: StringName)` is called by `RunFlow`,
the tavern and the settings screen at exactly the triggers in the GDD table:
run start, node entered, every choice inside a Merchant, Treasure, Hearth or
Event node, node completed, run end, tavern purchases and flag-setting
conversations, leaving settings and confirming a rebind. Requests within one
frame coalesce into one write (`call_deferred`). Never during a combat room
except the run-end write after death.

**How.** Per file: canonical JSON (sorted keys, no whitespace), write
`<name>.tmp` and fail if `store_string()` returns `false`, close, read back and
parse, move the current file to `<name>.bak`, move `.tmp` into place. Load
tries the file, then `.bak`, then a complete `.tmp` (ADR-0005). Whether the GDD's
SHA-256 checksum is kept is for the ADR owner to settle. All file calls go through
`FilePort`, so `SaveStore` is unit tested with an in-memory fake. Writes are
synchronous and small (target under 64 KB, under 20 ms on web).

**64-bit values.** JSON numbers are doubles, so integers above 2^53 lose
precision. The run seed (64-bit per d20 R12) and every `RandomNumberGenerator`
state are written as decimal strings and parsed back with `String.to_int()`.
The Save GDD's run snapshot table says "32-bit run seed" while d20 R12 says
64-bit; flagged to the designers, and the string encoding covers either.

**Web.** `user://` maps to browser storage (IndexedDB). Persistence after a tab
close must be proved by an integration check on the exported build (write,
reload page, read). Unverified on 4.7 (section 14).

---

## 10. Rendering and lighting under Compatibility

**Project settings** (required in the root `project.godot`):

| Setting | Value | Note |
|---------|-------|------|
| `rendering/renderer/rendering_method` | `gl_compatibility` | **Root `project.godot` currently says `forward_plus` and `config/features` says "Forward Plus"; `project.yaml` says Forward+. All three must change.** |
| `rendering/renderer/rendering_method.mobile` | `gl_compatibility` | as in the prototype |
| `display/window/size/viewport_width` / `_height` | 640 / 360 | already set |
| `display/window/stretch/mode` | `viewport` | already set; 4.7 changed defaults only for new projects, so keep it explicit |
| `display/window/stretch/scale_mode` | `integer` on desktop builds; `fractional` in the Web preset override | integer at 1x on a phone browser is too small; the prototype shipped fractional on the web |
| `rendering/textures/canvas_textures/default_texture_filter` | Nearest (0) | already set |
| `rendering/2d/snap/snap_2d_transforms_to_pixel` | on | unverified name on 4.7 |
| `physics/common/physics_ticks_per_second` | 60 | all gameplay in `_physics_process` |
| `physics/common/physics_interpolation` | on, test in the slice | smooths 60 Hz motion on 120 Hz+ displays; unverified for 2D on 4.7 |

**Canvas layers (draw order)**

| Layer | Content |
|-------|---------|
| Parallax backdrops | `Parallax2D` nodes (far, mid), not lit |
| World (layer 0) | `Decor`, `Solid`, `OneWay` TileMapLayers, props, enemies, player, projectiles, world text |
| `CanvasModulate` | one per room scene, colour from the room's act or backdrop data (cellar dark, tavern warm) |
| Lights | `PointLight2D` for torches, hearth, player lantern, spell flashes |
| HUD `CanvasLayer` (layer 10) | HUD, touch controls |
| Overlay `CanvasLayer` (layer 20) | roll panel, dialogue, pause, settings |
| Fader `CanvasLayer` (layer 100) | SceneRouter fade |

**Lighting rules.** `CanvasModulate` sets ambient darkness; `PointLight2D` adds
light with a soft radial texture. At most 8 lights visible at once on web, 16
on desktop. No `LightOccluder2D` shadows in MVP (cost per light on WebGL 2 is
unmeasured). No normal maps in MVP. HUD and overlays are on `CanvasLayer`s, so
`CanvasModulate` and lights do not touch them.

**Parallax.** Use `Parallax2D` (introduced in 4.3; the 4.7 class reference page
exists). `ParallaxBackground` / `ParallaxLayer` are the older pair and are not
used. Backdrop scroll speeds and textures come from the backdrop entry in data.

**Pixel discipline.** All art at 1x on the 640 x 360 grid; characters 48 px,
tiles 16 px. Camera positions rounded for rendering. Line drawing in 4.7 adds no
antialiasing feather (verified), so debug draws and UI lines use whole-pixel
widths. Pixel art textures import lossless; VRAM compression is not used on
sprites (it blurs pixel art); the web download budget is met by atlas size and
audio compression instead.

**Particles.** `CPUParticles2D` only, for identical behaviour on WebGL 2.

---

## 11. Web performance budgets

Reference devices: a 2019 laptop with integrated graphics in current Chrome and
Firefox; a mid-range 2022 Android phone and an iPhone 12 in their default
browsers. Desktop budgets are the same frame budgets with more lights.

| Budget | Web target | Hard limit |
|--------|-----------|------------|
| Frame rate | 60 fps on reference laptop | never below 45 fps for more than 1 s in a full combat room; phones floor 30 fps |
| Frame time split | script 5 ms, physics 3 ms, render 5 ms | 16.6 ms total |
| Draw calls per frame | 150 | 300 |
| Visible PointLight2D | 6 | 8 |
| Live enemies | 8 | 12 (bosses count as 3) |
| Live projectiles | 24 | 40 |
| CPU particles alive | 300 | 600 |
| Per-frame allocations in hot paths | none (no new Array or Dictionary per tick in motor, brains, hit tests) | |
| Room build | 30 ms | 50 ms |
| Scene change (fade excluded) | 150 ms | 300 ms |
| Boot data load and validation | 300 ms | 800 ms |
| First load transfer (wasm + pck + js, compressed) | 25 MB | 40 MB |
| `.pck` size uncompressed | 30 MB | 60 MB |
| Memory (browser tab) | 400 MB | 600 MB |
| Save write | 10 ms | 20 ms |

Audio on web: music as Ogg Vorbis streamed; SFX as short WAV. The web build
needs a first user gesture before audio plays (browser policy), so the title
screen opens with "Press any key or tap". Do not rely on bus effects for
gameplay feel on the web build until web audio behaviour on 4.7 is verified.

Measurement: the performance-analyst keeps a `?perf` debug overlay (fps, draw
calls, nodes, lights, enemies) in debug builds and records the numbers per
milestone in `production/qa/`.

---

## 12. Test strategy

| Level | What | Where | Rules |
|-------|------|-------|-------|
| Unit | Every `RefCounted` system: formulas, state machines, validator passes, parser, map generator, migrations, codec | `tests/unit/<system>/` | Built from `tests/helpers/data_factory.gd`; no file I/O (FilePort fake); `RngStreams` seeded with fixed values |
| Integration | Systems together against `tests/fixtures/data/`: room build into a `TileMapLayer`, a full scripted event, run start to node complete to save to load round trip | `tests/integration/<system>/` | Never loads `res://data/` |
| Content | Loads real `res://data/` and asserts zero errors | `tests/integration/data/test_game_data_valid.gd` | CI gate for every content change |
| Determinism | Same seed produces the same map, room picks, loot and first 100 attack naturals | `tests/integration/rng/` | Golden values in a fixture file |
| Visual and feel | Screenshots and lead sign-off | `production/qa/evidence/` | Per the coding standards |

Headless commands (from `docs/engine-reference/godot/current-best-practices.md`):

```bash
# fresh clone: build the class cache first (may need a second run; a crash on exit was observed in 3 of 17 runs)
godot --headless --path . --import
# run all tests (exit 0 pass, 100 failures, 101 warnings or orphan nodes, 105 parse error)
godot --headless -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode
# parse check for specific scripts (--check-only is not a valid parse check with autoloads)
godot --headless --path . -s res://.claude/scripts/godot-parse-check.gd -- res://src/<file>.gd
```

gdUnit4 6.2.x is the pinned framework (compatible with 4.5 to 4.7.1, runs on
4.7.2). Orphan nodes fail CI (exit 101 is treated as a failure).

---

## 13. Web export pipeline

Today `.github/workflows/web-prototype.yml` exports
`prototypes/feel-room-concept` with Godot 4.7.2 `web_nothreads` templates and
deploys to GitHub Pages.

**Target pipeline** (to be implemented by the devops-engineer; this document
does not edit the workflow):

1. A root `export_presets.cfg` with a `Web` preset: thread support off (GitHub
   Pages cannot send the cross-origin isolation headers threads need), fractional
   stretch override, `data/*.json` included as non-resource files (add
   `data/*` to the include filter), `tests/*` and `prototypes/*` excluded.
2. A workflow `web.yml` triggered on pushes to `main` touching `src/**`,
   `data/**`, `assets/**`, `project.godot`, `export_presets.cfg`, `addons/**` or
   the workflow:
   - cache Godot 4.7.2 and the two `web_nothreads` templates (as today);
   - `godot --headless --path . --import || true` then a second `--import`
     (the observed crash on first import);
   - run the gdUnit4 command; any non-zero exit stops the job;
   - `godot --headless --path . --export-release "Web" build/web/index.html`;
   - check `index.wasm` exists and the total size is within section 11;
   - optionally build the prototype into `build/web/prototype/`;
   - upload and deploy to Pages.
3. **One Pages workflow only.** A repository has one Pages site and both
   workflows share the `pages` concurrency group, so two deploying workflows
   overwrite each other. Fold the prototype into `web.yml` as a subfolder, and
   make `web-prototype.yml` manual-only or delete it.
4. Desktop exports (Windows, Linux, macOS) are a separate, manually triggered
   job until release.

---

## 14. Engine API verification status

**Verified in `docs/engine-reference/godot/` (or its sources) for 4.7**

- `gl_compatibility` is the Compatibility renderer, OpenGL 3.3 / WebGL 2.
- `TileMapLayer` replaces `TileMap` (4.3); scene tiles can be rotated (4.6).
- 4.7: an override of a typed method inherits its return type and needs an explicit `return`.
- 4.7: `InputEvent.DEVICE_ID_MOUSE` and `InputEvent.DEVICE_ID_KEYBOARD`; never compare `device == 0`.
- 4.7: `AudioStreamPlayer2D.area_mask` default is 0.
- 4.7: `CanvasItem` lines have no antialiasing feather.
- 4.7: stretch defaults changed for new projects only.
- 4.6: separate mouse/touch focus from keyboard/gamepad focus in UI.
- 4.5: `@abstract`, variadic arguments, AccessKit screen reader support, `duplicate_deep()`.
- 4.4: `FileAccess.store_*` return `bool`.
- Typed signal connections and typed arrays preferred over string `connect()` and untyped containers.
- gdUnit4 command line, exit codes, and the `--import` first requirement.

**Verified by class reference page existence only (web search, 2026-12-05)**

- `Parallax2D` and `ParallaxBackground` pages exist for 4.7. Property names
  (`scroll_scale`, `repeat_size`, `repeat_times`) are from 4.3 knowledge and not
  re-checked. Add a `Parallax2D` entry to `modules/rendering.md` when checked.

**Unverified (training knowledge up to about 4.3; confirm on the pinned editor before relying on them)**

- `CanvasModulate`, `PointLight2D` behaviour and cost under Compatibility on WebGL 2.
- `TileMapLayer.set_cell()`, `set_cells_terrain_connect()` signatures and TileSet one-way collision per physics layer.
- `CharacterBody2D.move_and_slide()` details, `Area2D.area_entered`, `monitoring` / `monitorable`.
- `rendering/2d/snap/snap_2d_transforms_to_pixel` setting name; 2D physics interpolation.
- `Window.content_scale_stretch` for a runtime integer scaling option.
- `RandomNumberGenerator.state` and `seed` round trip; `HashingContext` SHA-256; `JSON.stringify` sorted keys; `JSON.get_error_line()`.
- `DirAccess.rename_absolute()` / `copy_absolute()` and `user://` persistence on the web (IndexedDB sync timing).
- Web audio playback mode and bus effect support in nothreads builds.
- `VirtualJoystick` (named as a 4.7 feature in `VERSION.md`, no API detail in the reference). The prototype's own `touch_controls.gd` stays until it is checked.
- `CPUParticles2D` parity on web.
- `SceneTree.change_scene_to_packed()`, `Tween`, `ResourceLoader` behaviour on nothreads web.

Rule: an unverified API used in a story gets a one-line note in the story and a
check on the editor before the story closes; then the engine reference is
updated.

---

## 15. Open issues raised by this document

| # | Issue | Owner | Proposed resolution |
|---|-------|-------|---------------------|
| 1 | Root `project.godot` and `project.yaml` say Forward+ | lead-programmer (config change needs user approval) | Switch to `gl_compatibility` and "GL Compatibility" feature tag |
| 2 | Brief and ADR-0005 use two save files; Save GDD says one envelope file | game-designer (owner of save-and-settings.md) | Update the GDD to two files with the `last_concluded_run_id` rule (section 9) |
| 3 | `game-data.md` rooms schema has `scene` res path; decision is ASCII grids | level-designer | Update the schema to section 7 |
| 4 | Run seed 32-bit (Save GDD) vs 64-bit (d20 R12) | systems-designer | Pick one; string encoding works for either |
| 5 | d20 F6 uses `hash()`; GDScript `hash()` is not guaranteed stable across versions | systems-designer | Update F6 to FNV-1a 64, as ADR-0004 already specifies |
| 6 | `data/audio.json` not in the game-data file list | audio-director | Add when the Audio GDD is written |
| 7 | Two Pages workflows would overwrite each other | devops-engineer | Single `web.yml` (section 13) |
