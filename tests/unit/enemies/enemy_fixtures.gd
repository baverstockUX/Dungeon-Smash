class_name EnemyFixtures
extends RefCounted
## Fixture builders for enemy unit tests (no file I/O). Entries start from
## [method DataFactory.make_enemy] and add the enemies.md fields.


## A grunt-like entry with one melee attack (enemies.md Cellar Grunt).
static func grunt(overrides: Dictionary = {}) -> Dictionary:
	var e: Dictionary = DataFactory.make_enemy({
		"id": "cellar_grunt", "hp": 40, "move_speed": 124, "xp": 6, "gold": [3, 3], "ai": "cellar_grunt",
		"base_xp": 6, "gold_tier": 3, "poise": 0, "knock_mult": 1.0, "damage_taken_mult": 1.0,
		"body": [28, 44], "params": {"move": "walker", "stop_px": 36, "hop": true},
		"attacks": [{"id": "club_lunge", "kind": "melee", "damage": 15, "telegraph_s": 0.45, "active_s": 0.14,
			"recover_s": 0.7, "cooldown_s": 1.0, "range": [0, 60], "range_dy": 56, "weight": 1, "save": null,
			"params": {"box": [48, 36], "offset": [28, -22], "lunge": 340}}],
	})
	e.merge(overrides, true)
	return e


## The Cellar Archer at its home act (Act 1).
static func archer() -> Dictionary:
	return grunt({"id": "cellar_archer", "ai": "cellar_archer", "hp": 25, "base_xp": 6, "gold_tier": 4,
		"params": {"move": "kiter", "near_px": 240, "far_px": 460},
		"attacks": [{"id": "arrow", "kind": "projectile", "damage": 10, "telegraph_s": 0.75, "active_s": 0.05,
			"recover_s": 1.1, "cooldown_s": 1.5, "range": [0, 640], "range_dy": 280, "weight": 1, "save": null}]})


## An elite with three attacks that are always in range (Barrel Brute shape).
static func elite() -> Dictionary:
	var atk: Callable = func(id: String, w: int) -> Dictionary:
		return {"id": id, "kind": "melee", "damage": 20, "telegraph_s": 0.7, "active_s": 0.1, "recover_s": 0.1,
			"cooldown_s": 0.0, "range": [0, 9999], "range_dy": 9999, "weight": w, "save": null}
	return grunt({"id": "barrel_brute", "ai": "barrel_brute", "tier": "elite", "act": 1, "hp": 530, "poise": 60,
		"params": {"move": "walker", "stop_px": 80, "no_repeat": 2},
		"attacks": [atk.call("slam", 1000), atk.call("roll", 1), atk.call("charge", 1)]})


## A boss with phase thresholds [param phases] and a Lockdown-like special.
static func boss(id: String, hp: int, phases: Array, act: int = 1, params: Dictionary = {}) -> Dictionary:
	var p: Dictionary = {"move": "walker", "stop_px": 120}
	p.merge(params, true)
	return grunt({"id": id, "ai": id, "tier": "boss", "act": act, "hp": hp, "knock_mult": 0.0, "phases": phases,
		"base_xp": 120, "gold_tier": 50, "params": p,
		"attacks": [
			{"id": "sweep", "kind": "melee", "damage": 18, "telegraph_s": 0.6, "active_s": 0.18, "recover_s": 0.7,
				"cooldown_s": 2.0, "range": [0, 150], "range_dy": 120, "weight": 1, "save": null},
			{"id": "lockdown", "kind": "lanes", "damage": 30, "telegraph_s": 1.0, "active_s": 0.35, "recover_s": 1.0,
				"cooldown_s": 12.0, "range": [0, 9999], "range_dy": 9999, "weight": 0,
				"save": {"stat": "wits", "dc": 12, "on_save": "half", "success_damage": 15},
				"params": {"lanes": 5, "lit": 3}}]})


## Default tuning (the GDD defaults).
static func tune() -> EnemyTuning:
	return EnemyTuning.from_dict({})


## A seeded ai-stream generator.
static func rng(seed_value: int = 7) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## A def for [param entry] at [param act].
static func def_of(entry: Dictionary, act: int = 1, options: Dictionary = {}) -> EnemyDef:
	return EnemyDef.from_entry(entry, act, tune(), options)


## Senses with the enemy at [param self_x] on the floor and a live target at [param target_x].
static func senses(self_x: float, target_x: float, target_y: float = 0.0) -> EnemySenses:
	var s := EnemySenses.new()
	s.self_pos = Vector2(self_x, 0.0)
	s.has_target = true
	s.target_alive = true
	s.target_pos = Vector2(target_x, target_y)
	s.on_floor = true
	s.arena = Rect2(-640.0, -720.0, 1280.0, 720.0)
	return s


## Ticks [param brain] for [param seconds] at 60 Hz.
static func run(brain: EnemyBrain, s: EnemySenses, seconds: float) -> void:
	var steps: int = roundi(seconds * 60.0)
	for k: int in steps:
		brain.tick(s, 1.0 / 60.0)
