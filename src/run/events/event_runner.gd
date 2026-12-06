class_name EventRunner
extends RefCounted
## Runs one event (events.md "States and Transitions"):
## CLOSED -> OPEN -> (choose) ROLLED -> (Luck reroll)* -> RESOLVED -> CLOSED,
## or OPEN -> RESOLVED for a choice without a check. Multi-round events
## (Dealer's Table) return to OPEN for the next round.
##
## Option availability (rule 3 and Edge Cases) is derived from costs,
## [code]requires[/code] and the option's own effects (a lose_relic needs a
## matching relic, a max HP loss needs headroom above the floor, a stat raise
## needs a stat below the cap, a free row needs a row left). Checks roll
## through [method D20.roll_check]; outcomes apply through the [EffectRegistry].
##
## Usage:
## [codeblock]
## var runner := EventRunner.new(db, streams, run, profile, GameData.effects, D20.new(streams), RunState.flow.stat)
## runner.open("a1_strongbox", run.tale_id)
## var roll: RollResult = runner.choose(&"pick")      # null for a choice without a check
## if roll and runner.can_reroll(): roll = runner.reroll()
## var outcome: Dictionary = runner.resolve()
## [/codeblock]

## Emitted after an outcome's effects are applied.
signal outcome_applied(outcome: Dictionary)

enum State { CLOSED, OPEN, ROLLED, RESOLVED }

const SEC: String = "economy"
const LEAVE_PREFIXES: Array[String] = ["leave", "fold"]

var state: State = State.CLOSED
var event_id: String = ""
var current_round: int = 0

var _db: GameDb
var _streams: RngStreams
var _run: RunData
var _profile: ProfileData
var _registry: EffectRegistry
var _d20: D20
var _stat_of: Callable
var _event: Dictionary = {}
var _tale_id: String = ""
var _rules: Dictionary = {}
var _conditions: ConditionEvaluator
var _option: Dictionary = {}
var _check: Dictionary = {}
var _roll: RollResult = null
var _last_ctx: EffectContext = null
var _rolled_any: bool = false
var _outcomes: Array[Dictionary] = []


## [param stat_of]: func(stat: StringName) -> int, the effective stat modifier
## ([method RunFlow.stat] in the game, a fake in tests).
func _init(db: GameDb, streams: RngStreams, run: RunData, profile: ProfileData, registry: EffectRegistry, d20: D20, stat_of: Callable) -> void:
	_db = db
	_streams = streams
	_run = run
	_profile = profile
	_registry = registry
	_d20 = d20
	_stat_of = stat_of
	_conditions = ConditionEvaluator.new(func(f: String) -> Variant: return EventEffects.read_flag(db, run, profile, f))


## Opens [param id]. Returns false (and stays CLOSED) for an unknown id.
func open(id: String, tale_id: String = "") -> bool:
	_event = _db.event(id)
	if _event.is_empty():
		return false
	event_id = id
	_tale_id = tale_id
	_rules = EventCatalogue.tale_rules(_db, tale_id)
	current_round = 1 if EventCatalogue.max_round(_event) > 0 else 0
	_outcomes.clear()
	_rolled_any = false
	state = State.OPEN
	return true


## The open event's data entry.
func event() -> Dictionary:
	return _event


## Title shown on the scene card.
func title() -> String:
	return str(_event.get("title", ""))


## Body text, with the active Tale's override.
func text() -> String:
	return EventCatalogue.text_for(_event, _tale_id)


## The options of the current round, in data order.
func options() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o: Dictionary in _event.get("options", []):
		if EventCatalogue.option_round(o) == current_round:
			out.append(o)
	return out


## One view model per option of the current round:
## {"id", "text", "available", "reason", "cost_gold", "has_check", "stat", "dc",
##  "dc_name", "modifier", "parts", "advantage", "need", "chance", "chance_luck",
##  "chance_great", "label", "risky_fight", "warn_low_hp"}.
func option_views() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o: Dictionary in options():
		out.append(option_view(o))
	return out


## View model for one option (see [method option_views]).
func option_view(o: Dictionary) -> Dictionary:
	var reason: String = unavailable_reason(o)
	var v: Dictionary = {"id": str(o.get("id", "")), "text": str(o.get("text", "")), "available": reason.is_empty(),
		"reason": reason, "cost_gold": int(o.get("cost", {}).get("gold", 0)), "has_check": false,
		"risky_fight": _has_effect(o, "start_fight")}
	v["warn_low_hp"] = v["risky_fight"] and _run.max_hp > 0 and \
		float(_run.hp) / float(_run.max_hp) * 100.0 < _db.balance_float(SEC, "events.low_hp_warning_pct")
	var c: Dictionary = EventCatalogue.effective_check(_event, o, _run.act, _rules)
	if c.is_empty():
		v["label"] = str(v["text"])
		return v
	var mods: Dictionary = check_modifiers(c["stat"])
	var dc: int = int(c["dc"])
	var mod: int = int(mods["modifier"])
	var adv: int = int(mods["advantage"])
	var p: float = D20.chance(mod, dc, adv)
	var k: int = mini(_run.luck, 1)
	v.merge({"has_check": true, "stat": c["stat"], "dc": dc, "dc_name": dc_name(dc),
		"modifier": mod, "parts": mods["parts"], "advantage": adv, "need": EconomyRules.need(mod, dc), "chance": p,
		"chance_luck": 1.0 - pow(1.0 - p, k + 1), "chance_great": D20.chance(mod, great_threshold(o, dc), adv)}, true)
	v["label"] = "%s %d: need %d+, %d%%" % [String(c["stat"]).capitalize(), dc, int(v["need"]), roundi(p * 100.0)]
	return v


## "" when [param o] can be chosen, else the greyed reason ("Needs 15 gold").
func unavailable_reason(o: Dictionary) -> String:
	var cost: Dictionary = o.get("cost", {})
	if int(cost.get("gold", 0)) > _run.gold:
		return "Needs %d gold" % int(cost["gold"])
	if int(cost.get("hp", 0)) > 0 and int(cost["hp"]) >= _run.hp:
		return "Needs %d HP" % int(cost["hp"])
	if not _conditions.evaluate_all(o.get("requires", [])):
		return "Not available"
	var floor_hp: int = _db.balance_int(SEC, "events.max_hp_floor")
	for e: Dictionary in EventCatalogue.all_effects(o):
		match str(e.get("type", "")):
			"lose_relic":
				if not _owns_rarity(str(e.get("rarity", ""))):
					return "Needs a %s relic" % str(e.get("rarity", ""))
			"max_hp":
				if int(e.get("amount", 0)) < 0 and _run.max_hp + int(e["amount"]) < floor_hp:
					return "Too weak to give more"
			"stat_run":
				if _open_stats(str(e.get("stat", "choice"))).is_empty():
					return "Already at your peak"
			"map_effect":
				if _rows_in_act() > 0 and _run.row >= _rows_in_act():
					return "No door left to open"
	return ""


## Modifier breakdown for a check on [param stat]; see [method EconomyRules.check_mods].
func check_modifiers(stat: StringName) -> Dictionary:
	return EconomyRules.check_mods(_db, _run, stat, int(_stat_of.call(stat)))


## The DC's tier name (Easy, Medium, Hard, Heroic) from balance, else "DC n".
func dc_name(dc: int) -> String:
	return _db.balance_string(SEC, "events.dc_names.%d" % dc, "DC %d" % dc)


## Total needed for a great success: the option's min_total, else DC + great_margin.
func great_threshold(o: Dictionary, dc: int) -> int:
	var g: Dictionary = EventCatalogue.great_of(o)
	if g.has("min_total"):
		return int(g["min_total"])
	return dc + _db.balance_int(SEC, "events.great_margin")


## Chooses [param option_id]. Pays its cost. Returns the roll for a checked
## option (state ROLLED) or null for one without a check (resolve() next).
## Returns null and changes nothing for an unavailable option.
func choose(option_id: StringName) -> RollResult:
	if state != State.OPEN:
		return null
	for o: Dictionary in options():
		if StringName(str(o.get("id", ""))) != option_id:
			continue
		if not unavailable_reason(o).is_empty():
			return null
		_option = o
		var cost: Dictionary = o.get("cost", {})
		Wallet.new(_run).spend(int(cost.get("gold", 0)))
		_run.hp = maxi(1, _run.hp - int(cost.get("hp", 0)))
		_check = EventCatalogue.effective_check(_event, o, _run.act, _rules)
		_roll = null
		state = State.ROLLED
		if not _check.is_empty():
			_roll = _roll_check()
			_rolled_any = true
		return _roll
	return null


## The current roll (null for a choice without a check).
func roll() -> RollResult:
	return _roll


## True after a failed check while a Luck token is held (d20 R8).
func can_reroll() -> bool:
	return state == State.ROLLED and _roll != null and not _roll.success and _run.luck > 0


## Spends one Luck token and rerolls; the new result must be taken.
func reroll() -> RollResult:
	if not can_reroll():
		return _roll
	_run.luck -= 1
	_roll = _roll_check()
	_roll.rerolled = true
	return _roll


## Outcome tier of the current roll: &"great", &"success", &"failure",
## &"fumble", or &"result" for a choice without a check.
func tier() -> StringName:
	if _roll == null:
		return &"result"
	if _roll.success:
		var great: bool = _roll.natural == 20 or _roll.total() >= great_threshold(_option, int(_check.get("dc", 0)))
		return &"great" if great else &"success"
	return &"fumble" if _roll.is_fumble else &"failure"


## Applies the outcome and returns it:
## {"tier", "option_id", "narration", "log", "pending", "start_fight", "finished", "roll", "flags_changed"}.
func resolve() -> Dictionary:
	if state != State.ROLLED:
		return {}
	var t: StringName = tier()
	if _roll != null:
		EventEffects.consume_condition(_run, "inspired")
	var effects: Array = EventCatalogue.effects_for_tier(_option, &"success" if t == &"result" else t)
	var ctx: EffectContext = EventEffects.make_context(_db, _streams, _run, _profile, StringName("event:" + event_id))
	ctx.extra["stat_values"] = _stat_values()
	_registry.apply_all(effects, ctx)
	_last_ctx = ctx
	var option_id: String = str(_option.get("id", ""))
	var finished: bool = _advance_round(option_id)
	var outcome: Dictionary = {"tier": t, "option_id": option_id, "narration": ctx.extra.get("narration", []),
		"log": ctx.extra.get("log", []), "pending": ctx.extra.get("pending", []),
		"start_fight": ctx.extra.get("start_fight", {}), "finished": finished, "roll": _roll,
		"flags_changed": ctx.extra.get("flags_changed", []), "xp": int(ctx.extra.get("xp", 0))}
	_outcomes.append(outcome)
	if finished:
		_mark_seen()
		state = State.RESOLVED
	else:
		state = State.OPEN
	outcome_applied.emit(outcome)
	return outcome


## Applies the player's pick for a pending choice from the last outcome.
func resolve_pending(pending: Dictionary, pick: String) -> bool:
	if _last_ctx == null:
		return false
	return EventEffects.resolve_pending(pending, pick, _last_ctx)


## The result for [method RunFlow.complete_node]:
## {"event_id", "option_id", "outcome_id", "checks_passed" (checks won, for
## check XP), "checks_made" (checks rolled), "xp" (event XP, already final),
## "start_fight"?}.
func completion_result() -> Dictionary:
	var result: Dictionary = {"event_id": event_id, "option_id": "", "outcome_id": "", "checks_passed": 0, "checks_made": 0, "xp": 0}
	for o: Dictionary in _outcomes:
		result["option_id"] = o["option_id"]
		result["outcome_id"] = String(o["tier"])
		result["xp"] = int(result["xp"]) + int(o.get("xp", 0))
		if [&"great", &"success"].has(o["tier"]):
			result["checks_passed"] = int(result["checks_passed"]) + 1
		if [&"great", &"success", &"failure", &"fumble"].has(o["tier"]):
			result["checks_made"] = int(result["checks_made"]) + 1
		if not (o["start_fight"] as Dictionary).is_empty():
			result["start_fight"] = o["start_fight"]
	return result


## Marks the event closed after the view leaves.
func close() -> void:
	state = State.CLOSED


func _roll_check() -> RollResult:
	return EconomyRules.roll(_d20, _db, _run, _check["stat"], int(_stat_of.call(_check["stat"])), int(_check["dc"]))


func _advance_round(option_id: String) -> bool:
	var top: int = EventCatalogue.max_round(_event)
	if top == 0:
		return true
	for prefix: String in LEAVE_PREFIXES:
		if option_id == prefix:
			return true
	if current_round >= top:
		return true
	current_round += 1
	return false


func _mark_seen() -> void:
	if _profile == null:
		return
	var key: String = EventPicker.SEEN_PREFIX + event_id
	var n: Variant = _profile.get_flag(key, 0)
	_profile.set_flag(key, (int(n) if (n is int or n is float) else 0) + 1)


func _stat_values() -> Dictionary:
	var out: Dictionary = {}
	for s: StringName in EconomyRules.STATS:
		out[String(s)] = int(_stat_of.call(s))
	return out


func _open_stats(stat: String) -> Array[String]:
	var cap: int = _db.balance_int(SEC, "events.stat_cap")
	var out: Array[String] = []
	for s: StringName in EconomyRules.STATS:
		if (stat == "choice" or stat == String(s)) and int(_stat_of.call(s)) < cap:
			out.append(String(s))
	return out


func _owns_rarity(rarity: String) -> bool:
	for owned: Dictionary in _run.relics:
		if str(_db.relic(str(owned.get("id", ""))).get("rarity", "")) == rarity:
			return true
	return false


func _rows_in_act() -> int:
	for a: Dictionary in _db.pool(&"acts"):
		if int(a.get("number", 0)) == _run.act:
			return int(a.get("rows", 0))
	return 0


func _has_effect(o: Dictionary, type: String) -> bool:
	for e: Dictionary in EventCatalogue.all_effects(o):
		if str(e.get("type", "")) == type:
			return true
	return false
