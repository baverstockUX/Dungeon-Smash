class_name RelicDraw
extends RefCounted
## Relic draws for Treasure, Merchant and event rewards (weapons-and-relics.md
## "Relic drop weights" and "Bad luck protection"). Rarity is rolled first on
## the [code]loot[/code] stream, then a relic of that rarity is drawn uniformly
## from those not owned. Tale relics and boss relics are never drawn.
##
## Usage:
## [codeblock]
## var draw := RelicDraw.new(db, streams)
## var id: String = draw.draw_for_source(&"treasure", run)   # "" when every relic is owned
## draw.grant(run, id)
## [/codeblock]

const STREAM: StringName = &"loot"
const PITY_KEY: String = "relic_rare_bonus"
const TALE_TAGS: Array[String] = ["tale", "tale_only"]

var _db: GameDb
var _streams: RngStreams


func _init(db: GameDb, streams: RngStreams) -> void:
	_db = db
	_streams = streams


## Rarity weights [common, uncommon, rare] for [param source] (elite,
## treasure, event) in [param act], with the run's Rare pity applied.
func weights_for(source: StringName, act: int, run: RunData) -> Array[int]:
	var raw: Variant = _db.balance_value(EconomyRules.SECTION, "relic_weights.%s.%d" % [source, act], [])
	var w: Array[int] = _ints(raw)
	var bonus: int = int(run.pity.get(PITY_KEY, 0)) if run != null else 0
	var moved: int = mini(bonus, w[0])
	w[0] -= moved
	w[2] += moved
	return w


## Rolls a rarity from [param weights] ([common, uncommon, rare]).
func roll_rarity(weights: Array[int]) -> String:
	var i: int = _streams.pick_weighted(STREAM, weights)
	return EconomyRules.RARITIES[maxi(i, 0)]


## Draws a relic for a non-merchant [param source] and updates the Rare pity.
## Returns "" when every eligible relic is owned (the caller pays
## [method empty_pool_gold] instead).
func draw_for_source(source: StringName, run: RunData) -> String:
	var rarity: String = roll_rarity(weights_for(source, run.act, run))
	var id: String = draw_rarity(rarity, run)
	var step: int = _db.balance_int(EconomyRules.SECTION, "relic_weights.rare_pity_step")
	if str(_db.relic(id).get("rarity", "")) == "rare":
		run.pity[PITY_KEY] = 0
	elif not id.is_empty():
		run.pity[PITY_KEY] = int(run.pity.get(PITY_KEY, 0)) + step
	return id


## A relic of [param rarity] not owned and not in [param exclude]. Falls to the
## next lower rarity, then the next higher (weapons-and-relics.md edge case).
func draw_rarity(rarity: String, run: RunData, exclude: PackedStringArray = PackedStringArray()) -> String:
	for r: String in fallback_order(rarity):
		var pool: Array[String] = eligible(r, run, exclude)
		if not pool.is_empty():
			return pool[_streams.range_int(STREAM, 0, pool.size() - 1)]
	return ""


## [param rarity], then lower rarities, then higher ones.
static func fallback_order(rarity: String) -> Array[String]:
	var i: int = maxi(EconomyRules.RARITIES.find(rarity), 0)
	var out: Array[String] = [EconomyRules.RARITIES[i]]
	for j: int in range(i - 1, -1, -1):
		out.append(EconomyRules.RARITIES[j])
	for j: int in range(i + 1, EconomyRules.RARITIES.size()):
		out.append(EconomyRules.RARITIES[j])
	return out


## Ids of [param rarity] that may drop: not deprecated, not owned, not tale-only.
func eligible(rarity: String, run: RunData, exclude: PackedStringArray = PackedStringArray()) -> Array[String]:
	var out: Array[String] = []
	for def: Dictionary in _db.pool(&"relics"):
		var id: String = str(def.get("id", ""))
		if str(def.get("rarity", "")) != rarity or exclude.has(id) or is_tale_relic(def):
			continue
		if run != null and EconomyRules.owns_relic(run, id):
			continue
		out.append(id)
	return out


## Gold paid instead of a relic when the pool is exhausted: 25 x M_act.
func empty_pool_gold(run: RunData) -> int:
	return roundi(float(_db.balance_int(EconomyRules.SECTION, "relic_weights.empty_pool_gold")) * EconomyRules.act_mult(_db, run.act))


## Adds [param relic_id] to the run (no duplicates). Returns false when owned or unknown.
static func grant(run: RunData, relic_id: String) -> bool:
	if relic_id.is_empty() or EconomyRules.owns_relic(run, relic_id):
		return false
	run.relics.append({"id": relic_id, "state": {}})
	return true


## True for relics granted only by their Tale (tagged "tale" in relics.json).
static func is_tale_relic(def: Dictionary) -> bool:
	for t: Variant in def.get("tags", []):
		if TALE_TAGS.has(str(t)):
			return true
	return bool(def.get("tale_only", false))


static func _ints(raw: Variant) -> Array[int]:
	var out: Array[int] = [0, 0, 0]
	if raw is Array:
		for i: int in mini((raw as Array).size(), out.size()):
			out[i] = int(raw[i])
	return out
