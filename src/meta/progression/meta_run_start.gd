class_name MetaRunStart
extends RefCounted
## Applies everything the tavern decided to a freshly created run, in a fixed
## order: background, forge upgrades, the Tale's run effects, the Luck token
## spent on the Fortune reroll, the Fortune row, then Pip's item
## (tavern-hub.md pre-run flow; meta-progression.md; tales.md).
##
## Call it from the run factory after the base run exists (hp, max_hp, luck,
## gold, weapon set) and after the run's streams have begun, so relic and
## scroll draws use the [code]loot[/code] stream.
##
## Usage (the tavern's cellar door; RunFlow applies Tale and Fortune):
## [codeblock]
## var meta := MetaRunStart.new(db, Profile.data, flags, GameData.effects)
## var opts: Dictionary = meta.flow_options(options)
## RunState.flow.start_run(opts)
## meta.apply_extras(RunState.data, opts, Rng.streams)
## [/codeblock]

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _effects: EffectRegistry


func _init(db: GameDb, profile: ProfileData, flags: FlagStore, effects: EffectRegistry) -> void:
	_db = db
	_profile = profile
	_flags = flags
	_effects = effects


## Applies the tavern's choices in [param options] (from
## [method TavernDirector.run_options]) to [param run]: everything, for a run
## factory that does not apply Tale and Fortune effects itself. Returns the
## number of effects applied.
func apply(run: RunData, options: Dictionary, streams: RngStreams = null) -> int:
	var ctx: EffectContext = _ctx(run, streams)
	var applied: int = _apply_background(run, options, ctx)
	applied += _apply_forge(ctx)
	var tale_id: String = str(options.get("tale_id", ""))
	run.tale_id = tale_id
	applied += TaleRules.new(_db, tale_id).apply_run_effects(run, _effects, streams)
	if bool(options.get("fortune_luck_spent", false)):
		run.luck = maxi(0, run.luck - 1)
	var row: int = int(options.get("fortune_value", 0))
	run.fortune_value = row
	run.fortune_result_id = str(options.get("fortune_result_id", ""))
	var band: Dictionary = FortuneTable.new(_db).band(row)
	ctx.source = StringName("fortune:%s" % run.fortune_result_id)
	applied += _effects.apply_all(band.get("effects", []), ctx)
	applied += _apply_pip(options, ctx)
	return applied


## The options for [method RunFlow.start_run]: [param options] plus the keys
## RunFlow reads. "luck" is the starting Luck token less the one spent on the
## Fortune reroll; "stat" is empty because the background's stat bonus is one
## of its own effects (applied by [method apply_extras]); "route" is false so
## the tavern applies [method apply_extras] before it routes to the map.
## RunFlow itself applies the Tale's run effects and the Fortune band.
func flow_options(options: Dictionary) -> Dictionary:
	var out: Dictionary = options.duplicate()
	var spent: int = 1 if bool(options.get("fortune_luck_spent", false)) else 0
	out["luck"] = maxi(0, _db.balance_int("meta", "fortune.luck_start", 1) - spent)
	out["stat"] = ""
	out["route"] = false
	return out


## What RunFlow.start_run does not apply: the background's effects, the forge
## upgrades and Pip's item. Call it right after start_run with the same
## options. Returns the number of effects applied.
func apply_extras(run: RunData, options: Dictionary, streams: RngStreams = null) -> int:
	var ctx: EffectContext = _ctx(run, streams)
	var applied: int = _apply_background(run, options, ctx)
	applied += _apply_forge(ctx)
	applied += _apply_pip(options, ctx)
	return applied


func _ctx(run: RunData, streams: RngStreams) -> EffectContext:
	var ctx := EffectContext.new(_db, streams)
	ctx.run = run
	ctx.profile = _profile
	ctx.extra = {"flags": _flags}
	return ctx


func _apply_background(run: RunData, options: Dictionary, ctx: EffectContext) -> int:
	var bg_id: String = str(options.get("background_id", ""))
	run.background_id = bg_id
	var bg: Dictionary = Unlocks.new(_db, _flags).background(bg_id)
	ctx.source = StringName("background:%s" % bg_id)
	return _effects.apply_all(bg.get("effects", []), ctx)


func _apply_forge(ctx: EffectContext) -> int:
	ctx.source = &"forge"
	return _effects.apply_all(Forge.new(_db, _profile, _flags).run_effects(), ctx)


func _apply_pip(options: Dictionary, ctx: EffectContext) -> int:
	var pip: String = str(options.get("pip_item", ""))
	if pip.is_empty():
		return 0
	ctx.source = &"pip"
	return _effects.apply_all([{"type": "start_consumable", "item": pip}], ctx)
