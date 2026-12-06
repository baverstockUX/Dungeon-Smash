class_name RunModifiers
extends RefCounted
## Reads and spends the run modifiers the tavern writes at the cellar door
## (Fortune rows and forge upgrades through the [code]run_modifier[/code]
## effect, stored as [code]RunData.run_flags["mod.<key>"][/code] =
## [code]{"value", "act", "uses"}[/code]; see [NarrativeEffects]).
##
## A modifier is active while [code]act[/code] is 0 or the run's act, and
## while it has uses left ([code]uses[/code] 0 means unlimited; a spent
## modifier is erased). The keys the run systems act on (tavern-hub.md
## Fortune table, meta-progression.md forge):
## [codeblock]
## max_hp_bonus        +N max HP (Warm Meal, Act 1)       -> build modifier max_hp
## crit_range          +N crit range (Keen Eye, Act 1)     -> build modifier crit_range
## merchant_price_pct  +-N % prices (Light Purse, Friendly Face) -> price_pct
## check_bonus         +-N to skill checks (Sour Ale, Steady Hand, 3 uses)
## event_dc_bonus      +N to DCs in the first Event (Loose Tongue)
## hearth_heal_pct     the first Rest heals N % instead (Cold Hearth, Second Wind)
## extra_grunt         N Cellar Grunts join the first Fight (Bad Company)
## patrons_gift        a choice of Common relics (Patron's Gift)
## [/codeblock]
## Forge keys (belt_slots, hearth_brew, merchant_relic_slot,
## found_weapon_tier) are read by the economy from the profile's forge levels.
##
## Usage:
## [codeblock]
## var bonus: int = RunModifiers.value(run, "check_bonus")
## RunModifiers.spend(run, "check_bonus")
## stack.add_effects(RunModifiers.build_effects(run))
## [/codeblock]

## Prefix of run modifier keys in run_flags (same as NarrativeEffects.MOD_PREFIX).
const PREFIX: String = "mod."


## The modifier entry for [param key], or {} when absent or inactive.
static func entry(run: RunData, key: String) -> Dictionary:
	if run == null:
		return {}
	var v: Variant = run.run_flags.get(PREFIX + key)
	if not (v is Dictionary):
		return {}
	var e: Dictionary = v
	var act: int = int(e.get("act", 0))
	if act != 0 and act != run.act:
		return {}
	return e


## The active value of [param key] (0 when absent or inactive).
static func value(run: RunData, key: String) -> int:
	return int(entry(run, key).get("value", 0))


## True when [param key] is active.
static func is_active(run: RunData, key: String) -> bool:
	return not entry(run, key).is_empty()


## Spends one use of [param key]. A modifier with limited uses is erased when
## its last use goes; unlimited ones are untouched. Returns true when a
## limited use was spent.
static func spend(run: RunData, key: String) -> bool:
	var e: Dictionary = entry(run, key)
	if e.is_empty() or int(e.get("uses", 0)) <= 0:
		return false
	var left: int = int(e["uses"]) - 1
	if left <= 0:
		run.run_flags.erase(PREFIX + key)
	else:
		e["uses"] = left
	return true


## Erases [param key] whatever its uses (one-shot modifiers used up).
static func clear(run: RunData, key: String) -> void:
	run.run_flags.erase(PREFIX + key)


## The [code]build_modifier[/code] effects the active modifiers add to the
## run build ([ModifierStack]).
static func build_effects(run: RunData) -> Array:
	var out: Array = []
	var hp: int = value(run, "max_hp_bonus")
	if hp != 0:
		out.append({"type": "build_modifier", "key": "max_hp", "value": hp})
	var crit: int = value(run, "crit_range")
	if crit != 0:
		out.append({"type": "build_modifier", "key": "crit_range", "value": crit})
	return out


## Modifiers shaped like owned relic effects, for [EconomyRules] (prices and
## skill checks), each named for the breakdown line. [param key] is the
## relic effect key asked for.
static func economy_effects(run: RunData, key: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match key:
		&"price_pct":
			var pct: int = value(run, "merchant_price_pct")
			if pct != 0:
				out.append({"type": "build_modifier", "key": "price_pct", "value": float(pct) / 100.0, "_relic_name": "Fortune"})
		&"check_bonus":
			var bonus: int = value(run, "check_bonus")
			if bonus != 0:
				out.append({"type": "build_modifier", "key": "check_bonus", "value": bonus, "stat": "all", "_relic_name": "Fortune"})
			var dc: int = value(run, "event_dc_bonus")
			if dc != 0:
				out.append({"type": "build_modifier", "key": "check_bonus", "value": -dc, "stat": "all", "_relic_name": "Loose Tongue"})
	return out
