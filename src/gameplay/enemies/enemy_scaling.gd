class_name EnemyScaling
extends RefCounted
## Pure formulas from design/gdd/enemies.md (F1, F3, F4, F5, F6, F7) and
## combat.md (F5, F6). Every function takes its tuning numbers as arguments so
## it can be unit tested without data; callers pass values from [EnemyTuning].


## F1 HP multiplier for [param act]: 1 + step x (act - 1).
static func hp_mult(act: int, step: float) -> float:
	return 1.0 + step * float(act - 1)


## F1 damage multiplier for [param act]: 1 + step x (act - 1).
static func dmg_mult(act: int, step: float) -> float:
	return 1.0 + step * float(act - 1)


## F1: rescales [param value] authored at [param home_act] to [param act]
## using the multiplier step [param step]. Rounds half away from zero.
static func scale_stat(value: float, home_act: int, act: int, step: float) -> int:
	if act == home_act:
		return roundi(value)
	return roundi(value * hp_mult(act, step) / hp_mult(home_act, step))


## Ambush scaling (tales.md knobs, e.g. collector_scale_act1 = 0.5): the stat
## is the home-act value times [param factor], no F1 applied.
static func scale_by_factor(value: float, factor: float) -> int:
	return roundi(value * factor)


## F3 kill XP: round(base_xp x act_mult). [param act_mults] holds one entry per act.
static func kill_xp(base_xp: int, act: int, act_mults: Array) -> int:
	if act_mults.is_empty():
		return base_xp
	var i: int = clampi(act - 1, 0, act_mults.size() - 1)
	return roundi(float(base_xp) * float(act_mults[i]))


## Enemy gold (run-economy.md): round(g x M_act), M_act = 1 + step x (act - 1).
static func kill_gold(gold_tier: int, act: int, step: float) -> int:
	return roundi(float(gold_tier) * (1.0 + step * float(act - 1)))


## F5 attack tokens: base + floor((act - 1) / 2).
static func tokens(act: int, base: int) -> int:
	return base + (act - 1) / 2


## d20 F5 saving throw DC: min(cap, D + step x (act - 1)).
static func save_dc(base_d: int, act: int, step: int, cap: int) -> int:
	return mini(cap, base_d + step * (act - 1))


## F7 chance to pass a save: clamp((21 - DC + mod) / 20, 0.05, 0.95).
static func save_chance(dc: int, modifier: int) -> float:
	return clampf(float(21 - dc + modifier) / 20.0, 0.05, 0.95)


## d20 R6: damage after a save. [code]half[/code] halves rounding down,
## minimum 1 (or the authored success damage when given); [code]negate[/code] gives 0.
static func save_damage(full: int, success: bool, on_save: StringName, authored_success: int = -1) -> int:
	if not success:
		return full
	match on_save:
		&"negate":
			return 0
		&"half":
			if authored_success >= 0:
				return mini(full, authored_success)
			return maxi(1, full / 2)
	return full


## F4 cap: a failed save never deals more than cap x HP_exp.
static func cap_save_damage(damage: int, hp_exp: int, cap: float) -> int:
	return mini(damage, floori(float(hp_exp) * cap))


## Tell floor (Core Rule 2): normal, elite or boss standard, and save attacks.
static func tell_floor(tier: StringName, is_save: bool, f_normal: float, f_elite: float, f_save: float) -> float:
	if is_save:
		return f_save
	return f_normal if tier == &"normal" else f_elite


## The tell actually played: authored x mult, never below the floor.
static func tell_time(authored: float, mult: float, floor_s: float) -> float:
	return maxf(floor_s, authored * mult)


## combat.md F5 stagger time: base + |K| / divisor.
static func stagger_time(knockback: Vector2, base_s: float, divisor: float) -> float:
	return base_s + knockback.length() / divisor


## combat.md F6 poise points for one hit.
static func poise_points(base: float, heavy: bool, crit: bool, fumble: bool) -> float:
	if fumble:
		return 0.0
	return base * (1.5 if heavy else 1.0) * (2.0 if crit else 1.0)


## Damage an enemy takes from a hit: max(1, round(D x T x extra)); 0 stays 0.
static func damage_taken(raw: int, taken_mult: float, extra_mult: float = 1.0) -> int:
	if raw <= 0:
		return 0
	return maxi(1, roundi(float(raw) * taken_mult * extra_mult))


## Roulette Floor (enemies.md Champion): red segments = 2 + floor(roll / 5),
## plus [param extra], never leaving fewer than [param min_safe] safe.
static func roulette_red(roll: int, segments: int, min_safe: int, extra: int = 0) -> int:
	var red: int = 2 + roll / 5 + extra
	return clampi(red, 0, segments - min_safe)


## Dice Imp burst damage: base + per_face x face.
static func die_damage(base: int, per_face: int, face: int) -> int:
	return base + per_face * face


## Dice Imp burst radius: base + per_face x face.
static func die_radius(base: float, per_face: float, face: int) -> float:
	return base + per_face * float(face)
