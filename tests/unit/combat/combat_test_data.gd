class_name CombatTestData
extends RefCounted
## Factory fixtures for player, combat and dice unit tests: the GDD tuning
## values (combat.md, player-controller.md, d20-resolution.md) as in-memory
## balance sections and weapon rows. No file I/O.


static func combat_balance() -> Dictionary:
	return {
		"stat_scale_per_point": 0.10, "heavy_might_bonus": 0.05, "bonus_cap_pct": 1.0, "bonus_floor_pct": -0.25,
		"damage_min": 1, "damage_max": 999, "dr_cap": 0.5, "save_success_mult": 0.5, "crit_stop_mult": 2.5,
		"crit_shake_add": 4.0, "stop_cap": 0.30, "shake_cap": 8.0, "shake_half_life": 0.06, "shake_duration_s": 0.36,
		"stagger_base": 0.22, "stagger_per_knock": 2800, "tier_damage_step": 0.15, "tier_max": 3,
		"poise_heavy_mult": 1.5, "poise_crit_mult": 2.0, "mana_base": 100, "mana_per_wits": 10,
		"mana_per_deep_reserves": 20, "mana_regen": 5, "spell_power_per_wits": 0.10, "spell_cost_step": 0.2,
		"spell_cost_floor": 0.5, "hurt_stop_s": 0.09, "hurt_shake": 5.0,
	}


static func d20_balance() -> Dictionary:
	return {
		"crit_natural": 20, "fumble_natural": 1, "crit_floor": 17, "finesse_crit_threshold": 3, "finesse_crit_bonus": 1,
		"crit_damage_mult": 2.0, "crit_knock_mult": 1.5, "fumble_damage_mult": 0.5, "fumble_knock_mult": 0.0,
		"stat_min": -1, "stat_max": 5, "situational_cap": 5, "fortune_pity_streak": 2, "fortune_pity_bonus": 5,
		"fortune_bad_max_row": 7, "fortune_max_row": 19, "save_dc_per_act": 2, "save_dc_max": 20,
	}


static func player_balance() -> Dictionary:
	return {
		"run_speed": 300, "ground_accel": 2800, "ground_friction": 3200, "air_accel": 2000, "air_friction": 1000,
		"gravity": 1900, "fall_gravity_mult": 1.35, "max_fall": 840, "jump_velocity": -660, "double_jump_velocity": -580,
		"air_jumps": 1, "jump_cut": 0.45, "coyote_time": 0.10, "jump_buffer": 0.12, "drop_through_time": 0.22,
		"roll_speed": 540, "roll_time": 0.28, "air_dash_speed": 760, "air_dash_time": 0.14, "dash_cooldown": 0.35,
		"dash_min_vulnerable_s": 0.07, "air_dash_iframes": 0.10, "air_dash_iframes_per_finesse": 0.01,
		"hurt_invuln": 0.8, "hurt_stun": 0.25, "hurt_knock": [360, -320], "hurt_stun_friction": 1000, "death_delay": 1.5,
	}


static func input_balance() -> Dictionary:
	return {"buffer_s": {"jump": 0.12, "heavy": 0.15, "dash": 0.15, "cast": 0.15}}


static func settings_balance() -> Dictionary:
	return {"hit_stop_reduced_factor": 0.5}


static func spells() -> Array:
	return [
		{"id": "firebolt", "name": "Firebolt", "mana_cost": 25, "cooldown_s": 0, "power": 22,
			"effects": [{"type": "spell_projectile", "cast_s": 0.2, "speed": 600, "radius": 16, "life_s": 1.5, "knock": [300, -120], "element": "fire"}]},
		{"id": "ward", "name": "Ward", "mana_cost": 35, "cooldown_s": 0, "power": 20,
			"effects": [{"type": "spell_ward", "cast_s": 0.15, "duration_s": 5.0}]},
	]


## A GameDb with the combat, d20, player, input and settings sections, the
## spells above and [param weapons] (rows from [method shortsword] etc.).
static func db(weapons: Array = []) -> GameDb:
	var registry := EffectRegistry.new()
	CombatEffects.register(registry)
	var files: Dictionary = {
		"balance/combat.json": DataFactory.balance_file("combat", combat_balance()),
		"balance/d20.json": DataFactory.balance_file("d20", d20_balance()),
		"balance/player.json": DataFactory.balance_file("player", player_balance()),
		"balance/input.json": DataFactory.balance_file("input", input_balance()),
		"balance/settings.json": DataFactory.balance_file("settings", settings_balance()),
		"spells.json": DataFactory.envelope("spells", spells()),
	}
	if not weapons.is_empty():
		files["weapons.json"] = DataFactory.envelope("weapons", weapons)
	return DataFactory.db(files, registry)


static func move(s: float, a: float, r: float, dmg: int, knock: Array, size: Array, offset: Array, stop: float, shake: float, lunge: float) -> Dictionary:
	return {"startup_s": s, "active_s": a, "recovery_s": r, "damage": dmg, "knock": knock, "size": size,
		"offset": offset, "hit_stop_s": stop, "shake": shake, "lunge": lunge}


## combat.md R6 Shortsword row.
static func shortsword() -> Dictionary:
	var l: Dictionary = move(0.05, 0.08, 0.16, 10, [220, -120], [64, 44], [32, -28], 0.045, 1.5, 120)
	return DataFactory.make_weapon({"id": "shortsword", "name": "Shortsword", "starting": true,
		"combo": ["light_1", "light_2", "light_3"],
		"attacks": {"light_1": l, "light_2": l.duplicate(),
			"light_3": move(0.08, 0.10, 0.26, 20, [480, -300], [72, 52], [36, -30], 0.08, 3.0, 220),
			"heavy": move(0.26, 0.12, 0.34, 35, [640, -380], [88, 60], [40, -32], 0.11, 5.0, 300)},
		"scaling": {"might": 0.5, "finesse": 0.5, "wits": 0.0}})


## combat.md R6 Twin Daggers row.
static func twin_daggers() -> Dictionary:
	var l: Dictionary = move(0.04, 0.06, 0.12, 6, [120, -60], [52, 40], [26, -28], 0.03, 1.0, 100)
	return DataFactory.make_weapon({"id": "twin_daggers", "name": "Twin Daggers", "starting": false,
		"combo": ["light_1", "light_2", "light_3", "light_4", "light_5"],
		"attacks": {"light_1": l, "light_2": l.duplicate(), "light_3": l.duplicate(), "light_4": l.duplicate(),
			"light_5": move(0.06, 0.08, 0.24, 16, [400, -260], [60, 48], [30, -28], 0.07, 2.5, 200),
			"heavy": move(0.18, 0.10, 0.28, 26, [520, -240], [68, 44], [34, -26], 0.09, 3.5, 360)},
		"scaling": {"might": 0.0, "finesse": 1.0, "wits": 0.0}, "crit_range_bonus": 1})


## combat.md R6 Spear row with its pogo move.
static func spear() -> Dictionary:
	var l: Dictionary = move(0.07, 0.08, 0.18, 11, [260, -80], [96, 28], [52, -28], 0.045, 1.5, 80)
	return DataFactory.make_weapon({"id": "spear", "name": "Spear", "starting": false,
		"combo": ["light_1", "light_2", "light_3"],
		"attacks": {"light_1": l, "light_2": l.duplicate(),
			"light_3": move(0.10, 0.10, 0.30, 20, [520, -200], [108, 32], [58, -28], 0.08, 3.0, 180),
			"heavy": move(0.30, 0.14, 0.36, 34, [680, -240], [128, 32], [68, -28], 0.11, 5.0, 260),
			"pogo": move(0.04, 0.15, 0.10, 12, [0, 240], [40, 32], [0, 16], 0.045, 1.5, 0)},
		"scaling": {"might": 0.4, "finesse": 0.6, "wits": 0.0}})


static func params() -> PlayerParams:
	var p := PlayerParams.new()
	p.load_dict(player_balance(), input_balance())
	return p
