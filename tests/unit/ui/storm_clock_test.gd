extends GdUnitTestSuite
## StormClock: rare distant lightning for the title, a subtle stepped
## flicker, and none at all when flashes are disabled.

const INTERVAL := Vector2(20, 40)


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 99
	return r


func test_disabled_never_strikes() -> void:
	var s := StormClock.new(INTERVAL, false, _rng())
	for i: int in 60 * 120:
		assert_int(s.step(1.0 / 60.0)).is_equal(0)
		assert_bool(s.struck).is_false()
	s.strike()
	assert_int(s.step(0.01)).is_equal(0)
	assert_float(s.time_to_next()).is_equal(INF)


func test_zero_interval_disables() -> void:
	assert_bool(StormClock.new(Vector2.ZERO, true, _rng()).enabled).is_false()


func test_first_strike_is_not_at_once_and_strikes_are_rare() -> void:
	var s := StormClock.new(INTERVAL, true, _rng())
	assert_float(s.time_to_next()).is_greater_equal(INTERVAL.x * 0.5)
	var strikes: int = 0
	var lit_frames: int = 0
	for i: int in 60 * 300:
		if s.step(1.0 / 60.0) > 0:
			lit_frames += 1
		if s.struck:
			strikes += 1
	# Five minutes: between 300/40 and 300/20 strikes, plus the early first.
	assert_int(strikes).is_between(7, 16)
	# Subtle: the sky is lifted well under 2% of the time.
	assert_float(float(lit_frames) / (60.0 * 300.0)).is_less(0.02)


func test_flicker_pattern_is_a_stepped_double_flash() -> void:
	assert_int(StormClock.flash_level(-1.0)).is_equal(0)
	assert_int(StormClock.flash_level(0.0)).is_equal(1)
	assert_int(StormClock.flash_level(0.05)).is_equal(2)
	assert_int(StormClock.flash_level(0.1)).is_equal(1)
	assert_int(StormClock.flash_level(0.15)).is_equal(0)
	assert_int(StormClock.flash_level(0.22)).is_equal(1)
	assert_int(StormClock.flash_level(StormClock.duration() + 0.01)).is_equal(0)


func test_flashes_stay_under_three_a_second() -> void:
	# A flash is a rise from dark; count rises within one strike.
	var rises: int = 0
	var prev: int = 0
	var full_steps: int = 0
	for p: Vector2 in StormClock.PATTERN:
		if prev == 0 and int(p.y) > 0:
			rises += 1
		if int(p.y) == 2:
			full_steps += 1
		prev = int(p.y)
	assert_int(rises).is_less(3)
	assert_int(full_steps).is_equal(1)
	assert_float(StormClock.duration()).is_less_equal(1.0)


func test_strike_now_reports_struck_once() -> void:
	var s := StormClock.new(INTERVAL, true, _rng())
	s.strike()
	assert_bool(s.struck).is_true()
	assert_int(s.step(0.01)).is_equal(1)
	assert_bool(s.struck).is_false()
	assert_float(s.time_to_next()).is_between(INTERVAL.x, INTERVAL.y)
