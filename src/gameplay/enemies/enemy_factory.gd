class_name EnemyFactory
extends RefCounted
## Builds enemies from data (architecture module 6). CONTRACT:
## [method create] [code](enemy_id, act, db, streams) -> EnemyBody[/code].
## Stats are scaled to [param act] with F1 (enemies.md); rewards use F3 and
## M_act. The brain draws from the [code]ai[/code] stream, saves from
## [code]checks[/code] (d20 R12). Rooms then call
## [method EnemyBody.configure] with their shared [EnemyContext],
## [method EnemyBody.set_target], set the position and add the body.


## A ready [EnemyBody] for [param enemy_id] spawned in [param act], or null
## (with an error) when the id is unknown.
static func create(enemy_id: String, act: int, db: GameDb, streams: RngStreams) -> EnemyBody:
	return create_with(enemy_id, act, db, streams, {}, null)


## [method create] with [param options]: [code]scale[/code] (Tale ambush
## factor, e.g. collector_scale_act1 0.5, replaces F1), [code]no_xp[/code]
## (summons), [code]tale[/code] (variant id). [param ctx] shares a room
## context (a private one is made when null).
static func create_with(enemy_id: String, act: int, db: GameDb, streams: RngStreams, options: Dictionary, ctx: EnemyContext) -> EnemyBody:
	var entry: Dictionary = db.enemy(enemy_id) if db != null else {}
	if entry.is_empty():
		push_error("EnemyFactory: unknown enemy id '%s'" % enemy_id)
		return null
	var tune: EnemyTuning = EnemyTuning.from_dict(db.balance("enemies"))
	var c: EnemyContext = ctx
	if c == null:
		c = make_context(act, db, streams, String(options.get("tale", "")))
	var opts: Dictionary = options.duplicate()
	if not opts.has("tale") and c.tale != "":
		opts["tale"] = c.tale
	var def: EnemyDef = EnemyDef.from_entry(entry, act, tune, opts)
	var rng: RandomNumberGenerator = _ai_stream(streams)
	var body := EnemyBody.new()
	var brain: StandardBrain = BrainRegistry.create(def, tune, rng, c.tokens, body.get_instance_id())
	body.setup(def, brain, tune, c, db, streams)
	return body


## Several bodies for one spawn draw: [code]pack_size[/code] rats for a Rat
## Swarm, one body otherwise. Rats share [param ctx]. When the entry has
## [code]params.pack_art[/code] and its art exists, the sprite cell already
## draws the whole pack, so the pack is ONE body standing for pack_size
## members ([member EnemyDef.pack_count]) and the art is drawn once.
static func create_group(enemy_id: String, act: int, db: GameDb, streams: RngStreams, options: Dictionary = {}, ctx: EnemyContext = null) -> Array[EnemyBody]:
	var out: Array[EnemyBody] = []
	var entry: Dictionary = EnemyDef.unmark(db.enemy(enemy_id)) if db != null else {}
	var n: int = maxi(1, int(entry.get("params", {}).get("pack_size", 1)))
	var c: EnemyContext = ctx if ctx != null else make_context(act, db, streams, String(options.get("tale", "")))
	if n > 1 and pack_drawn_whole(entry):
		var opts: Dictionary = options.duplicate()
		opts["pack"] = n
		var whole: EnemyBody = create_with(enemy_id, act, db, streams, opts, c)
		if whole != null:
			out.append(whole)
		return out
	var spread: float = float(entry.get("params", {}).get("pack_spread_px", 0))
	for i: int in n:
		var b: EnemyBody = create_with(enemy_id, act, db, streams, options, c)
		if b != null:
			b.position.x = (float(i) - float(n - 1) * 0.5) * spread
			out.append(b)
	return out


## True when [param entry] (unmarked) declares [code]params.pack_art[/code]
## and its art folder exists: one sprite shows the whole pack.
static func pack_drawn_whole(entry: Dictionary) -> bool:
	var params: Dictionary = entry.get("params", {})
	if not (params.get("pack_art") is Dictionary):
		return false
	return SpriteLibrary.has_art(String(entry.get("art_id", entry.get("id", ""))))


## A room context for [param act]: token pool (F5), saves from the
## [code]checks[/code] stream, the Tale id. Rooms fill in the arena, the
## spawn parent, the stat lookup and the run hooks.
static func make_context(act: int, db: GameDb, streams: RngStreams, tale: String = "") -> EnemyContext:
	var c := EnemyContext.new()
	var tune: EnemyTuning = EnemyTuning.from_dict(db.balance("enemies") if db != null else {})
	c.act = act
	c.tale = tale
	c.size_tokens(act, tune)
	if streams != null:
		c.d20 = D20.new(streams)
	return c


static func _ai_stream(streams: RngStreams) -> RandomNumberGenerator:
	if streams != null and streams.is_running() and streams.has_stream(&"ai"):
		return streams.stream(&"ai")
	var fallback := RngStreams.new()
	fallback.begin_run(StableHash.fnv1a64("enemies"))
	return fallback.stream(&"ai")
