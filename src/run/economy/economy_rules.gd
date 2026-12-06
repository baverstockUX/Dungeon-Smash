class_name EconomyRules
extends RefCounted
## Pure run-economy formulas (run-economy.md Formulas). Every number is read
## from [code]balance.economy[/code] on use, so hot reload applies at once.
##
## Usage:
## [codeblock]
## var p: int = EconomyRules.price(db, 140, 2, 0.35, 0.0)   # 105
## var e: int = EconomyRules.embers_from_gold(db, 372)      # 18
## [/codeblock]

const SECTION: String = "economy"
const STATS: Array[StringName] = [&"might", &"finesse", &"wits", &"charm"]
const RARITIES: Array[String] = ["common", "uncommon", "rare"]
## The relic effect type carrying a passive modifier key (src/run/build data).
const BUILD_MODIFIER: String = "build_modifier"
## Lowest natural that can succeed (a natural 1 always fails, d20 R3).
const NEED_MIN: int = 2
## Highest natural needed (a natural 20 always succeeds, d20 R3).
const NEED_MAX: int = 20


## M_act = 1 + step x (act - 1): 1, 1.5, 2 with the default step.
static func act_mult(db: GameDb, act: int) -> float:
	return 1.0 + db.balance_float(SECTION, "act_mult_step") * float(maxi(act, 1) - 1)


## M_price = 1 + step x (act - 1): 1, 1.15, 1.30 with the default step.
static func price_mult(db: GameDb, act: int) -> float:
	return 1.0 + db.balance_float(SECTION, "price_mult_step") * float(maxi(act, 1) - 1)


## D_charm = per_point x Charm modifier (negative Charm raises prices).
static func charm_discount(db: GameDb, charm: int) -> float:
	return db.balance_float(SECTION, "discount.charm_per_point") * float(charm)


## D_total = min(cap, D_charm + D_relic + D_haggle).
static func discount_total(db: GameDb, charm: int, relic_discount: float, haggle_discount: float) -> float:
	return minf(db.balance_float(SECTION, "discount.cap"), charm_discount(db, charm) + relic_discount + haggle_discount)


## P = max(1, round(base x M_price x (1 - D_total) x (1 + S_total))).
static func price(db: GameDb, base: int, act: int, d_total: float, s_total: float) -> int:
	return maxi(1, roundi(float(base) * price_mult(db, act) * (1.0 - d_total) * (1.0 + s_total)))


## R_n = base + step x n, n = rerolls already made this visit.
static func reroll_cost(db: GameDb, rerolls_done: int) -> int:
	return db.balance_int(SECTION, "prices.reroll_base") + db.balance_int(SECTION, "prices.reroll_step") * rerolls_done


## E_gold = floor(G_end x share / gold_per_ember).
static func embers_from_gold(db: GameDb, gold_left: int) -> int:
	var per: int = maxi(1, db.balance_int(SECTION, "ember_conversion.gold_per_ember", 1))
	return floori(float(maxi(gold_left, 0)) * db.balance_float(SECTION, "ember_conversion.share") / float(per))


## Other gold (Treasure, events): round(base x (1 + B_all)), B_all from the
## gold_pct relic modifier (Collector's Ledger); [param act_scaled]
## also multiplies by M_act (used by "x Gold_mult" values in events.md).
static func other_gold(db: GameDb, run: RunData, base: int, act_scaled: bool = false) -> int:
	var mult: float = act_mult(db, run.act) if act_scaled else 1.0
	return roundi(float(base) * mult * (1.0 + relic_sum(db, run, &"gold_pct")))


## The natural roll needed to reach [param dc] with [param modifier], as
## shown on choice buttons ("need 11+"): between 2 and 20.
static func need(modifier: int, dc: int) -> int:
	return clampi(dc - modifier, NEED_MIN, NEED_MAX)


## Luck token cap (d20 R8): balance.luck.max when the dice owner defines it,
## else this section's mirror.
static func luck_cap(db: GameDb) -> int:
	var from_luck: Variant = db.balance("luck").get("max") if db.balance_sections().has("luck") else null
	if from_luck is float or from_luck is int:
		return int(from_luck)
	return db.balance_int(SECTION, "luck_cap")


## Sum of a numeric parameter over every owned relic modifier [param key]
## (weapons-and-relics.md effect keys: price_pct, gold_pct, haggle_bonus,
## check_bonus, hearth_rest_pct). [param stat_filter] keeps entries whose
## "stat" is that stat, "all" or "any" (or that have no stat).
static func relic_sum(db: GameDb, run: RunData, key: StringName, stat_filter: String = "") -> float:
	var total: float = 0.0
	for e: Dictionary in relic_effects(db, run, key):
		if not stat_filter.is_empty() and not stat_matches(e, stat_filter):
			continue
		total += _num(e)
	return total


## True when a relic modifier applies to [param stat] ("all", "any" or no stat).
static func stat_matches(e: Dictionary, stat: String) -> bool:
	return str(e.get("stat", "all")) in [stat, "all", "any"]


## Every owned relic modifier named [param key], each with a "_relic_name" key
## added. Matches both the build form {"type": "build_modifier", "key": key,
## "value": n} used by relics.json and a bare {"type": key} effect.
static func relic_effects(db: GameDb, run: RunData, key: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null:
		return out
	for owned: Dictionary in run.relics:
		var def: Dictionary = db.relic(str(owned.get("id", "")))
		for e: Variant in def.get("effects", []):
			if not (e is Dictionary):
				continue
			var t: String = str(e.get("type", ""))
			if t == String(key) or (t == BUILD_MODIFIER and str(e.get("key", "")) == String(key)):
				var copy: Dictionary = (e as Dictionary).duplicate()
				copy["_relic_name"] = str(def.get("name", owned.get("id", "")))
				out.append(copy)
	# Fortune and forge run modifiers (mod.*) that read like relic effects.
	out.append_array(RunModifiers.economy_effects(run, key))
	return out


## Modifier breakdown for a check or save on [param stat] (d20 R3, R6, R7, F1):
## {"stat_value", "situational", "modifier", "advantage", "parts": [{"label", "value"}]}.
## Situational sources, each listed by name: relic check_bonus (or save_bonus)
## modifiers, every key in [param extra_keys] (e.g. haggle_bonus), and run
## conditions (Inspired, Flagon Ale, Brave, Hangover). The sum is clamped to the
## situational cap and a "Bonus cap" line keeps the listed lines equal to the total.
static func check_mods(db: GameDb, run: RunData, stat: StringName, stat_value: int, kind: StringName = &"check", extra_keys: Array[StringName] = []) -> Dictionary:
	var sv: int = clampi(stat_value, -1, db.balance_int(SECTION, "events.stat_cap"))
	var parts: Array[Dictionary] = [{"label": String(stat).capitalize(), "value": sv}]
	var raw: int = 0
	var keys: Array[StringName] = [&"save_bonus" if kind == &"save" else &"check_bonus"]
	keys.append_array(extra_keys)
	for key: StringName in keys:
		for e: Dictionary in relic_effects(db, run, key):
			if stat_matches(e, String(stat)):
				var n: int = int(num(e))
				parts.append({"label": str(e["_relic_name"]), "value": n})
				raw += n
	var defs: Variant = db.balance_value(SECTION, "events.conditions", {})
	var active: Dictionary = run.run_flags.get("conditions", {}) if run != null else {}
	for cid: Variant in active:
		var def: Dictionary = defs.get(str(cid), {}) if defs is Dictionary else {}
		var n: int = int(def.get("save_bonus" if kind == &"save" else "check_bonus", 0))
		if str(def.get("stat", "")) == String(stat):
			n += int(def.get("value", 0))
		if n != 0:
			parts.append({"label": str(def.get("name", cid)), "value": n})
			raw += n
	var own_cap: int = db.balance_int(SECTION, "events.situational_cap")
	var cap: int = absi(db.balance_int("d20", "situational_cap", own_cap) if db.balance_sections().has("d20") else own_cap)
	var sit: int = clampi(raw, -cap, cap)
	if sit != raw:
		parts.append({"label": "Bonus cap", "value": sit - raw})
	return {"stat_value": sv, "situational": sit, "modifier": sv + sit,
		"advantage": advantage(db, run, stat, kind), "parts": parts}


## d20 R7: +1 advantage, -1 disadvantage, 0 when none or both (they never stack).
static func advantage(db: GameDb, run: RunData, stat: StringName, kind: StringName = &"check") -> int:
	var adv: int = 0
	var dis: int = 0
	for e: Dictionary in relic_effects(db, run, StringName(String(kind) + "_advantage")):
		if stat_matches(e, String(stat)) and num(e) > 0.0:
			adv = 1
	for e: Dictionary in relic_effects(db, run, StringName(String(kind) + "_disadvantage")):
		if stat_matches(e, String(stat)) and num(e) > 0.0:
			dis = 1
	return adv - dis


## Rolls a check or save with [method check_mods] and names every modifier
## line on the result. [param stat_value] is the effective stat modifier.
static func roll(d20: D20, db: GameDb, run: RunData, stat: StringName, stat_value: int, dc: int, kind: StringName = &"check", extra_keys: Array[StringName] = []) -> RollResult:
	var m: Dictionary = check_mods(db, run, stat, stat_value, kind, extra_keys)
	var r: RollResult
	if kind == &"save":
		r = d20.roll_save(stat, int(m["stat_value"]), dc, int(m["situational"]), int(m["advantage"]))
	else:
		r = d20.roll_check(stat, int(m["stat_value"]), dc, int(m["situational"]), int(m["advantage"]))
	r.modifier_parts.assign(m["parts"])
	return r


## True when the run holds relic [param relic_id].
static func owns_relic(run: RunData, relic_id: String) -> bool:
	for owned: Dictionary in run.relics:
		if str(owned.get("id", "")) == relic_id:
			return true
	return false


## The numeric parameter of an effect ("amount", "value" or "pct").
static func num(e: Dictionary) -> float:
	return _num(e)


static func _num(e: Dictionary) -> float:
	for key: String in ["amount", "value", "pct"]:
		var v: Variant = e.get(key)
		if v is float or v is int:
			return float(v)
	return 0.0
