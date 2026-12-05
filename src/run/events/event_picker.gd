class_name EventPicker
extends RefCounted
## Chooses the event for an Event node (events.md "Event Selection") on the
## [code]events[/code] stream. Eligible: the act matches, [code]requires[/code]
## passes, tale-only events only under their Tale, not already assigned this
## run, and under a Tale's pool tag only tagged events. Weight = weight x
## unseen multiplier (never seen in the profile) x Tale multiplier x weight
## rules. An empty pool gives the fallback event "A Quiet Corner".
##
## Usage (map generation or event screen entry):
## [codeblock]
## var picker := EventPicker.new(db, streams, func(f: String) -> Variant: return EventEffects.read_flag(db, run, profile, f))
## var id: String = picker.pick(run.act, run.tale_id, assigned_ids)
## var pins: Array[Dictionary] = picker.pins(run.tale_id)   # for run-map.md step 6
## [/codeblock]

const STREAM: StringName = &"events"
const SEEN_PREFIX: String = "event_seen."

var _db: GameDb
var _streams: RngStreams
var _flags: Callable
var _conditions: ConditionEvaluator


## [param flag_lookup]: func(flag: String) -> Variant returning the registered
## default when unset (see [method EventEffects.read_flag]).
func _init(db: GameDb, streams: RngStreams, flag_lookup: Callable) -> void:
	_db = db
	_streams = streams
	_flags = flag_lookup
	_conditions = ConditionEvaluator.new(flag_lookup)


## Draws one event id for [param act] that is not in [param assigned].
func pick(act: int, tale_id: String, assigned: PackedStringArray = PackedStringArray()) -> String:
	var ids: Array[String] = []
	var weights: Array[float] = []
	for entry: Dictionary in candidates(act, tale_id, assigned):
		ids.append(str(entry["id"]))
		weights.append(float(entry["weight"]))
	var i: int = _streams.pick_weighted(STREAM, weights)
	if i < 0:
		return fallback_id()
	return ids[i]


## Fills [param count] Event nodes of one act without repeats.
func assign(act: int, count: int, tale_id: String, assigned: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var taken: PackedStringArray = assigned.duplicate()
	var out := PackedStringArray()
	for n: int in count:
		var id: String = pick(act, tale_id, taken)
		out.append(id)
		if id != fallback_id():
			taken.append(id)
	return out


## Every eligible event with its final weight: [{"id", "weight"}], file order.
func candidates(act: int, tale_id: String, assigned: PackedStringArray = PackedStringArray()) -> Array[Dictionary]:
	var rules: Dictionary = EventCatalogue.tale_rules(_db, tale_id)
	var pool_tag: String = str(rules["pool_tag"].get(act, ""))
	var out: Array[Dictionary] = []
	for e: Dictionary in _db.pool(&"events"):
		var id: String = str(e.get("id", ""))
		if not _eligible(e, act, tale_id, assigned, pool_tag):
			continue
		var w: float = weight_of(e, rules)
		if w > 0.0:
			out.append({"id": id, "weight": w})
	return out


## Final weight of [param event] under [param rules] (a [method EventCatalogue.tale_rules] result).
func weight_of(event: Dictionary, rules: Dictionary) -> float:
	var id: String = str(event.get("id", ""))
	var w: float = float(event.get("weight", 0))
	var seen: Variant = _flags.call(SEEN_PREFIX + id)
	if not (seen is int or seen is float) or int(seen) <= 0:
		w *= _db.balance_float("economy", "events.unseen_weight_mult", 1.0)
	w *= float(rules.get("weights", {}).get(id, 1.0))
	var weight_rules: Variant = _db.balance_value("economy", "events.weight_rules", [])
	if weight_rules is Array:
		for r: Variant in weight_rules:
			if r is Dictionary and str(r.get("event_id", "")) == id and _conditions.evaluate_all(r.get("when", [])):
				w *= float(r.get("mult", 1.0))
	return w


## Tale pins for run-map.md step 6: [{"event_id", "act", "rows": [lo, hi], "replaces"}].
func pins(tale_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if tale_id.is_empty():
		return out
	for e: Dictionary in _db.pool(&"events"):
		var place: Dictionary = EventCatalogue.placement(e)
		if EventCatalogue.tale_only(e) != tale_id or place.is_empty():
			continue
		out.append({"event_id": str(e["id"]), "act": int(place.get("act", 1)),
			"rows": place.get("rows", []), "replaces": str(place.get("replaces", "event"))})
	return out


## The fallback event id from balance.
func fallback_id() -> String:
	return _db.balance_string("economy", "events.fallback_event_id")


func _eligible(e: Dictionary, act: int, tale_id: String, assigned: PackedStringArray, pool_tag: String) -> bool:
	if EventCatalogue.is_fallback(e) or assigned.has(str(e.get("id", ""))):
		return false
	if not (e.get("acts", []) as Array).has(act):
		return false
	var owner: String = EventCatalogue.tale_only(e)
	if not owner.is_empty() and owner != tale_id:
		return false
	if not pool_tag.is_empty() and not EventCatalogue.tags(e).has(pool_tag):
		return false
	return _conditions.evaluate_all(e.get("requires", []))
