class_name TaleCatalogue
extends RefCounted
## Which Tales are unlocked and which three the Ledger offers (tales.md, Core
## Rules 1 to 3, Locked patron Tales, Formulas: offer weight).
##
## Offer weight for an unlocked, non-pinned Tale i:
## [codeblock]
## w_i = B_i x N_i x R_i
## B_i  base weight (_base_weight in tales.json, default meta.tales.base_weight)
## N_i  novelty_mult if tale_completed.i == 0, else 1
## R_i  repeat_mult if i was last run's Tale, else 1
## [/codeblock]
## The first pinned patron Tale (file order = unlock order) that was never
## drawn takes one slot; the rest fill by weighted draw without replacement,
## recomputing the total after each pick. Other undrawn pinned Tales wait for
## later offers. A fresh profile (runs_started 0) is offered only
## meta.tales.first_run_tale. A Tale whose _requires_act exceeds
## meta.tales.acts_available never unlocks.
##
## Usage:
## [codeblock]
## var cat := TaleCatalogue.new(db)
## var ids: Array[String] = cat.offer(flags, "missing_brewer", Profile.data.unlocked(&"tales_drawn"), rng)
## [/codeblock]

var _db: GameDb


func _init(db: GameDb) -> void:
	_db = db


## Every Tale entry in file order (deprecated excluded).
func all() -> Array[Dictionary]:
	return _db.pool(&"tales")


## True when [param tale] is unlocked for the flags in [param flags].
func is_unlocked(tale: Dictionary, flags: FlagStore) -> bool:
	var acts: int = _db.balance_int("meta", "tales.acts_available", 3)
	if int(tale.get("_requires_act", 1)) > acts:
		return false
	return flags.evaluator().evaluate_all(tale.get("unlock", []))


## Unlocked Tales in unlock order.
func unlocked(flags: FlagStore) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t: Dictionary in all():
		if is_unlocked(t, flags):
			out.append(t)
	return out


## Offer weight w_i of [param tale] (tales.md formula).
func weight(tale: Dictionary, flags: FlagStore, last_tale_id: String) -> float:
	var base: float = float(tale.get("_base_weight", _db.balance_float("meta", "tales.base_weight", 10.0)))
	var id: String = str(tale["id"])
	var novelty: float = _db.balance_float("meta", "tales.novelty_mult", 2.0) if flags.get_int("tale_completed." + id) == 0 else 1.0
	var repeat: float = _db.balance_float("meta", "tales.repeat_mult", 0.25) if id == last_tale_id else 1.0
	return base * novelty * repeat


## True when [param tale] is a patron Tale that holds a pinned slot until drawn.
func is_pinned(tale: Dictionary, drawn: Array) -> bool:
	return bool(tale.get("_pinned", false)) and not drawn.has(str(tale["id"]))


## The ids offered tonight. [param drawn] lists Tale ids already chosen at
## least once (Profile unlocks category "tales_drawn"). [param rng] is the
## visit's seeded generator.
func offer(flags: FlagStore, last_tale_id: String, drawn: Array, rng: RandomNumberGenerator) -> Array[String]:
	var out: Array[String] = []
	if flags.get_int("runs_started") == 0:
		var first: String = _db.balance_string("meta", "tales.first_run_tale", "missing_brewer")
		if _db.has_entry(&"tales", first):
			out.append(first)
		return out
	var count: int = _db.balance_int("meta", "tales.offer_count", 3)
	var pool: Array[Dictionary] = []
	for t: Dictionary in unlocked(flags):
		if is_pinned(t, drawn):
			if out.is_empty():
				out.append(str(t["id"]))
			continue
		pool.append(t)
	while out.size() < count and not pool.is_empty():
		var weights: Array[float] = []
		var total: float = 0.0
		for t: Dictionary in pool:
			var w: float = maxf(0.0, weight(t, flags, last_tale_id))
			weights.append(w)
			total += w
		var idx: int = pool.size() - 1
		if total > 0.0:
			var roll: float = rng.randf() * total
			for i: int in weights.size():
				roll -= weights[i]
				if roll < 0.0:
					idx = i
					break
		out.append(str(pool[idx]["id"]))
		pool.remove_at(idx)
	return out
