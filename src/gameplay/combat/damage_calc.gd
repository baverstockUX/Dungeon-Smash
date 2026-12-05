class_name DamageCalc
extends RefCounted
## Combat maths (combat.md F1 to F7, weapons-and-relics.md tiers, d20 crit and
## fumble factors). Pure: every number comes from [code]balance.combat[/code]
## and [code]balance.d20[/code], read on use so hot reload works.
##
## Combat mods keys read here (from [code]RunState.flow.combat_mods()[/code]):
## [code]stat_might[/code], [code]stat_finesse[/code], [code]stat_wits[/code];
## [code]damage_pct[/code] (P, sum of percentage bonuses; [code]damage_mult[/code]
## is also accepted as 1 + P); [code]crit_damage_mult[/code] (Brutal Critical 2.5);
## [code]fumble_damage_mult[/code] (Graceful Recovery 1.0);
## [code]damage_reduction[/code] (DR); [code]spell_power_bonus[/code] (Q from relics);
## [code]mana_max_bonus[/code], [code]deep_reserves[/code], [code]arcane_echo[/code],
## [code]spell_cost_reduction[/code].
##
## Usage:
## [codeblock]
## var calc := DamageCalc.new(db)
## var d: int = calc.outgoing(20, calc.stat_scale(weights, 2, 1, 0, false), 0.08, 0, calc.roll_factor(roll, mods), 1.0)
## [/codeblock]

const STATS: Array[StringName] = [&"might", &"finesse", &"wits"]

var _db: GameDb


func _init(db: GameDb) -> void:
	_db = db


func _c(key: String, fallback: float) -> float:
	return _db.balance_float("combat", key, fallback)


func _d(key: String, fallback: float) -> float:
	return _db.balance_float("d20", key, fallback)


## Stat modifier [param stat_name] from [param mods] ([code]stat_<name>[/code]), clamped to the d20 stat range.
func stat_mod(mods: Dictionary, stat_name: StringName) -> int:
	var v: int = int(mods.get("stat_" + String(stat_name), 0))
	return clampi(v, int(_d("stat_min", -1)), int(_d("stat_max", 5)))


## F1 stat scale S. [param weights] is the weapon's {"might", "finesse", "wits"}.
## [param heavy] adds the Might bonus on heavy attacks.
func stat_scale(weights: Dictionary, might: int, finesse: int, wits: int, heavy: bool) -> float:
	var per: float = _c("stat_scale_per_point", 0.10)
	var weighted: float = float(weights.get("might", 0.0)) * might + float(weights.get("finesse", 0.0)) * finesse + float(weights.get("wits", 0.0)) * wits
	var s: float = 1.0 + per * weighted
	if heavy:
		s += _c("heavy_might_bonus", 0.05) * might
	return s


## P in F1 from [param mods] plus [param extra_pct], clamped to the bonus cap.
func bonus_pct(mods: Dictionary, extra_pct: float = 0.0) -> float:
	var p: float = float(mods.get("damage_pct", 0.0)) + extra_pct
	if mods.has("damage_mult"):
		p += float(mods["damage_mult"]) - 1.0
	return clampf(p, _c("bonus_floor_pct", -0.25), _c("bonus_cap_pct", 1.0))


## G in F1: weapon tier factor, tier clamped 0 to tier_max.
func tier_factor(tier: int) -> float:
	return 1.0 + _c("tier_damage_step", 0.15) * clampi(tier, 0, int(_c("tier_max", 3)))


## R in F1: crit, fumble or normal factor, with perk overrides from [param mods].
func roll_factor(roll: RollResult, mods: Dictionary = {}) -> float:
	if roll == null:
		return 1.0
	if roll.is_crit:
		return float(mods.get("crit_damage_mult", _d("crit_damage_mult", 2.0)))
	if roll.is_fumble:
		return float(mods.get("fumble_damage_mult", _d("fumble_damage_mult", 0.5)))
	return 1.0


## k_R in F5: knockback factor for the roll (fumble 0, crit 1.5).
func knock_factor(roll: RollResult) -> float:
	if roll == null:
		return 1.0
	if roll.is_crit:
		return _d("crit_knock_mult", 1.5)
	if roll.is_fumble:
		return _d("fumble_knock_mult", 0.0)
	return 1.0


## F1 unrounded: B x S x (1 + P) x G x R x T.
func outgoing_raw(base: float, s: float, p: float, tier: int, r: float, t: float = 1.0) -> float:
	return base * s * (1.0 + p) * tier_factor(tier) * r * t


## F1: [code]clamp(round(B x S x (1 + P) x G x R x T), 1, 999)[/code].
## [param p] must already be clamped (see [method bonus_pct]).
func outgoing(base: float, s: float, p: float, tier: int, r: float, t: float = 1.0) -> int:
	return clamp_damage(outgoing_raw(base, s, p, tier, r, t))


## Rounds half away from zero and clamps to the damage range.
func clamp_damage(raw: float) -> int:
	return clampi(roundi(raw), int(_c("damage_min", 1)), int(_c("damage_max", 999)))


## F2 spell power SP = (1 + 0.10 x W) x (1 + Q). [param weapon_mult] is the
## weapon's spell_power_mult (1 + Q_weapon); [param relic_q] adds to Q.
func spell_power(wits: int, weapon_mult: float, relic_q: float = 0.0) -> float:
	var q: float = (weapon_mult - 1.0) + relic_q
	return (1.0 + _c("spell_power_per_wits", 0.10) * wits) * (1.0 + q)


## F2 unrounded spell damage before T.
func spell_raw(base: float, sp: float, r: float, t: float = 1.0) -> float:
	return base * sp * r * t


## F2 spell damage.
func spell_damage(base: float, sp: float, r: float, t: float = 1.0) -> int:
	return clamp_damage(spell_raw(base, sp, r, t))


## F3 mana maximum.
func mana_max(wits: int, deep_reserves: int = 0, relic_bonus: int = 0) -> int:
	return int(_c("mana_base", 100)) + int(_c("mana_per_wits", 10)) * wits + int(_c("mana_per_deep_reserves", 20)) * deep_reserves + relic_bonus


## F3 spell cost: ceil(base x max(0.5, 1 - 0.2 x s_AE - c_relic)).
func spell_cost(base_cost: int, arcane_echo: int = 0, relic_reduction: float = 0.0) -> int:
	var f: float = maxf(_c("spell_cost_floor", 0.5), 1.0 - _c("spell_cost_step", 0.2) * arcane_echo - relic_reduction)
	return ceili(base_cost * f - 0.000001)


## F5 knockback before the enemy multiplier: K_move x k_R.
func knockback(knock_move: Vector2, roll: RollResult, facing: int) -> Vector2:
	return Vector2(knock_move.x * facing, knock_move.y) * knock_factor(roll)


## F5 stagger time for a final knockback [param k].
func stagger_time(k: Vector2) -> float:
	return _c("stagger_base", 0.22) + k.length() / maxf(_c("stagger_per_knock", 2800.0), 1.0)


## F6 poise points of one hit.
func poise_points(base: float, heavy: bool, roll: RollResult) -> float:
	if roll != null and roll.is_fumble:
		return 0.0
	var pts: float = base
	if heavy:
		pts *= _c("poise_heavy_mult", 1.5)
	if roll != null and roll.is_crit:
		pts *= _c("poise_crit_mult", 2.0)
	return pts


## F7 damage taken: max(1, round(E x (1 - min(DR, cap)) x V)). [param saved]
## applies the saving throw half (V).
func incoming(enemy_damage: int, damage_reduction: float, saved: bool = false) -> int:
	var dr: float = clampf(damage_reduction, 0.0, _c("dr_cap", 0.5))
	var v: float = _c("save_success_mult", 0.5) if saved else 1.0
	return maxi(int(_c("damage_min", 1)), roundi(enemy_damage * (1.0 - dr) * v))


## F4 light-combo DPS for a weapon entry (tuning reference and data test).
static func light_dps(weapon: Dictionary) -> float:
	var combo: Array = weapon.get("combo", [])
	var attacks: Dictionary = weapon.get("attacks", {})
	var dmg: float = 0.0
	var t: float = 0.0
	for i: int in combo.size():
		var a: Dictionary = attacks.get(combo[i], {})
		dmg += float(a.get("damage", 0))
		t += float(a.get("startup_s", 0.0)) + float(a.get("active_s", 0.0))
		if i == combo.size() - 1:
			t += float(a.get("recovery_s", 0.0))
	return dmg / t if t > 0.0 else 0.0
