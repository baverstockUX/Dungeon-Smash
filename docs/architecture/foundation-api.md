# Foundation API Reference

> **Status**: Built and tested (engine programmer, 2026-12-05)
> **Engine**: Godot 4.7.2, GDScript, static typing everywhere
> **Scope**: everything under `src/core/`, `src/run/run_*.gd`, `src/audio/`, `src/input/`, `src/app/`, `data/`, `tests/helpers/`
> **Companions**: `architecture.md` (section 4.1 lists where this build differs from it), `control-manifest.md`

Feature code is built from this file alone. Every signature below is copied
from the source. Rules that apply everywhere:

- Systems are `RefCounted` classes that receive `GameDb`, `RngStreams` and
  models through `_init()`. Only composition roots (the root script of a
  top-level scene) read autoloads.
- Gameplay numbers come from `GameDb` balance sections or content files.
- Every random draw comes from an `RngStreams` stream. The CI grep rejects the
  global random functions anywhere in `src/`, comments included.
- Scene changes go through `SceneRouter.go(id)` with no parameters.

---

## 1. Autoloads (in load order)

| # | Name | Script | Public members |
|---|------|--------|----------------|
| 1 | `GameData` | `src/core/data/game_data_autoload.gd` | `var effects: EffectRegistry`, `var db: GameDb`, `signal reload_failed(errors: Array[DataError])`, `func load_all(dir: String = GameDb.DATA_DIR) -> int`, `func load_dicts(dicts: Dictionary) -> int`, `func error_count() -> int`, `func balance(section: String) -> Dictionary`, `func reload_now(changed_file: String = "*") -> bool` |
| 2 | `Rng` | `src/core/rng/rng_autoload.gd` | `var streams: RngStreams`, `func reset() -> void` |
| 3 | `Bus` | `src/core/bus/bus.gd` | signals only (section 2) |
| 4 | `SaveService` | `src/core/save/save_service_autoload.gd` | `signal saved(ok: bool)`, `const PROFILE: String = "profile"`, `const RUN: String = "run"`, `var store: SaveStore`, `var pending_reasons: Array[StringName]`, `var storage_persistent: bool`, `func request_save(reason: StringName) -> void`, `func save_now() -> bool`, `func load_all() -> Dictionary` |
| 5 | `Profile` | `src/core/profile/profile_autoload.gd` | `var data: ProfileData` |
| 6 | `RunState` | `src/run/run_state_autoload.gd` | `var data: RunData`, `func has_run() -> bool`, `func begin(run: RunData) -> void`, `func end(result: Dictionary) -> void`, `func clear() -> void` |
| 7 | `SceneRouter` | `src/core/router/scene_router.gd` | `signal transition_started(id: StringName)`, `signal scene_changed(id: StringName)`, `var fade_s: float = 0.25`, `var catalogue: SceneCatalogue`, `var input_service: InputService`, `func current_id() -> StringName`, `func is_transitioning() -> bool`, `func go(id: StringName) -> bool`, `func add_overlay(node: Node) -> Node` |
| 8 | `AudioDirector` | `src/audio/audio_director.gd` | `const BUSES: Array[StringName] = [&"Music", &"SFX", &"Ambience"]`, `const VOLUME_KEYS: Dictionary`, `const SFX_POOL_SIZE: int = 8`, `var cues: AudioCues`, `func use_data(db: GameDb) -> void`, `func play_sfx(cue: StringName) -> void`, `func play_music(cue: StringName, _crossfade_s: float = 0.5) -> void`, `func stop_music() -> void`, `func set_volume_pct(bus: StringName, pct: int) -> void`, `func apply_settings(settings: Dictionary) -> void` |

Behaviour notes:

- `GameData.load_all()` replaces `db` with a fresh `GameDb` built with
  `effects`, prints every error line, and in debug builds run from the editor
  polls `res://data` every `balance.debug.reload_poll_s` and reloads on the
  `debug_reload_data` action (F5). A reload swaps only with zero errors and then
  emits `Bus.data_reloaded(file)` and a toast.
- `SaveService.request_save(reason)` coalesces calls in one frame into one
  flush. A flush writes `profile.json`, then writes `run.json` while
  `RunState.has_run()` is true, or deletes it otherwise. A failed write emits
  `Bus.save_failed(SaveStore.last_error)`.
- `SaveService.load_all()` returns
  `{"profile": SaveStore.Status, "run": SaveStore.Status, "messages": PackedStringArray}`.
  A `run.json` whose `run_id` equals `Profile.data.last_concluded_run_id` is
  deleted, not loaded. An ended but unconcluded run is loaded with
  `status == &"ended"` (so `has_run()` is false) for RunFlow to credit.
- `SceneRouter.go(id)` returns `false` and does nothing while a transition is
  running. During the fade the tree is paused, the fader swallows mouse and
  touch, and `input_service.release_all()` runs. Every new scene starts
  unpaused. An unknown id, or an id whose `.tscn` does not exist yet, shows a
  `PlaceholderScene` with a "Back to title" button.
- `AudioDirector`: a missing cue or stream plays nothing (logged once in debug).
  Volumes are whole percentages 0 to 100; 0 mutes the bus.

## 2. `Bus` signals

```gdscript
signal run_started(run_id: int)
signal run_ended(outcome: StringName)            # &"death", &"victory", &"abandon"
signal node_entered(node_type: StringName)
signal node_completed(node_type: StringName)
signal flag_changed(flag: StringName, value: Variant)
signal settings_changed(key: StringName)
signal input_scheme_changed(scheme: StringName)  # InputService.SCHEME_*
signal hit_stop_requested(duration_s: float)
signal camera_shake_requested(amplitude: float, duration_s: float)
signal roll_presented(result: RefCounted)        # pass a RollResult
signal toast_requested(text: String)
signal save_failed(reason: StringName)           # SaveStore.ERR_*
signal data_reloaded(file: String)
```

Adding a signal needs lead-programmer sign-off.

## 3. Data (`src/core/data/`)

### 3.1 `GameDb` (`class_name GameDb extends RefCounted`)

```gdscript
signal reloaded(file: String)
const DATA_DIR: String = "res://data"
const LEGACY_UNDERSCORE_KEYS: Dictionary[StringName, PackedStringArray]   # transitional, see below
var schemas: SchemaTable
var effects: EffectRegistry          # null skips effect checks
var check_paths: bool = true         # false skips res:// existence checks (unit tests)
func _init(p_schemas: SchemaTable = null, p_effects: EffectRegistry = null) -> void
func load_from_dir(dir: String = DATA_DIR) -> int          # returns error count
func load_from_texts(texts: Dictionary) -> int             # {"relics.json": "<json text>"}
func load_from_dicts(dicts: Dictionary) -> int             # {"relics.json": {...}}; input is deep-copied
func reload(out_errors: Array[DataError] = [], changed_file: String = "*") -> bool
func source_dir() -> String
func is_loaded() -> bool
func errors() -> Array[DataError]
func error_count() -> int
func warning_count() -> int
func error_lines() -> PackedStringArray                    # errors first, then warnings
func fingerprint() -> String                               # 16 hex digits
func entries(type: StringName) -> Array[Dictionary]        # file order, deprecated included
func pool(type: StringName) -> Array[Dictionary]           # deprecated excluded
func entry(type: StringName, id: String) -> Dictionary     # {} when missing
func has_entry(type: StringName, id: String) -> bool
func ids(type: StringName) -> PackedStringArray
func document(type: StringName) -> Dictionary              # controls, fortune
func balance_sections() -> PackedStringArray
func balance(section: String) -> Dictionary                # raw; {} plus one logged error if missing
func balance_value(section: String, path: String, fallback: Variant = null) -> Variant   # dotted path
func balance_int(section: String, path: String, fallback: int = 0) -> int
func balance_float(section: String, path: String, fallback: float = 0.0) -> float
func balance_bool(section: String, path: String, fallback: bool = false) -> bool
func balance_string(section: String, path: String, fallback: String = "") -> String
func enemy(id: String) -> Dictionary
func room(id: String) -> Dictionary
func act(id: String) -> Dictionary
func weapon(id: String) -> Dictionary
func spell(id: String) -> Dictionary
func relic(id: String) -> Dictionary
func perk(id: String) -> Dictionary
func consumable(id: String) -> Dictionary
func event(id: String) -> Dictionary
func tale(id: String) -> Dictionary
func forge_upgrade(id: String) -> Dictionary
func flag_def(id: String) -> Dictionary                    # exact id or family "x.*"
func speaker(speaker_id: String) -> Dictionary
func audio_cue(id: String) -> Dictionary
func controls() -> Dictionary
func fortune() -> Dictionary
```

Type ids: `&"enemies"`, `&"rooms"`, `&"acts"`, `&"weapons"`, `&"spells"`,
`&"relics"`, `&"perks"`, `&"consumables"`, `&"events"`, `&"tales"`,
`&"forge"`, `&"flags"`, `&"dialogue"`, `&"audio"` (lists) and `&"controls"`,
`&"fortune"` (documents).

Fields that modules once wrote as `"_name"` are declared schema fields under
their plain names (enemies, events, tales, forge, fortune bands, dialogue
lines). Until every reader is migrated, GameDb also mirrors the fields listed
in `LEGACY_UNDERSCORE_KEYS` under their old `"_name"` after loading. New code
reads the plain names; delete a type's line once its readers have moved.

Returned dictionaries are the live data: never mutate them. Fields declared
`int` in a schema are real `int`s. Balance sections are raw JSON, so every
number in them is a `float` until read through `balance_int()`. Read balance
values on use, never cache them at boot, so hot reload works.

### 3.2 `DataValidator` (`class_name DataValidator extends RefCounted`)

```gdscript
const SUPPORTED_SCHEMA_VERSION: int = 1
const ID_PATTERN: String = "^[a-z][a-z0-9_]{1,39}$"
const FLAG_PATTERN: String = "^[a-z_]+(\\.[a-z0-9_]+)*$"
const FLAG_DEF_PATTERN: String = "^[a-z_]+(\\.[a-z0-9_]+)*(\\.\\*)?$"
const IRREGULAR_PLURALS: Dictionary = {"enemy": "enemies", "boss": "enemies", "speaker": "dialogue", "forge_upgrade": "forge"}
const KEY_TYPES: Dictionary = {"enemy": "enemies", "boss": "enemies", "tale": "tales"}
var schemas: SchemaTable
var effects: EffectRegistry
var check_paths: bool = true
var errors: Array[DataError] = []
func _init(p_schemas: SchemaTable = null, p_effects: EffectRegistry = null) -> void
func error_count() -> int
func parse_json(file: String, text: String) -> Variant      # null plus an error on failure
func validate(files: Dictionary) -> Dictionary
```

`validate()` returns `{"entries": {type: {id: entry}}, "order": {type: [ids]}, "documents": {type: Dictionary}, "balance": {section: Dictionary}}`.

Passes: (1) parse with a 1-based line; (2) envelope; (3) fields, converting
whole-number `int` fields to `int`; (4) id uniqueness (every duplicate is
reported, none loaded); (5) references, flags, effect types and parameters,
then each schema's `check()`. Any entry with an error is dropped. Unknown
fields and unknown files are warnings. Keys starting with `_` are ignored
(use `"_comment"` for notes). Any list entry may carry `"deprecated": true`.

References: a field of type `ref` names its target type. In addition, any
`string` or `id` field named `<prefix>_id`, and any list of strings named
`<prefix>_ids`, is checked against type `<prefix>s` (or the irregular plural
above) when that type exists.

Field spec format (a bare string is shorthand for `{"type": "<string>"}`):

| `type` | Accepts | Options |
|--------|---------|---------|
| `id` | string matching `ID_PATTERN` | |
| `string` | any string | |
| `int` | whole number; converted to `int` | `min`, `max` |
| `number` | int or float, unchanged | `min`, `max` |
| `bool` | `true` / `false` | |
| `enum` | one of `values` | `values: [..]` |
| `array` | list | `of: <spec>`, `min_len`, `max_len` |
| `dict` | object with known keys (unknown keys warn) | `fields: {name: spec}` |
| `map` | object with free keys | `value: <spec>` |
| `ref` | id that exists in type `to` | `to: "enemies"` |
| `flag` | flag name registered in `flags.json` | |
| `res_path` | `res://` path that exists (unless `check_paths` is false) | |
| `conditions` | list of conditions (section 4.1) | |
| `effects` | list of `{"type": ..., params}` checked against the registry | |
| `any` | anything | |

Every spec also takes `"optional": true` and `"nullable": true`.

### 3.3 `DataError` (`class_name DataError extends RefCounted`)

```gdscript
enum Severity { ERROR, WARNING }
var severity: Severity
var file: String        # "rooms.json", "balance/player.json", "dialogue/pip.json"
var path: String        # "rooms[7]" or "line 212"
var entry_id: String
var sub_path: String    # "waves[1].spawns[0]"
var message: String
static func make_error(p_file: String, p_path: String, p_id: String, p_sub: String, p_message: String) -> DataError
static func make_warning(p_file: String, p_path: String, p_id: String, p_sub: String, p_message: String) -> DataError
func is_error() -> bool
func format() -> String
```

`format()` gives the `game-data.md` line, for example
`DATA ERROR [rooms.json] rooms[7] id=cellar_03 waves[1].spawns[0]: enemy_id "cellar_grunnt" not found in enemies.json`.

### 3.4 `SchemaTable` (`class_name SchemaTable extends RefCounted`)

```gdscript
const SCRIPTS: Dictionary[StringName, GDScript]   # type id -> schema script
const BALANCE_DIR: String = "balance/"
func _init(with_builtins: bool = true) -> void
func set_schema(schema: Dictionary, check: Callable = Callable()) -> void
func types() -> Array[StringName]
func has_type(type_name: StringName) -> bool
func schema(type_name: StringName) -> Dictionary
func check(type_name: StringName) -> Callable
func type_for_file(file: String) -> StringName     # &"" for unknown and balance files
func balance_section(file: String) -> String       # "player" for "balance/player.json", else ""
```

A schema script (`src/core/data/schemas/<type>_schema.gd`, `extends RefCounted`) has:

```gdscript
static func schema() -> Dictionary
# keys: "type", "kind" ("list" | "document"), "file" ("x.json" or "dialogue/"),
#       "list_key", optional "id_field" (default "id"), optional "id_pattern" ("id" | "flag"),
#       optional "extra_envelope_keys", "fields": {name: spec}
static func check(data: Dictionary, errors: Array[DataError]) -> void   # optional
```

`check()` receives the validated result (`data["entries"]`, `data["documents"]`,
`data["balance"]`) and appends `DataError`s. Rules passes that exist today:
enemies (telegraph floor from `balance.combat.min_telegraph_s`), weapons
(exactly one starting weapon; combo names real attacks), forge (one cost per
level), dialogue (unique line ids, a fallback line, `next` targets exist).

## 4. Rules (`src/core/rules/`)

### 4.1 `ConditionEvaluator` (`class_name ConditionEvaluator extends RefCounted`)

```gdscript
const OPS: PackedStringArray = ["==", "!=", ">=", "<=", ">", "<"]
func _init(flag_lookup: Callable) -> void          # func(flag: String) -> Variant
func evaluate_all(conditions: Array) -> bool       # all must pass; [] passes
func evaluate(condition: Variant) -> bool
static func compare(actual: Variant, op: String, expected: Variant) -> bool
```

Condition forms: `{"flag": "hands_won", "op": ">=", "value": 1}`,
`{"any": [conditions]}`, `{"all": [conditions]}`, `{"not": condition}`.
Numbers compare numerically (int and float mix). Bools and strings support only
`==` and `!=`. A null flag value or mismatched types make every operator false
except `!=`. The lookup must return the flag's registered default when unset
(FlagStore's job).

### 4.2 `EffectRegistry` (`class_name EffectRegistry extends RefCounted`)

```gdscript
func register(type: StringName, handler: Callable, params: Dictionary = {}) -> void
# handler: func(effect: Dictionary, ctx: EffectContext) -> void
# params: {name: field spec} as in section 3.2; "type" is implied
func has(type: StringName) -> bool
func types() -> Array[StringName]
func size() -> int
func params_schema(type: StringName) -> Dictionary
func apply(effect: Dictionary, ctx: EffectContext) -> bool       # false for an unknown type
func apply_all(effects: Array, ctx: EffectContext) -> int        # number applied
```

Register your effect types in `Composition.register_effects()` (section 9).
Boot registers before loading data, so data naming an unregistered type fails
validation. Nothing is registered yet: any effect in data is an error until its
owner registers it.

### 4.3 `EffectContext` (`class_name EffectContext extends RefCounted`)

```gdscript
var db: GameDb = null
var rng: RngStreams = null
var run: RefCounted = null          # the RunData; cast with `ctx.run as RunData`
var profile: ProfileData = null
var source: StringName = &""        # &"relic:lucky_coin", &"event:dice_game"
var extra: Dictionary = {}
var applied: Array[StringName] = []
func _init(p_db: GameDb = null, p_rng: RngStreams = null) -> void
```

## 5. Random numbers (`src/core/rng/`)

### 5.1 `RngStreams` (`class_name RngStreams extends RefCounted`)

```gdscript
const STREAM_NAMES: Array[StringName] = [&"map", &"rooms", &"loot", &"perks", &"attack", &"checks", &"fortune", &"events", &"ai"]
const COSMETIC: StringName = &"cosmetic"
func begin_run(run_seed: int) -> void
static func stream_seed(run_seed: int, stream_name: StringName) -> int   # StableHash.fnv1a64("<seed>:<name>")
func is_running() -> bool
func run_seed() -> int
func has_stream(stream_name: StringName) -> bool
func stream(stream_name: StringName) -> RandomNumberGenerator   # null (and an error) for unknown names
func cosmetic() -> RandomNumberGenerator                         # clock-seeded, never saved
func range_int(stream_name: StringName, lo: int, hi: int) -> int   # inclusive
func range_float(stream_name: StringName, lo: float, hi: float) -> float
func pick_weighted(stream_name: StringName, weights: Array) -> int # index, or -1 when the total <= 0
func get_state() -> Dictionary   # {"run_seed": "123", "streams": {"map": {"seed": "..", "state": ".."}}}
func set_state(snapshot: Dictionary) -> bool
func clear() -> void
```

Inject one `RngStreams` (or one stream) into a system; never fetch `Rng`
inside it. Use `cosmetic` only for looks. A d20 is `range_int(&"attack", 1, 20)`.

### 5.2 `StableHash` (`class_name StableHash extends RefCounted`)

```gdscript
const OFFSET_BASIS: int = -3750763034362895579   # 0xcbf29ce484222325
const PRIME: int = 1099511628211                  # 0x100000001b3
static func fnv1a64(text: String) -> int
static func fnv1a64_bytes(bytes: PackedByteArray) -> int
static func to_hex(value: int) -> String          # 16 lower-case hex digits
```

## 6. Persistence

### 6.1 `SaveStore` (`class_name SaveStore extends RefCounted`)

```gdscript
enum Status { OK, RECOVERED, MISSING, CORRUPT, TOO_NEW }
class ReadResult:
    var status: int            # Status
    var data: Dictionary       # without schema_version
    var source: String         # "main", "bak", "tmp" or ""
    var file_version: int
    func ok() -> bool          # OK or RECOVERED
const ERR_READ_ONLY: StringName = &"read_only"
const ERR_WRITE: StringName = &"write_failed"
const ERR_VERIFY: StringName = &"verify_failed"
const ERR_RENAME: StringName = &"rename_failed"
const WRITE_RETRIES: int = 1
var port: FilePort
var dir: String
var last_error: StringName
func _init(p_port: FilePort = null, p_dir: String = "user://") -> void
func path_for(save_name: String) -> String
func exists(save_name: String) -> bool
func is_read_only(save_name: String) -> bool
func write(save_name: String, data: Dictionary) -> bool
func read(save_name: String, validator: Callable = Callable()) -> ReadResult   # validator: func(data: Dictionary) -> bool
func delete(save_name: String) -> bool
```

Write: canonical JSON with `schema_version` added, `<name>.json.tmp`, read back
and compare, remove the old `.bak`, current to `.bak`, `.tmp` into place.
Read order: main, `.bak`, `.tmp`. A file newer than
`SaveMigrations.CURRENT_VERSION` returns `TOO_NEW` and makes that name
read-only. When nothing parses, the main file is moved to
`<name>.corrupt.<unix>.json` and `CORRUPT` is returned.

### 6.2 `FilePort`, `SaveCodec`, `SaveMigrations`

```gdscript
class_name FilePort extends RefCounted          # real I/O; subclass to fake
func exists(path: String) -> bool
func read_text(path: String) -> String          # "" when unreadable
func write_text(path: String, text: String) -> bool
func remove(path: String) -> bool               # true when gone afterwards
func rename(from: String, to: String) -> bool

class_name SaveCodec extends RefCounted
static func encode(data: Variant) -> String     # sorted keys, no whitespace
static func decode(text: String) -> Variant     # null when invalid; whole floats become int
static func normalise(value: Variant) -> Variant

class_name SaveMigrations extends RefCounted
const CURRENT_VERSION: int = 1
static func migrate(doc: Dictionary, kind: StringName) -> Dictionary   # {} when a step is missing
```

Saves hold no floats. Write 64-bit integers as decimal strings (`str(x)`) and
read them with `String.to_int()`.

### 6.3 `ProfileData` (`class_name ProfileData extends RefCounted`)

```gdscript
signal embers_changed(total: int)
signal flag_set(flag: String, value: Variant)
signal setting_changed(key: String, value: Variant)
var ember_cap: int = 99999                      # boot sets balance.meta.ember_cap
var embers: int
var embers_lifetime: int
var forge: Dictionary                           # upgrade id -> level
var unlocks: Dictionary                         # category -> Array of ids
var stats: Dictionary                           # name -> int
var tavern: Dictionary                          # owned by tavern-hub
var fortune: Dictionary                         # owned by the Fortune Roll
var flags: Dictionary                           # raw story flags; use FlagStore
var dialogue_history: Dictionary                # owned by dialogue
var settings: Dictionary
var setting_defaults: Dictionary                # boot sets balance.settings.defaults
var last_concluded_run_id: int
var modified_outside_game: bool
func reset() -> void
func add_embers(amount: int) -> void            # clamps 0..ember_cap; positive adds to lifetime
func spend_embers(amount: int) -> bool
func is_unlocked(category: StringName, id: String) -> bool
func unlock(category: StringName, id: String) -> bool   # false when already unlocked
func unlocked(category: StringName) -> Array
func forge_level(upgrade_id: String) -> int
func set_forge_level(upgrade_id: String, level: int) -> void
func stat(stat_name: String) -> int
func add_stat(stat_name: String, amount: int = 1) -> int
func max_stat(stat_name: String, value: int) -> void
func get_flag(flag: String, fallback: Variant = null) -> Variant
func set_flag(flag: String, value: Variant) -> void
func get_setting(key: String, fallback: Variant = null) -> Variant   # value, else default, else fallback
func set_setting(key: String, value: Variant) -> void
func effective_settings() -> Dictionary
func to_dict() -> Dictionary
func from_dict(d: Dictionary) -> void
```

`to_dict()` shape: `{"meta": {embers, embers_lifetime, forge, unlocks, stats, tavern, fortune, modified_outside_game}, "flags", "dialogue_history", "settings", "last_concluded_run_id"}`.
Settings keys (defaults in `data/balance/settings.json`): `volume_master`,
`volume_music`, `volume_sfx`, `volume_ambience`, `screen_shake_pct`,
`hit_stop` (`"full"`, `"reduced"`, `"off"`), `text_scale_pct`,
`colourblind_palette`, `touch_button_scale_pct`, `touch_button_opacity_pct`,
`touch_mirror`, `display_mode`, `pause_on_focus_loss`, `bindings`, and the
optional `pixel_perfect`.

### 6.4 `RunData` (`class_name RunData extends RefCounted`)

```gdscript
const PHASE_ON_MAP: StringName = &"on_map"
const PHASE_NODE_ENTERED: StringName = &"node_entered"
const STATUS_NONE: StringName = &"none"
const STATUS_ACTIVE: StringName = &"active"
const STATUS_ENDED: StringName = &"ended"
var run_id: int                     # 0 means no run
var run_seed: int
var status: StringName
var phase: StringName               # only RunFlow changes it
var rng: Dictionary                 # RngStreams.get_state()
var act: int = 1
var row: int
var node_id: String
var map_seed: int
var visited: Array[String]
var tale_id: String
var fortune_value: int
var fortune_result_id: String
var background_id: String
var level: int = 1
var xp: int
var hp: int
var max_hp: int
var mana: int
var luck: int
var stat_mods: Dictionary           # stat -> int
var perk_ids: Array[String]
var gold: int
var weapon_id: String
var weapon_tier: int
var spell_id: String
var relics: Array[Dictionary]       # {"id": String, "state": Dictionary}
var consumables: Array              # String or null per belt slot
var pity: Dictionary
var node_state: Dictionary
var embers_pending: int
var run_stats: Dictionary
var run_flags: Dictionary
var tale_progress: Dictionary
var data_fingerprint: String
var last_result: Dictionary         # memory only, never saved
func is_active() -> bool            # run_id > 0 and status == STATUS_ACTIVE
func reset() -> void                # clears saved fields, keeps last_result
func to_dict() -> Dictionary
func from_dict(d: Dictionary) -> void
```

`to_dict()` nests as the Save GDD run snapshot: `seed` and `map.seed` are
strings; `map: {seed, visited}`, `fortune: {value, result_id}`,
`player: {level, xp, hp, max_hp, mana, luck, stat_mods, perk_ids}`,
`weapon: {id, tier}`. To add a run field: add the `var`, write it in
`to_dict()`, read it in `from_dict()` with a default, and extend
`tests/unit/run/run_data_test.gd`.

### 6.5 Run end, the idempotent sequence (RunFlow's job)

```gdscript
RunState.end({"outcome": "death"})             # status ended, has_run() false
Profile.data.add_embers(RunState.data.embers_pending)
Profile.data.last_concluded_run_id = RunState.data.run_id
SaveService.request_save(&"run_end")           # writes profile, then deletes run.json
SceneRouter.go(&"run_results")                 # reads RunState.data.last_result
```

## 7. Scenes (`src/core/router/`)

### 7.1 `SceneCatalogue` (`class_name SceneCatalogue extends RefCounted`)

```gdscript
const SCENES: Dictionary[StringName, String]
func has(id: StringName) -> bool
func path(id: StringName) -> String        # "" when unknown
func is_built(id: StringName) -> bool      # known and the .tscn exists
func ids() -> Array[StringName]
```

| Id | Path |
|----|------|
| `boot` | `res://src/app/boot.tscn` (built) |
| `title` | `res://src/ui/title/title_screen.tscn` (built, placeholder design) |
| `tavern` | `res://src/meta/tavern/tavern.tscn` |
| `run_map` | `res://src/run/map/run_map.tscn` |
| `combat_room` | `res://src/gameplay/rooms/combat_room.tscn` |
| `boss_room` | `res://src/gameplay/rooms/combat_room.tscn` (boss mode from `node_state`) |
| `event` | `res://src/run/events/event_screen.tscn` |
| `merchant` | `res://src/run/economy/merchant.tscn` |
| `hearth` | `res://src/run/economy/hearth.tscn` |
| `treasure` | `res://src/run/economy/treasure.tscn` |
| `run_results` | `res://src/run/results/run_results.tscn` |
| `ending` | `res://src/narrative/ending/ending.tscn` |

### 7.2 `PlaceholderScene` (`class_name PlaceholderScene extends Control`)

```gdscript
var scene_id: StringName
var missing_path: String
static func create(id: StringName, path: String) -> PlaceholderScene
```

### 7.3 `PhysicsLayers` (`class_name PhysicsLayers extends RefCounted`, `src/core/physics/`)

Mask constants `WORLD_SOLID`, `WORLD_ONEWAY`, `PLAYER_BODY`, `ENEMY_BODY`,
`PLAYER_HURTBOX`, `ENEMY_HURTBOX`, `PLAYER_HITBOX`, `ENEMY_HITBOX`, `HAZARD`,
`PICKUP`, `INTERACTABLE`, `CAMERA_ZONE` (bits 1 to 12, value `1 << (bit - 1)`),
and `BIT_<NAME>` for the 1-based layer number. Names match `project.godot`.

## 8. Input, settings and audio

### 8.1 `InputService` (`class_name InputService extends RefCounted`, live instance `SceneRouter.input_service`)

```gdscript
signal scheme_changed(scheme: StringName)      # re-emitted as Bus.input_scheme_changed
const SCHEME_KEYBOARD_MOUSE: StringName = &"keyboard_mouse"
const SCHEME_GAMEPAD: StringName = &"gamepad"
const SCHEME_TOUCH: StringName = &"touch"
const PAD_BUTTONS: Dictionary   # "south", "east", "west", "north", "back", "guide", "start", "left_stick", "right_stick", "left_shoulder", "right_shoulder", "dpad_up", "dpad_down", "dpad_left", "dpad_right"
const PAD_AXES: Dictionary      # "left_x", "left_y", "right_x", "right_y", "trigger_left", "trigger_right"
var scheme: StringName
var switch_axis_threshold: float = 0.5
var mouse_switch_px: float = 4.0
var mouse_motion_switches: bool = true   # set false in gameplay, true while a menu is open
var default_deadzone: float = 0.4
func apply_controls(controls: Dictionary, include_debug: bool = OS.is_debug_build()) -> int
func apply_overrides(bindings: Variant) -> void
# {"keyboard": {action: ["Space", "W"]}, "gamepad": {action: ["south", "left_y+", "button_0"]}}
func reset_to_defaults() -> void
func actions() -> PackedStringArray
func default_binding(action: String) -> Dictionary
func release_all() -> void
func observe(event: InputEvent) -> bool
func classify(event: InputEvent) -> StringName
static func events_for_binding(b: Dictionary) -> Array[InputEvent]
static func key_event(key_name: String) -> InputEventKey             # physical key; null if unknown
static func pad_button_event(button_name: String) -> InputEventJoypadButton
static func pad_axis_event(axis_name: String, dir: int) -> InputEventJoypadMotion
static func pad_event_from_token(token: String) -> InputEvent
```

Actions built from `data/controls.json`: `move_left`, `move_right`,
`move_down`, `jump`, `attack`, `heavy`, `dash`, `cast`, `use_item`,
`interact`, `drop` (unbound), `map`, `pause`, and in debug builds
`debug_hitboxes` (F1) and `debug_reload_data` (F5). Menu keys are appended to
`ui_up`, `ui_down`, `ui_left`, `ui_right`, `ui_accept`, `ui_cancel`, and the new
`ui_tab_prev` and `ui_tab_next`. Read actions only (`Input.is_action_pressed(&"jump")`);
never raw keys. Call `SceneRouter.input_service.release_all()` when a menu or
modal opens. `InputFrame`, input buffering, `BindingTable` and prompt glyphs
are not built yet.

### 8.2 `TouchControls` (`class_name TouchControls extends Control`)

Scene: `res://src/input/touch_controls.tscn` (a `CanvasLayer` on layer 11
named `TouchLayer`, child `TouchControls`).

```gdscript
signal button_pressed(action: StringName)
func setup(touch: Dictionary, settings: Dictionary = {}, viewport_size: Vector2 = Vector2(640, 360)) -> void
static func layout_scale(k_size: float, min_target_css: float, r_min: float, s: float) -> float
func css_scale(viewport_size: Vector2) -> float
func set_action_shown(action: StringName, shown: bool) -> void   # contextual buttons: interact, cast, use_item
func release_all() -> void
```

Instance it in gameplay scenes and call
`setup(GameData.db.controls().get("touch", {}), Profile.data.effective_settings())`.
Contextual buttons start hidden. Run with `-- --touch` to force it on.

### 8.3 `SettingsApplier` (`class_name SettingsApplier extends RefCounted`, `src/core/settings/`)

```gdscript
func _init(window: Window, audio: Node, input: InputService) -> void
func apply_all(settings: Dictionary) -> void      # display, audio volumes, bindings
func apply_display(settings: Dictionary) -> void  # display_mode, pixel_perfect
```

It does not emit `Bus.settings_changed`; the settings screen does, per key.
Shake, hit-stop and text size are read on use with `ProfileData.get_setting()`.

### 8.4 `AudioCues` (`class_name AudioCues extends RefCounted`)

```gdscript
func _init(db: GameDb) -> void
func has(cue: StringName) -> bool
func entry(cue: StringName) -> Dictionary
func stream(cue: StringName) -> AudioStream       # null when missing
func clear_cache() -> void
```

## 9. Boot, composition and the debug overlay

- `src/app/boot.tscn` / `boot.gd`: registers effects, loads data (debug shows
  the overlay when there are errors), sets `SceneRouter.fade_s` from
  `balance.ui.scene_fade_s`, `Profile.data.ember_cap` from
  `balance.meta.ember_cap`, `Profile.data.setting_defaults` from
  `balance.settings.defaults`, input thresholds from `balance.input`, builds
  the InputMap, loads saves, installs the UI shell (`UiShell.install(SceneRouter)`:
  toasts, fader) so boot toasts are kept, applies settings, then routes to `title`.
  `static func start_scene(user_args: PackedStringArray, debug: bool) -> StringName`:
  in debug builds `godot --path . -- --route=<scene_id>` starts at that scene.
- `Composition` (`src/app/composition.gd`):
  `static func register_effects(registry: EffectRegistry) -> void`. Add one call
  per owning system here, for example `EconomyEffects.register(registry)`.
- `DataErrorOverlay` (`src/ui/common/data_error_overlay.tscn`, `CanvasLayer`
  layer 90, F9 toggles):
  `func show_errors(lines: PackedStringArray, error_count: int, max_shown: int = 50) -> void`.
- Title screen (`src/ui/title/title_screen.tscn`): New night routes to
  `tavern` (refused in debug while data has errors), Continue the night (shown
  only when `RunState.has_run()`) routes to `run_map`, Settings shows "not built
  yet", Quit is hidden on web. Toasts show in its status line until a
  `ToastLayer` exists.
- Canvas layers: HUD 10, touch 11, overlays 20, data error overlay 90, fader 100.

## 10. How to

### 10.1 Add a data file (a new content type)

1. Create `data/<type>.json`: `{"schema_version": 1, "<type>": []}`.
2. Create `src/core/data/schemas/<type>_schema.gd` (`extends RefCounted`) with
   `static func schema() -> Dictionary` returning
   `{"type": "<type>", "kind": "list", "file": "<type>.json", "list_key": "<type>", "fields": {...}}`,
   and optionally `static func check(data: Dictionary, errors: Array[DataError]) -> void`.
3. Add one line to `SchemaTable.SCRIPTS`:
   `&"<type>": preload("res://src/core/data/schemas/<type>_schema.gd"),`.
4. Read it with `db.entry(&"<type>", id)`, `db.pool(&"<type>")` or
   `db.entries(&"<type>")`.
5. Add a `make_<thing>()` to `tests/helpers/data_factory.gd` and validator
   tests (one good entry, one planted error with the exact line).
6. Run the suite: `tests/integration/data/game_data_valid_test.gd` checks the
   real file.

Adding fields to an existing type: add them to that type's schema file only
(mark new ones `"optional": true` until all content has them).

### 10.2 Add or change a balance section

- Values go in `data/balance/<section>.json` as
  `{"schema_version": 1, "<section>": {"key": value, "nested": {"key": value}}}`.
  Each programmer edits only their own section file.
- Read with `db.balance_float("<section>", "nested.key", fallback)` (or
  `balance_int`, `balance_bool`, `balance_string`, `balance_value`, `balance`).
- A new section: create the file, then add its name to `SECTIONS` in
  `tests/integration/data/game_data_valid_test.gd`.
- Sections today: `player`, `combat`, `d20`, `luck`, `progression`,
  `economy`, `enemies` (empty, for their owners), `meta` (`ember_cap`), `ui`
  (`scene_fade_s`, `toast_s`), `input` (all `input-and-controls.md` knobs,
  `buffer_s.<action>`), `debug` (`reload_poll_s`, `max_errors_shown`,
  `unknown_field`), `settings` (`defaults`, which also holds the UI-owned
  keys `ui_scale_pct`, `show_all_rolls`, `damage_numbers`, `reduce_flashing`,
  `roll_speed`; `hit_stop_reduced_factor`,
  `corrupt_files_kept`, `write_retries`, `touch_base_px`), `rooms` (wave
  pools, grammar, Tale hooks; owner P3).

### 10.3 Add a scene id

1. Add `&"<id>": "res://src/<area>/<name>.tscn",` to `SceneCatalogue.SCENES`.
2. Build the scene; its root script is the composition root and reads
   `RunState`, `Profile` and `GameData` in `_ready()`.
3. Until the `.tscn` exists, `SceneRouter.go(&"<id>")` shows the placeholder.
4. Try it alone with `godot --path . -- --route=<id>` (debug builds).

### 10.4 Add a test

- Unit: `tests/unit/<system>/<subject>_test.gd`, `extends GdUnitTestSuite`,
  functions `test_<scenario>_<expected>()`, arrange, act, assert. No file I/O:
  build data with `DataFactory` (`envelope`, `balance_file`, `db`,
  `validator`, `make_enemy`, `make_room`, `make_relic`, `make_perk`,
  `make_flag`, `make_event`, `make_weapon`), saves with `MemoryFilePort`
  (`files`, `fail_writes`, `fail_renames`), and fixed seeds in `RngStreams`.
  Free any Node with `auto_free()` (an orphan fails the run with exit 101).
- Integration: `tests/integration/<system>/`, loading `res://tests/fixtures/data/`
  (currently one relic, one flag and `balance/ui.json`; extend it as needed),
  never `res://data/` (only `game_data_valid_test.gd` may).
- Run everything:

```bash
godot --headless --path . --import
godot --headless -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode
```

Exit 0 passes, 100 means failures, 101 warnings or orphans, 105 a parse error.
The two `Remote Debugger: Unable to connect` errors are expected. A suite stops
at its first failing test, so fix failures before trusting the pass count.
