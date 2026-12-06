class_name RelicOffer
extends RefCounted
## Relic draws (weapons-and-relics.md, "Relic drop weights" and "Bad luck
## protection"): rarity first by the source's weights for the act, then a
## relic of that rarity by [code]pool_weight[/code] among relics the run does
## not own. Tale relics ([code]tale_only[/code] tag) and boss relics are never
## in these pools. Every non-merchant roll that is not Rare adds the pity step
## to the Rare weight (taken from Common) for the rest of the run; a Rare
## resets it. Draws use the [code]loot[/code] stream.
##
## Usage:
## [codeblock]
## var offer := RelicOffer.new(db, streams)
## var relic_id: String = offer.draw(run, "elite", run.act)   # "" when the pool is exhausted
## var boss_choices: Array[String] = offer.boss_offer(run, 1)
## [/codeblock]

## Rarity order used for weights and fallbacks.
const RARITIES: PackedStringArray = ["common", "uncommon", "rare"]
## The pity counter key in [member RunData.pity].
const PITY_KEY: String = "relic_rare_bonus"
## The tag that keeps a relic out of every random pool.
const TALE_TAG: String = "tale_only"

var _db: GameDb
var _rng: RngStreams
var _stream: StringName


## [param stream] is the RngStreams stream name to draw from.
func _init(db: GameDb, rng: RngStreams, stream: StringName = &"loot") -> void:
	_db = db
	_rng = rng
	_stream = stream


## The C / U / R weights of [param source] ("elite", "treasure", "event",
## "merchant_a" ...) in [param act], with the run's pity applied for
## non-merchant sources.
func weights(run: RunData, source: String, act: int) -> Array[int]:
	var table: Variant = _db.balance_value("progression", "relic_drops." + source, [])
	var out: Array[int] = [0, 0, 0]
	if table is Array and not (table as Array).is_empty():
		var row: Variant = table[clampi(act - 1, 0, (table as Array).size() - 1)]
		if row is Array:
			for i: int in mini(3, (row as Array).size()):
				out[i] = int(row[i])
	if not source.begins_with("merchant"):
		var bonus: int = int(run.pity.get(PITY_KEY, 0))
		var moved: int = mini(bonus, out[0])
		out[0] -= moved
		out[2] += bonus
	return out


## Draws one relic id, or "" when no relic is left (the caller then gives
## gold, see [method exhausted_gold]). [param exclude] holds ids already
## offered in the same screen.
func draw(run: RunData, source: String, act: int, exclude: Array = []) -> String:
	var w: Array[int] = weights(run, source, act)
	var rarity_i: int = _rng.pick_weighted(_stream, w)
	if rarity_i < 0:
		rarity_i = 0
	var order: Array[int] = [rarity_i]
	for i: int in range(rarity_i - 1, -1, -1):
		order.append(i)
	for i: int in range(rarity_i + 1, RARITIES.size()):
		order.append(i)
	for ri: int in order:
		var pool: Array[Dictionary] = pool_for(run, RARITIES[ri], exclude)
		if pool.is_empty():
			continue
		var pw: Array = []
		for e: Dictionary in pool:
			pw.append(float(e.get("pool_weight", 0.0)))
		var pick: int = _rng.pick_weighted(_stream, pw)
		if pick < 0:
			continue
		if not source.begins_with("merchant"):
			if ri == RARITIES.size() - 1:
				run.pity[PITY_KEY] = 0
			else:
				run.pity[PITY_KEY] = int(run.pity.get(PITY_KEY, 0)) + _db.balance_int("progression", "relic_drops.rare_pity_step", 4)
		return str(pool[pick]["id"])
	return ""


## The random pool of one rarity: not owned, not Tale-only, positive weight.
func pool_for(run: RunData, rarity: String, exclude: Array = []) -> Array[Dictionary]:
	var owned: Dictionary = {}
	for r: Dictionary in run.relics:
		owned[str(r["id"])] = true
	var out: Array[Dictionary] = []
	for e: Dictionary in _db.pool(&"relics"):
		var id: String = str(e["id"])
		if str(e.get("rarity", "")) != rarity or owned.has(id) or exclude.has(id):
			continue
		if (e.get("tags", []) as Array).has(TALE_TAG) or float(e.get("pool_weight", 0.0)) <= 0.0:
			continue
		out.append(e)
	return out


## Boss relics offered after the boss of [param act] (3 after Act 1, 2 after
## Act 2, none after Act 3), drawn without repeats from those not owned.
func boss_offer(run: RunData, act: int) -> Array[String]:
	var counts: Variant = _db.balance_value("progression", "relic_drops.boss_offer_count", [])
	var n: int = 0
	if counts is Array and act >= 1 and act <= (counts as Array).size():
		n = int(counts[act - 1])
	var pool: Array[Dictionary] = pool_for(run, "boss")
	var out: Array[String] = []
	while out.size() < n and not pool.is_empty():
		var pw: Array = []
		for e: Dictionary in pool:
			pw.append(float(e.get("pool_weight", 0.0)))
		var pick: int = _rng.pick_weighted(_stream, pw)
		if pick < 0:
			break
		out.append(str(pool[pick]["id"]))
		pool.remove_at(pick)
	return out


## Gold given for skipping a boss relic in [param act] (50 x M_act).
func boss_skip_gold(act: int) -> int:
	return roundi(_db.balance_float("progression", "relic_drops.boss_skip_gold", 0.0) * _act_mult(act))


## Gold given when every relic is owned (25 x M_act).
func exhausted_gold(act: int) -> int:
	return roundi(_db.balance_float("progression", "relic_drops.exhausted_gold", 0.0) * _act_mult(act))


func _act_mult(act: int) -> float:
	var m: Variant = _db.balance_value("progression", "relic_drops.gold_act_mult", [])
	if m is Array and not (m as Array).is_empty():
		return float(m[clampi(act - 1, 0, (m as Array).size() - 1)])
	return 1.0
