class_name TaleRules
extends RefCounted
## Read-only view of one Tale's run modifiers for the systems that apply them
## (tales.md, Core Rules 4 and the per-Tale "Changes"): run map (boss swaps,
## inserted events and their rows), enemies (weight multipliers, swaps), rooms
## (room tags) and run start (run effects).
##
## Validated fields come from the schema (boss_overrides, extra_event_ids,
## room_tags, run_effects). Fields that the schema does not hold yet are
## underscore fields in tales.json (ignored by the validator):
## [code]_planned_boss_overrides[/code], [code]_planned_events[/code]
## ({event_id: {"act", "rows": [min, max]}}), [code]_enemy_weight_mult[/code],
## [code]_enemy_swaps[/code], [code]_event_pool[/code], [code]_elite_overrides[/code].
## A planned id is used only when it exists in game data, so a Tale never
## points at content that is not built yet.
##
## Usage:
## [codeblock]
## var rules := TaleRules.new(db, run.tale_id)
## var boss: String = rules.boss_for_act(1, "cellar_warden")
## var w: float = rules.enemy_weight_mult("rat_swarm")   # 2.0 under The Rat Court's Wager
## [/codeblock]

var _db: GameDb
var _tale: Dictionary


func _init(db: GameDb, tale_id: String) -> void:
	_db = db
	_tale = db.tale(tale_id)


## The Tale entry, or {} when no Tale is active.
func tale() -> Dictionary:
	return _tale


## True when a Tale is active.
func is_active() -> bool:
	return not _tale.is_empty()


## The boss id for [param act]: the Tale's override when it exists in
## enemies.json, else [param default_boss].
func boss_for_act(act: int, default_boss: String) -> String:
	var key: String = "act%d" % act
	var v: String = str(_tale.get("boss_overrides", {}).get(key, ""))
	if v.is_empty():
		v = str(_tale.get("_planned_boss_overrides", {}).get(key, ""))
	return v if not v.is_empty() and _db.has_entry(&"enemies", v) else default_boss


## The elite id for a named slot such as "act2_first", or [param default_elite].
func elite_override(slot: String, default_elite: String) -> String:
	var v: String = str(_tale.get("_elite_overrides", {}).get(slot, ""))
	return v if not v.is_empty() and _db.has_entry(&"enemies", v) else default_elite


## Inserted events that exist in events.json:
## [code][{"event_id": "brewer_barrels", "act": 1, "rows": [2, 2]}][/code].
func inserted_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var planned: Dictionary = _tale.get("_planned_events", {})
	var ids: Array = (_tale.get("extra_event_ids", []) as Array).duplicate()
	for id: String in planned:
		if not ids.has(id):
			ids.append(id)
	for id: Variant in ids:
		var key: String = str(id)
		if not _db.has_entry(&"events", key):
			continue
		var place: Dictionary = planned.get(key, {})
		out.append({"event_id": key, "act": int(place.get("act", 1)), "rows": place.get("rows", [1, 7])})
	return out


## Inserted events for one act.
func inserted_events_for_act(act: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in inserted_events():
		if int(e["act"]) == act:
			out.append(e)
	return out


## Spawn weight multiplier for [param enemy_id] (1.0 when the Tale leaves it alone).
func enemy_weight_mult(enemy_id: String) -> float:
	return float(_tale.get("_enemy_weight_mult", {}).get(enemy_id, 1.0))


## The enemy that replaces [param enemy_id] under this Tale, when it exists.
func enemy_swap(enemy_id: String) -> String:
	var v: String = str(_tale.get("_enemy_swaps", {}).get(enemy_id, ""))
	return v if not v.is_empty() and _db.has_entry(&"enemies", v) else enemy_id


## Event pool name for [param act] ("song" for The Drowned Choir), or "".
func event_pool(act: int) -> String:
	return str(_tale.get("_event_pool", {}).get("act%d" % act, ""))


## Room theme tags (["ember"] for The Ember Wedding).
func room_tags() -> Array:
	return _tale.get("room_tags", [])


## The Tale's opening line for the act boss, or "".
func boss_line() -> String:
	return str(_tale.get("_boss_line", ""))


## Applies the Tale's run_effects to [param run] at run start. Returns the
## number applied.
func apply_run_effects(run: RunData, registry: EffectRegistry, streams: RngStreams = null) -> int:
	if not is_active():
		return 0
	var ctx := EffectContext.new(_db, streams)
	ctx.run = run
	ctx.source = StringName("tale:%s" % _tale["id"])
	return registry.apply_all(_tale.get("run_effects", []), ctx)
