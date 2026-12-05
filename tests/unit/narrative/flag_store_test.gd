extends GdUnitTestSuite
## FlagStore: registry-checked reads and writes over ProfileData.flags (ADR-0008).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore


func before_test() -> void:
	_db = Fx.db()
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, _db)


func test_unset_flag_reads_registered_default() -> void:
	assert_int(_flags.get_value("hands_won")).is_equal(0)
	assert_bool(_flags.get_value("mara_truth")).is_false()
	assert_str(_flags.get_value("background")).is_equal("")


func test_family_flag_reads_default_and_counts() -> void:
	assert_int(_flags.get_int("deaths_by_enemy.cellar_grunt")).is_equal(0)
	_flags.add("deaths_by_enemy.cellar_grunt", 2)
	assert_int(_flags.get_int("deaths_by_enemy.cellar_grunt")).is_equal(2)
	assert_int(_profile.flags["deaths_by_enemy.cellar_grunt"]).is_equal(2)


func test_unknown_flag_is_refused() -> void:
	assert_bool(_flags.set_value("made_up_flag", 1)).is_false()
	assert_bool(_profile.flags.has("made_up_flag")).is_false()
	assert_bool(_flags.is_registered("made_up_flag")).is_false()


func test_wrong_type_is_refused() -> void:
	assert_bool(_flags.set_value("hands_won", "two")).is_false()
	assert_bool(_flags.set_value("mara_truth", "yes")).is_false()
	assert_int(_flags.get_int("hands_won")).is_equal(0)


func test_whole_float_becomes_int() -> void:
	assert_bool(_flags.set_value("hands_won", 2.0)).is_true()
	assert_that(typeof(_profile.flags["hands_won"])).is_equal(TYPE_INT)


func test_stats_family_reads_profile_stats() -> void:
	_profile.add_stat("crits_total", 25)
	assert_int(_flags.get_int("stats.crits_total")).is_equal(25)
	_flags.set_value("stats.spells_cast", 4)
	assert_int(_profile.stat("spells_cast")).is_equal(4)


func test_run_scoped_flags_are_refused() -> void:
	assert_bool(_flags.set_value("tale_progress.wendel_rescued", 1)).is_false()


func test_write_emits_flag_changed() -> void:
	var seen: Array = []
	_flags.flag_changed.connect(func(f: String, v: Variant) -> void: seen.append([f, v]))
	_flags.add("deaths_total")
	assert_array(seen).contains_exactly([["deaths_total", 1]])


func test_sum_family_adds_every_key() -> void:
	_flags.add("tale_completed.missing_brewer", 2)
	_flags.add("tale_completed.rat_court", 1)
	assert_int(_flags.sum_family("tale_completed")).is_equal(3)


func test_evaluator_uses_defaults_for_unset_flags() -> void:
	var ce := _flags.evaluator()
	assert_bool(ce.evaluate_all([Fx.cond("hands_won", "==", 0), Fx.cond("final_hand_won", "!=", true)])).is_true()
