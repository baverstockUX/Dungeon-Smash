extends GdUnitTestSuite
## AmbienceField: the tavern's fires heard as one sound. The loudest fire for
## the listener wins (the nearest with equal weights), its level follows the
## distance curve (loudest within a tile or two, a quiet floor across the
## room), and two fires never add up.

const CFG: Dictionary = {"near_px": 28, "rolloff": 1.5, "floor_db": -16.0}
## The tavern's fires: hearth, hearth (second wall tile), forge.
const HEARTH_A: float = 370.0
const HEARTH_B: float = 1010.0
const FORGE: float = 486.0

var _f: AmbienceField


func before_test() -> void:
	_f = AmbienceField.new(MusicProximity.new(CFG))
	_f.add(HEARTH_A)
	_f.add(HEARTH_B)
	_f.add(FORGE, -4.0)


func test_an_empty_field_is_silent() -> void:
	var empty := AmbienceField.new()
	assert_int(empty.pick(100.0)).is_equal(-1)
	assert_float(empty.gain_db(100.0)).is_equal(AmbienceField.SILENT_DB)


func test_equal_weights_pick_the_nearest() -> void:
	var f := AmbienceField.new(MusicProximity.new(CFG))
	f.add(100.0)
	f.add(500.0)
	assert_int(f.pick(120.0)).is_equal(0)
	assert_int(f.pick(480.0)).is_equal(1)
	assert_int(f.pick(299.0)).is_equal(0)
	assert_int(f.pick(301.0)).is_equal(1)


func test_a_tie_keeps_the_earlier_source() -> void:
	var f := AmbienceField.new(MusicProximity.new(CFG))
	f.add(100.0)
	f.add(300.0)
	assert_int(f.pick(200.0)).is_equal(0)


func test_the_tavern_fires_are_picked_where_the_newcomer_stands() -> void:
	assert_int(_f.pick(HEARTH_A)).is_equal(0)
	assert_int(_f.pick(HEARTH_B + 40.0)).is_equal(1)
	assert_int(_f.pick(FORGE)).is_equal(2)
	assert_int(_f.pick(0.0)).is_equal(0)
	assert_int(_f.pick(1280.0)).is_equal(1)


func test_a_quieter_forge_loses_to_a_hearth_a_little_further_away() -> void:
	# Half way between hearth and forge the hearth is nearer by nothing,
	# yet it wins: the forge is weighted down.
	var mid: float = (HEARTH_A + FORGE) * 0.5
	assert_int(_f.pick(mid)).is_equal(0)
	assert_int(_f.pick(mid + 10.0)).is_equal(0)


func test_loudest_beside_a_fire_and_a_quiet_floor_across_the_room() -> void:
	assert_float(_f.gain_db(HEARTH_A)).is_equal_approx(0.0, 0.0001)
	assert_float(_f.gain_db(HEARTH_A + 20.0)).is_equal_approx(0.0, 0.0001)
	assert_float(_f.gain_db(FORGE)).is_equal_approx(-4.0, 0.0001)
	var across: float = _f.gain_db(700.0)
	assert_float(across).is_less(-10.0)
	assert_float(across).is_greater(-16.0)


func test_louder_as_the_newcomer_walks_up_to_a_fire() -> void:
	var last: float = -INF
	for x: int in range(-200, 371, 10):
		var db: float = _f.gain_db(float(x))
		assert_bool(db >= last - 0.000001).is_true()
		last = db


func test_two_fires_never_sum_above_the_loudest() -> void:
	for x: int in range(0, 1281, 16):
		var heard: float = _f.gain_db(float(x))
		for i: int in _f.size():
			assert_bool(heard >= _f.source_db(i, float(x)) - 0.000001).is_true()
		assert_float(heard).is_less_equal(0.0001)


func test_moving_a_source() -> void:
	_f.set_x(2, 900.0)
	assert_float(_f.source_x(2)).is_equal(900.0)
	assert_int(_f.pick(900.0)).is_equal(2)
	assert_float(_f.source_db(7, 0.0)).is_equal(AmbienceField.SILENT_DB)
