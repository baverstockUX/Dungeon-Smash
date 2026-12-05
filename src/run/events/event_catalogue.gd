class_name EventCatalogue
extends RefCounted
## Read helpers over [code]data/events.json[/code] entries and the Tale hooks
## that reshape them (events.md "Data Format", "How Tales Add Events").
##
## The shared events schema (src/core/data/schemas/events_schema.gd) has no
## fields for tags, Tale ownership, placement, per-Tale text, vignette motif or
## rounds, and the content gate rejects unknown fields, so those live in
## underscore keys that the validator skips: [code]_tags[/code],
## [code]_tale_only[/code], [code]_placement[/code], [code]_text_by_tale[/code],
## [code]_motif[/code] and, per option, [code]_round[/code]. [EventLint] checks
## them. Outcome tiers and text are validated effects ([code]great[/code],
## [code]fumble[/code], [code]narrate[/code]).
##
## Usage:
## [codeblock]
## var rules: Dictionary = EventCatalogue.tale_rules(db, "drowned_choir")
## var check: Dictionary = EventCatalogue.effective_check(event, option, 2, rules)
## [/codeblock]


## The event's tags (song_eligible, story, fallback).
static func tags(event: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for t: Variant in event.get("_tags", []):
		out.append(str(t))
	return out


## The Tale id this event belongs to, or "" for a normal event.
static func tale_only(event: Dictionary) -> String:
	var v: Variant = event.get("_tale_only")
	return str(v) if v is String else ""


## {"act": int, "rows": [lo, hi], "replaces"?: "treasure"} for Tale pins, else {}.
static func placement(event: Dictionary) -> Dictionary:
	var v: Variant = event.get("_placement")
	return v if v is Dictionary else {}


## Procedural vignette motif (cask, chest, candles, figure, table, water, bells,
## desk, chain, token, crown, notice, glass, pillar, dice).
static func motif(event: Dictionary) -> String:
	return str(event.get("_motif", "candles"))


## The event text, using the active Tale's override when there is one.
static func text_for(event: Dictionary, tale_id: String) -> String:
	var by_tale: Variant = event.get("_text_by_tale", {})
	if by_tale is Dictionary and not tale_id.is_empty() and (by_tale as Dictionary).has(tale_id):
		return str(by_tale[tale_id])
	return str(event.get("text", ""))


## The round an option belongs to (0 for events without rounds).
static func option_round(option: Dictionary) -> int:
	return int(option.get("_round", 0))


## The last round of a multi-round event (0 when it has none).
static func max_round(event: Dictionary) -> int:
	var top: int = 0
	for o: Dictionary in event.get("options", []):
		top = maxi(top, option_round(o))
	return top


## True for the fallback event (weight 0, tag fallback).
static func is_fallback(event: Dictionary) -> bool:
	return tags(event).has("fallback")


## The Tale's event rules merged from balance.economy.events.tale_rules and
## the Tale's own run_effects (event_pool_tag, event_transform, event_weight):
## {"pool_tag": {act(int): tag}, "transforms": [Dictionary], "weights": {event_id: mult}}.
static func tale_rules(db: GameDb, tale_id: String) -> Dictionary:
	var out: Dictionary = {"pool_tag": {}, "transforms": [], "weights": {}}
	if tale_id.is_empty():
		return out
	var from_balance: Variant = db.balance_value("economy", "events.tale_rules.%s" % tale_id, {})
	if from_balance is Dictionary:
		var b: Dictionary = from_balance
		var pool_tag: Variant = b.get("pool_tag", {})
		if pool_tag is Dictionary:
			for act_key: Variant in pool_tag:
				out["pool_tag"][int(str(act_key))] = str(pool_tag[act_key])
		if b.get("transform") is Dictionary:
			(out["transforms"] as Array).append(b["transform"])
		var weights: Variant = b.get("weights", {})
		if weights is Dictionary:
			for id: Variant in weights:
				out["weights"][str(id)] = float(weights[id])
	for e: Variant in db.tale(tale_id).get("run_effects", []):
		if not (e is Dictionary):
			continue
		match str(e.get("type", "")):
			"event_pool_tag":
				out["pool_tag"][int(e.get("act", 0))] = str(e.get("tag", ""))
			"event_transform":
				(out["transforms"] as Array).append(e)
			"event_weight":
				out["weights"][str(e.get("event_id", ""))] = float(e.get("mult", 1.0))
	return out


## The check an option rolls in [param act] after Tale transforms:
## {"stat": StringName, "dc": int} or {} for an option without a check.
## A transform matching the event's tag and act swaps the stat and raises the
## DC to at least dc_min (events.md "The song pool").
static func effective_check(event: Dictionary, option: Dictionary, act: int, rules: Dictionary) -> Dictionary:
	var c: Variant = option.get("check")
	if not (c is Dictionary):
		return {}
	var stat: String = str(c.get("stat", ""))
	var dc: int = int(c.get("dc", 0))
	var t: PackedStringArray = tags(event)
	for rule: Dictionary in rules.get("transforms", []):
		if t.has(str(rule.get("tag", ""))) and int(rule.get("act", act)) == act:
			stat = str(rule.get("check_stat", stat))
			dc = maxi(dc, int(rule.get("dc_min", dc)))
	return {"stat": StringName(stat), "dc": dc}


## The "great" wrapper in an option's success list, or {}.
static func great_of(option: Dictionary) -> Dictionary:
	return _wrapper(option.get("success", []), "great")


## The "fumble" wrapper in an option's failure list, or {}.
static func fumble_of(option: Dictionary) -> Dictionary:
	return _wrapper(option.get("failure", []), "fumble")


## Every effect an option can apply, tiers included (for availability rules).
static func all_effects(option: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in ["success", "failure"]:
		for e: Variant in option.get(key, []):
			if not (e is Dictionary):
				continue
			out.append(e)
			if str(e.get("type", "")) in ["great", "fumble"]:
				for inner: Variant in e.get("effects", []):
					if inner is Dictionary:
						out.append(inner)
	return out


## The effects to apply for [param tier] (success, great, failure, fumble).
static func effects_for_tier(option: Dictionary, tier: StringName) -> Array:
	var success_tier: bool = tier == &"success" or tier == &"great"
	var base: Array = option.get("success", []) if success_tier else option.get("failure", [])
	var flat: Array = []
	for e: Variant in base:
		if e is Dictionary and str(e.get("type", "")) in ["great", "fumble"]:
			continue
		flat.append(e)
	var wrapper: Dictionary = great_of(option) if tier == &"great" else (fumble_of(option) if tier == &"fumble" else {})
	if wrapper.is_empty():
		return flat
	var extra: Array = wrapper.get("effects", [])
	return extra.duplicate() if bool(wrapper.get("replace", false)) else flat + extra


static func _wrapper(list: Variant, type: String) -> Dictionary:
	if list is Array:
		for e: Variant in list:
			if e is Dictionary and str(e.get("type", "")) == type:
				return e
	return {}
