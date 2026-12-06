class_name NarrativeEffects
extends RefCounted
## Effect types used by narrative and meta data: dialogue line effects, Tale
## run effects, Fortune rows, forge upgrades and backgrounds
## (dialogue-and-story.md, tales.md, tavern-hub.md, meta-progression.md).
##
## Registered once at boot from [method Composition.register_effects]. Every
## handler is static and reads only the [EffectContext]: [code]ctx.run[/code]
## (a [RunData]) for run-start effects, [code]ctx.profile[/code] for unlocks and
## [code]ctx.extra["flags"][/code] (a [FlagStore]) for story flags. A handler
## whose target is missing from the context does nothing, so the same data can
## be validated at boot and applied later.
##
## Run modifiers are written to [code]RunData.run_flags["mod.<key>"][/code] as
## [code]{"value": int, "act": int, "uses": int}[/code] (act 0 means every act,
## uses 0 means unlimited). Systems that own the behaviour read them; see
## [method run_modifier].
##
## Usage:
## [codeblock]
## NarrativeEffects.register(GameData.effects)
## var ctx := EffectContext.new(db, streams)
## ctx.run = run
## GameData.effects.apply_all(band["effects"], ctx)
## [/codeblock]

## Prefix of run modifier keys inside [member RunData.run_flags].
const MOD_PREFIX: String = "mod."
## run_flags key holding pending relic grants that need a choice screen.
const PENDING_RELICS: String = "pending.relic_choices"
## run_flags key holding a pending spell scroll when the spell slot is full.
const PENDING_SCROLL: String = "pending.spell_scroll"
## The four stats a background or effect may raise.
const STATS: Array[String] = ["might", "finesse", "wits", "charm"]


## Registers every narrative and meta effect type into [param registry].
static func register(registry: EffectRegistry) -> void:
	registry.register(&"set_story_flag", _set_flag, {"flag": {"type": "flag"}, "value": {"type": "any"}})
	registry.register(&"add_story_flag", _add_flag, {"flag": {"type": "flag"}, "amount": {"type": "int"}})
	registry.register(&"start_gold", _start_gold, {"amount": {"type": "int"}})
	registry.register(&"start_luck", _start_luck, {"amount": {"type": "int"}})
	registry.register(&"set_luck", _set_luck, {"value": {"type": "int", "min": 0}})
	registry.register(&"start_max_hp", _start_max_hp, {"amount": {"type": "int"}})
	registry.register(&"start_hp_pct", _start_hp_pct, {"pct": {"type": "int", "min": 1, "max": 100}})
	registry.register(&"run_modifier", _run_modifier, {
		"key": {"type": "string"}, "value": {"type": "int"},
		"act": {"type": "int", "min": 0, "max": 3, "optional": true},
		"uses": {"type": "int", "min": 0, "optional": true},
	})
	registry.register(&"start_relic", _start_relic, {
		"rarity": {"type": "enum", "values": ["common", "uncommon", "rare"]},
		"choice": {"type": "int", "min": 1, "max": 3, "optional": true},
	})
	registry.register(&"start_spell_scroll", _start_spell_scroll, {})
	registry.register(&"start_consumable", _start_consumable, {"item": {"type": "string"}})
	registry.register(&"stat_bonus", _stat_bonus, {"stat": {"type": "enum", "values": STATS}, "amount": {"type": "int"}})
	registry.register(&"unlock", _unlock, {"category": {"type": "string"}, "item": {"type": "string"}})
	registry.register(&"tale_progress", _tale_progress, {"key": {"type": "string"}, "amount": {"type": "int", "optional": true}})


## Reads a run modifier written by [code]run_modifier[/code] effects.
## Returns [code]{"value": 0, "act": 0, "uses": 0}[/code] when absent.
## [codeblock]
## var pct: int = NarrativeEffects.run_modifier(run, "merchant_price_pct")["value"]
## [/codeblock]
static func run_modifier(run: RunData, key: String) -> Dictionary:
	var v: Variant = run.run_flags.get(MOD_PREFIX + key)
	if v is Dictionary:
		return v
	return {"value": 0, "act": 0, "uses": 0}


# ---------------------------------------------------------------- handlers

static func _flags(ctx: EffectContext) -> FlagStore:
	return ctx.extra.get("flags") as FlagStore


static func _run(ctx: EffectContext) -> RunData:
	return ctx.run as RunData


static func _set_flag(effect: Dictionary, ctx: EffectContext) -> void:
	var store := _flags(ctx)
	if store != null:
		store.set_value(str(effect["flag"]), effect.get("value"))
	elif ctx.profile != null:
		ctx.profile.set_flag(str(effect["flag"]), effect.get("value"))


static func _add_flag(effect: Dictionary, ctx: EffectContext) -> void:
	var store := _flags(ctx)
	if store != null:
		store.add(str(effect["flag"]), int(effect.get("amount", 1)))


static func _start_gold(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run != null:
		run.gold = maxi(0, run.gold + int(effect.get("amount", 0)))


static func _luck_max(ctx: EffectContext) -> int:
	if ctx.db == null:
		return 3
	var fallback: int = ctx.db.balance_int("meta", "fortune.luck_max", 3)
	return ctx.db.balance_int("luck", "luck_max", fallback)


static func _start_luck(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run != null:
		run.luck = clampi(run.luck + int(effect.get("amount", 0)), 0, _luck_max(ctx))


static func _set_luck(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run != null:
		run.luck = clampi(int(effect.get("value", 0)), 0, _luck_max(ctx))


static func _start_max_hp(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run == null:
		return
	var amount: int = int(effect.get("amount", 0))
	run.max_hp = maxi(1, run.max_hp + amount)
	run.hp = clampi(run.hp + amount, 1, run.max_hp)
	# Kept as a flat bonus so RunFlow's max HP refresh (level ups, relics)
	# does not undo it (Progression.refresh_max_hp reads max_hp_flat).
	run.run_stats["max_hp_flat"] = int(run.run_stats.get("max_hp_flat", 0)) + amount


static func _start_hp_pct(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run != null:
		run.hp = clampi(run.max_hp * int(effect.get("pct", 100)) / 100, 1, maxi(1, run.max_hp))


static func _run_modifier(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run == null:
		return
	var key: String = MOD_PREFIX + str(effect["key"])
	var current: Dictionary = run.run_flags.get(key, {"value": 0, "act": 0, "uses": 0})
	run.run_flags[key] = {
		"value": int(current.get("value", 0)) + int(effect.get("value", 0)),
		"act": int(effect.get("act", current.get("act", 0))),
		"uses": int(effect.get("uses", current.get("uses", 0))),
	}


static func _start_relic(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run == null:
		return
	var rarity: String = str(effect.get("rarity", "common"))
	var choice: int = int(effect.get("choice", 1))
	var picked: String = ""
	if choice <= 1 and ctx.db != null and ctx.rng != null and ctx.rng.is_running():
		picked = _pick_relic(ctx, run, rarity)
	if picked.is_empty():
		var pending: Array = run.run_flags.get(PENDING_RELICS, [])
		pending.append({"rarity": rarity, "choice": choice, "source": String(ctx.source)})
		run.run_flags[PENDING_RELICS] = pending
	else:
		run.relics.append({"id": picked, "state": {}})


static func _pick_relic(ctx: EffectContext, run: RunData, rarity: String) -> String:
	var owned: Dictionary = {}
	for r: Dictionary in run.relics:
		owned[str(r.get("id", ""))] = true
	var ids: Array[String] = []
	var weights: Array = []
	for e: Dictionary in ctx.db.pool(&"relics"):
		if str(e.get("rarity", "")) != rarity or owned.has(str(e["id"])):
			continue
		if (e.get("tags", []) as Array).has("tale_only"):
			continue
		ids.append(str(e["id"]))
		weights.append(float(e.get("pool_weight", 1.0)))
	var i: int = ctx.rng.pick_weighted(&"loot", weights)
	return ids[i] if i >= 0 else ""


static func _start_spell_scroll(_effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run == null:
		return
	var picked: String = ""
	if ctx.db != null and ctx.rng != null and ctx.rng.is_running():
		var ids: Array[String] = []
		var weights: Array = []
		for e: Dictionary in ctx.db.pool(&"spells"):
			if str(e["id"]) != run.spell_id:
				ids.append(str(e["id"]))
				weights.append(1.0)
		var i: int = ctx.rng.pick_weighted(&"loot", weights)
		picked = ids[i] if i >= 0 else ""
	if picked.is_empty() or not run.spell_id.is_empty():
		run.run_flags[PENDING_SCROLL] = picked if not picked.is_empty() else "random"
	else:
		run.spell_id = picked


static func _start_consumable(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run == null:
		return
	var item: String = str(effect.get("item", ""))
	for i: int in run.consumables.size():
		if run.consumables[i] == null:
			run.consumables[i] = item
			return
	run.consumables.append(item)


static func _stat_bonus(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run == null:
		return
	var stat: String = str(effect.get("stat", ""))
	run.stat_mods[stat] = int(run.stat_mods.get(stat, 0)) + int(effect.get("amount", 0))


static func _unlock(effect: Dictionary, ctx: EffectContext) -> void:
	if ctx.profile != null:
		ctx.profile.unlock(StringName(str(effect.get("category", ""))), str(effect.get("item", "")))


static func _tale_progress(effect: Dictionary, ctx: EffectContext) -> void:
	var run := _run(ctx)
	if run != null:
		TaleTracker.add_progress_to(run, str(effect.get("key", "")), int(effect.get("amount", 1)))
