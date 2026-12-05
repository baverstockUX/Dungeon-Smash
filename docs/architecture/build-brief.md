# Last Orders: shared build brief (every programmer reads this first)

Last Orders is a Godot 4.7.2 GDScript 2D side-scrolling roguelite: melee ARPG combat plus platforming, d20 tabletop rolls, a tavern hub between runs (Hades style), a branching map of 3 acts x 7 rows + boss (Slay the Spire style), events with skill checks, Tales that vary each run, a story that reacts across runs, Embers meta progression. Browser first (Web export, Compatibility renderer, no threads) plus desktop, keyboard, gamepad and touch. The owner wants professional, polished results ("AAA") and is away: decide, do not ask.

## Where things are
- Repo: /home/claude/Dungeon-Smash. Six other programmers work in the SAME checkout at the same time, each in their own folders. Never edit, move, revert or delete files you do not own. Never run git commands that change state (no commit, stash, checkout, reset, clean, add): the lead commits everything at the end. Other modules may be half-written while you work: if their scripts fail to parse, that is not your problem, but never depend on anything beyond the contracts below. If a Godot run fails because of another module's file, re-run once; if it persists, note it and carry on.
- Run the Godot import only when you added or renamed a `class_name` file, not on every test run.
- Build ONLY from: docs/architecture/foundation-api.md (exact API of what exists), docs/architecture/architecture.md (read only the sections you need: Grep '^#' then Read ranges), docs/architecture/control-manifest.md (coding rules), your GDDs in design/gdd/ (read by section), design/art/art-bible.md section 4.1 palette.
- Godot 4.7 is newer than your training. Check docs/engine-reference/godot/ before any API you are unsure of.
- Godot binary (approved): G=/tmp/godot-bin/Godot_v4.7.2-stable_linux.x86_64
  - Import (run first in a fresh worktree, and after adding class_name files): `$G --headless --path . --import`
  - Your tests: `$G --headless -s -d --path . res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests/unit/<system> --ignoreHeadlessMode` (exit 0 = pass). Run the whole `res://tests` once at the end.
  - Screenshots: `xvfb-run -a -s "-screen 0 1280x720x24" $G --path . --rendering-driver opengl3 -- --route=<scene_id>` with your own screenshot code path (e.g. a `--shot=path.png --seconds=N` user arg you handle in your scene in debug builds), or a tiny test scene. Save evidence PNGs to production/qa/evidence/<module>/.
- Test file naming: `<subject>_test.gd` under tests/unit/<system>/ or tests/integration/<system>/. Use tests/helpers/data_factory.gd for fixtures.

## Ownership (never edit files outside your module; if you truly need a change elsewhere, list it in your report)
| Module | Folders and files you own |
|---|---|
| P1 Player, combat, dice | src/gameplay/player/, src/gameplay/combat/, src/gameplay/dice/, data/weapons.json, data/spells.json, data/balance/{player,combat,d20,luck}.json, tests/*/player, combat, dice |
| P2 Enemies and bosses | src/gameplay/enemies/ (incl. bosses/, brains/, enemy projectiles), data/enemies.json, data/balance/enemies.json, tests/*/enemies |
| P3 Rooms and combat room | src/gameplay/rooms/, data/rooms.json, tests/*/rooms |
| P4a Run flow, map, progression, relics, results | src/run/flow/, src/run/map/, src/run/progression/, src/run/build/, src/run/results/, src/run/run_state_autoload.gd, data/acts.json, data/perks.json, data/relics.json, data/balance/progression.json, tests/*/run (except events, economy) |
| P4b Events and economy | src/run/events/, src/run/economy/, data/events.json, data/consumables.json, data/balance/economy.json, tests/*/events, economy |
| P5 Narrative, tavern, meta | src/narrative/, src/meta/, data/flags.json, data/dialogue/, data/tales.json, data/fortune.json, data/forge.json, data/backgrounds.json, data/balance/meta.json, tests/*/narrative, tavern, meta |
| P6 UI | src/ui/ (title, hud, roll_panel, menus, common, accessibility), assets/ui/, data/balance/ui.json, tests/*/ui |
Everyone may add exactly one line to `Composition.register_effects` in src/app/composition.gd that calls `<YourModule>Effects.register(registry)` (a static function in your own folder) for effect types your data uses. Nothing else in src/app/ or src/core/.

## Contracts (already in the repo; use them, extend by adding, never rename)
- `HitInfo`, `Hitbox` (Area2D, `activate(hit, duration_s)`, signal `landed`), `Hurtbox` (Area2D, `team`, `invulnerable`, signal `hurt(info)`), `Health` (RefCounted: `apply`, `heal`, `set_max`, signals `changed`, `died`) in src/gameplay/combat/.
- `RollResult` and `D20` (`roll_attack(mods)`, `roll_check(stat, value, dc, situational, advantage)`, `roll_save(...)`, `roll_fortune(pity_bonus, fortune_bonus)`, static `chance(mod, dc, adv)`) in src/gameplay/dice/.
- `RunState.flow` is a `RunFlow` (src/run/flow/run_flow.gd): `start_run(options)`, `choose_node(id)`, `complete_node(result)`, `on_enemy_killed(enemy_id, xp, gold)`, `player_died()`, `abandon()`, `combat_mods() -> Dictionary`, `notify(event, ctx) -> Dictionary`, `stat(name) -> int`, signal `run_changed`. Scenes call these; only P4a implements them.
- Scene ids and paths are fixed by architecture section 6.1 (SceneCatalogue). Scene changes only through `SceneRouter.go(id)`; state only through RunState and Profile.
- Player: `res://src/gameplay/player/player.tscn`, root `PlayerBody extends CharacterBody2D` with `var health: Health`, `var mana: int`, signals `died`, `hp_changed(hp, max_hp)`, `mana_changed(mana, max_mana)`, and `func setup(run: RunData, db: GameDb, streams: RngStreams, mods: Dictionary) -> void`. Origin at the feet.
- Enemies: `EnemyFactory.create(enemy_id: String, act: int, db: GameDb, streams: RngStreams) -> EnemyBody`; `EnemyBody extends CharacterBody2D` with `var enemy_id`, `var health: Health`, `var xp_value: int`, `var gold_value: int`, `var is_boss: bool`, `func set_target(target: Node2D)`, signal `killed(body: EnemyBody)`; bosses also signal `phase_changed(phase: int)` and expose `display_name`. Origin at the feet.
- HUD: `res://src/ui/hud/hud.tscn`, root `Hud extends CanvasLayer`, `func bind_player(player: PlayerBody)`, `func show_boss(boss: EnemyBody)`, `func hide_boss()`. Reads RunState.data for gold, level, xp, luck, relics; listens to `Bus.roll_presented` for crit or fumble popups.
- Roll panel: `res://src/ui/roll_panel/roll_panel.tscn`, root `RollPanel extends CanvasLayer`, `func present(result: RollResult, luck_available: int, reroll: Callable = Callable()) -> void` (calls `reroll` returning a new RollResult when the player spends Luck), signal `closed(final: RollResult)`.
- Art: `SpriteLibrary.make_sprite(entity_id)` (src/core/art/sprite_library.gd) returns an AnimatedSprite2D from res://assets/art/sprites/<id>/ or null. Always fall back to a clean procedural placeholder (Polygon2D shapes in palette colours, readable silhouette) when it returns null. Animation names: idle, run, jump, fall, roll, attack_1, attack_2, attack_3, heavy, cast, hurt, death (enemies: idle, move, windup, attack, hurt, death). Backgrounds: res://assets/art/backgrounds/<area>/{far,mid,near}.png; tiles: res://assets/art/tiles/<biome>/tiles.png (16x16 cells: row 0 = 8 top-surface variants, row 1 = 8 interior fill variants, row 2 = one-way platform left, middle, right, then spikes, then 4 decorations); portraits: res://assets/art/portraits/<character_id>.png (96x96). Art may arrive later: code must work without it.

## Quality bar
- Static typing everywhere, doc comments on public API, gameplay numbers from data/ (never hard-coded), systems as RefCounted classes with injected dependencies, nodes as thin views. Unit tests for every formula and state machine you write.
- Feel matters: hit-stop, screen shake, tweens, easing, readable telegraphs, juicy feedback, palette colours from the art bible. Placeholders must look deliberate, not debug boxes.
- British English in comments, docs and UI text. Never use em dashes or double dashes in any prose or UI text.
- Data must validate: boot the game headless once (`$G --headless --path . -- --route=title --quit-after-seconds` or however foundation-api.md describes quitting) and confirm zero data errors in the output.

## Final message (under 200 words)
What you built (files), test count and result, screenshots taken, anything another module must do to integrate with you, and known gaps.
