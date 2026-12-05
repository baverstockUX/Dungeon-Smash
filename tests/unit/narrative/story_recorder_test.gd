extends GdUnitTestSuite
## StoryRecorder alongside RunFlow (dialogue-and-story.md flags; RunFlow
## owns runs_started, hands_won and tale_completed counters).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _rec: StoryRecorder


func before_test() -> void:
	_db = Fx.db()
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, _db)
	_rec = StoryRecorder.new(_db, _flags, _profile, Fx.effects())


func _run(id: int, tale: String) -> RunData:
	var run := RunData.new()
	run.run_id = id
	run.act = 2
	run.tale_id = tale
	run.weapon_id = "shortsword"
	return run


func test_run_start_without_counting_records_only_the_drawn_tale() -> void:
	_rec.record_run_start("rat_court", false)
	assert_int(_flags.get_int("runs_started")).is_equal(0)
	assert_bool(_profile.unlocked(StoryRecorder.DRAWN).has("rat_court")).is_true()


func test_flow_recorded_victory_does_not_count_the_hand_twice() -> void:
	_flags.set_value("hands_won", 1)
	var s: Dictionary = _rec.record_run_end(_run(4, ""), "victory", "", {"flow_recorded": true})
	assert_int(_flags.get_int("hands_won")).is_equal(1)
	assert_bool(s["hand_won"]).is_true()
	assert_bool(_flags.get_bool("last_run.hand_won")).is_true()


func test_flow_recorded_tale_trusts_the_first_completion_and_runs_its_effects() -> void:
	_flags.set_value("tale_completed.missing_brewer", 1)
	var s: Dictionary = _rec.record_run_end(_run(5, "missing_brewer"), "death", "cellar_grunt",
		{"flow_recorded": true, "tale_completed": true, "tale_first": true})
	assert_int(_flags.get_int("tale_completed.missing_brewer")).is_equal(1)
	assert_bool(s["tale_first"]).is_true()
	assert_int(_flags.get_int("brenna_clues")).is_equal(1)
	assert_int(_flags.get_int("tales_completed_total")).is_equal(1)
	assert_str(_flags.get_string("last_run.killer")).is_equal("cellar_grunt")
	assert_int(_flags.get_int("deaths_by_enemy.cellar_grunt")).is_equal(1)


func test_flow_recorded_run_is_recorded_once() -> void:
	var run: RunData = _run(6, "")
	_rec.record_run_end(run, "death", "cellar_grunt", {"flow_recorded": true})
	_rec.record_run_end(run, "death", "cellar_grunt", {"flow_recorded": true})
	assert_int(_flags.get_int("deaths_total")).is_equal(1)
