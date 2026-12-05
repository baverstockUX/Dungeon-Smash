class_name PerkOffer
extends RefCounted
## The level-up perk shortlist (progression.md R6, F3): for each slot roll a
## rarity (Common 62 - 2L, Uncommon 30, Rare 8 + 2L) among rarities that
## still have an eligible perk not already shown, then pick uniformly within
## it (by the perk's [code]weight[/code]). Rare pity: when none of the last
## [code]rare_pity_shortlists[/code] shortlists held a Rare, the last slot is
## forced Rare. Draws use the [code]perks[/code] stream.
##
## Eligibility: stacks below [code]max_stacks[/code]; level at least
## [code]min_level[/code] and at most [code]perk_max_level[/code] (Quick
## Study); [code]requires[/code] conditions pass; a perk that lowers spell
## cost needs a spell; a perk that widens the crit range is not offered once
## the range is at the floor (Eagle Eye).
##
## Usage:
## [codeblock]
## var offer := PerkOffer.new(db, streams)
## var ids: Array[String] = offer.shortlist(run, run.level, mods)   # [] means "Seasoned"
## offer.record(run, ids)
## [/codeblock]

## The pity counter key in [member RunData.pity].
const PITY_KEY: String = "perk_shortlists_without_rare"
## Rarity order (weights F3).
const RARITIES: PackedStringArray = ["common", "uncommon", "rare"]

var _db: GameDb
var _rng: RngStreams
var _conditions: ConditionEvaluator


## [param flag_lookup] resolves [code]requires[/code] condition flags
## (Profile flags in the game); an invalid Callable treats every flag as unset.
func _init(db: GameDb, rng: RngStreams, flag_lookup: Callable = Callable()) -> void:
	_db = db
	_rng = rng
	var lookup: Callable = flag_lookup if flag_lookup.is_valid() else func(_f: String) -> Variant: return null
	_conditions = ConditionEvaluator.new(lookup)


## Rarity weights [C, U, R] at [param level] (F3).
func rarity_weights(level: int) -> Array[int]:
	var rare: int = _db.balance_int("progression", "rarity_rare_base", 8) + _db.balance_int("progression", "rarity_rare_per_level", 2) * level
	var unc: int = _db.balance_int("progression", "rarity_uncommon", 30)
	var total: int = _db.balance_int("progression", "rarity_total", 100)
	return [maxi(0, total - unc - rare), unc, rare]


## The rarity of [param perk_id] (balance progression.perk_rarity; common by default).
func rarity_of(perk_id: String) -> String:
	return _db.balance_string("progression", "perk_rarity." + perk_id, "common")


## Perks eligible for [param run] at [param level]. [param crit_min] is the
## current crit lower bound (from combat mods).
func eligible(run: RunData, level: int, crit_min: int = 20) -> Array[Dictionary]:
	var counts: Dictionary = ModifierStack.perk_counts(run)
	var crit_floor: int = _db.balance_int("progression", "crit_floor", 17)
	var out: Array[Dictionary] = []
	for p: Dictionary in _db.pool(&"perks"):
		var id: String = str(p["id"])
		if int(counts.get(id, 0)) >= int(p.get("max_stacks", 1)):
			continue
		if level < int(p.get("min_level", 1)):
			continue
		var max_level: int = _db.balance_int("progression", "perk_max_level." + id, 0)
		if max_level > 0 and level > max_level:
			continue
		if not _conditions.evaluate_all(p.get("requires", [])):
			continue
		if _has_key(p, "spell_cost_pct") and run.spell_id == "":
			continue
		if _has_key(p, "crit_range") and crit_min <= crit_floor:
			continue
		out.append(p)
	return out


## Draws the shortlist for the level just reached. Returns perk ids; an empty
## array means no perk is eligible and the "Seasoned" card is shown instead.
func shortlist(run: RunData, level: int, crit_min: int = 20) -> Array[String]:
	var size: int = _db.balance_int("progression", "shortlist_size", 3)
	var pool: Array[Dictionary] = eligible(run, level, crit_min)
	var out: Array[String] = []
	var base_w: Array[int] = rarity_weights(level)
	var force_rare: bool = int(run.pity.get(PITY_KEY, 0)) >= _db.balance_int("progression", "rare_pity_shortlists", 3)
	for slot: int in size:
		var by_rarity: Array = [[], [], []]
		for p: Dictionary in pool:
			if out.has(str(p["id"])):
				continue
			var ri: int = RARITIES.find(rarity_of(str(p["id"])))
			by_rarity[maxi(ri, 0)].append(p)
		var w: Array = []
		for ri: int in RARITIES.size():
			w.append(base_w[ri] if not (by_rarity[ri] as Array).is_empty() else 0)
		var last_slot: bool = slot == size - 1
		var rare_i: int = RARITIES.size() - 1
		if force_rare and last_slot and not (by_rarity[rare_i] as Array).is_empty() and not _has_rare(out):
			w = [0, 0, 1]
		var ri_pick: int = _rng.pick_weighted(&"perks", w)
		if ri_pick < 0:
			break
		var bucket: Array = by_rarity[ri_pick]
		var pw: Array = []
		for p: Dictionary in bucket:
			pw.append(maxf(float(p.get("weight", 1.0)), 0.0))
		var pick: int = _rng.pick_weighted(&"perks", pw)
		if pick < 0:
			pick = 0
		out.append(str(bucket[pick]["id"]))
	return out


## Updates the Rare pity counter after [param ids] were shown.
func record(run: RunData, ids: Array[String]) -> void:
	if _has_rare(ids):
		run.pity[PITY_KEY] = 0
	else:
		run.pity[PITY_KEY] = int(run.pity.get(PITY_KEY, 0)) + 1


func _has_rare(ids: Array[String]) -> bool:
	for id: String in ids:
		if rarity_of(id) == "rare":
			return true
	return false


static func _has_key(perk: Dictionary, key: String) -> bool:
	for e: Variant in perk.get("effects", []):
		if e is Dictionary and str(e.get("key", "")) == key:
			return true
	return false
