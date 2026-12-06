extends GdUnitTestSuite
## SpawnMeter: spawn rates turned into whole spawns per frame, the same per
## second at any frame rate, and capped by live motes.

const RATE: float = 12.0


func _spawns(m: SpawnMeter, fps: float, seconds: float, cap: int = 0) -> int:
	var total: int = 0
	for i: int in roundi(fps * seconds):
		total += m.step(1.0 / fps, 0, cap)
	return total


func test_rate_per_second_at_any_frame_rate() -> void:
	for fps: float in [30.0, 60.0, 144.0]:
		assert_int(_spawns(SpawnMeter.new(RATE), fps, 5.0)).is_between(int(RATE * 5.0) - 1, int(RATE * 5.0))


func test_fractions_carry_over() -> void:
	# 0.5 spawns a frame: one every other frame, none lost.
	var m := SpawnMeter.new(30.0)
	var seq: Array[int] = []
	for i: int in 4:
		seq.append(m.step(1.0 / 60.0))
	assert_int(seq[0] + seq[1] + seq[2] + seq[3]).is_equal(2)


func test_zero_rate_or_zero_delta_spawns_nothing() -> void:
	assert_int(SpawnMeter.new(0.0).step(1.0)).is_equal(0)
	assert_int(SpawnMeter.new(RATE).step(0.0)).is_equal(0)


func test_cap_limits_and_drops_the_excess() -> void:
	var m := SpawnMeter.new(100.0)
	assert_int(m.step(1.0, 38, 40)).is_equal(2)
	assert_int(m.step(1.0, 40, 40)).is_equal(0)
	# Nothing was saved up while capped.
	assert_int(m.step(0.01, 0, 40)).is_equal(1)


func test_reset_clears_the_fraction() -> void:
	var m := SpawnMeter.new(RATE)
	m.step(0.05)
	m.reset()
	assert_int(m.step(0.05)).is_equal(0)
