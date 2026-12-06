extends GdUnitTestSuite
## TaleTracker completion and StoryRecorder's run-end flags (tales.md rules 6
## and 7; dialogue-and-story.md story flags).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _run: RunData


func before_test() -> void:
	_db = Fx.db()
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, _db)
	_run = RunData.new()
	_run.run_id = 7
	_run.tale_id = "missing_brewer"
	_run.act = 1


func _recorder() -> StoryRecorder:
	return StoryRecorder.new(_db, _flags, _profile, Fx.effects())


func test_brewer_completes_after_rescue_and_row_seven_hearth() -> void:
	var tracker := TaleTracker.new(_db, _run, _flags)
	var fired: Array = []
	tracker.tale_completed.connect(func(id: String) -> void: fired.append(id))
	assert_bool(tracker.on_node_completed(&"hearth", 1, 7)).is_false()
	assert_bool(tracker.add_progress("wendel_rescued")).is_true()
	assert_bool(tracker.is_complete()).is_true()
	assert_bool(tracker.add_progress("wendel_rescued")).is_false()
	assert_array(fired).contains_exactly(["missing_brewer"])


func test_rat_court_completes_on_the_rat_king() -> void:
	_run.tale_id = "rat_court"
	var tracker := TaleTracker.new(_db, _run, _flags)
	tracker.on_boss_killed("cellar_warden")
	assert_bool(tracker.is_complete()).is_false()
	tracker.on_boss_killed("rat_king")
	assert_bool(tracker.is_complete()).is_true()


func test_debt_completes_either_way() -> void:
	_run.tale_id = "debt_called_in"
	var tracker := TaleTracker.new(_db, _run, _flags)
	assert_bool(tracker.add_progress("debt_fought")).is_true()


func test_tale_progress_effect_writes_the_run() -> void:
	var ctx := EffectContext.new(_db)
	ctx.run = _run
	Fx.effects().apply({"type": "tale_progress", "key": "wendel_rescued"}, ctx)
	assert_int(int(_run.tale_progress["wendel_rescued"])).is_equal(1)


func test_completed_tale_then_death_writes_flags_and_first_clue() -> void:
	_run.tale_progress = {"completed": 1}
	_run.gold = 87
	_run.weapon_id = "shortsword"
	var summary: Dictionary = _recorder().record_run_end(_run, "death", "mould_caster")
	assert_bool(summary["tale_first"]).is_true()
	assert_int(_flags.get_int("tale_completed.missing_brewer")).is_equal(1)
	assert_int(_flags.get_int("brenna_clues")).is_equal(1)
	assert_int(_flags.get_int("deaths_total")).is_equal(1)
	assert_int(_flags.get_int("deaths_by_enemy.mould_caster")).is_equal(1)
	assert_str(_flags.get_string("last_run.killer")).is_equal("mould_caster")
	assert_int(_flags.get_int("last_run.gold_lost")).is_equal(87)
	assert_bool(_flags.get_bool("last_run.tale_completed")).is_true()


func test_second_completion_gives_no_first_clue() -> void:
	_run.tale_progress = {"completed": 1}
	_recorder().record_run_end(_run, "death", "rat_swarm")
	var again := RunData.new()
	again.run_id = 8
	again.tale_id = "missing_brewer"
	again.tale_progress = {"completed": 1}
	var summary: Dictionary = _recorder().record_run_end(again, "death", "rat_swarm")
	assert_bool(summary["tale_first"]).is_false()
	assert_int(_flags.get_int("brenna_clues")).is_equal(1)
	assert_int(_flags.get_int("tales_completed_total")).is_equal(2)


func test_run_end_is_idempotent_per_run() -> void:
	_recorder().record_run_end(_run, "death", "rat_swarm")
	var summary: Dictionary = _recorder().record_run_end(_run, "death", "rat_swarm")
	assert_bool(summary["recorded"]).is_false()
	assert_int(_flags.get_int("deaths_total")).is_equal(1)


func test_victory_wins_a_hand_capped_at_three() -> void:
	for i: int in 5:
		var r := RunData.new()
		r.run_id = 100 + i
		r.act = 3
		_recorder().record_run_end(r, "victory", "", {"bosses": ["croupiers_champion"]})
	assert_int(_flags.get_int("hands_won")).is_equal(3)
	assert_int(_flags.get_int("bosses_beaten.croupiers_champion")).is_equal(5)
	assert_int(_flags.get_int("act_reached_max")).is_equal(3)
	assert_str(_flags.get_string("last_run.killer")).is_equal("")


func test_patron_tale_completion_resolves_the_thread() -> void:
	_run.tale_id = "coalhand_lantern"
	_run.tale_progress = {"completed": 1}
	_recorder().record_run_end(_run, "victory", "")
	assert_bool(_flags.get_bool("brenna_brother_found")).is_true()


func test_run_start_counts_and_marks_tale_drawn() -> void:
	_recorder().record_run_start("coalhand_lantern")
	assert_int(_flags.get_int("runs_started")).is_equal(1)
	assert_bool(_profile.is_unlocked(StoryRecorder.DRAWN, "coalhand_lantern")).is_true()


func test_tale_rules_read_planned_changes() -> void:
	var rules := TaleRules.new(_db, "rat_court")
	assert_float(rules.enemy_weight_mult("rat_swarm")).is_equal_approx(2.0, 0.0001)
	assert_float(rules.enemy_weight_mult("cellar_grunt")).is_equal_approx(1.0, 0.0001)
	# planned_boss_overrides is a schema ref, so the fixture stubs rat_king in enemies.json.
	assert_str(rules.boss_for_act(1, "cellar_warden")).is_equal("rat_king")
	assert_str(rules.boss_for_act(2, "drowned_choirmaster")).is_equal("drowned_choirmaster")


func test_debt_tale_starts_with_gold() -> void:
	var run := RunData.new()
	TaleRules.new(_db, "debt_called_in").apply_run_effects(run, Fx.effects())
	assert_int(run.gold).is_equal(100)
