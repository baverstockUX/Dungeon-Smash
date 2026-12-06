extends GdUnitTestSuite
## MusicProximity: Tobin's lute is loud beside him, quieter across the room,
## never silent, and the live level eases without zipper jumps.

const CFG: Dictionary = {"near_px": 56, "rolloff": 1.0, "floor_db": -17.0, "smoothing_s": 0.3}

var _c: MusicProximity


func before_test() -> void:
	_c = MusicProximity.new(CFG)


func test_full_level_inside_the_near_radius() -> void:
	assert_float(_c.gain_db(0.0)).is_equal_approx(0.0, 0.0001)
	assert_float(_c.gain_db(56.0)).is_equal_approx(0.0, 0.0001)
	assert_float(_c.gain_db(-40.0)).is_equal_approx(0.0, 0.0001)


func test_inverse_distance_beyond_near() -> void:
	# At twice the near radius: floor + (1 - floor) * 0.5.
	var floor_lin: float = db_to_linear(-17.0)
	assert_float(_c.gain_linear(112.0)).is_equal_approx(floor_lin + (1.0 - floor_lin) * 0.5, 0.0001)


func test_level_falls_monotonically_with_distance() -> void:
	var last: float = 1.0
	for d: int in range(0, 1400, 20):
		var g: float = _c.gain_linear(float(d))
		assert_bool(g <= last + 0.000001).is_true()
		last = g


func test_never_silent_across_the_room() -> void:
	var far: float = _c.gain_db(1280.0)
	assert_float(far).is_greater(-17.0)
	assert_float(far).is_less(-14.0)
	assert_float(_c.gain_db(100000.0)).is_equal_approx(-17.0, 0.05)


func test_symmetric_left_and_right() -> void:
	assert_float(_c.gain_db(-300.0)).is_equal_approx(_c.gain_db(300.0), 0.0001)


func test_steeper_rolloff_is_quieter_at_the_same_distance() -> void:
	var steep := MusicProximity.new({"near_px": 56, "rolloff": 2.0, "floor_db": -17.0})
	assert_float(steep.gain_db(300.0)).is_less(_c.gain_db(300.0))


func test_missing_config_uses_defaults_and_clamps_bad_values() -> void:
	var d := MusicProximity.new({"near_px": -5, "floor_db": 6.0, "rolloff": "x"})
	assert_float(d.near_px).is_equal(1.0)
	assert_float(d.floor_db).is_equal(0.0)
	assert_float(d.rolloff).is_equal(1.0)


func test_follow_eases_with_its_time_constant() -> void:
	var v: float = _c.follow(0.0, -10.0, 0.3)
	assert_float(v).is_equal_approx(-10.0 * (1.0 - exp(-1.0)), 0.001)
	assert_float(_c.follow(-10.0, -10.0, 0.016)).is_equal(-10.0)


func test_follow_without_smoothing_snaps() -> void:
	var snap := MusicProximity.new({"smoothing_s": 0})
	assert_float(snap.follow(0.0, -12.0, 0.016)).is_equal(-12.0)
