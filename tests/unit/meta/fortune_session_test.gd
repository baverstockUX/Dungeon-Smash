extends GdUnitTestSuite
## FortuneSession and FortuneTable: rows, pity, the Luck reroll and the streak
## (tavern-hub.md criteria 3, 4, 8, 12; d20-resolution.md R11, F4).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")


## A D20 whose naturals come from a queue; the real roll_fortune arithmetic runs.
class QueuedD20 extends D20:
	var queue: Array[int] = []

	func _roll_dice(r: RollResult, _stream: StringName, _advantage: int) -> void:
		var n: int = queue.pop_front()
		r.dice = [n]
		r.natural = n


var _db: GameDb
var _state: Dictionary
var _d20: QueuedD20
var _flags: FlagStore


func before_test() -> void:
	_db = Fx.db()
	_state = {}
	_d20 = QueuedD20.new(RngStreams.new())
	_flags = FlagStore.new(ProfileData.new(), _db)


func _session(f: int = 0, luck: int = 1) -> FortuneSession:
	return FortuneSession.new(_db, _state, _d20, f, luck, _flags)


func _row(natural: int, streak: int, f: int) -> int:
	_state.clear()
	_state["bad_streak"] = streak
	_d20.queue = [natural]
	return int(_session(f).roll()["row"])


func test_rows_match_the_acceptance_table() -> void:
	assert_int(_row(1, 2, 0)).is_equal(6)
	assert_int(_row(20, 2, 0)).is_equal(20)
	assert_int(_row(19, 2, 0)).is_equal(19)
	assert_int(_row(1, 0, 2)).is_equal(3)
	assert_int(_row(18, 0, 2)).is_equal(19)


func test_two_bad_results_bring_pity_then_reset() -> void:
	_d20.queue = [3, 6, 11]
	for expected_streak: int in [1, 2]:
		var s := _session()
		s.roll()
		s.accept()
		assert_int(s.bad_streak()).is_equal(expected_streak)
		s.clear()
	var third := _session()
	assert_int(third.pity_bonus()).is_equal(5)
	assert_int(int(third.roll()["row"])).is_equal(16)
	assert_str(third.plate_text()).is_equal("d20 (11) + pity 5 = 16")
	third.accept()
	assert_int(third.bad_streak()).is_equal(0)
	assert_bool(_flags.get_bool("last_run.pity_applied")).is_true()
	assert_int(_flags.get_int("pity_triggered_total")).is_equal(1)


func test_result_is_kept_across_sessions() -> void:
	_d20.queue = [12]
	var first: Dictionary = _session().roll()
	_d20.queue = [2]
	assert_int(int(_session().roll()["row"])).is_equal(int(first["row"]))


func test_luck_reroll_offered_once_and_second_result_stands() -> void:
	_d20.queue = [2, 15]
	var s := _session(0, 1)
	s.roll()
	assert_bool(s.can_reroll()).is_true()
	var second: Dictionary = s.reroll()
	assert_int(int(second["row"])).is_equal(15)
	assert_int(int(second["first_row"])).is_equal(2)
	assert_bool(s.can_reroll()).is_false()
	assert_bool(s.luck_spent()).is_true()
	assert_int(s.bad_streak()).is_equal(0)


func test_reroll_keeps_pity_and_resets_streak() -> void:
	_state["bad_streak"] = 2
	_d20.queue = [1, 2]
	var s := _session()
	s.roll()
	assert_int(int(s.reroll()["row"])).is_equal(7)
	assert_int(s.bad_streak()).is_equal(0)


func test_no_reroll_without_luck_or_after_accepting() -> void:
	_d20.queue = [5]
	var s := _session(0, 0)
	s.roll()
	assert_bool(s.can_reroll()).is_false()
	_state.clear()
	_d20.queue = [5]
	var t := _session(0, 1)
	t.roll()
	t.accept()
	assert_bool(t.can_reroll()).is_false()


func test_natural_twenty_plate_says_so() -> void:
	_state["bad_streak"] = 2
	_d20.queue = [20]
	var s := _session(2)
	s.roll()
	assert_str(s.plate_text()).is_equal("NATURAL 20")
	assert_str(str(s.pending()["result_id"])).is_equal("the_house_blinks")


func test_band_frequencies_over_ten_thousand_seeded_rolls() -> void:
	var streams := RngStreams.new()
	streams.begin_run(2024)
	var d20 := D20.new(streams)
	var table := FortuneTable.new(_db)
	var counts: Dictionary = {}
	var n: int = 10000
	for i: int in n:
		var tier: String = table.tier_name(d20.roll_fortune(0, 0).total())
		counts[tier] = int(counts.get(tier, 0)) + 1
	assert_float(float(counts["Cursed"]) / n).is_between(0.04, 0.06)
	assert_float(float(counts["Minor bane"]) / n).is_between(0.29, 0.31)
	assert_float(float(counts["Minor boon"]) / n).is_between(0.29, 0.31)
	assert_float(float(counts["Boon"]) / n).is_between(0.29, 0.31)
	assert_float(float(counts["Major boon"]) / n).is_between(0.04, 0.06)


func test_table_covers_every_row_once() -> void:
	assert_array(FortuneTable.new(_db).coverage_errors()).is_empty()


func test_coverage_errors_name_gaps_and_overlaps() -> void:
	var doc: Dictionary = JSON.parse_string(Fx.FORTUNE_JSON)
	doc["bands"][1]["min"] = 1
	doc["bands"].remove_at(5)
	var db: GameDb = Fx.db({"fortune.json": doc})
	assert_array(FortuneTable.new(db).coverage_errors()).contains_exactly(["row 1 is covered by 2 bands", "row 6 is not covered by any band"])


func test_luck_never_exceeds_three_after_any_row() -> void:
	var table := FortuneTable.new(_db)
	for row: int in range(1, 21):
		var run := RunData.new()
		run.luck = 3
		run.max_hp = 100
		run.hp = 100
		var ctx := EffectContext.new(_db)
		ctx.run = run
		Fx.effects().apply_all(table.band(row)["effects"], ctx)
		assert_int(run.luck).is_less_equal(3)


func test_cursed_row_takes_hp_and_luck() -> void:
	var run := RunData.new()
	run.luck = 1
	run.max_hp = 100
	run.hp = 100
	var ctx := EffectContext.new(_db)
	ctx.run = run
	Fx.effects().apply_all(FortuneTable.new(_db).band(1)["effects"], ctx)
	assert_int(run.max_hp).is_equal(85)
	assert_int(run.luck).is_equal(0)
