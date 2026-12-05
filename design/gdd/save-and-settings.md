# Save and Settings

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Home between nights (progress is never lost); Every hit lands (settings keep combat readable)

## Summary

Profile data (meta progress, story flags, settings) lives in `user://profile.json` and the run in progress in `user://run.json`, written at every node (ADR-0005 splits the one file this doc first described; every rule below applies to each file, with `save` read as the file concerned). Run seeds are 64-bit, stored as decimal strings. Writes are atomic with a rolling backup; loads validate, migrate and fall back rather than wipe.

> **Quick reference**: Layer: `Foundation` · Priority: `MVP` · Key deps: `None` (read and written by most systems)

## Overview

The save service is the only code that touches the disk. Other systems hand it plain data (dictionaries of integers, booleans, strings, arrays) and read data back. Meta progress and flags are saved at the end of every run and after every tavern change; the run snapshot is saved on entering each node, after every choice inside a non-combat node, and on returning to the map, so a closed browser tab costs at most one combat room. The file carries a schema version and checksum; migrations upgrade old saves, and a corrupt file falls back to the previous good copy. Settings live in the same file, apply immediately and cover volume, screen shake, hit-stop, text size, a colour-blind safe palette, touch button size and key rebinding.

> The shared brief requires saving a run in progress at each node; this supersedes the "save and quit mid-run: out of scope (guessed)" line in `design/game-brief.md`.

## Player Fantasy

The player never thinks about saving. They close the game mid-night, come back a day later, and the Newcomer is standing on the same spot of the map with the same gold, the same merchant stock and the same bad luck. Nothing they earned is ever lost to a crash.

## Detailed Design

### Core Rules

**File set** (all under `user://`, which the web build persists in browser storage):

| File | Purpose |
| --- | --- |
| `save.json` | Current profile |
| `save.prev.json` | The previous good write (rolling backup) |
| `save.tmp.json` | In-flight write; never read except during recovery |
| `save.v{N}.bak.json` | Copy taken before migrating from schema N |
| `save.corrupt.{unix_time}.json` | Quarantined unreadable file (the newest 3 are kept) |

**Schema (version 1).** Every value is an integer, boolean, string, array, object or null; there are no floats (volumes and percentages are whole numbers), which keeps the checksum deterministic.

```json
{
  "format": "last_orders_save",
  "schema_version": 1,
  "game_version": "0.1.0",
  "saved_at": "2026-12-05T21:14:03Z",
  "write_counter": 412,
  "checksum": "sha256:<64 hex characters>",
  "data": {
    "meta": {
      "embers": 233, "embers_lifetime": 1288,
      "forge": {"belt_pouch": 1, "mail_shirt": 2, "spare_scroll_case": 1},
      "weapons_forged": ["warhammer"],
      "backgrounds_unlocked": ["brawler", "cutpurse", "hedge_scholar", "silver_tongue"],
      "tales_unlocked": ["missing_brewer", "rat_courts_wager", "a_debt_called_in"],
      "renovations": ["rehung_sign"],
      "stats": {"runs_won": 1, "best_act": 3, "crits_total": 140, "fumbles_total": 88,
                "spells_cast": 37, "luck_spent": 9, "deaths_total": 11},
      "fortune": {"bad_streak": 0},
      "tavern": {"pip_offer_id": "flagon_ale", "pip_bought": false},
      "modified_outside_game": false
    },
    "flags": {"runs_started": 12, "hands_won": 1, "deaths_by_enemy.cellar_grunt": 4,
              "bosses_beaten.cellar_warden": 2, "tale_completed.missing_brewer": true,
              "brenna_brother_found": false, "ysolde_truth": false},
    "settings": {"volume_master": 80, "volume_music": 70, "volume_sfx": 80, "volume_ambience": 70,
                 "screen_shake_pct": 100, "hit_stop": "full", "text_scale_pct": 100,
                 "colourblind_palette": false, "touch_button_scale_pct": 100,
                 "touch_button_opacity_pct": 60, "display_mode": "windowed",
                 "pause_on_focus_loss": true,
                 "bindings": {"keyboard": {"jump": ["Space", "W"]}, "gamepad": {"jump": ["button_0"]}}},
    "run": null
  }
}
```

`flags` is a flat map of dotted string keys to boolean, integer or string, exactly the vocabulary `dialogue-and-story.md` defines; the save service does not interpret it. `runs_started` lives only in `flags` (one source of truth).

**Run snapshot** (`data.run`, null between runs):

| Field | Content |
| --- | --- |
| `run_id`, `seed` | `flags.runs_started` at start; 64-bit run seed, stored as a decimal string |
| `rng` | Saved state of each RNG stream (map, loot, combat, events), as defined by `d20-resolution.md` |
| `phase` | `on_map` or `node_entered` |
| `act`, `row`, `node_id` | Position on the map |
| `map` | Map seed plus `visited` node ids (the layout is regenerated from the seed, `run-map.md`) |
| `tale_id`, `fortune` | Tale drawn; Fortune Roll value and result id |
| `background_id` | Chosen background |
| `player` | level, xp, hp, max_hp, mana, stat modifiers, luck, perk ids (`progression.md`) |
| `gold`, `weapon` {id, tier}, `spell_id` | Run build |
| `relics` | Array of {id, state}; state holds counters such as Rattling Cup crits or Heart of the Hearth `inert` |
| `consumables` | Fixed-length array of ids or null, one per belt slot |
| `pity` | Rare weight bonus, last attack was a fumble, Fortune pity inputs |
| `node_state` | Generated contents of the current node: Merchant stock, prices, haggle and reroll state; Treasure contents and lock; event id with its pre-rolled d20 results; Hearth choice |
| `embers_pending`, `run_stats` | Embers accrued so far; Fights, Elites, bosses cleared |

**When the game writes.**

| Trigger | What changes |
| --- | --- |
| Cellar door (run start) | `flags.runs_started` +1, new run snapshot (`on_map`) |
| Node entered | Snapshot with `phase: node_entered` and generated `node_state` |
| Any choice inside a Merchant, Treasure, Hearth or Event node | Snapshot (purchase, haggle, reroll, chest, Hearth option, event choice) |
| Node completed | Snapshot with `phase: on_map` |
| Run end (death, victory or abandon) | One write: Embers banked, flags and stats updated, `run` set to null |
| Tavern changes | Forge or renovation purchase, Pip purchase, background choice, end of each conversation that set a flag |
| Settings | On leaving the settings screen, and on confirming each rebind |

Combat rooms are never saved mid-room. Banking Embers and clearing the run happen in the same write, so the result is all or nothing.

**Resume.** If `run` is not null, the title screen offers "Continue the night". `on_map` resumes on the map. `node_entered` re-enters the node: a combat room restarts from its first wave with the player state saved at entry; non-combat nodes resume exactly (same stock, same pre-rolled dice, same haggle state). Pre-rolled event dice mean quitting cannot reroll an outcome.

**Atomic write.** (1) Serialise `data` canonically (sorted keys, no whitespace) and hash it with SHA-256. (2) Write the envelope to `save.tmp.json` and flush. (3) Read it back and parse it; on failure, retry once, then keep the old file and show "Could not save". (4) Copy `save.json` to `save.prev.json`. (5) Rename `save.tmp.json` to `save.json`. `write_counter` increases by 1 per write.

**Load and recovery.** Try `save.json`, then `save.prev.json`, then the newest `save.v{N}.bak.json`. A candidate is accepted if it parses, has `format` = `last_orders_save` and passes schema validation (required keys, types, ranges). A checksum mismatch on an otherwise valid file is accepted with `meta.modified_outside_game = true` and a log line (single player: hand edits are allowed; the checksum exists to detect damage). If no candidate is accepted, the unreadable file is moved to `save.corrupt.{unix_time}.json`, a fresh profile starts and the player sees "Your save could not be read; a copy was kept."

**Validation fixes** (applied silently, logged): out-of-range numbers are clamped (Embers 0 to 99,999; volumes 0 to 100); unknown setting keys are dropped and missing ones take defaults; unknown forge ids are removed and their Ember cost refunded; unknown relic, weapon, spell or consumable ids in a run are replaced with `25 x M_act` gold each; unknown unlock ids are dropped.

### Versioning and Migration

`schema_version` is an integer starting at 1; `game_version` is informational. Each schema change ships a migration `vN to vN+1`, a pure function from dictionary to dictionary, with a fixture save of version N in `tests/unit/save/fixtures/`. On load, migrations run in order from the file's version to the current one, after copying the file to `save.v{N}.bak.json`. A file newer than the game knows is never opened for writing: the game shows "This save is from a newer version" and runs without saving until the player updates or chooses to start a separate profile. If a run snapshot cannot be migrated (content changed too much), the run is closed as an abandon: `embers_pending` is banked with the 5 Ember tip and the player is told why.

### Settings

| Setting | Type | Range (step) | Default | Effect |
| --- | --- | --- | --- | --- |
| Master volume | Slider | 0 to 100 (5) | 80 | Scales all buses |
| Music volume | Slider | 0 to 100 (5) | 70 | Music bus |
| Effects volume | Slider | 0 to 100 (5) | 80 | Hits, dice, UI |
| Ambience volume | Slider | 0 to 100 (5) | 70 | Tavern and level beds |
| Screen shake | Slider | 0 to 100% (25) | 100 | Multiplies every shake amplitude; 0 disables shake and camera kick |
| Hit-stop | Choice | Full / Reduced / Off | Full | Multiplies hit-stop durations by 1.0 / 0.5 / 0; damage and timing windows are unchanged |
| Text size | Choice | 100 / 125 / 150% | 100 | UI and dialogue text; world labels such as "NAT 20!" also scale |
| Colour-blind safe palette | Toggle | Off / On | Off | Swaps telegraph, crit, fumble and rarity colours for a safe set from the art bible and adds shape cues (crit star, fumble crack, rarity pips) |
| Touch button size | Slider | 75 to 150% (25) | 100 | On-screen buttons; 100% = 40 x 40 viewport px; shown on touch devices only |
| Touch button opacity | Slider | 30 to 100% (10) | 60 | Visibility of touch buttons |
| Key rebinding | Per action | Keyboard: 2 keys; gamepad: 1 button | `input-and-controls.md` | Rebind any action |
| Display mode | Choice | Windowed / Fullscreen | Windowed | PC only |
| Pause on focus loss | Toggle | On / Off | On | Pauses combat when the window or tab loses focus |

**Rebinding rules.** Actions and defaults come from `input-and-controls.md` (move left, right, down, jump, dash, attack, heavy, cast, interact, use consumable, map, pause). Binding a key already used by another action in the same context swaps the two and shows a notice. Essential actions (move, jump, attack, pause, interact) must keep at least one binding per device; the last binding cannot be cleared. Escape on keyboard and Start on gamepad always open pause regardless of bindings. "Reset to defaults" exists per device.

### States and Transitions

Profile: `absent` to `loaded` (or `recovered` from backup, or `fresh` after quarantine) to `read_only` when the file is from a newer version. Run snapshot: `null` to `on_map` to `node_entered` to `on_map`, and back to `null` at run end.

### Interactions with Other Systems

All persistent state flows through this service: `meta-progression.md` (Embers, forge, unlocks, stats), `dialogue-and-story.md` (flags), `run-map.md`, `run-economy.md`, `weapons-and-relics.md` and `progression.md` (run snapshot), `d20-resolution.md` (RNG state), `tavern-hub.md` (Pip offer, renovations, Fortune streak), `input-and-controls.md` (bindings), `hud-and-menus.md` (settings screen, Continue prompt).

## Formulas

**Checksum**: `checksum = "sha256:" + hex(SHA256(canonical_json(data)))`, where `canonical_json` sorts keys and omits whitespace. Godot's JSON parser returns every number as a float, so the loader converts whole-number floats back to integers before re-serialising; this must be verified on 4.7 by the save unit tests.

**Hit-stop applied**: `t_stop = t_base x k`, k = 1.0, 0.5, 0. Example: a light hit's 0.045 s stop becomes 0.0225 s on Reduced.

**Shake applied**: `A = A_base x shake_pct / 100`. Example: a crit's 5.5 px shake at 50% is 2.75 px.

**Touch button edge**: `size_px = 40 x scale_pct / 100`, from 30 px (75%) to 60 px (150%) in the 640 x 360 viewport.

**Worst-case lost progress**: one combat room (about 60 to 120 s), because every other node choice is saved immediately.

**Save size budget**: under 64 KB; a full schema 1 profile with a run is about 6 to 10 KB.

## Edge Cases

- **Power loss during step 2 or 3**: `save.json` is untouched; the stray `save.tmp.json` is deleted on next load.
- **Power loss between steps 4 and 5**: `save.json` may be missing; the loader falls back to `save.prev.json`, which is the last good state.
- **Browser private mode or storage refused**: the first write fails; a banner says "Progress can't be saved in this browser mode" and the game continues without saving.
- **Two windows or tabs open**: before writing, the service rereads `write_counter`; if the file's counter is higher than the one loaded, it refuses to write and asks the player to reload.
- **Browser storage cleared by the user**: treated as a fresh profile; nothing can be recovered.
- **Clock set backwards**: `saved_at` is informational only and never used for ordering; `write_counter` orders writes.
- **Quit during a combat room**: resume restarts that room from its first wave at the entry state; levels gained in the room are not kept.
- **Quit during a level-up perk choice**: same as above; the perk offer is not saved.
- **Rebinding conflict with a menu key**: menu navigation keys (arrows, Enter, Escape) are fixed in menus so the player can always back out.
- **Settings corrupt but meta fine**: invalid settings values reset to defaults individually; meta is untouched.
- **Content removed between versions**: handled by the validation fixes above (refund or gold replacement).

## Dependencies

- Depends on: `game-data.md` (id lists used for validation), `input-and-controls.md` (action list, default bindings), `d20-resolution.md` (RNG stream state format).
- Depended on by: `meta-progression.md`, `dialogue-and-story.md`, `run-map.md`, `run-economy.md`, `weapons-and-relics.md`, `progression.md`, `tavern-hub.md`, `combat.md` (hit-stop and shake multipliers), `hud-and-menus.md`, `design/accessibility-requirements.md` (settings coverage).

## Tuning Knobs

| Knob | Default | Safe range | Affects | Data file |
| --- | --- | --- | --- | --- |
| Settings defaults | table above | within each range | First-launch experience | data/balance.json (settings_defaults) |
| Corrupt files kept | 3 | 1 to 10 | Disk use versus forensics | data/balance.json |
| Write retry count | 1 | 0 to 3 | Robustness on slow storage | data/balance.json |
| Hit-stop Reduced factor | 0.5 | 0.25 to 0.75 | Comfort versus impact | data/balance.json |
| Touch base size | 40 px | 32 to 56 px | Thumb reach on small screens | data/balance.json |
| Ember clamp | 99,999 | at least 10x core total | Overflow guard | data/balance.json |

## Acceptance Criteria

1. A fresh launch with no file creates `save.json` with `schema_version` 1 and every setting at its default.
2. Killing the process at each of the 5 write steps (fault-injection test) always leaves a loadable profile equal to either the old or the new state.
3. Truncating `save.json` to half its length loads `save.prev.json` without a crash and without losing more than the last write.
4. Garbage in all candidate files results in a quarantined copy, a fresh profile and the visible message.
5. A version 1 fixture passes through every migration and loads in the current build in an automated test.
6. A file with a higher `schema_version` than the build is never overwritten.
7. Quitting inside a Merchant and reloading shows identical stock, prices, gold and haggle state.
8. Quitting during an event and reloading produces the same d20 results for that event's checks.
9. Ending a run writes banked Embers and `run: null` in a single write (verified by inspecting the file after a fault injected straight after it).
10. Screen shake 0 produces no camera offset on a crit; hit-stop Off produces no frozen frames, and damage numbers are identical to Full.
11. Colour-blind palette On changes telegraph and rarity colours and shows shape cues on every crit, fumble and rarity badge.
12. Rebinding jump to the attack key swaps the two; clearing the last binding of an essential action is refused.
13. Touch button size 150% renders main buttons at 60 x 60 viewport px.
14. A complete profile with an active run is under 64 KB.

## Open Questions

- Multiple profiles (slots)? The shared brief says one profile; revisit if playtesters share devices.
- Cloud sync for browser players is out of scope; confirm with Christian.
