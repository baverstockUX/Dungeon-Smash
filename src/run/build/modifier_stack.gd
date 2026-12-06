class_name ModifierStack
extends RefCounted
## Sums every passive [code]build_modifier[/code] effect of the run build
## (owned relics, perk stacks, the Tale's run effects) and turns the totals
## into the [method combat_mods] dictionary that combat, dice, economy and
## events read through [code]RunState.flow.combat_mods()[/code]
## (weapons-and-relics.md, progression.md R7 and R8).
##
## Values are additive. A qualified modifier (a [code]stat[/code] or
## [code]tag[/code] parameter) is stored under [code]"key.qualifier"[/code].
## Keys in [constant OVERRIDE_KEYS] take the largest value instead of the sum
## (Hal's Lantern replaces a percentage, it does not add to it).
##
## Usage:
## [codeblock]
## var stack := ModifierStack.from_run(run, db)
## var crit_range: int = int(stack.value("crit_range"))
## var mods: Dictionary = ModifierStack.combat_mods(run, db)
## [/codeblock]

## Every modifier key data may name (the enum validated at boot).
const KEYS: PackedStringArray = [
	"damage_pct", "melee_damage_pct", "heavy_damage_pct", "spell_power",
	"crit_range", "crit_damage_bonus", "crit_range_vs_burning", "fumble_range", "fumble_full_damage",
	"natural_19_success", "damage_reduction", "damage_taken_pct",
	"max_hp", "max_hp_pct", "max_mana", "spell_cost_pct", "dash_speed_pct", "dash_cooldown_s",
	"gold_pct", "gold_enemy_pct", "xp_pct", "price_pct", "haggle_bonus",
	"check_bonus", "check_advantage", "save_bonus", "save_advantage", "save_disadvantage",
	"trap_telegraph_s", "deflect_damage_mult", "deflect_speed_mult",
	"hearth_rest_pct", "hearth_rest_luck", "act_transition_heal_pct", "stat",
]
## Keys combined by maximum instead of sum.
const OVERRIDE_KEYS: PackedStringArray = ["hearth_rest_pct", "act_transition_heal_pct", "deflect_damage_mult", "deflect_speed_mult"]
## The effect type this stack reads.
const EFFECT_TYPE: String = "build_modifier"

var _values: Dictionary = {}


## Empties the stack.
func clear() -> void:
	_values.clear()


## Adds one effect [param stacks] times. Effects of other types are ignored.
func add_effect(effect: Dictionary, stacks: int = 1) -> void:
	if str(effect.get("type", "")) != EFFECT_TYPE or stacks <= 0:
		return
	var key: String = str(effect.get("key", ""))
	if key == "":
		return
	var qualifier: String = str(effect.get("stat", effect.get("tag", "")))
	var full: String = key if qualifier == "" else "%s.%s" % [key, qualifier]
	var v: float = float(effect.get("value", 0.0))
	if OVERRIDE_KEYS.has(key):
		_values[full] = maxf(float(_values.get(full, v)), v)
	else:
		_values[full] = float(_values.get(full, 0.0)) + v * stacks


## Adds every effect in [param effects] [param stacks] times.
func add_effects(effects: Array, stacks: int = 1) -> void:
	for e: Variant in effects:
		if e is Dictionary:
			add_effect(e, stacks)


## The summed value of [param key] (with [param qualifier], e.g. "charm"), 0 when absent.
func value(key: String, qualifier: String = "") -> float:
	var full: String = key if qualifier == "" else "%s.%s" % [key, qualifier]
	return float(_values.get(full, 0.0))


## True when [param key] (optionally qualified) has any modifier.
func has(key: String, qualifier: String = "") -> bool:
	return _values.has(key if qualifier == "" else "%s.%s" % [key, qualifier])


## Qualifier to value for every qualified entry of [param key].
func qualified(key: String) -> Dictionary:
	var out: Dictionary = {}
	var prefix: String = key + "."
	for full: String in _values:
		if full.begins_with(prefix):
			out[full.substr(prefix.length())] = _values[full]
	return out


## Raw copy of every total.
func to_dict() -> Dictionary:
	return _values.duplicate()


## Builds the stack for [param run]: active relics, perk stacks and the Tale's
## run effects, plus [param extra] effects.
static func from_run(run: RunData, db: GameDb, extra: Array = []) -> ModifierStack:
	var stack := ModifierStack.new()
	for r: Dictionary in run.relics:
		if (r.get("state", {}) as Dictionary).get("inert", false):
			continue
		stack.add_effects(db.relic(str(r["id"])).get("effects", []))
	var counts: Dictionary = perk_counts(run)
	for perk_id: String in counts:
		stack.add_effects(db.perk(perk_id).get("effects", []), int(counts[perk_id]))
	if run.tale_id != "":
		stack.add_effects(db.tale(run.tale_id).get("run_effects", []))
	stack.add_effects(RunModifiers.build_effects(run))
	stack.add_effects(extra)
	return stack


## Perk id to stack count from [member RunData.perk_ids].
static func perk_counts(run: RunData) -> Dictionary:
	var counts: Dictionary = {}
	for p: String in run.perk_ids:
		counts[p] = int(counts.get(p, 0)) + 1
	return counts


## Effective stat (background plus Training plus relic "stat" modifiers),
## clamped to the stat cap (progression.md R8).
static func effective_stat(run: RunData, stack: ModifierStack, stat_name: String, cap: int) -> int:
	var base: int = int(run.stat_mods.get(stat_name, 0))
	return mini(base + int(stack.value("stat", stat_name)), cap)


## The combat modifier dictionary for [param run] (the [method RunFlow.combat_mods]
## contract). Multipliers are ready to multiply; bonus dictionaries are keyed
## by stat ("might", ...), "all" or "trap"; [code]max_hp[/code] is the run's
## authoritative maximum (it already includes every bonus, so
## [code]max_hp_bonus[/code] is always 0).
static func combat_mods(run: RunData, db: GameDb) -> Dictionary:
	var s := from_run(run, db)
	var cap: int = db.balance_int("progression", "stat_cap", 5)
	var floor_v: int = db.balance_int("progression", "crit_floor", 17)
	var out: Dictionary = {}
	var stats: Array = db.balance_value("progression", "stats", ["might", "finesse", "wits", "charm"])
	for st: Variant in stats:
		out["stat_" + str(st)] = effective_stat(run, s, str(st), cap)
	var finesse_point: int = 1 if int(out.get("stat_finesse", 0)) >= db.balance_int("progression", "crit_finesse_threshold", 3) else 0
	var crit_bonus: int = int(s.value("crit_range")) + finesse_point
	out["crit_range_bonus"] = crit_bonus
	out["crit_floor"] = floor_v
	out["crit_min"] = maxi(floor_v, 20 - crit_bonus)
	out["crit_range_vs_burning"] = int(s.value("crit_range_vs_burning"))
	out["crit_damage_mult"] = db.balance_float("progression", "crit_damage_base", 2.0) + s.value("crit_damage_bonus")
	out["fumble_max"] = 1 + int(s.value("fumble_range"))
	out["fumble_full_damage"] = s.value("fumble_full_damage") > 0.0
	out["natural_19_success"] = s.value("natural_19_success") > 0.0
	out["damage_mult"] = 1.0 + s.value("damage_pct") + s.value("melee_damage_pct")
	out["heavy_damage_mult"] = 1.0 + s.value("heavy_damage_pct")
	out["spell_damage_mult"] = 1.0 + s.value("damage_pct")
	out["spell_power_bonus"] = s.value("spell_power")
	out["damage_reduction"] = minf(s.value("damage_reduction"), db.balance_float("progression", "damage_reduction_cap", 0.5))
	var taken: Dictionary = {}
	var taken_q: Dictionary = s.qualified("damage_taken_pct")
	for tag: String in taken_q:
		taken[tag] = maxf(0.0, 1.0 + float(taken_q[tag]))
	out["damage_taken_mult"] = taken
	out["max_hp"] = run.max_hp
	out["max_hp_bonus"] = 0
	out["max_mana_bonus"] = int(s.value("max_mana"))
	out["spell_cost_mult"] = maxf(db.balance_float("progression", "spell_cost_floor", 0.5), 1.0 - s.value("spell_cost_pct"))
	out["dash_speed_mult"] = 1.0 + s.value("dash_speed_pct")
	out["dash_cooldown_delta_s"] = s.value("dash_cooldown_s")
	out["gold_mult"] = 1.0 + s.value("gold_pct")
	out["gold_enemy_mult"] = 1.0 + s.value("gold_pct") + s.value("gold_enemy_pct")
	out["xp_mult"] = 1.0 + s.value("xp_pct")
	out["price_mult"] = maxf(0.0, 1.0 + s.value("price_pct"))
	out["haggle_bonus"] = int(s.value("haggle_bonus"))
	out["check_bonus"] = _int_map(s.qualified("check_bonus"))
	out["check_advantage"] = _bool_map(s.qualified("check_advantage"))
	out["save_bonus"] = _int_map(s.qualified("save_bonus"))
	out["save_advantage"] = _bool_map(s.qualified("save_advantage"))
	out["save_disadvantage"] = _bool_map(s.qualified("save_disadvantage"))
	out["trap_telegraph_lead_s"] = s.value("trap_telegraph_s")
	out["deflect_damage_mult"] = s.value("deflect_damage_mult")
	out["deflect_speed_mult"] = s.value("deflect_speed_mult")
	out["hearth_rest_pct"] = s.value("hearth_rest_pct")
	out["hearth_rest_luck"] = int(s.value("hearth_rest_luck"))
	out["act_transition_heal_pct"] = s.value("act_transition_heal_pct")
	out["level"] = run.level
	out["luck_max"] = db.balance_int("progression", "luck_max", 3)
	return out


static func _int_map(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in d:
		out[k] = int(d[k])
	return out


static func _bool_map(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in d:
		out[k] = float(d[k]) > 0.0
	return out
