extends GdUnitTestSuite
## RunFlow with an in-memory environment: run start, node entry and
## completion, act transition, kills, choices and the idempotent run end
## (foundation-api.md 6.5; run-map.md F5; meta-progression.md Embers).


class FakeEnv:
	extends RunFlowEnv
	var _db: GameDb
	var _reg := EffectRegistry.new()
	var _streams := RngStreams.new()
	var _profile := ProfileData.new()
	var _run := RunData.new()
	var routes: Array[StringName] = []
	var saves: Array[StringName] = []
	var signals: Array[StringName] = []
	var built: Array[StringName] = []

	func _init(p_db: GameDb) -> void:
		_db = p_db
		BuildEffects.register(_reg)

	func db() -> GameDb:
		return _db

	func effects() -> EffectRegistry:
		return _reg

	func streams() -> RngStreams:
		return _streams

	func profile() -> ProfileData:
		return _profile

	func run() -> RunData:
		return _run

	func begin(run_data: RunData) -> void:
		_run = run_data

	func end(result: Dictionary) -> void:
		_run.status = RunData.STATUS_ENDED
		_run.last_result = result

	func save(reason: StringName) -> void:
		saves.append(reason)

	func route(id: StringName) -> bool:
		routes.append(id)
		return true

	func is_built(id: StringName) -> bool:
		return built.has(id)

	func emit(signal_name: StringName, _args: Array = []) -> void:
		signals.append(signal_name)


func _flow() -> Array:
	var env := FakeEnv.new(RunFixture.db())
	var flow := RunFlow.new()
	flow.use_env(env)
	flow.start_run({"seed": 123456789, "background_id": "brawler", "tale_id": ""})
	return [flow, env]


func test_start_run_builds_the_run_and_routes_to_map() -> void:
	var s: Array = _flow()
	var env: FakeEnv = s[1]
	var run: RunData = env.run()
	assert_bool(run.is_active()).is_true()
	assert_int(run.run_id).is_equal(1)
	assert_int(run.max_hp).is_equal(100)
	assert_int(run.hp).is_equal(100)
	assert_int(int(run.stat_mods["might"])).is_equal(1)
	assert_str(run.weapon_id).is_equal("shortsword")
	assert_int(int(env.profile().get_flag("runs_started", 0))).is_equal(1)
	assert_array(env.saves).contains([&"run_start"])
	assert_array(env.routes).is_equal([&"run_map"])
	assert_bool(run.rng.has("streams")).is_true()


func test_choose_node_writes_node_state_saves_and_routes() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	var first: MapNode = flow.reachable_nodes()[0]
	flow.choose_node(first.id())
	var run: RunData = env.run()
	assert_str(String(run.phase)).is_equal("node_entered")
	assert_str(str(run.node_state["kind"])).is_equal("fight")
	assert_str(str(run.node_state["room_id"])).is_not_empty()
	assert_array(run.visited).contains([first.id()])
	assert_array(env.saves).contains([&"node_entered"])
	assert_str(String(env.routes.back())).is_equal("combat_room")


func test_unreachable_node_is_ignored() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	flow.choose_node("a1r5n0")
	assert_str(String(env.run().phase)).is_equal("on_map")
	assert_int(env.routes.size()).is_equal(1)


func test_complete_fight_grants_room_xp_embers_and_returns_to_map() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	flow.choose_node(flow.reachable_nodes()[0].id())
	flow.on_enemy_killed("cellar_grunt", 6, 3)
	flow.complete_node({"cleared": true, "hp": 80})
	var run: RunData = env.run()
	assert_int(run.xp).is_equal(16)
	assert_int(run.gold).is_equal(3)
	assert_int(run.hp).is_equal(80)
	assert_int(run.embers_pending).is_equal(4)
	assert_str(String(run.phase)).is_equal("on_map")
	assert_str(String(env.routes.back())).is_equal("run_map")
	assert_int(flow.reachable_nodes().size()).is_greater(0)


func test_level_up_queues_a_choice_that_blocks_the_map() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	flow.grant_xp(20)
	var choice: Dictionary = flow.pending_choice()
	assert_str(str(choice["kind"])).is_equal("perk")
	assert_int((choice["options"] as Array).size()).is_equal(3)
	assert_array(flow.reachable_nodes()).is_empty()
	assert_array(flow.pending_choice()["options"]).is_equal(choice["options"])
	assert_bool(flow.choose_perk("not_offered")).is_false()
	assert_bool(flow.choose_perk(str(choice["options"][0]))).is_true()
	assert_bool(flow.pending_choice().is_empty()).is_true()
	assert_int(env.run().perk_ids.size()).is_equal(1)


func test_boss_completion_moves_to_next_act_with_heal_and_offer() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	var run: RunData = env.run()
	run.phase = RunData.PHASE_NODE_ENTERED
	run.node_state = {"kind": "boss"}
	flow.complete_node({"hp": 40})
	assert_int(run.act).is_equal(2)
	assert_int(run.hp).is_equal(65)
	assert_str(run.node_id).is_equal("")
	assert_int(int(env.profile().get_flag("act_reached_max", 0))).is_equal(2)
	var choice: Dictionary = flow.pending_choice()
	assert_str(str(choice["kind"])).is_equal("boss_relic")
	assert_int((choice["options"] as Array).size()).is_equal(3)
	assert_bool(flow.choose_boss_relic("")).is_true()
	assert_int(run.gold).is_equal(50)
	assert_str(String(env.routes.back())).is_equal("run_map")


func test_run_end_is_idempotent() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	var run: RunData = env.run()
	run.gold = 100
	flow.player_died()
	flow.player_died()
	flow.abandon()
	assert_int(env.profile().embers).is_equal(10)
	assert_int(env.profile().last_concluded_run_id).is_equal(1)
	assert_int(env.saves.count(&"run_end")).is_equal(1)
	assert_int(env.routes.count(&"run_results")).is_equal(1)
	assert_int(env.signals.count(&"run_ended")).is_equal(1)
	assert_str(str(run.last_result["outcome"])).is_equal("death")
	assert_int(int(run.last_result["embers"])).is_equal(10)


func test_kill_after_death_counts_only_for_summary() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	flow.player_died()
	flow.on_enemy_killed("cellar_grunt", 6, 3)
	assert_int(env.run().xp).is_equal(0)
	assert_int(int(env.run().run_stats["kills"])).is_equal(1)


func test_victory_after_act_three_boss_routes_to_results_before_the_final_hand() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	env.built.append(&"ending")
	var run: RunData = env.run()
	run.act = 3
	run.phase = RunData.PHASE_NODE_ENTERED
	run.node_state = {"kind": "boss"}
	flow.complete_node({})
	assert_str(String(run.status)).is_equal("ended")
	# Only the Final Hand plays the ending (dialogue-and-story.md Endings).
	assert_str(String(env.routes.back())).is_equal("run_results")
	assert_int(int(env.profile().get_flag("hands_won", 0))).is_equal(1)
	# 5 tip + 25 x 2 boss + 25 won
	assert_int(int(run.last_result["embers"])).is_equal(80)


func test_add_relic_runs_pickup_hooks_and_raises_max_hp() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	assert_bool(flow.add_relic("tavern_tankard")).is_true()
	assert_bool(flow.add_relic("tavern_tankard")).is_false()
	assert_int(env.run().max_hp).is_equal(115)
	assert_bool(flow.add_relic("bent_copper_penny")).is_true()
	assert_int(env.run().luck).is_equal(1)


func test_ember_tally_matches_worked_example() -> void:
	var db := RunFixture.db()
	var r := RunData.new()
	r.run_stats = {"rooms": {"1": {"fight": 2, "elite": 1, "boss": 1}, "2": {"fight": 2, "elite": 1, "boss": 1},
		"3": {"fight": 2, "elite": 1, "boss": 1}}}
	r.gold = 372
	assert_int(EmberTally.final(r, db, true, false)).is_equal(241)
	assert_int(EmberTally.final(r, db, true, true)).is_equal(261)


func test_room_cleared_hooks_fire_once_when_the_room_notifies_first() -> void:
	var s: Array = _flow()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	var run: RunData = env.run()
	run.perk_ids.append("hearty_meal")
	run.hp = 50
	flow.choose_node(flow.reachable_nodes()[0].id())
	var out: Dictionary = flow.notify(&"on_room_cleared", {"kind": "fight", "act": 1})
	assert_int(int(out.get("heal", 0))).is_equal(8)
	assert_bool(flow.notify(&"on_room_cleared", {"kind": "fight"}).has("heal")).is_false()
	flow.complete_node({"cleared": true})
	assert_int(run.hp).is_equal(50)
