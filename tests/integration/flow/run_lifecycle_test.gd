extends GdUnitTestSuite
## The run lifecycle end to end through RunFlow with an in-memory
## environment (no autoloads, no file I/O): start, node entry and
## completion, an event that turns into a fight, a forged pass, a boss kill,
## death with its killer, Ember banking exactly once, crediting a run saved
## as ended, and a second run that starts clean
## (foundation-api.md 6.5; run-map.md; meta-progression.md Embers).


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


const SEED_A: int = 123456789
const SEED_B: int = 987654321


func _setup() -> Array:
	var env := FakeEnv.new(RunFixture.db())
	var flow := RunFlow.new()
	flow.use_env(env)
	return [flow, env]


func _start(flow: RunFlow, run_seed: int = SEED_A) -> void:
	flow.start_run({"seed": run_seed, "background_id": "brawler", "tale_id": ""})


## Walks onto the first reachable node of the next row and completes it.
func _clear_next(flow: RunFlow, result: Dictionary = {}) -> String:
	var next: MapNode = flow.reachable_nodes()[0]
	flow.choose_node(next.id())
	flow.complete_node(result)
	return String(next.type)


func test_start_node_and_return_to_map() -> void:
	var s: Array = _setup()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	_start(flow)
	assert_str(String(env.routes.back())).is_equal("run_map")
	var kind: String = _clear_next(flow, {"cleared": true, "hp": 90})
	var run: RunData = env.run()
	assert_str(kind).is_equal("fight")
	assert_str(String(run.phase)).is_equal("on_map")
	assert_int(run.hp).is_equal(90)
	assert_int(int(run.run_stats["nodes"])).is_equal(1)
	assert_int(run.embers_pending).is_greater(0)
	assert_array(env.routes).is_equal([&"run_map", &"combat_room", &"run_map"])


func test_death_records_killer_and_banks_embers_once() -> void:
	var s: Array = _setup()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	_start(flow)
	_clear_next(flow, {"cleared": true})
	var run: RunData = env.run()
	var pending: int = run.embers_pending
	flow.choose_node(flow.reachable_nodes()[0].id())
	flow.player_died("cellar_grunt")
	flow.player_died("someone_else")
	assert_str(String(run.status)).is_equal("ended")
	assert_str(str(run.last_result["outcome"])).is_equal("death")
	assert_str(str(run.last_result["killed_by"])).is_equal("cellar_grunt")
	var banked: int = int(run.last_result["embers"])
	assert_int(banked).is_greater_equal(pending)
	assert_int(env.profile().embers).is_equal(banked)
	assert_int(env.profile().last_concluded_run_id).is_equal(1)
	assert_int(env.saves.count(&"run_end")).is_equal(1)
	assert_int(env.routes.count(&"run_results")).is_equal(1)
	# The title or tavern credit check must not bank it a second time.
	assert_bool(flow.credit_if_ended()).is_false()
	assert_int(env.profile().embers).is_equal(banked)


func test_credit_if_ended_banks_an_unconcluded_run_once() -> void:
	var s: Array = _setup()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	_start(flow)
	var run: RunData = env.run()
	# A run saved as ended whose profile write was lost (crash after run.json).
	run.status = RunData.STATUS_ENDED
	run.embers_pending = 30
	assert_bool(flow.credit_if_ended()).is_true()
	assert_int(env.profile().embers).is_equal(30)
	assert_int(env.profile().last_concluded_run_id).is_equal(run.run_id)
	assert_bool(flow.credit_if_ended()).is_false()
	assert_int(env.profile().embers).is_equal(30)


func test_second_run_starts_clean() -> void:
	var s: Array = _setup()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	_start(flow)
	_clear_next(flow, {"cleared": true, "hp": 40})
	flow.on_enemy_killed("cellar_grunt", 6, 9)
	flow.player_died("cellar_grunt")
	var first: RunData = env.run()
	_start(flow, SEED_B)
	var second: RunData = env.run()
	assert_object(second).is_not_same(first)
	assert_int(second.run_id).is_equal(2)
	assert_bool(second.is_active()).is_true()
	assert_int(second.hp).is_equal(second.max_hp)
	assert_int(second.gold).is_equal(0)
	assert_int(second.xp).is_equal(0)
	assert_int(int(second.run_stats["kills"])).is_equal(0)
	assert_str(str(second.run_stats.get("killed_by", ""))).is_equal("")
	assert_array(second.visited).is_empty()
	assert_int(int(env.profile().get_flag("runs_started", 0))).is_equal(2)
	assert_int(flow.reachable_nodes().size()).is_greater(0)
	# The second run can end too, and is banked under its own id.
	var before: int = env.profile().embers
	flow.abandon()
	assert_int(env.profile().last_concluded_run_id).is_equal(2)
	assert_int(env.profile().embers).is_greater_equal(before)
	assert_int(env.routes.count(&"run_results")).is_equal(2)


func test_event_start_fight_becomes_a_fight_in_place() -> void:
	var s: Array = _setup()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	_start(flow)
	var run: RunData = env.run()
	run.phase = RunData.PHASE_NODE_ENTERED
	run.node_state = {"kind": "event", "event_id": "ev_a1_0"}
	flow.complete_node({"start_fight": {"tag": "rat", "budget": 4}})
	assert_str(String(run.phase)).is_equal("node_entered")
	assert_str(str(run.node_state["kind"])).is_equal("fight")
	assert_bool(bool(run.node_state["event_fight"])).is_true()
	assert_int(int(run.node_state["fight_budget"])).is_equal(4)
	assert_array(run.node_state["fight_tags"]).is_equal(["rat"])
	assert_str(str(run.node_state["room_id"])).is_not_empty()
	assert_str(String(env.routes.back())).is_equal("combat_room")
	flow.complete_node({"cleared": true})
	assert_str(String(run.phase)).is_equal("on_map")
	assert_str(String(env.routes.back())).is_equal("run_map")


func test_free_next_row_opens_the_whole_row_once() -> void:
	var s: Array = _setup()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	_start(flow)
	_clear_next(flow, {"cleared": true})
	var run: RunData = env.run()
	var row_size: int = flow.current_graph().row_nodes(run.row + 1).size()
	run.run_flags[RunFlow.FLAG_FREE_ROW] = true
	assert_int(flow.reachable_nodes().size()).is_equal(row_size)
	var last: MapNode = flow.reachable_nodes().back()
	flow.choose_node(last.id())
	assert_str(run.node_id).is_equal(last.id())
	assert_bool(run.run_flags.has(RunFlow.FLAG_FREE_ROW)).is_false()


func test_boss_kill_is_recorded_in_the_result() -> void:
	var s: Array = _setup()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	_start(flow)
	var run: RunData = env.run()
	run.phase = RunData.PHASE_NODE_ENTERED
	run.node_state = {"kind": "boss", "boss_id": "cellar_warden"}
	flow.on_boss_killed("cellar_warden")
	flow.on_boss_killed("cellar_warden")
	assert_array(run.run_stats[RunFlow.STAT_BOSSES]).is_equal(["cellar_warden"])
	flow.player_died("")
	assert_array(run.last_result["bosses_beaten"]).is_equal(["cellar_warden"])


func test_non_final_win_goes_to_results_and_final_hand_to_ending() -> void:
	var s: Array = _setup()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	env.built.append(&"ending")
	_start(flow)
	var run: RunData = env.run()
	run.act = 3
	run.phase = RunData.PHASE_NODE_ENTERED
	run.node_state = {"kind": "boss"}
	flow.complete_node({})
	assert_str(str(run.last_result["outcome"])).is_equal("victory")
	assert_str(String(env.routes.back())).is_equal("run_results")
	# A run started with every hand won plays the Final Hand, then the ending.
	_start(flow, SEED_B)
	run = env.run()
	run.run_flags["hands_won_at_start"] = 3
	run.act = 3
	run.phase = RunData.PHASE_NODE_ENTERED
	run.node_state = {"kind": "final"}
	flow.complete_node({})
	assert_str(String(env.routes.back())).is_equal("ending")


func test_limited_check_bonus_is_spent_per_check() -> void:
	var s: Array = _setup()
	var flow: RunFlow = s[0]
	var env: FakeEnv = s[1]
	_start(flow)
	var run: RunData = env.run()
	run.run_flags["mod.check_bonus"] = {"value": 1, "act": 0, "uses": 3}
	run.run_flags["mod.event_dc_bonus"] = {"value": 2, "act": 1, "uses": 0}
	run.phase = RunData.PHASE_NODE_ENTERED
	run.node_state = {"kind": "event", "event_id": "ev_a1_0"}
	flow.complete_node({"checks_made": 2})
	assert_int(int((run.run_flags["mod.check_bonus"] as Dictionary)["uses"])).is_equal(1)
	assert_bool(run.run_flags.has("mod.event_dc_bonus")).is_false()
