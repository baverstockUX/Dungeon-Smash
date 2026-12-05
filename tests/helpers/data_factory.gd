class_name DataFactory
extends RefCounted
## Builds valid game data in memory for unit tests (game-data.md rule 7), so
## tests do no file I/O. Every make_* returns a valid entry with defaults
## overridden by [param overrides]; envelope helpers wrap entries in the file
## envelope; [method db] builds a GameDb from file dictionaries.
##
## Usage:
## [codeblock]
## var grunt: Dictionary = DataFactory.make_enemy({"id": "cellar_grunt", "hp": 30})
## var db: GameDb = DataFactory.db({
##     "enemies.json": DataFactory.envelope("enemies", [grunt]),
##     "balance/combat.json": DataFactory.balance_file("combat", {"min_telegraph_s": 0.3}),
## })
## [/codeblock]

## The envelope version every factory file uses.
const SCHEMA_VERSION: int = 1


## {"schema_version": 1, "<list_key>": entries}.
static func envelope(list_key: String, entries: Array) -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, list_key: entries}


## {"schema_version": 1, "<section>": values} for data/balance/<section>.json.
static func balance_file(section: String, values: Dictionary) -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, section: values}


## A GameDb loaded from [param files] with res:// existence checks off and
## no effect registry unless [param effects] is given.
static func db(files: Dictionary, effects: EffectRegistry = null) -> GameDb:
	var d := GameDb.new(SchemaTable.new(), effects)
	d.check_paths = false
	d.load_from_dicts(files)
	return d


## A DataValidator with the real schemas and res:// existence checks off.
static func validator(effects: EffectRegistry = null) -> DataValidator:
	var v := DataValidator.new(SchemaTable.new(), effects)
	v.check_paths = false
	return v


static func _merge(base: Dictionary, overrides: Dictionary) -> Dictionary:
	base.merge(overrides, true)
	return base


## A valid enemies.json entry.
static func make_enemy(overrides: Dictionary = {}) -> Dictionary:
	return _merge({
		"id": "cellar_grunt", "name": "Cellar Grunt", "act": 1, "tier": "normal",
		"hp": 30, "contact_damage": 4, "move_speed": 60, "xp": 5, "gold": [1, 3], "embers": 1,
		"ai": "walker", "sprite": "res://assets/enemies/cellar_grunt.png",
		"attacks": [{"id": "swipe", "damage": 6, "telegraph_s": 0.4, "cooldown_s": 1.5, "save": null}],
	}, overrides)


## A valid rooms.json entry (spawns reference cellar_grunt).
static func make_room(overrides: Dictionary = {}) -> Dictionary:
	return _merge({
		"id": "cellar_03", "act": 1, "kind": "fight", "weight": 10, "tags": ["cellar"],
		"grid": ["#P....1.D#"],
		"waves": [{"delay_s": 0.5, "spawns": [{"enemy_id": "cellar_grunt", "count": 2, "spawn_point": "1"}]}],
	}, overrides)


## A valid relics.json entry.
static func make_relic(overrides: Dictionary = {}) -> Dictionary:
	return _merge({
		"id": "lucky_coin", "name": "Lucky Coin", "rarity": "common", "description": "A coin.",
		"effects": [], "tags": [], "pool_weight": 10,
	}, overrides)


## A valid perks.json entry.
static func make_perk(overrides: Dictionary = {}) -> Dictionary:
	return _merge({
		"id": "thick_skin", "name": "Thick Skin", "description": "More hp.", "weight": 10,
		"max_stacks": 3, "min_level": 1, "requires": [], "effects": [],
	}, overrides)


## A valid flags.json entry.
static func make_flag(overrides: Dictionary = {}) -> Dictionary:
	return _merge({"id": "hands_won", "type": "int", "default": 0, "description": "Dice hands won."}, overrides)


## A valid events.json entry with one option.
static func make_event(overrides: Dictionary = {}) -> Dictionary:
	return _merge({
		"id": "dice_game", "title": "Dice Game", "acts": [1], "text": "A game of bones.",
		"art": "res://assets/events/dice_game.png", "weight": 10, "once_per_run": false, "requires": [],
		"options": [{"id": "play", "text": "Play", "success": []}],
	}, overrides)


## A valid weapons.json entry.
static func make_weapon(overrides: Dictionary = {}) -> Dictionary:
	var attack: Dictionary = {"startup_s": 0.05, "active_s": 0.1, "recovery_s": 0.2, "damage": 10,
		"knock": [40, -20], "size": [24, 16], "offset": [16, 0], "hit_stop_s": 0.045, "shake": 2, "lunge": 0}
	return _merge({
		"id": "cudgel", "name": "Cudgel", "starting": true, "combo": ["light_1"],
		"attacks": {"light_1": attack}, "scaling": {"might": 1.0, "finesse": 0.0, "wits": 0.0},
		"crit_range_bonus": 0, "spell_power_mult": 1.0,
	}, overrides)
