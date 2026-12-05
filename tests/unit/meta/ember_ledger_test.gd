extends GdUnitTestSuite
## EmberLedger: E_run and the tally (meta-progression.md criteria 1, 2, 12;
## tavern-hub.md criterion 7).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _ledger: EmberLedger
var _run: RunData


func before_test() -> void:
	_ledger = EmberLedger.new(Fx.db())
	_run = RunData.new()


func _clear(kind: StringName, act: int, times: int) -> void:
	for i: int in times:
		_ledger.record_clear(_run, kind, act)


func _reference_win_path() -> void:
	for act: int in [1, 2, 3]:
		_clear(&"fight", act, 2)
		_clear(&"elite", act, 1)
		_clear(&"boss", act, 1)


func test_two_act_one_fights_and_62_gold_bank_16() -> void:
	_clear(&"fight", 1, 2)
	_run.gold = 62
	assert_int(_ledger.finalise(_run, false, false)).is_equal(16)


func test_reference_victory_banks_241() -> void:
	_reference_win_path()
	_run.gold = 372
	assert_int(_ledger.finalise(_run, true, false)).is_equal(241)


func test_reference_victory_with_first_tale_banks_261() -> void:
	_reference_win_path()
	_run.gold = 372
	assert_int(_ledger.finalise(_run, true, true)).is_equal(261)


func test_tavern_worked_example_tallies_55() -> void:
	_clear(&"fight", 1, 4)
	_clear(&"elite", 1, 1)
	_run.gold = 87
	assert_float(_ledger.nodes_total(_run)).is_equal_approx(26.0, 0.0001)
	assert_int(_ledger.finalise(_run, false, true)).is_equal(55)


func test_first_room_death_banks_the_tip() -> void:
	assert_int(_ledger.finalise(_run, false, false)).is_equal(5)


func test_pending_tracks_rooms_while_live() -> void:
	_clear(&"fight", 2, 1)
	assert_int(_run.embers_pending).is_equal(6)
	_clear(&"fight", 2, 1)
	assert_int(_run.embers_pending).is_equal(12)


func test_finalise_is_idempotent() -> void:
	_clear(&"boss", 1, 1)
	var first: int = _ledger.finalise(_run, false, false)
	_clear(&"boss", 1, 1)
	assert_int(_ledger.finalise(_run, true, true)).is_equal(first)


func test_breakdown_skips_zero_lines() -> void:
	_clear(&"fight", 1, 1)
	var ids: Array = []
	for l: Dictionary in _ledger.breakdown(_run, false, false)["lines"]:
		ids.append(l["id"])
	assert_array(ids).contains_exactly(["tip", "rooms"])


func test_unknown_kind_earns_nothing() -> void:
	_ledger.record_clear(_run, &"treasure", 1)
	assert_int(_run.embers_pending).is_equal(0)
