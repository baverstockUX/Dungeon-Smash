extends GdUnitTestSuite
## FireFlicker: the smoothed value noise that drives a fire's flame and its
## light. Deterministic, bounded, smooth between frames and the same at any
## frame rate.

const SEED: int = 7
const RATE_HZ: float = 2.5
const SMOOTH_S: float = 0.09
const DEPTH: float = 0.2


func _series(f: FireFlicker, dt: float, seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var t: float = 0.0
	while t < seconds:
		out.append(f.step(dt))
		t += dt
	return out


func test_same_seed_gives_the_same_series() -> void:
	var a := _series(FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH), 1.0 / 60.0, 3.0)
	var b := _series(FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH), 1.0 / 60.0, 3.0)
	assert_array(Array(a)).is_equal(Array(b))


func test_different_seeds_differ() -> void:
	var a := _series(FireFlicker.new(1, RATE_HZ, SMOOTH_S, DEPTH), 1.0 / 60.0, 2.0)
	var b := _series(FireFlicker.new(2, RATE_HZ, SMOOTH_S, DEPTH), 1.0 / 60.0, 2.0)
	assert_bool(Array(a) == Array(b)).is_false()


func test_level_stays_within_depth_without_kicks() -> void:
	var f := FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH)
	for v: float in _series(f, 1.0 / 60.0, 20.0):
		assert_float(v).is_between(1.0 - DEPTH - 0.0001, 1.0 + DEPTH + 0.0001)


func test_it_actually_flickers() -> void:
	var s := _series(FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH), 1.0 / 60.0, 10.0)
	var lo: float = 10.0
	var hi: float = -10.0
	for v: float in s:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	# Over ten seconds it swings across a good part of its range.
	assert_float(hi - lo).is_greater(DEPTH * 0.6)


func test_smoothed_so_it_never_jumps_between_frames() -> void:
	var dt: float = 1.0 / 60.0
	var s := _series(FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH), dt, 10.0)
	# The smoother moves at most (1 - e^(-dt/tau)) of the full range a frame.
	var max_step: float = (1.0 - exp(-dt / SMOOTH_S)) * 2.0 * DEPTH
	for i: int in range(1, s.size()):
		assert_float(absf(s[i] - s[i - 1])).is_less_equal(max_step + 0.0001)


func test_frame_rate_independent() -> void:
	var a := FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH)
	var b := FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH)
	_series(a, 1.0 / 30.0, 4.0)
	_series(b, 1.0 / 120.0, 4.0)
	assert_float(a.time()).is_equal_approx(b.time(), 0.04)
	assert_float(a.level()).is_equal_approx(b.level(), 0.03)


func test_kick_surges_then_decays() -> void:
	var f := FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH)
	var calm := FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH)
	f.kick(0.5)
	var peak: float = 0.0
	for i: int in 12:
		peak = maxf(peak, f.step(1.0 / 60.0) - calm.step(1.0 / 60.0))
	assert_float(peak).is_greater(0.2)
	for i: int in 180:
		f.step(1.0 / 60.0)
		calm.step(1.0 / 60.0)
	assert_float(absf(f.level() - calm.level())).is_less(0.01)


func test_zero_delta_changes_nothing() -> void:
	var f := FireFlicker.new(SEED, RATE_HZ, SMOOTH_S, DEPTH)
	var first: float = f.step(0.1)
	assert_float(f.step(0.0)).is_equal(first)


func test_value_noise_is_bounded_and_continuous() -> void:
	var prev: float = FireFlicker.value_noise(0.0, SEED)
	var x: float = 0.0
	while x < 20.0:
		var v: float = FireFlicker.value_noise(x, SEED)
		assert_float(v).is_between(0.0, 1.0)
		assert_float(absf(v - prev)).is_less(0.05)
		prev = v
		x += 0.01
	# Lattice points return their hash exactly.
	assert_float(FireFlicker.value_noise(3.0, SEED)).is_equal_approx(FireFlicker.hash01(3, SEED), 0.00001)
