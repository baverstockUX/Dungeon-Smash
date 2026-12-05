# Game Data

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every night is a different tale (new content is a data edit, not code)

## Summary

All content and tuning numbers in Last Orders are JSON files under `res://data/`. This doc fixes the file list, each file's schema, the ID and reference rules, validation at load and its error messages, hot-reload for tuning in debug builds, and how tests use fixture data.

> **Quick reference**: Layer: `Foundation` · Priority: `MVP` · Key deps: `None (every content system depends on it)`

## Overview

One loader reads every file in `res://data/` at boot, validates it, and hands the rest of the game a read-only `GameData` object. Systems ask it for content by ID (`get_enemy("cellar_grunt")`) and never open files themselves. Designers add an enemy, relic, event, Tale or dialogue line by editing JSON; the validator tells them exactly what is wrong, with file, entry and field. In debug builds on desktop, saving a JSON file reloads it in the running game so tuning takes seconds, not restarts.

## Player Fantasy

Players never see this system, and that is the point: no broken event text, no relic that does nothing, no crash from a typo. What they feel is variety and polish. For Christian and the agents the fantasy is "change a number, see it in the game two seconds later".

## Detailed Design

### Core Rules

**1. File list.** Every file has the envelope `{"schema_version": 1, "<type>": [ ... ]}` except `balance.json`, which is an object of sections.

| File | Holds | Owning design doc |
|-|-|-|
| `data/balance.json` | Global numbers by section: `player`, `combat`, `d20`, `luck`, `progression`, `economy`, `meta`, `input`, `ui` | each section names its owning doc |
| `data/controls.json` | Default bindings and touch layout | `input-and-controls.md` |
| `data/enemies.json` | Enemies, elites and bosses | `enemies.md` |
| `data/rooms.json` | Room chunks and wave tables | `rooms-and-floors.md` |
| `data/acts.json` | Act map rules: rows, node weights, fixed rows, bosses | `run-map.md` |
| `data/weapons.json` | The 5 weapons and their attack data | `weapons-and-relics.md`, `combat.md` |
| `data/spells.json` | Spell scrolls | `combat.md` |
| `data/relics.json` | Relics | `weapons-and-relics.md` |
| `data/perks.json` | Level-up perks | `progression.md` |
| `data/consumables.json` | Consumables (Pip's stock, drops) | `run-economy.md` |
| `data/events.json` | Events, options, checks, outcomes | `events.md` |
| `data/tales.json` | Tales from the Ledger | `tales.md` |
| `data/fortune.json` | Fortune Roll bands and pity rule | `tavern-hub.md`, `d20-resolution.md` |
| `data/forge.json` | Brenna's meta upgrades | `meta-progression.md` |
| `data/flags.json` | Registry of every story flag | `dialogue-and-story.md` |
| `data/dialogue/<speaker_id>.json` | One file per speaker: patrons, bosses, narrator | `dialogue-and-story.md` |

**2. Schemas** (required fields; owning docs may add optional fields, which the validator must also list).

- **enemies**: `id`, `name`, `act` (1 to 3), `tier` (normal, elite, boss), `hp`, `contact_damage`, `move_speed`, `xp`, `gold` ([min, max]), `embers`, `ai` (behaviour ID registered in code), `sprite` (res path), `attacks` [{`id`, `damage`, `telegraph_s`, `cooldown_s`, `save` ({`stat`, `dc`} or null)}].
- **rooms**: `id`, `act`, `kind` (fight, elite, boss), `grid` (ASCII tile rows with spawn and hazard markers, per ADR-0007), `weight`, `tags`, optional `tale_id`, `waves` [{`delay_s`, `spawns` [{`enemy_id`, `count`, `spawn_point`}]}] with 1 to 3 waves.
- **acts**: `id`, `number`, `name`, `rows` (7), `nodes_per_row` ([2, 4]), `fixed_rows` [{`row`, `type`, `rule` (all or at_least_one)}], `node_weights` {type: weight}, `default_boss_id`.
- **weapons**: `id`, `name`, `starting` (true for exactly one), `combo` (attack IDs in order), `attacks` {attack_id: {`startup_s`, `active_s`, `recovery_s`, `damage`, `knock` [x, y], `size` [w, h], `offset` [x, y], `hit_stop_s`, `shake`, `lunge`}}, `scaling` {might, finesse, wits}, `crit_range_bonus` (0 to 3), `spell_power_mult`.
- **spells**: `id`, `name`, `mana_cost`, `cooldown_s`, `power`, `effects`.
- **relics**: `id`, `name`, `rarity` (common, uncommon, rare, boss), `description`, `effects`, `tags`, `pool_weight`, optional `unlock` (conditions).
- **perks**: `id`, `name`, `description`, `weight`, `max_stacks`, `min_level`, `requires` (conditions), `effects`.
- **consumables**: `id`, `name`, `description`, `price` {`gold` or `embers`}, `effects`.
- **events**: `id`, `title`, `acts`, `text`, `art`, `weight`, `once_per_run`, `requires` (conditions), `options` [{`id`, `text`, `requires`, `cost` {gold, hp}, `check` ({`stat`, `dc`} or null), `success`, `failure`}] where an option with no check uses `success` only.
- **tales**: `id`, `name`, `ledger_text`, `unlock` (conditions), `run_effects`, `boss_overrides` {act_number: enemy_id}, `extra_event_ids`, `room_tags`, `completion` (conditions), `completion_flag`.
- **fortune**: `bands` [{`min`, `max`, `label`, `effects`}], `pity` {`after_bad_rolls`, `bonus`}.
- **forge**: `id`, `name`, `max_level`, `cost_embers` (one per level), `effects_per_level`.
- **flags**: `id` (may end in `.*` for keyed families), `type` (int, bool, string), `default`, `key_type` (for families: enemy, boss, tale), `description`.
- **dialogue**: `speaker_id`, `name`, `portrait`, `lines` [{`id`, `text`, `priority`, `conditions`, `once`, `effects`, `next` or `choices` [{`text`, `next`, `conditions`}]}].

**3. Shared building blocks.** Effects and conditions use one vocabulary so the validator checks them once.

```json
{"type": "heal", "pct": 30}
{"type": "luck", "amount": 1}
{"type": "relic", "rarity": "common"}
{"type": "set_flag", "flag": "brenna_brother_found", "value": true}
{"flag": "hands_won", "op": ">=", "value": 1}
```

Each effect `type` is registered in code with its parameter schema (owned by the system that applies it). Conditions compare a registered flag with `==`, `!=`, `>=`, `<=`, `>` or `<`; a list of conditions means all must pass.

**4. IDs and references.**
- IDs are lowercase snake_case, matching `^[a-z][a-z0-9_]{1,39}$`, unique within their type. The same ID may exist in two types (a `rat_king` enemy and a `rat_king` dialogue speaker) because references are always typed.
- A field ending `_id` or `_ids` references the type named before the suffix (`enemy_id` to enemies, `extra_event_ids` to events). Fields with other names that hold IDs (`combo`, `boss_overrides`) are listed in the validator's reference table.
- Flags use dotted names matching `^[a-z_]+(\.[a-z0-9_]+)*$`, for example `deaths_by_enemy.cellar_grunt`. Every flag used anywhere must match a `flags.json` entry or family; the key of a family must be a valid ID of its `key_type`.
- Resource paths (`sprite`, `scene`, `art`, `portrait`) must start `res://` and exist.
- Shipped IDs are never renamed, because saves store them. Retire content with `"deprecated": true`: it stays loadable for old saves and is excluded from every pool.

**5. Validation at load.** Five passes, collecting every problem before reporting:

1. Parse: JSON syntax, reported with line number.
2. Envelope: `schema_version` is supported.
3. Fields: required present, types correct, enums valid, numbers in range; numbers in integer fields must be whole (JSON numbers arrive as floats in Godot and are converted after this check).
4. Uniqueness: IDs per type; line IDs per speaker.
5. References and rules: every reference resolves; effect types and parameters valid; Fortune bands cover 1 to 20 with no gap or overlap; every act has at least one fight room, one elite room and its default boss; exactly one starting weapon; every pool has a weight total above 0; enemy `telegraph_s` is at least `balance.combat.min_telegraph_s`.

Error format, one line per problem:

```text
DATA ERROR [relics.json] relics[4] id=lucky_coin: rarity must be one of common, uncommon, rare, boss (got "legendary")
DATA ERROR [events.json] line 212: parse failed: expected ',' or '}'
DATA ERROR [rooms.json] rooms[7] id=cellar_03 waves[1].spawns[0]: enemy_id "cellar_grunnt" not found in enemies.json
DATA WARNING [events.json] events[2] id=dice_game options[1]: dc 14 is not a standard DC (8, 12, 16, 20)
```

Warnings never block. **Debug builds**: all errors print to the log and to an overlay listing the first 50; the title screen shows "Data errors: N" and starting a run is refused until N is 0. **Release builds**: an automated test validates `res://data/` on every push, so release data has no errors. If an error is still found at runtime, the bad entry is dropped and logged to `user://logs/`; if a required entry is missing (starting weapon, an act's boss, the Fortune table) the game shows "Game data is damaged. Please reinstall." instead of starting.

**6. Hot-reload (debug, desktop only).** The loader polls file modification times every 1.0 s and also reloads on `debug_reload_data` (F5). Changed files are loaded and validated into a staging copy together with the unchanged files. If staging has zero errors it replaces the live data in one swap and a toast says "Data reloaded: enemies.json"; otherwise the live data is kept and the errors appear in the overlay. After a swap: balance numbers apply on their next read (systems must read through `GameData`, never cache values at boot); newly spawned enemies, new rooms and the next event, perk draw or dialogue line use the new data; live enemies keep their stats; owned relics and perks re-read their effects on the next stat recalculation. Web builds do not hot-reload.

**7. Tests and fixtures.** `GameData` can be built two ways: `load_from_dir(path)` and `load_from_dicts(dicts)`. Every system receives the `GameData` instance it uses (dependency injection), never fetching a global.
- **Unit tests** build data in memory through factory functions in `tests/helpers/data_factory.gd` (`make_enemy({"hp": 30})` returns a valid enemy with defaults overridden), so they do no file I/O. The validator's unit tests feed JSON strings with one planted error each and assert the exact error line.
- **Integration tests** load `tests/fixtures/data/` (a minimal valid set: 1 act, 2 enemies, 2 rooms, 3 perks, 3 relics, 1 event, 1 Tale, a full Fortune table, 1 speaker) and run systems against it. They never load `res://data/`, so a content edit cannot break a system test.
- **The content test** `tests/integration/data/test_game_data_valid.gd` loads the real `res://data/` and asserts zero errors. This is the CI gate for every content change.

### States and Transitions

| State | Meaning | Next |
|-|-|-|
| Unloaded | Boot, before the loader runs | Loading |
| Loading | Parse and validate | Ready (0 errors) or Invalid |
| Ready | Live data available, read-only | Reloading (debug) |
| Invalid | Debug: overlay, runs refused. Release: fatal screen if a required entry is missing | Reloading (debug) |
| Reloading | Staging copy being built | Ready (swap) or the previous state (rejected) |

### Interactions with Other Systems

Every content system reads `GameData`: `enemies.md`, `rooms-and-floors.md`, `run-map.md`, `combat.md`, `weapons-and-relics.md`, `progression.md`, `run-economy.md`, `events.md`, `tales.md`, `tavern-hub.md`, `meta-progression.md`, `dialogue-and-story.md`, `d20-resolution.md`, `input-and-controls.md`, `hud-and-menus.md`. `save-and-settings.md` stores content IDs and the data fingerprint, and resolves them through `GameData` on load.

## Formulas

**Weighted pick** (relics, perks, events, rooms, map nodes). `P(i) = w_i / sum(w_j)` over eligible entries j.

| Variable | Meaning | Range |
|-|-|-|
| w_i | weight of entry i | 0 < w_i <= 1000 |
| sum(w_j) | total eligible weight | must be > 0 |

Example: eligible perks with weights 10, 10, 5: P = 0.4, 0.4, 0.2. Weights are relative, so doubling every weight changes nothing. Deprecated or locked entries are not eligible.

**Load budget.** `t_load = B / R + n_files * t_open`.

| Variable | Meaning | Range |
|-|-|-|
| B | total bytes of `res://data/` | budget 1.5 MB |
| R | parse plus validate throughput | about 10 MB/s desktop, 3 MB/s browser (to measure) |
| t_open | per-file overhead | about 1 ms |

Example: 600 KB in 22 files: desktop 0.06 + 0.022 = 0.08 s; browser 0.2 + 0.022 = 0.22 s, inside the 0.4 s boot budget for data.

**Hot-reload latency.** `t_visible <= t_poll + t_load`, so with a 1.0 s poll and 0.08 s load a saved edit is live within about 1.1 s.

**Data fingerprint.** `fingerprint = hash(sorted file names + contents)`, stored in each run save to detect content changes on resume.

## Edge Cases

- **Saved run references a removed or deprecated ID**: deprecated IDs load normally. A truly missing relic, perk, consumable or spell is dropped (any compensation is for `run-economy.md` to decide) and a toast says "An item from your saved night no longer exists." A missing weapon becomes the starting weapon.
- **Fingerprint differs on resume** (game updated mid-run): the run resumes; the warning is logged only.
- **Two entries share an ID**: both are reported; neither is loaded.
- **Circular dialogue `next`**: allowed (lines can loop through choices), but a line with no choices whose `next` chain returns to itself with no choice in between is an error.
- **Weight total 0 after filtering** (every perk maxed): the drawing system uses its own fallback, defined in its doc (for perks, `progression.md`); the loader only checks that the unfiltered total is above 0.
- **Integer field holds 12.5**: error "must be a whole number".
- **Unknown field** (typo such as `"wieght"`): warning, so optional fields with typos are caught.
- **Hot-reload during a modal** (perk cards on screen): the open screen keeps its data; the next screen uses the new data.
- **JSON missing from an export**: the content test runs against the exported build in CI as well; the export preset must include `data/**/*.json` (verify it is packed; add it to the non-resource export filter if not).
- **Empty `data/dialogue/` file for a speaker**: error, because every speaker needs at least one line with no conditions as a fallback.

## Dependencies

| System | Direction | Interface |
|-|-|-|
| All content docs listed in Interactions | depend on this | typed getters, pools with weights, effect and condition vocabulary |
| `save-and-settings.md` | depends on this | ID resolution on load, fingerprint |
| `input-and-controls.md` | depends on this | `controls.json`, `balance.input` |
| `hud-and-menus.md` | depends on this | names, descriptions, icons; `balance.ui`; error overlay |
| `dialogue-and-story.md` | depends on this, and owns `flags.json` | flag registry, dialogue files |
| This doc | depends on none | |

## Tuning Knobs

| Knob | Where | Default | Safe range | Affects |
|-|-|-|-|-|
| Hot-reload poll interval | `balance.json` `debug.reload_poll_s` | 1.0 | 0.25 to 5.0 | Edit-to-screen delay versus disk polling cost |
| Overlay error cap | `debug.max_errors_shown` | 50 | 10 to 200 | Readability of the error list |
| Data size budget | this doc | 1.5 MB | 0.5 to 3 MB | Browser boot time |
| Unknown-field severity | `debug.unknown_field` | warning | warning or error | Strictness for content authors |
| Telegraph floor | `combat.min_telegraph_s` | owned by `combat.md` | owned there | Enemy attacks without a readable tell are rejected (Pillar 1) |

## Visual/Audio Requirements

Debug overlay: monospace, 10 px minimum at 640x360, red header "DATA ERRORS (N)", one error per line, scrollable. No audio.

## Game Feel

Not player-facing. Tuning loop target: edit, save, see it within 2 s.

## UI Requirements

Error overlay and title-screen error count (debug only); reload toast. Release fatal screen with one line of text and a Quit button.

## Cross-References

`save-and-settings.md`, `dialogue-and-story.md`, `enemies.md`, `rooms-and-floors.md`, `run-map.md`, `events.md`, `tales.md`, `progression.md`, `run-economy.md`, `weapons-and-relics.md`, `combat.md`, `d20-resolution.md`, `tavern-hub.md`, `meta-progression.md`, `input-and-controls.md`, `hud-and-menus.md`.

## Acceptance Criteria

1. With the shipped data, the content test reports 0 errors and the game reaches the title screen.
2. Planting `"rarity": "legendary"` in a relic produces exactly the error line shown in Core Rules 5, and a debug build refuses to start a run while the title shows "Data errors: 1".
3. A JSON syntax error reports the file and the correct line number.
4. A reference to a missing enemy in a room reports file, room index, ID, field path and the missing ID.
5. Fortune bands with a gap at 14 (13 ends one band, 15 starts the next) fail validation with "fortune bands do not cover 14".
6. Two relics with the same ID: both reported, neither loaded.
7. Debug desktop build: changing `cellar_grunt` `hp` from 30 to 60 and saving makes the next spawned grunt have 60 HP within 2 s, without restarting; an already-spawned grunt keeps 30.
8. Saving an invalid edit during hot-reload keeps the old data live and shows the error in the overlay.
9. Every unit test that needs content passes with no file reads (checked by running unit tests with `res://data/` renamed).
10. Loading a run save that contains a removed relic ID drops it, shows the toast, and the run continues.
11. On the browser build, all data loads in under 0.4 s on the reference laptop (measured, logged at boot).
12. No system other than the loader opens a file under `res://data/` (code review check).

## Open Questions

- Localisation: text is inline English at MVP. If translation is planned, move strings to keyed tables before content volume grows (decision for Christian).
- Should `flags.json` be generated from usage instead of hand-written? Hand-written is recommended: it doubles as story documentation.
