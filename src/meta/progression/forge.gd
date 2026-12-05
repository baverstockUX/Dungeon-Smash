class_name Forge
extends RefCounted
## Brenna's forge and Ysolde's Blessing: what can be bought, for how many
## Embers, and what each purchase does (meta-progression.md, Brenna's forge,
## Weapons forged, Ysolde's Blessing, Post-forge sinks).
##
## Items come from forge.json. Underscore fields carry what the schema does
## not hold yet: [code]_category[/code] (forge, weapon, blessing, renovation),
## [code]_kind[/code], [code]_desc[/code], [code]_vendor[/code] (brenna or
## ysolde), [code]_unlock[/code] (conditions for every level),
## [code]_unlock_levels[/code] (conditions per level), [code]_requires_all[/code]
## and [code]_requires_any[/code] (other forge ids owned).
##
## States: hidden (renovations until half the forge Embers are spent), locked
## (condition unmet; [method locked_reason] gives the hint), available,
## purchased (every level owned).
##
## [code]unlock[/code] effects apply at purchase (weapons, renovations); every
## other effect applies at run start once per level ([method run_effects]).
##
## Usage:
## [codeblock]
## var forge := Forge.new(db, Profile.data, flags, GameData.effects)
## if forge.can_buy("belt_pouch"):
##     forge.buy("belt_pouch")
## [/codeblock]

## Emitted after a purchase.
signal purchased(item_id: String, level: int)

const HIDDEN: StringName = &"hidden"
const LOCKED: StringName = &"locked"
const AVAILABLE: StringName = &"available"
const PURCHASED: StringName = &"purchased"
const BLESSING_ID: String = "ysoldes_blessing"
## Profile stat counting forge purchases (read by dialogue as stats.forge_bought).
const BOUGHT_STAT: String = "forge_bought"

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _effects: EffectRegistry


func _init(db: GameDb, profile: ProfileData, flags: FlagStore, effects: EffectRegistry = null) -> void:
	_db = db
	_profile = profile
	_flags = flags
	_effects = effects


## Items sold by [param vendor] ("" for all), in file order.
func items(vendor: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in _db.pool(&"forge"):
		if vendor.is_empty() or str(e.get("_vendor", "brenna")) == vendor:
			out.append(e)
	return out


## The forge entry for [param id], or {}.
func item(id: String) -> Dictionary:
	return _db.forge_upgrade(id)


## Owned level of [param id].
func level(id: String) -> int:
	return _profile.forge_level(id)


## Embers for the next level, or -1 when maxed or unknown.
func next_cost(id: String) -> int:
	var e: Dictionary = item(id)
	var lv: int = level(id)
	var costs: Array = e.get("cost_embers", [])
	if e.is_empty() or lv >= int(e.get("max_level", 0)) or lv >= costs.size():
		return -1
	return int(costs[lv])


## Hidden, locked, available or purchased.
func state(id: String) -> StringName:
	var e: Dictionary = item(id)
	if e.is_empty():
		return HIDDEN
	if level(id) >= int(e.get("max_level", 0)):
		return PURCHASED
	if str(e.get("_category", "")) == "renovation" and not renovations_open():
		return HIDDEN
	return AVAILABLE if conditions_met(id) else LOCKED


## True when every condition for the next level of [param id] holds.
func conditions_met(id: String) -> bool:
	return locked_reason(id).is_empty()


## A short hint naming the first unmet condition, or "" when none.
func locked_reason(id: String) -> String:
	var e: Dictionary = item(id)
	var ce := _flags.evaluator()
	for req: Variant in e.get("_requires_all", []):
		if level(str(req)) <= 0:
			return "Needs %s" % str(item(str(req)).get("name", req))
	var any_of: Array = e.get("_requires_any", [])
	if not any_of.is_empty():
		var ok: bool = false
		for req: Variant in any_of:
			ok = ok or level(str(req)) > 0
		if not ok:
			return "Needs one weapon forged"
	var conds: Array = (e.get("_unlock", []) as Array).duplicate()
	var per_level: Array = e.get("_unlock_levels", [])
	var lv: int = level(id)
	if lv < per_level.size() and per_level[lv] is Array:
		conds.append_array(per_level[lv])
	for c: Variant in conds:
		if not ce.evaluate(c):
			return describe_condition(c)
	return ""


## True when the next level is available and affordable.
func can_buy(id: String) -> bool:
	var cost: int = next_cost(id)
	return state(id) == AVAILABLE and cost >= 0 and _profile.embers >= cost


## Buys the next level of [param id]. Returns false when not allowed.
func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	var cost: int = next_cost(id)
	if not _profile.spend_embers(cost):
		return false
	var lv: int = level(id) + 1
	_profile.set_forge_level(id, lv)
	_profile.add_stat(BOUGHT_STAT, 1)
	var unlocks: Array = []
	for eff: Variant in item(id).get("effects_per_level", []):
		if eff is Dictionary and str(eff.get("type", "")) == "unlock":
			unlocks.append(eff)
	if not unlocks.is_empty() and _effects != null:
		var ctx := EffectContext.new(_db)
		ctx.profile = _profile
		ctx.source = StringName("forge:%s" % id)
		_effects.apply_all(unlocks, ctx)
	purchased.emit(id, lv)
	return true


## Ysolde's Blessing rank: the Fortune bonus F (0 to 2).
func fortune_bonus() -> int:
	return level(BLESSING_ID)


## Every run-start effect of owned items, repeated once per owned level.
func run_effects() -> Array:
	var out: Array = []
	for e: Dictionary in _db.pool(&"forge"):
		var lv: int = level(str(e["id"]))
		for _i: int in lv:
			for eff: Variant in e.get("effects_per_level", []):
				if eff is Dictionary and str(eff.get("type", "")) != "unlock":
					out.append(eff)
	return out


## True once half the Embers of the forge category have been spent
## (renovations then appear).
func renovations_open() -> bool:
	var total: int = 0
	var spent: int = 0
	for e: Dictionary in _db.pool(&"forge"):
		if str(e.get("_category", "")) != "forge":
			continue
		var costs: Array = e.get("cost_embers", [])
		var lv: int = level(str(e["id"]))
		for i: int in costs.size():
			total += int(costs[i])
			if i < lv:
				spent += int(costs[i])
	return total > 0 and spent * 2 >= total


## The cheapest item available now and affordable, or "".
func cheapest_affordable(vendor: String = "") -> String:
	var best: String = ""
	var best_cost: int = 1 << 30
	for e: Dictionary in items(vendor):
		var id: String = str(e["id"])
		if can_buy(id) and next_cost(id) < best_cost:
			best = id
			best_cost = next_cost(id)
	return best


## Plain-English hint for a locked condition (the forge shows it under the price).
static func describe_condition(c: Variant) -> String:
	if not (c is Dictionary):
		return "Locked"
	var d: Dictionary = c
	if d.has("any"):
		return "Locked: one of several deeds"
	var flag: String = str(d.get("flag", ""))
	var raw: Variant = d.get("value", "")
	var v: String = str(int(raw)) if raw is float and is_equal_approx(raw, roundf(raw)) else str(raw)
	match flag:
		"act_reached_max": return "Reach Act %s" % v
		"runs_started": return "Begin %s nights" % v
		"hands_won": return "Win %s hand%s" % [v, "" if v == "1" else "s"]
		"stats.luck_spent": return "Spend %s Luck tokens" % v
		"stats.crits_total": return "Land %s critical hits" % v
		"stats.spells_cast": return "Cast %s spells" % v
		"stats.elites_act3": return "Beat an Elite in Act 3"
	return "Locked: %s %s %s" % [flag.replace("_", " "), d.get("op", ""), v]
