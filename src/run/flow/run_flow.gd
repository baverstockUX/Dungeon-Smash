class_name RunFlow
extends RefCounted
## Run orchestration (architecture 4 "Run orchestration", 6.2, 6.3, 9): the
## only code that starts a run, moves [member RunData.phase], ends a run and
## routes between run scenes. Scenes report intent through these methods;
## RunFlow writes [RunData], saves at the save-and-settings.md trigger
## points, then routes.
##
## Rules implemented here: run start (progression.md R1, tales.md rules 4 and
## 6, the Fortune result), node entry and completion (run-map.md), act
## transitions (run-map.md "Act Transitions", F5), XP and gold on kills
## (progression.md F2), room clear XP (R2), Ember accrual
## (meta-progression.md), and the idempotent run end (foundation-api.md 6.5).
## Pending level-up choices and boss relic offers are resolved on the map
## through [method pending_choice] and the choose_* methods.
##
## Usage (from scenes, through the autoload):
## [codeblock]
## RunState.flow.start_run({"tale_id": "missing_brewer", "background_id": "brawler"})
## RunState.flow.choose_node("a1r1n0")
## RunState.flow.on_enemy_killed("cellar_grunt", 6, 3)
## RunState.flow.complete_node({"cleared": true, "hp": player.health.hp})
## var mods: Dictionary = RunState.flow.combat_mods()
## [/codeblock]

## Emitted after XP, gold, HP, Luck, relics or perks change so views can refresh.
signal run_changed
## A level-up choice or boss relic offer is waiting (the map shows it).
signal choice_pending(choice: Dictionary)

## Node type to scene id (architecture 6.1).
const NODE_SCENES: Dictionary = {
	&"fight": &"combat_room", &"elite": &"combat_room", &"boss": &"boss_room", &"final": &"boss_room",
	&"event": &"event", &"merchant": &"merchant", &"hearth": &"hearth", &"treasure": &"treasure",
}
## Outcome ids (Bus.run_ended).
const OUTCOME_DEATH: StringName = &"death"
const OUTCOME_VICTORY: StringName = &"victory"
const OUTCOME_ABANDON: StringName = &"abandon"
## run_flags keys.
const FLAG_BOSS_RELICS: String = "pending_boss_relics"
const FLAG_SHORTLIST: String = "perk_shortlist"
const FLAG_ACT_INTRO: String = "act_intro"
const FLAG_MAP_CONTENT: String = "map_content"
const FLAG_EVENTS_BY_ACT: String = "events_by_act"
## run_flags key set by the map_effect free_next_row event effect.
const FLAG_FREE_ROW: String = "map.free_next_row"
## run_stats keys read by the story (StoryRecorder).
const STAT_KILLED_BY: String = "killed_by"
const STAT_BOSSES: String = "bosses_beaten"
## node_state key set once on_room_cleared has been dispatched for the node.
const STATE_ROOM_CLEARED: String = "room_cleared_notified"

## The autoload seam; created on first use. Tests call [method use_env].
var env: RunFlowEnv = null

var _graph: MapGraph = null
var _graph_key: String = ""


## Replaces the autoload seam (unit tests).
func use_env(p_env: RunFlowEnv) -> void:
	env = p_env
	_graph = null
	_graph_key = ""


func _e() -> RunFlowEnv:
	if env == null:
		env = RunFlowEnv.new()
	return env


# --- Run start -------------------------------------------------------------

## Starts a new run from the tavern. [param options]: [code]tale_id[/code],
## [code]background_id[/code], [code]fortune_result_id[/code],
## [code]fortune_value[/code], optional [code]seed[/code] (int), and the
## optional kit keys [code]gold[/code], [code]luck[/code],
## [code]weapon_id[/code], [code]spell_id[/code], [code]consumables[/code]
## (belt array), [code]relic_ids[/code], [code]max_hp_bonus[/code] (forge),
## [code]stat[/code] (overrides the background's stat),
## [code]fortune_effects[/code] (Array; default: the fortune.json band
## containing fortune_value), [code]route[/code] (false: do not route).
func start_run(options: Dictionary) -> void:
	var e: RunFlowEnv = _e()
	var db: GameDb = e.db()
	var profile: ProfileData = e.profile()
	var prog := Progression.new(db)
	var runs_started: int = int(profile.get_flag("runs_started", 0)) + 1
	_set_flag("runs_started", runs_started)
	var run := RunData.new()
	run.run_id = runs_started
	run.run_seed = int(options["seed"]) if (options.get("seed") is int or options.get("seed") is float) else e.fresh_seed(runs_started)
	run.status = RunData.STATUS_ACTIVE
	run.phase = RunData.PHASE_ON_MAP
	run.act = 1
	run.map_seed = StableHash.fnv1a64("%d:map" % run.run_seed)
	run.tale_id = str(options.get("tale_id", ""))
	run.background_id = str(options.get("background_id", ""))
	run.fortune_value = int(options.get("fortune_value", 0))
	run.fortune_result_id = str(options.get("fortune_result_id", ""))
	run.level = db.balance_int("progression", "start.level", 1)
	for s: Variant in prog.stat_names():
		run.stat_mods[str(s)] = 0
	var bg_stat: String = str(options.get("stat", db.balance_string("progression", "background_stat." + run.background_id, "")))
	if run.stat_mods.has(bg_stat):
		run.stat_mods[bg_stat] = int(run.stat_mods[bg_stat]) + db.balance_int("progression", "background_bonus", 1)
	run.run_stats = {"max_hp_flat": int(options.get("max_hp_bonus", 0)), "kills": 0, "nodes": 0,
		"xp_earned": 0, "gold_earned": 0, "rooms": {}}
	run.max_hp = prog.max_hp_for(run.level, int(run.run_stats["max_hp_flat"]))
	run.hp = run.max_hp
	run.mana = db.balance_int("progression", "start.mana", 100)
	run.luck = db.balance_int("progression", "start.luck", 0) + int(options.get("luck", 0))
	run.gold = db.balance_int("progression", "start.gold", 0) + int(options.get("gold", 0))
	run.weapon_id = str(options.get("weapon_id", _starting_weapon(db)))
	run.spell_id = str(options.get("spell_id", ""))
	if options.get("consumables") is Array:
		run.consumables = (options["consumables"] as Array).duplicate()
	run.data_fingerprint = db.fingerprint()
	run.run_flags = {"hands_won_at_start": int(profile.get_flag("hands_won", 0)), FLAG_ACT_INTRO: 1}
	var streams: RngStreams = e.streams()
	streams.begin_run(run.run_seed)
	e.begin(run)
	# Tale rules (tales.md rule 4): run effects through their owners' handlers.
	if run.tale_id != "" and db.has_entry(&"tales", run.tale_id):
		_apply_effects(db.tale(run.tale_id).get("run_effects", []), "tale:" + run.tale_id)
	# Fortune Roll result.
	var fortune_effects: Array = options["fortune_effects"] if options.get("fortune_effects") is Array else _fortune_band_effects(db, run.fortune_value)
	_apply_effects(fortune_effects, "fortune:" + run.fortune_result_id)
	if options.get("relic_ids") is Array:
		for id: Variant in options["relic_ids"]:
			add_relic(str(id))
	_sync_build(run)
	run.rng = streams.get_state()
	e.emit(&"run_started", [run.run_id])
	e.save(&"run_start")
	run_changed.emit()
	if bool(options.get("route", true)):
		e.route(&"run_map")


func _starting_weapon(db: GameDb) -> String:
	for w: Dictionary in db.pool(&"weapons"):
		if bool(w.get("starting", false)):
			return str(w["id"])
	return ""


func _fortune_band_effects(db: GameDb, value: int) -> Array:
	if value <= 0:
		return []
	for b: Variant in db.fortune().get("bands", []):
		if b is Dictionary and value >= int(b.get("min", 0)) and value <= int(b.get("max", 0)):
			return b.get("effects", [])
	return []


func _apply_effects(effects: Array, source: String) -> void:
	if effects.is_empty():
		return
	var e: RunFlowEnv = _e()
	var registry: EffectRegistry = e.effects()
	if registry == null:
		return
	var ctx := EffectContext.new(e.db(), e.streams())
	ctx.run = e.run()
	ctx.profile = e.profile()
	ctx.source = StringName(source)
	registry.apply_all(effects, ctx)


# --- Map -------------------------------------------------------------------

## The map of the run's current act (regenerated from the map seed, cached).
func current_graph() -> MapGraph:
	var run: RunData = _e().run()
	return graph_for(run, run.act)


## The map of [param act] for [param run]. Event and room ids are recorded in
## [code]run_flags.map_content[/code] the first time, so a resumed run shows
## the same contents even if story flags changed since.
func graph_for(run: RunData, act: int) -> MapGraph:
	var final_hand: bool = _final_hand_available(run)
	var key: String = "%d:%d:%s:%s:%s" % [run.run_id, run.map_seed, act, run.tale_id, final_hand]
	if _graph != null and _graph_key == key:
		return _graph
	var e: RunFlowEnv = _e()
	var db: GameDb = e.db()
	var profile: ProfileData = e.profile()
	var used: Array = []
	var by_act: Dictionary = run.run_flags.get(FLAG_EVENTS_BY_ACT, {})
	for a: int in range(1, act):
		used.append_array(by_act.get(str(a), []))
	var gen := MapGenerator.new(db, func(f: String) -> Variant: return profile.get_flag(f))
	var tale: Dictionary = db.tale(run.tale_id) if run.tale_id != "" else {}
	var graph: MapGraph = gen.generate(run.map_seed, act, tale, {"final_hand": final_hand, "used_events": used})
	if not (run.run_flags.get(FLAG_MAP_CONTENT) is Dictionary):
		run.run_flags[FLAG_MAP_CONTENT] = {}
	var stored: Dictionary = run.run_flags[FLAG_MAP_CONTENT]
	if stored.get(str(act)) is Dictionary:
		var by_node: Dictionary = stored[str(act)]
		for n: MapNode in graph.all_nodes():
			if by_node.get(n.id()) is Dictionary:
				n.content.merge(by_node[n.id()], true)
	else:
		var snap: Dictionary = {}
		for n: MapNode in graph.all_nodes():
			var keep: Dictionary = {}
			for k: String in ["event_id", "room_id", "boss_id"]:
				if n.content.has(k):
					keep[k] = n.content[k]
			if not keep.is_empty():
				snap[n.id()] = keep
		stored[str(act)] = snap
	_graph = graph
	_graph_key = key
	return graph


## Nodes the player may choose now ([] while a choice is pending or off the map).
func reachable_nodes() -> Array[MapNode]:
	var run: RunData = _e().run()
	if not run.is_active() or run.phase != RunData.PHASE_ON_MAP or not pending_choice().is_empty():
		return []
	var graph: MapGraph = current_graph()
	if bool(run.run_flags.get(FLAG_FREE_ROW, false)) and run.node_id != "":
		# A forged pass (events.md map_effect free_next_row): any node of the
		# next row, except across into the Boss row, which is reached as usual.
		var next_row: Array[MapNode] = []
		for n: Variant in graph.row_nodes(run.row + 1):
			next_row.append(n as MapNode)
		if not next_row.is_empty() and next_row[0].type != MapNode.BOSS and next_row[0].type != MapNode.FINAL:
			return next_row
	return graph.reachable(run.node_id)


## The player picked [param node_id] on the map. Writes node_state, saves
## (phase node_entered) and routes to the node's scene. Ignored unless the
## node is reachable and no choice is pending.
func choose_node(node_id: String) -> void:
	var e: RunFlowEnv = _e()
	var run: RunData = e.run()
	var node: MapNode = null
	for n: MapNode in reachable_nodes():
		if n.id() == node_id:
			node = n
	if node == null:
		push_warning("RunFlow.choose_node: %s is not reachable" % node_id)
		return
	var db: GameDb = e.db()
	_sync_build(run)
	run.node_id = node_id
	run.row = node.row
	run.visited.append(node_id)
	run.phase = RunData.PHASE_NODE_ENTERED
	run.node_state = _node_state(run, node)
	run.run_flags.erase(FLAG_FREE_ROW)
	run.run_stats["nodes"] = int(run.run_stats.get("nodes", 0)) + 1
	_tracker(run).on_node_entered(node.type, run.act, node.row)
	if node.type == MapNode.EVENT and str(node.content.get("event_id", "")) != "":
		var by_act: Dictionary = run.run_flags.get(FLAG_EVENTS_BY_ACT, {})
		var list: Array = by_act.get(str(run.act), [])
		list.append(str(node.content["event_id"]))
		by_act[str(run.act)] = list
		run.run_flags[FLAG_EVENTS_BY_ACT] = by_act
	var hooks := RelicHooks.new(run, db)
	if node.is_combat():
		hooks.reset_room()
		_apply_heal(run, hooks.dispatch(&"on_room_entered", {"node_type": String(node.type)}))
	_apply_heal(run, hooks.dispatch(&"on_node_entered", {"node_type": String(node.type)}))
	e.emit(&"node_entered", [node.type])
	run.rng = e.streams().get_state()
	e.save(&"node_entered")
	run_changed.emit()
	e.route(NODE_SCENES.get(node.type, &"run_map"))


func _node_state(run: RunData, node: MapNode) -> Dictionary:
	var db: GameDb = _e().db()
	var state: Dictionary = {
		"kind": String(node.type), "act": run.act, "row": node.row, "node_id": node.id(),
		"seed": int(node.content.get("seed", 0)), "tale_id": run.tale_id,
	}
	for k: String in ["room_id", "boss_id", "event_id", "loot_seed"]:
		if node.content.has(k):
			state[k] = node.content[k]
	if node.content.get("tale_pin", false):
		state["tale_pin"] = true
	if run.tale_id != "":
		state["room_tags"] = (db.tale(run.tale_id).get("room_tags", []) as Array).duplicate()
	state["is_boss"] = node.type == MapNode.BOSS or node.type == MapNode.FINAL
	# Fortune Bad Company: extra Cellar Grunts in the first Fight.
	if node.type == MapNode.FIGHT and RunModifiers.is_active(run, "extra_grunt"):
		state["extra_grunt"] = RunModifiers.value(run, "extra_grunt")
		RunModifiers.clear(run, "extra_grunt")
	# Relic rewards are rolled now from the run's loot stream (saved with the
	# node), so reloading cannot reroll them.
	if node.type == MapNode.ELITE or node.type == MapNode.TREASURE:
		var offer := RelicOffer.new(db, _e().streams())
		var source: String = "elite" if node.type == MapNode.ELITE else "treasure"
		var relic_id: String = offer.draw(run, source, run.act)
		state["relic_id"] = relic_id
		if relic_id == "":
			state["relic_gold"] = offer.exhausted_gold(run.act)
	return state


## Re-enters the saved node after a resume (phase node_entered): routes to
## its scene. Returns false when the run is on the map.
func resume_node() -> bool:
	var run: RunData = _e().run()
	if not run.is_active() or run.phase != RunData.PHASE_NODE_ENTERED:
		return false
	return _e().route(NODE_SCENES.get(StringName(str(run.node_state.get("kind", ""))), &"run_map"))


## The current node finished. [param result] keys (all optional):
## [code]cleared[/code] (bool, default true), [code]hp[/code] and
## [code]mana[/code] (the player's values on leaving), [code]checks_passed[/code]
## (event skill checks won: check XP each), [code]xp[/code] (extra XP,
## already final), [code]notified_room_cleared[/code] (true when the room
## already dispatched on_room_cleared itself).
func complete_node(result: Dictionary = {}) -> void:
	var e: RunFlowEnv = _e()
	var run: RunData = e.run()
	if not run.is_active() or run.phase != RunData.PHASE_NODE_ENTERED:
		push_warning("RunFlow.complete_node: no node in progress")
		return
	var db: GameDb = e.db()
	var kind: String = str(run.node_state.get("kind", ""))
	var event_fight: bool = bool(run.node_state.get("event_fight", false))
	if result.get("hp") is int or result.get("hp") is float:
		run.hp = clampi(int(result["hp"]), 0, run.max_hp)
	if result.get("mana") is int or result.get("mana") is float:
		run.mana = maxi(int(result["mana"]), 0)
	var mods: Dictionary = combat_mods()
	var prog := Progression.new(db)
	var xp_bonus: float = float(mods.get("xp_mult", 1.0)) - 1.0
	var is_room: bool = ["fight", "elite", "boss", "final"].has(kind)
	if is_room and bool(result.get("cleared", true)):
		EmberTally.record_room(run, "boss" if kind == "final" else kind)
		if kind == "fight":
			_grant_xp(run, prog.source_xp("room_clear_xp", run.act, xp_bonus))
		elif kind == "elite":
			_grant_xp(run, prog.source_xp("elite_clear_xp", run.act, xp_bonus))
		if not bool(result.get("notified_room_cleared", false)) \
				and not run.node_state.has(STATE_ROOM_CLEARED):
			var hooks := RelicHooks.new(run, db)
			_apply_heal(run, hooks.dispatch(&"on_room_cleared", {"node_type": kind}))
	if int(result.get("checks_passed", 0)) > 0:
		_grant_xp(run, prog.source_xp("check_xp", run.act, xp_bonus) * int(result["checks_passed"]))
	if int(result.get("xp", 0)) > 0:
		_grant_xp(run, int(result["xp"]))
	_spend_modifiers(run, kind, result)
	run.embers_pending = EmberTally.accrued(run, db)
	if kind == "event" and result.get("start_fight") is Dictionary and not (result["start_fight"] as Dictionary).is_empty():
		_begin_event_fight(run, result["start_fight"])
		return
	var tracker: TaleTracker = _tracker(run)
	tracker.on_node_completed(StringName("event" if event_fight else kind), run.act, run.row)
	if tracker.check():
		_grant_tale_reward(run)
	e.emit(&"node_completed", [StringName(kind)])
	if kind == "final":
		_end_run(OUTCOME_VICTORY)
		return
	if kind == "boss":
		_after_boss(run)
		return
	_back_to_map(run, &"node_completed")


## An event's start_fight {tag, budget} effect (events.md): the event node
## becomes a Fight in place. A room of the act carrying the tag is used when
## one exists (any Fight room otherwise), its budget replaces F1 and the tag
## joins the room's enemy pool tags. The fight then completes the node.
func _begin_event_fight(run: RunData, fight: Dictionary) -> void:
	var e: RunFlowEnv = _e()
	var db: GameDb = e.db()
	var tag: String = str(fight.get("tag", ""))
	var tagged: Array = []
	var any: Array = []
	for r: Dictionary in db.pool(&"rooms"):
		if int(r.get("act", 0)) != run.act or str(r.get("kind", "")) != "fight":
			continue
		var rt: String = str(r.get("tale_id", ""))
		if rt != "" and rt != run.tale_id:
			continue
		any.append(str(r["id"]))
		if tag != "" and (r.get("tags", []) as Array).has(tag):
			tagged.append(str(r["id"]))
	var pool: Array = tagged if not tagged.is_empty() else any
	var room_id: String = ""
	if not pool.is_empty():
		room_id = str(pool[e.streams().range_int(&"rooms", 0, pool.size() - 1)])
	var state: Dictionary = run.node_state.duplicate()
	state.erase(STATE_ROOM_CLEARED)
	state["kind"] = "fight"
	state["event_fight"] = true
	state["room_id"] = room_id
	state["fight_budget"] = maxi(1, int(fight.get("budget", 1)))
	state["fight_tags"] = [tag] if tag != "" else []
	state["is_boss"] = false
	run.node_state = state
	var hooks := RelicHooks.new(run, db)
	hooks.reset_room()
	_apply_heal(run, hooks.dispatch(&"on_room_entered", {"node_type": "fight"}))
	run.rng = e.streams().get_state()
	e.save(&"node_entered")
	run_changed.emit()
	e.route(&"combat_room")


## Spends the one-shot and limited-use run modifiers a finished node used.
func _spend_modifiers(run: RunData, kind: String, result: Dictionary) -> void:
	if kind == "event" or kind == "treasure":
		for i: int in int(result.get("checks_made", 0)):
			RunModifiers.spend(run, "check_bonus")
		if kind == "event":
			RunModifiers.clear(run, "event_dc_bonus")
	if kind == "hearth" and str(result.get("choice", "")) == "rest":
		RunModifiers.clear(run, "hearth_heal_pct")


## The run's Tale tracker (tales.md rules 6 and 7) over the live profile flags.
func _tracker(run: RunData) -> TaleTracker:
	var e: RunFlowEnv = _e()
	return TaleTracker.new(e.db(), run, FlagStore.new(e.profile(), e.db()))


func _back_to_map(run: RunData, reason: StringName) -> void:
	var e: RunFlowEnv = _e()
	_sync_build(run)
	run.phase = RunData.PHASE_ON_MAP
	run.node_state = {}
	run.rng = e.streams().get_state()
	e.save(reason)
	run_changed.emit()
	var choice: Dictionary = pending_choice()
	if not choice.is_empty():
		choice_pending.emit(choice)
	e.route(&"run_map")


func _after_boss(run: RunData) -> void:
	var e: RunFlowEnv = _e()
	var db: GameDb = e.db()
	var last_act: int = db.pool(&"acts").size()
	if run.act >= maxi(last_act, 1):
		if _final_hand_available(run) and run.row < current_graph().row_count():
			_back_to_map(run, &"node_completed")
		else:
			_end_run(OUTCOME_VICTORY)
		return
	var offer := RelicOffer.new(db, e.streams())
	var ids: Array[String] = offer.boss_offer(run, run.act)
	if not ids.is_empty():
		run.run_flags[FLAG_BOSS_RELICS] = ids
		run.run_flags["boss_skip_gold"] = offer.boss_skip_gold(run.act)
	_begin_act(run, run.act + 1)
	_back_to_map(run, &"act_transition")


## Moves [param run] to [param new_act]: transition heal (F5, or Hal's
## Lantern), story flags, act-start relic hooks, per-act counters.
func _begin_act(run: RunData, new_act: int) -> void:
	var db: GameDb = _e().db()
	var mods: Dictionary = combat_mods()
	var pct: float = float(mods.get("act_transition_heal_pct", 0.0))
	if pct <= 0.0:
		pct = db.balance_float("progression", "map.act_transition_heal", 0.0)
	run.act = new_act
	run.row = 0
	run.node_id = ""
	run.hp = mini(run.max_hp, run.hp + roundi(pct * run.max_hp))
	var profile: ProfileData = _e().profile()
	_set_flag("act_reached_max", maxi(int(profile.get_flag("act_reached_max", 0)), new_act))
	_set_flag("last_run.act", new_act)
	var hooks := RelicHooks.new(run, db)
	hooks.reset_act()
	hooks.dispatch(&"on_act_started", {})
	run.run_flags[FLAG_ACT_INTRO] = new_act


func _final_hand_available(run: RunData) -> bool:
	var db: GameDb = _e().db()
	var boss_id: String = db.balance_string("progression", "final_hand_boss_id", "")
	return int(run.run_flags.get("hands_won_at_start", 0)) >= db.balance_int("progression", "hands_won_max", 3) \
		and boss_id != "" and db.has_entry(&"enemies", boss_id)


# --- Combat feed -------------------------------------------------------------

## An enemy died: grants XP (F2: [param xp] is the enemy's base XP, scaled
## here by the act multiplier and XP modifiers) and gold ([param gold] is
## the coins dropped, scaled here by gold modifiers). After the run ended
## (death on the same frame) only the kill count is kept.
func on_enemy_killed(enemy_id: String, xp: int, gold: int) -> void:
	var e: RunFlowEnv = _e()
	var run: RunData = e.run()
	if run.run_id == 0:
		return
	run.run_stats["kills"] = int(run.run_stats.get("kills", 0)) + 1
	if not run.is_active():
		return
	var db: GameDb = e.db()
	var mods: Dictionary = combat_mods()
	var prog := Progression.new(db)
	_grant_xp(run, prog.kill_xp(xp, run.act, float(mods.get("xp_mult", 1.0)) - 1.0))
	var g: int = roundi(float(maxi(gold, 0)) * float(mods.get("gold_enemy_mult", 1.0)))
	run.gold += g
	run.run_stats["gold_earned"] = int(run.run_stats.get("gold_earned", 0)) + g
	if enemy_id != "":
		run.run_stats["last_kill"] = enemy_id
	run_changed.emit()


## A boss died in its room: recorded in run_stats.bosses_beaten (story flag
## bosses_beaten.<id> at run end) and as Tale progress boss_<id>.
func on_boss_killed(enemy_id: String) -> void:
	var run: RunData = _e().run()
	if not run.is_active() or enemy_id == "":
		return
	var beaten: Array = run.run_stats.get(STAT_BOSSES, [])
	if not beaten.has(enemy_id):
		beaten.append(enemy_id)
	run.run_stats[STAT_BOSSES] = beaten
	if _tracker(run).on_boss_killed(enemy_id):
		_grant_tale_reward(run)
	run_changed.emit()


## tales.md rule 6: completing the Tale grants its in-run reward at once (a
## relic, or the Cask for The Missing Brewer, which goes on the belt) and
## shows a banner. A Debt Called In settled by force gives the Collector's
## Ledger instead of the Receipt.
func _grant_tale_reward(run: RunData) -> void:
	var db: GameDb = _e().db()
	var tale: Dictionary = db.tale(run.tale_id)
	if tale.is_empty() or run.run_flags.has("tale_reward_granted"):
		return
	run.run_flags["tale_reward_granted"] = true
	var reward: String = str(tale.get("reward_relic", ""))
	var fought_reward: String = db.balance_string("progression", "tale_rewards.fought." + run.tale_id, "")
	if fought_reward != "" and int(run.tale_progress.get("debt_fought", 0)) > 0 and int(run.tale_progress.get("debt_settled", 0)) == 0:
		reward = fought_reward
	if reward != "" and db.has_entry(&"relics", reward):
		add_relic(reward)
	elif reward != "" and db.has_entry(&"consumables", reward):
		var belt := Belt.new(db, run, _e().profile().forge_level(db.balance_string("economy", "belt.pouch_forge_id")))
		if not belt.add(reward):
			# Belt full: the reward takes the first slot (the old item is left behind).
			belt.remove(0)
			belt.add(reward)
	_e().emit(&"toast_requested", ["Tale complete: %s" % str(tale.get("name", run.tale_id))])


## The Debt Collector's Collect (enemies.md): takes [param pct] of the gold
## carried, at least [param minimum] (never more than carried). Returns the
## gold taken.
func take_gold(pct: float, minimum: int) -> int:
	var run: RunData = _e().run()
	if not run.is_active():
		return 0
	var amount: int = mini(run.gold, maxi(minimum, roundi(float(run.gold) * pct)))
	run.gold -= amount
	run_changed.emit()
	return amount


## Gives back gold the Collector took (exactly, no gold modifiers).
func return_gold(amount: int) -> void:
	var run: RunData = _e().run()
	if not run.is_active() or amount <= 0:
		return
	run.gold += amount
	run_changed.emit()


## Grants [param amount] XP from any source. With [param scale] the act
## multiplier and XP modifiers apply (events granting a base value).
## Returns the levels gained.
func grant_xp(amount: int, scale: bool = false) -> int:
	var run: RunData = _e().run()
	if not run.is_active():
		return 0
	var final_amount: int = amount
	if scale:
		var prog := Progression.new(_e().db())
		final_amount = prog.kill_xp(amount, run.act, float(combat_mods().get("xp_mult", 1.0)) - 1.0)
	var gained: int = _grant_xp(run, final_amount)
	run_changed.emit()
	return gained


## Adds gold from any source with the gold modifiers (Light Fingers,
## Collector's Ledger; [param from_enemy] adds Leaky Coin Purse). Returns
## the gold actually added.
func grant_gold(amount: int, from_enemy: bool = false) -> int:
	var run: RunData = _e().run()
	if not run.is_active() or amount <= 0:
		return 0
	var mods: Dictionary = combat_mods()
	var g: int = roundi(float(amount) * float(mods.get("gold_enemy_mult" if from_enemy else "gold_mult", 1.0)))
	run.gold += g
	run.run_stats["gold_earned"] = int(run.run_stats.get("gold_earned", 0)) + g
	run_changed.emit()
	return g


func _grant_xp(run: RunData, amount: int) -> int:
	if amount <= 0:
		return 0
	run.run_stats["xp_earned"] = int(run.run_stats.get("xp_earned", 0)) + amount
	var gained: int = Progression.new(_e().db()).add_xp(run, amount)
	if gained > 0:
		choice_pending.emit(pending_choice())
	return gained


# --- Run end -----------------------------------------------------------------

## The player died in a room: the run-end sequence with outcome death.
## [param killer_id] is the enemy id that dealt the last hit ("" when unknown;
## the story reacts to it through deaths_by_enemy.<id>).
func player_died(killer_id: String = "") -> void:
	var run: RunData = _e().run()
	if run.is_active():
		run.run_stats[STAT_KILLED_BY] = killer_id if killer_id != "" else str(run.run_stats.get("last_hit_by", ""))
	_end_run(OUTCOME_DEATH)


## Leaves the run from the pause menu: the run-end sequence with outcome abandon.
func abandon() -> void:
	_end_run(OUTCOME_ABANDON)


## The idempotent run end (foundation-api.md 6.5): a second call, or a call
## with no run, does nothing. Embers are banked, story flags written and the
## profile saved in one request (which deletes run.json), then the results
## screen (or the ending after a win, when that scene exists) is shown.
func _end_run(outcome: StringName) -> void:
	var e: RunFlowEnv = _e()
	var run: RunData = e.run()
	if run.run_id == 0 or run.status == RunData.STATUS_ENDED:
		return
	var db: GameDb = e.db()
	var profile: ProfileData = e.profile()
	var won: bool = outcome == OUTCOME_VICTORY
	var tracker: TaleTracker = _tracker(run)
	tracker.check()
	var tale_done: bool = run.tale_id != "" and tracker.is_complete()
	var first_tale: bool = tale_done and int(profile.get_flag("tale_completed." + run.tale_id, 0)) == 0
	var embers: int = EmberTally.final(run, db, won, first_tale)
	run.embers_pending = embers
	var result: Dictionary = {
		"outcome": String(outcome), "run_id": run.run_id, "seed_code": seed_code(run.run_seed),
		"act": run.act, "row": run.row, "nodes": int(run.run_stats.get("nodes", 0)),
		"level": run.level, "kills": int(run.run_stats.get("kills", 0)), "gold": run.gold,
		"gold_earned": int(run.run_stats.get("gold_earned", 0)), "embers": embers,
		"embers_rooms": EmberTally.accrued(run, db), "embers_gold": EmberTally.gold_part(run.gold, db),
		"embers_tip": db.balance_int("progression", "embers.tip", 0),
		"tale_id": run.tale_id, "tale_completed": tale_done, "first_tale_completion": first_tale,
		"relic_ids": RelicSet.new(run, db).ids(), "perk_ids": run.perk_ids.duplicate(),
		"bosses": EmberTally.rooms_cleared(run, 1, "boss") + EmberTally.rooms_cleared(run, 2, "boss") + EmberTally.rooms_cleared(run, 3, "boss"),
		"bosses_beaten": (run.run_stats.get(STAT_BOSSES, []) as Array).duplicate(),
		"killed_by": str(run.run_stats.get(STAT_KILLED_BY, "")),
	}
	e.end(result)
	profile.add_embers(embers)
	profile.last_concluded_run_id = run.run_id
	if won:
		_set_flag("hands_won", mini(int(profile.get_flag("hands_won", 0)) + 1, db.balance_int("progression", "hands_won_max", 3)))
	if tale_done:
		_set_flag("tale_completed." + run.tale_id, int(profile.get_flag("tale_completed." + run.tale_id, 0)) + 1)
	_set_flag("last_run.act", run.act)
	_set_flag("act_reached_max", maxi(int(profile.get_flag("act_reached_max", 0)), run.act))
	profile.add_stat("runs_" + String(outcome))
	profile.max_stat("best_level", run.level)
	e.emit(&"run_ended", [outcome])
	e.save(&"run_end")
	run_changed.emit()
	# Only the Final Hand plays the ending (dialogue-and-story.md Endings);
	# every other win, and every loss, goes straight to the results.
	var final_hand: bool = won and _final_hand_available(run)
	e.route(&"ending" if final_hand and e.is_built(&"ending") else &"run_results")


## Banks a run that was saved as ended but never concluded (loaded with
## status ended). Safe to call any time; returns true when it banked.
func credit_if_ended() -> bool:
	var e: RunFlowEnv = _e()
	var run: RunData = e.run()
	var profile: ProfileData = e.profile()
	if run.run_id == 0 or run.status != RunData.STATUS_ENDED or run.run_id == profile.last_concluded_run_id:
		return false
	profile.add_embers(run.embers_pending)
	profile.last_concluded_run_id = run.run_id
	e.save(&"run_end")
	return true


## The 8 character seed code shown on the results screen and pause menu.
static func seed_code(run_seed: int) -> String:
	return StableHash.to_hex(run_seed).substr(8, 8).to_upper()


# --- Build: mods, hooks, relics, choices ---------------------------------------

## Combat modifiers from level, background, Training, perks, relics, Fortune
## and Tale (see [method ModifierStack.combat_mods] for every key).
func combat_mods() -> Dictionary:
	var run: RunData = _e().run()
	return ModifierStack.combat_mods(run, _e().db())


## Relic and perk hooks: [param event] is one of [constant RelicHooks.EVENTS]
## ([code]&"on_attack_roll"[/code], [code]&"on_hit"[/code], [code]&"on_crit"[/code],
## [code]&"on_kill"[/code], [code]&"on_damaged"[/code] ...). Returns the
## adjustments described in [RelicHooks] (heal, reroll, survive, burst ...).
## Luck and gold changes are already applied to the run.
func notify(event: StringName, ctx: Dictionary = {}) -> Dictionary:
	var run: RunData = _e().run()
	if not run.is_active():
		return {}
	var hooks := RelicHooks.new(run, _e().db())
	if event == &"on_room_entered":
		hooks.reset_room()
	if event == &"on_room_cleared":
		# Once per node: complete_node then skips its own dispatch.
		if run.node_state.has(STATE_ROOM_CLEARED):
			return {}
		run.node_state[STATE_ROOM_CLEARED] = true
		if not ctx.has("node_type") and not ctx.has("kind"):
			ctx = ctx.duplicate()
			ctx["node_type"] = str(run.node_state.get("kind", ""))
	var out: Dictionary = hooks.dispatch(event, ctx)
	if out.has("luck") or out.has("gold") or out.has("triggered"):
		run_changed.emit()
	return out


## Effective stat value (background + Training + relics), capped at +5.
func stat(stat_name: StringName) -> int:
	return int(combat_mods().get("stat_" + String(stat_name), 0))


## Grants relic [param relic_id] (Elite reward, Treasure, Merchant, event,
## Tale). Fires its pickup hooks and updates max HP. False when unknown or owned.
func add_relic(relic_id: String) -> bool:
	var run: RunData = _e().run()
	var relics := RelicSet.new(run, _e().db())
	if not relics.add(relic_id):
		return false
	_sync_build(run)
	run_changed.emit()
	return true


## Runs pickup hooks for relics added without [method add_relic] and
## recomputes max HP from the build.
func _sync_build(run: RunData) -> void:
	var db: GameDb = _e().db()
	var hooks := RelicHooks.new(run, db)
	for r: Dictionary in run.relics:
		if not (r.get("state") is Dictionary):
			r["state"] = {}
		if not r["state"].get("picked", false):
			r["state"]["picked"] = true
			hooks.dispatch(&"on_pickup", {"only": "relic:" + str(r["id"])})
	Progression.new(db).refresh_max_hp(run, ModifierStack.from_run(run, db))


func _apply_heal(run: RunData, adj: Dictionary) -> void:
	if adj.has("heal"):
		run.hp = mini(run.max_hp, run.hp + int(adj["heal"]))


## The choice waiting on the map, or {}:
## [code]{"kind": "training", "level": 3, "options": [stats], "available": [stats]}[/code],
## [code]{"kind": "perk", "level": 4, "options": [perk ids]}[/code] (empty
## options: the Seasoned card), or
## [code]{"kind": "boss_relic", "options": [relic ids], "skip_gold": 50}[/code].
## Perk shortlists are drawn once and kept in run_flags, so reopening shows the same cards.
func pending_choice() -> Dictionary:
	var run: RunData = _e().run()
	if not run.is_active():
		return {}
	var db: GameDb = _e().db()
	_promote_start_choices(run, db)
	var prog := Progression.new(db)
	if prog.has_pending(run):
		var level: int = prog.next_pending_level(run)
		if prog.needs_training(run):
			return {"kind": "training", "level": level, "options": prog.stat_names().duplicate(), "available": prog.trainable_stats(run)}
		var cached: Variant = run.run_flags.get(FLAG_SHORTLIST)
		if not (cached is Dictionary) or int(cached.get("level", 0)) != level:
			var profile: ProfileData = _e().profile()
			var offer := PerkOffer.new(db, _e().streams(), func(f: String) -> Variant: return profile.get_flag(f))
			var ids: Array[String] = offer.shortlist(run, level, int(combat_mods().get("crit_min", 20)))
			offer.record(run, ids)
			cached = {"level": level, "ids": ids}
			run.run_flags[FLAG_SHORTLIST] = cached
		return {"kind": "perk", "level": level, "options": (cached["ids"] as Array).duplicate()}
	var boss: Variant = run.run_flags.get(FLAG_BOSS_RELICS)
	if boss is Array and not (boss as Array).is_empty():
		return {"kind": "boss_relic", "options": (boss as Array).duplicate(), "skip_gold": int(run.run_flags.get("boss_skip_gold", 0))}
	return {}


## Resolves a Training card with +1 [param stat_name]. False when not due or capped.
func choose_training(stat_name: String) -> bool:
	var run: RunData = _e().run()
	if not Progression.new(_e().db()).apply_training(run, stat_name):
		return false
	_after_choice(run)
	return true


## Takes perk [param perk_id] from the pending shortlist ("" takes the
## Seasoned card when the shortlist is empty). False when not offered.
func choose_perk(perk_id: String) -> bool:
	var run: RunData = _e().run()
	var choice: Dictionary = pending_choice()
	if choice.get("kind", "") != "perk":
		return false
	var options: Array = choice["options"]
	var db: GameDb = _e().db()
	if options.is_empty() and perk_id == "":
		run.run_stats["max_hp_flat"] = int(run.run_stats.get("max_hp_flat", 0)) + db.balance_int("progression", "seasoned_max_hp", 10)
	elif options.has(perk_id):
		run.perk_ids.append(perk_id)
		RelicHooks.new(run, db).dispatch(&"on_pickup", {"only": "perk:" + perk_id})
	else:
		return false
	Progression.new(db).pop_pending(run)
	run.run_flags.erase(FLAG_SHORTLIST)
	_after_choice(run)
	return true


## Takes boss relic [param relic_id], or skips for gold with "". False when not offered.
func choose_boss_relic(relic_id: String) -> bool:
	var run: RunData = _e().run()
	var choice: Dictionary = pending_choice()
	if choice.get("kind", "") != "boss_relic":
		return false
	if relic_id == "":
		run.gold += int(choice.get("skip_gold", 0))
	elif not (choice["options"] as Array).has(relic_id) or not add_relic(relic_id):
		return false
	run.run_flags.erase(FLAG_BOSS_RELICS)
	run.run_flags.erase("boss_skip_gold")
	_after_choice(run)
	return true


## Turns the tavern's pending relic grants (Fortune Pick of the Pair and
## Patron's Gift: run_flags pending.relic_choices, mod.patrons_gift) into a
## relic choice on the map, one at a time, through the boss relic panel
## (no skip gold). A pending spell scroll with the spell slot already filled
## keeps the first spell (there is one slot) and is dropped.
func _promote_start_choices(run: RunData, db: GameDb) -> void:
	if run.run_flags.get(FLAG_BOSS_RELICS) is Array and not (run.run_flags[FLAG_BOSS_RELICS] as Array).is_empty():
		return
	if RunModifiers.is_active(run, "patrons_gift"):
		var gift: Array = run.run_flags.get(NarrativeEffects.PENDING_RELICS, [])
		gift.append({"rarity": "common", "choice": 2, "source": "fortune:patrons_gift"})
		run.run_flags[NarrativeEffects.PENDING_RELICS] = gift
		RunModifiers.clear(run, "patrons_gift")
	if run.run_flags.has(NarrativeEffects.PENDING_SCROLL):
		var scroll: String = str(run.run_flags[NarrativeEffects.PENDING_SCROLL])
		run.run_flags.erase(NarrativeEffects.PENDING_SCROLL)
		if run.spell_id == "" and db.has_entry(&"spells", scroll):
			run.spell_id = scroll
	var pending: Variant = run.run_flags.get(NarrativeEffects.PENDING_RELICS)
	if not (pending is Array) or (pending as Array).is_empty():
		return
	var next: Dictionary = (pending as Array).pop_front()
	if (pending as Array).is_empty():
		run.run_flags.erase(NarrativeEffects.PENDING_RELICS)
	var draw := RelicDraw.new(db, _e().streams())
	var ids: Array[String] = []
	for i: int in maxi(1, int(next.get("choice", 1))):
		var id: String = draw.draw_rarity(str(next.get("rarity", "common")), run, PackedStringArray(ids))
		if id != "" and not ids.has(id):
			ids.append(id)
	if not ids.is_empty():
		run.run_flags[FLAG_BOSS_RELICS] = ids
		run.run_flags["boss_skip_gold"] = 0


func _after_choice(run: RunData) -> void:
	_sync_build(run)
	if run.phase == RunData.PHASE_ON_MAP:
		run.rng = _e().streams().get_state()
		_e().save(&"choice")
	run_changed.emit()


## The act whose title card the map should play (0 for none).
func act_intro() -> int:
	return int(_e().run().run_flags.get(FLAG_ACT_INTRO, 0))


## The map played the act title card; it will not play again on resume.
func acknowledge_act_intro() -> void:
	_e().run().run_flags.erase(FLAG_ACT_INTRO)


## Debug builds only: walks [param steps] nodes up the map as if each were
## cleared (no routing, no saving), for screenshots and manual testing.
func debug_walk(steps: int) -> void:
	if not OS.is_debug_build():
		return
	var run: RunData = _e().run()
	for i: int in steps:
		var options: Array[MapNode] = current_graph().reachable(run.node_id)
		if options.is_empty() or options[0].type == MapNode.BOSS:
			return
		var n: MapNode = options[options.size() / 2]
		run.node_id = n.id()
		run.row = n.row
		run.visited.append(n.id())
		run.run_stats["nodes"] = int(run.run_stats.get("nodes", 0)) + 1
		if n.type == MapNode.FIGHT or n.type == MapNode.ELITE:
			EmberTally.record_room(run, String(n.type))
	run.embers_pending = EmberTally.accrued(run, _e().db())
	run_changed.emit()


func _set_flag(flag: String, value: Variant) -> void:
	_e().profile().set_flag(flag, value)
	_e().emit(&"flag_changed", [StringName(flag), value])
