class_name RollModifiers
extends RefCounted
## Crit range and advantage sources (d20-resolution.md R4, R7, F3;
## weapons-and-relics.md crit range). Pure static helpers so Combat, Events and
## the HUD agree on one rule set. [param cfg] is the [code]balance.d20[/code]
## section; every fallback below equals the shipped data.

## Category names for advantage sources (R7).
const CAT_ATTACK: String = "attack"
const CAT_SAVE: String = "save"
const CAT_FORTUNE: String = "fortune"
const CAT_CHECK_ANY: String = "check:any"


## F3: lowest natural that crits. [param finesse] is the Finesse modifier,
## [param widening] the sum of weapon, relic and perk widening (W_weapon + W_relic + W_perk).
## [codeblock]
## RollModifiers.crit_threshold(3, 0, cfg)   # 19
## [/codeblock]
static func crit_threshold(finesse: int, widening: int, cfg: Dictionary = {}) -> int:
	var natural_crit: int = int(cfg.get("crit_natural", 20))
	var floor_value: int = int(cfg.get("crit_floor", 17))
	var fin_need: int = int(cfg.get("finesse_crit_threshold", 3))
	var fin_bonus: int = int(cfg.get("finesse_crit_bonus", 1))
	var w: int = maxi(0, widening) + (fin_bonus if finesse >= fin_need else 0)
	return maxi(floor_value, natural_crit - w)


## True when the stacked widening is wasted past the floor ("17-20 (max)").
static func crit_range_maxed(finesse: int, widening: int, cfg: Dictionary = {}) -> bool:
	return crit_threshold(finesse, widening, cfg) <= int(cfg.get("crit_floor", 17))


## Display text for a crit range, e.g. "19-20" or "17-20 (max)".
static func crit_range_text(crit_min: int, maxed: bool = false) -> String:
	var text: String = "20" if crit_min >= 20 else "%d-20" % crit_min
	return text + (" (max)" if maxed else "")


## True when a source category applies to a roll [param category]. A source
## for [code]check:any[/code] applies to every [code]check:<stat>[/code].
static func category_matches(source_category: String, category: String) -> bool:
	if source_category == category:
		return true
	return source_category == CAT_CHECK_ANY and category.begins_with("check:")


## R7: resolves advantage sources for [param category] to +1, 0 or -1. Each
## source is {"category": "attack", "value": 1 or -1, "label": "Lucky Coin"}.
## Sources do not stack; one of each cancels to a single die.
static func resolve_advantage(sources: Array, category: String) -> int:
	var adv: bool = false
	var dis: bool = false
	for s: Variant in sources:
		if not (s is Dictionary):
			continue
		var d: Dictionary = s
		if not category_matches(String(d.get("category", "")), category):
			continue
		var v: int = int(d.get("value", 0))
		if v > 0:
			adv = true
		elif v < 0:
			dis = true
	if adv and dis:
		return 0
	return 1 if adv else (-1 if dis else 0)


## Labels of the sources that apply to [param category], for roll display.
static func source_labels(sources: Array, category: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for s: Variant in sources:
		if s is Dictionary and category_matches(String(s.get("category", "")), category) and int(s.get("value", 0)) != 0:
			out.append(String(s.get("label", "")))
	return out


## Builds the [method D20.roll_attack] mods from the run's combat mods.
## Reads [code]stat_finesse[/code], [code]crit_range_bonus[/code] (relics and
## perks), [code]crit_min[/code] (explicit override, lowest wins),
## [code]attack_advantage[/code] and [code]advantage_sources[/code].
## [param weapon_widening] is the weapon's crit_range_bonus plus any per-swing trait.
static func attack_mods(combat_mods: Dictionary, weapon_widening: int, cfg: Dictionary = {}) -> Dictionary:
	var finesse: int = int(combat_mods.get("stat_finesse", 0))
	var widening: int = weapon_widening + int(combat_mods.get("crit_range_bonus", 0))
	var crit_min: int = crit_threshold(finesse, widening, cfg)
	if combat_mods.has("crit_min"):
		crit_min = maxi(int(cfg.get("crit_floor", 17)), mini(crit_min, int(combat_mods["crit_min"])))
	var sources: Array = combat_mods.get("advantage_sources", [])
	var adv: int = resolve_advantage(sources, CAT_ATTACK)
	var flat: int = int(combat_mods.get("attack_advantage", 0))
	if flat != 0:
		adv = 0 if (adv != 0 and signi(flat) != adv) else signi(flat)
	return {"crit_min": crit_min, "advantage": adv, "sources": source_labels(sources, CAT_ATTACK)}
