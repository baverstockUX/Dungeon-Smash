class_name EventEffects
extends RefCounted
## Registers the events and run-economy effect vocabulary (events.md "Effects
## Vocabulary", game-data.md rule 3, run-economy.md Consumables) into the
## shared [EffectRegistry]. Called once from [method Composition.register_effects].
##
## Handlers change the run model ([code]ctx.run[/code], a [RunData]) and the
## profile ([code]ctx.profile[/code]) directly. Things a view must act on are
## left in [member EffectContext.extra]:
## [codeblock]
## "log": Array[String]            # player-facing reward lines ("+45 gold")
## "narration": Array[String]      # outcome text from narrate effects
## "start_fight": {"tag", "budget"}  # RunFlow routes to a Fight room
## "map_effects": Array[String]    # e.g. "free_next_row" (also in run_flags)
## "pending": Array[Dictionary]    # choices the view must offer, see resolve_pending()
## "realtime": Array[Dictionary]   # mana, buff and throw intents for the player view
## [/codeblock]
## Optional inputs in extra: "stat_values" {stat: effective modifier} for the
## +5 cap, and "health" (a live [Health]) to heal or hurt in combat.
##
## Usage:
## [codeblock]
## EventEffects.register(GameData.effects)
## var ctx := EventEffects.make_context(db, streams, run, profile, &"event:a1_strongbox")
## GameData.effects.apply_all(option["success"], ctx)
## [/codeblock]

const SEC: String = "economy"
const CONDITIONS_KEY: String = "conditions"
const RUN_PREFIX: String = "run."
const TALE_PROGRESS_PREFIX: String = "run.tale_progress."
## The run-scoped family as tales.json conditions spell it (TaleTracker).
const TALE_PROGRESS_SHORT: String = "tale_progress."
const STAT_NAMES: Array[String] = ["might", "finesse", "wits", "charm"]
const RARITY_VALUES: Array[String] = ["common", "uncommon", "rare"]


## Registers every type this module owns. Replaces earlier registrations of
## the same names (the registry warns), so the last owner wins.
static func register(registry: EffectRegistry) -> void:
	var amount_int: Dictionary = {"amount": {"type": "int"}}
	var pct: Dictionary = {"pct": {"type": "number", "min": 0, "max": 100}}
	registry.register(&"gold", _gold, {"amount": {"type": "int", "min": 0}, "act_scaled": {"type": "bool", "optional": true}})
	registry.register(&"lose_gold", _lose_gold, {"amount": {"type": "int", "min": 0}, "or_damage_pct": {"type": "number", "min": 0, "max": 100, "optional": true}})
	registry.register(&"heal_pct", _heal_pct, pct)
	registry.register(&"heal", _heal, {"amount": {"type": "int", "min": 0, "optional": true}, "pct": {"type": "number", "min": 0, "max": 100, "optional": true}})
	registry.register(&"damage_pct", _damage_pct, pct)
	registry.register(&"max_hp", _max_hp, amount_int)
	registry.register(&"xp", _xp, {"amount": {"type": "int", "min": 0}})
	registry.register(&"luck", _luck, amount_int)
	registry.register(&"relic", _relic, {"rarity": {"type": "enum", "values": RARITY_VALUES, "optional": true}, "id": {"type": "string", "optional": true}})
	registry.register(&"lose_relic", _lose_relic, {"rarity": {"type": "enum", "values": RARITY_VALUES}})
	registry.register(&"consumable", _consumable, {"id": {"type": "ref", "to": "consumables"}, "count": {"type": "int", "min": 1, "optional": true}})
	registry.register(&"spell_scroll", _spell_scroll, {"mode": {"type": "enum", "values": ["random", "choice_of_2"]}})
	registry.register(&"condition", _condition, {"id": {"type": "string"}})
	registry.register(&"stat_run", _stat_run, {"stat": {"type": "enum", "values": STAT_NAMES + ["choice"]}, "amount": {"type": "int", "optional": true}})
	registry.register(&"set_flag", _set_flag, {"flag": {"type": "string"}, "value": {"type": "any", "optional": true}, "inc": {"type": "int", "optional": true}})
	registry.register(&"start_fight", _start_fight, {"tag": {"type": "string"}, "budget": {"type": "int", "min": 1}})
	registry.register(&"map_effect", _map_effect, {"effect": {"type": "enum", "values": ["free_next_row"]}})
	registry.register(&"weapon_upgrade", _weapon_upgrade, {"amount": {"type": "int", "min": 1, "optional": true}})
	registry.register(&"nothing", _nothing, {})
	registry.register(&"narrate", _narrate, {"text": {"type": "string"}})
	# Outcome tiers: EventRunner applies the inner list on a great or fumble; outside a check they do nothing.
	registry.register(&"great", _nothing, {"effects": {"type": "effects"}, "min_total": {"type": "int", "optional": true}, "replace": {"type": "bool", "optional": true}})
	registry.register(&"fumble", _nothing, {"effects": {"type": "effects"}, "replace": {"type": "bool", "optional": true}})
	# Consumables used in real time: intents for the player view.
	registry.register(&"mana", _realtime, amount_int)
	registry.register(&"buff", _realtime, {"id": {"type": "string"}, "value": {"type": "number"}, "seconds": {"type": "number", "min": 0}})
	registry.register(&"throw", _realtime, {"id": {"type": "string"}, "damage": {"type": "int"}, "damage_per_act": {"type": "int", "optional": true}, "radius": {"type": "number"}, "range": {"type": "number"}})
	registry.register(&"charges", _nothing, {"count": {"type": "int", "min": 1}, "use_s": {"type": "number", "optional": true}})
	# Tale run effects read by EventPicker (tales.md "How Tales Add Events").
	registry.register(&"event_pool_tag", _nothing, {"act": {"type": "int", "min": 1, "max": 3}, "tag": {"type": "string"}})
	registry.register(&"event_transform", _nothing, {"tag": {"type": "string"}, "act": {"type": "int", "min": 1, "max": 3}, "check_stat": {"type": "enum", "values": STAT_NAMES}, "dc_min": {"type": "int", "min": 1, "max": 30}})
	registry.register(&"event_weight", _nothing, {"event_id": {"type": "ref", "to": "events"}, "mult": {"type": "number", "min": 0}})


## A context for applying event or economy effects to [param run].
static func make_context(db: GameDb, streams: RngStreams, run: RunData, profile: ProfileData, source: StringName) -> EffectContext:
	var ctx := EffectContext.new(db, streams)
	ctx.run = run
	ctx.profile = profile
	ctx.source = source
	ctx.extra = {"log": [], "narration": [], "pending": [], "realtime": [], "map_effects": [], "xp": 0}
	return ctx


## Applies the player's pick for a pending choice left by stat_run or
## spell_scroll. [param pick] is a stat name or a spell id.
static func resolve_pending(pending: Dictionary, pick: String, ctx: EffectContext) -> bool:
	var run: RunData = ctx.run as RunData
	if not (pending.get("options", []) as Array).has(pick):
		return false
	match str(pending.get("kind", "")):
		"stat_run":
			var amount: int = int(pending.get("amount", 1))
			run.stat_mods[pick] = int(run.stat_mods.get(pick, 0)) + amount
			_log(ctx, "+%d %s for this night" % [amount, pick.capitalize()])
		"spell_scroll":
			run.spell_id = pick
			_log(ctx, "New spell: %s" % str(ctx.db.spell(pick).get("name", pick)))
		_:
			return false
	return true


## The active conditions {id: remaining} on [param run].
static func conditions(run: RunData) -> Dictionary:
	return run.run_flags.get(CONDITIONS_KEY, {})


## Removes a single-use condition (Inspired after the next check).
static func consume_condition(run: RunData, condition_id: String) -> void:
	var c: Dictionary = conditions(run)
	if c.has(condition_id):
		c.erase(condition_id)
		run.run_flags[CONDITIONS_KEY] = c


## Reads a flag for conditions: run.* keys from the run, others from the
## profile with the registered default (flags.json) when unset.
static func read_flag(db: GameDb, run: RunData, profile: ProfileData, flag: String) -> Variant:
	if flag.begins_with(TALE_PROGRESS_SHORT):
		flag = "run." + flag
	if flag.begins_with(TALE_PROGRESS_PREFIX):
		return run.tale_progress.get(flag.trim_prefix(TALE_PROGRESS_PREFIX), _default(db, flag))
	if flag.begins_with(RUN_PREFIX):
		return run.run_flags.get(flag.trim_prefix(RUN_PREFIX), _default(db, flag))
	if profile == null:
		return _default(db, flag)
	return profile.get_flag(flag, _default(db, flag))


## True for true, non-zero numbers and non-empty strings (tale progress keys are ints).
static func truthy(v: Variant) -> bool:
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	if v is String:
		return not (v as String).is_empty()
	return false


static func _default(db: GameDb, flag: String) -> Variant:
	return db.flag_def(flag).get("default") if db != null else null


# --- handlers ---------------------------------------------------------------

static func _gold(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var n: int = EconomyRules.other_gold(ctx.db, run, int(e.get("amount", 0)), bool(e.get("act_scaled", false)))
	Wallet.new(run).add(n)
	_log(ctx, "+%d gold" % n)


static func _lose_gold(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var amount: int = int(e.get("amount", 0))
	if run.gold < amount and e.has("or_damage_pct"):
		_damage_pct({"pct": e["or_damage_pct"]}, ctx)
		return
	var taken: int = Wallet.new(run).take_up_to(amount)
	_log(ctx, "-%d gold" % taken)


static func _heal_pct(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	_heal_amount(ctx, floori(float(run.max_hp) * float(e.get("pct", 0)) / 100.0))


static func _heal(e: Dictionary, ctx: EffectContext) -> void:
	if e.has("pct"):
		_heal_pct(e, ctx)
	else:
		_heal_amount(ctx, int(e.get("amount", 0)))


static func _heal_amount(ctx: EffectContext, amount: int) -> void:
	var run: RunData = ctx.run as RunData
	var before: int = run.hp
	run.hp = mini(run.max_hp, run.hp + maxi(amount, 0))
	var health: Variant = ctx.extra.get("health")
	if health is Health:
		(health as Health).heal(amount)
		run.hp = (health as Health).hp
	_log(ctx, "Healed %d HP" % (run.hp - before))


## Event damage is never lethal (events.md rule 6) and never above max_damage_pct.
static func _damage_pct(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var p: float = minf(float(e.get("pct", 0)), ctx.db.balance_float(SEC, "events.max_damage_pct"))
	var dmg: int = maxi(1, floori(float(run.max_hp) * p / 100.0))
	var before: int = run.hp
	run.hp = maxi(1, run.hp - dmg)
	_log(ctx, "-%d HP" % (before - run.hp))


static func _max_hp(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var amount: int = int(e.get("amount", 0))
	var floor_hp: int = ctx.db.balance_int(SEC, "events.max_hp_floor")
	var before: int = run.max_hp
	run.max_hp = maxi(floor_hp, run.max_hp + amount) if amount < 0 else run.max_hp + amount
	var delta: int = run.max_hp - before
	# Kept as a flat bonus so RunFlow's max HP refresh does not undo it.
	run.run_stats["max_hp_flat"] = int(run.run_stats.get("max_hp_flat", 0)) + delta
	if delta > 0:
		run.hp += delta
	run.hp = clampi(run.hp, 1, run.max_hp)
	_log(ctx, "%+d max HP" % delta)


## In an event context the XP is collected in [code]extra["xp"][/code] and
## handed to RunFlow.complete_node, which applies level-ups; elsewhere it is
## added to the run directly.
static func _xp(e: Dictionary, ctx: EffectContext) -> void:
	var amount: int = int(e.get("amount", 0))
	if ctx.extra.has("xp"):
		ctx.extra["xp"] = int(ctx.extra["xp"]) + amount
	else:
		(ctx.run as RunData).xp += amount
	_log(ctx, "+%d XP" % amount)


static func _luck(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var cap: int = EconomyRules.luck_cap(ctx.db)
	var before: int = run.luck
	run.luck = clampi(run.luck + int(e.get("amount", 0)), 0, cap)
	if run.luck == before and int(e.get("amount", 0)) > 0:
		_log(ctx, "Luck full")
	else:
		_log(ctx, "%+d Luck" % (run.luck - before))


static func _relic(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var draw := RelicDraw.new(ctx.db, ctx.rng)
	var id: String = str(e.get("id", ""))
	if id.is_empty() or not ctx.db.has_entry(&"relics", id) or EconomyRules.owns_relic(run, id):
		if not id.is_empty() and not ctx.db.has_entry(&"relics", id):
			push_warning("EventEffects: relic '%s' is not in relics.json; drawing by rarity" % id)
		var rarity: String = str(e.get("rarity", ""))
		id = draw.draw_rarity(rarity, run) if not rarity.is_empty() else draw.draw_for_source(&"event", run)
	if id.is_empty():
		_gold({"amount": draw.empty_pool_gold(run)}, ctx)
		return
	RelicDraw.grant(run, id)
	_log(ctx, "Relic: %s" % str(ctx.db.relic(id).get("name", id)))


static func _lose_relic(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var matching: Array[int] = []
	for i: int in run.relics.size():
		if str(ctx.db.relic(str(run.relics[i].get("id", ""))).get("rarity", "")) == str(e.get("rarity", "")):
			matching.append(i)
	if matching.is_empty():
		return
	var idx: int = matching[ctx.rng.range_int(RelicDraw.STREAM, 0, matching.size() - 1)]
	var lost: String = str(run.relics[idx].get("id", ""))
	run.relics.remove_at(idx)
	_log(ctx, "Lost: %s" % str(ctx.db.relic(lost).get("name", lost)))


static func _consumable(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var id: String = str(e.get("id", ""))
	var belt := Belt.new(ctx.db, run, int(ctx.extra.get("belt_pouch_level", 0)))
	var name: String = str(ctx.db.consumable(id).get("name", id))
	for i: int in int(e.get("count", 1)):
		if belt.add(id):
			_log(ctx, "+1 %s" % name)
		else:
			_log(ctx, "Belt full: %s left behind" % name)


static func _spell_scroll(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var pool: Array[String] = []
	for s: Dictionary in ctx.db.pool(&"spells"):
		if str(s.get("id", "")) != run.spell_id:
			pool.append(str(s.get("id", "")))
	if pool.is_empty():
		return
	if str(e.get("mode", "random")) == "choice_of_2" and pool.size() > 1:
		var first: int = ctx.rng.range_int(RelicDraw.STREAM, 0, pool.size() - 1)
		var a: String = pool[first]
		pool.remove_at(first)
		var b: String = pool[ctx.rng.range_int(RelicDraw.STREAM, 0, pool.size() - 1)]
		_list(ctx, "pending").append({"kind": "spell_scroll", "options": [a, b], "prompt": "Choose a spell scroll"})
		return
	var pick: String = pool[ctx.rng.range_int(RelicDraw.STREAM, 0, pool.size() - 1)]
	resolve_pending({"kind": "spell_scroll", "options": [pick]}, pick, ctx)


static func _condition(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var id: String = str(e.get("id", ""))
	var def: Dictionary = ctx.db.balance_value(SEC, "events.conditions.%s" % id, {})
	var c: Dictionary = conditions(run)
	var remaining: int = -1
	for key: String in ["rooms", "uses", "nodes"]:
		if def.has(key):
			remaining = int(def[key])
	c[id] = remaining
	run.run_flags[CONDITIONS_KEY] = c
	_log(ctx, str(def.get("name", id.capitalize())))


static func _stat_run(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var cap: int = ctx.db.balance_int(SEC, "events.stat_cap")
	var values: Dictionary = ctx.extra.get("stat_values", {})
	var open: Array[String] = []
	for s: String in STAT_NAMES:
		if int(values.get(s, int(run.stat_mods.get(s, 0)))) < cap:
			open.append(s)
	var stat: String = str(e.get("stat", "choice"))
	var pending: Dictionary = {"kind": "stat_run", "amount": int(e.get("amount", 1)), "options": open, "prompt": "Choose a stat to raise"}
	if stat == "choice":
		if not open.is_empty():
			_list(ctx, "pending").append(pending)
	elif open.has(stat):
		resolve_pending(pending, stat, ctx)


static func _set_flag(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var flag: String = str(e.get("flag", ""))
	if flag.begins_with(TALE_PROGRESS_SHORT):
		flag = "run." + flag
	var value: Variant = e.get("value", true)
	if e.has("inc"):
		var current: Variant = read_flag(ctx.db, run, ctx.profile, flag)
		value = (int(current) if (current is int or current is float) else 0) + int(e["inc"])
	if flag.begins_with(TALE_PROGRESS_PREFIX):
		run.tale_progress[flag.trim_prefix(TALE_PROGRESS_PREFIX)] = value
	elif flag.begins_with(RUN_PREFIX):
		run.run_flags[flag.trim_prefix(RUN_PREFIX)] = value
	elif ctx.profile != null:
		ctx.profile.set_flag(flag, value)
	var changed: Array = ctx.extra.get("flags_changed", [])
	changed.append(flag)
	ctx.extra["flags_changed"] = changed


static func _start_fight(e: Dictionary, ctx: EffectContext) -> void:
	ctx.extra["start_fight"] = {"tag": str(e.get("tag", "")), "budget": int(e.get("budget", 1))}
	_log(ctx, "A fight!")


static func _map_effect(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var effect: String = str(e.get("effect", ""))
	run.run_flags["map." + effect] = true
	_list(ctx, "map_effects").append(effect)
	_log(ctx, "The next door opens freely")


static func _weapon_upgrade(e: Dictionary, ctx: EffectContext) -> void:
	var run: RunData = ctx.run as RunData
	var top: int = ctx.db.balance_int(SEC, "hearth.weapon_tier_max")
	var before: int = run.weapon_tier
	run.weapon_tier = mini(top, run.weapon_tier + int(e.get("amount", 1)))
	_log(ctx, "Weapon tier %d" % run.weapon_tier if run.weapon_tier > before else "Weapon already at its best")


static func _narrate(e: Dictionary, ctx: EffectContext) -> void:
	_list(ctx, "narration").append(str(e.get("text", "")))


static func _realtime(e: Dictionary, ctx: EffectContext) -> void:
	_list(ctx, "realtime").append(e.duplicate())


static func _nothing(_e: Dictionary, _ctx: EffectContext) -> void:
	pass


static func _log(ctx: EffectContext, text: String) -> void:
	_list(ctx, "log").append(text)


## The Array stored under [param key] in ctx.extra, created when missing.
static func _list(ctx: EffectContext, key: String) -> Array:
	if not (ctx.extra.get(key) is Array):
		ctx.extra[key] = []
	return ctx.extra[key]
