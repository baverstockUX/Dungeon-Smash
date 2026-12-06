extends GdUnitTestSuite
## SmokePlume: the title's chimney smoke rises from both pots in an unbroken
## column, slows, swells, leans with the rain's wind and thins away; reduced
## motion plays it slower; a fixed seed gives the same plume.

const FRAME: float = 1.0 / 30.0
const WIND: float = 0.24


func _rng(seed: int = 7) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


## A plume that only ever lets out one puff, from the first pot, with no
## random sideways drift.
func _lone_puff(reduced: bool = false) -> SmokePlume:
	var p := SmokePlume.new(_rng())
	p.configure({"puff_s": 1000.0, "sway_px_s": 0.0}, reduced)
	p.clear()
	return p


func _live(p: SmokePlume) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for v: Vector4 in p.puffs:
		if v.w > 0.0:
			out.append(v)
	return out


func test_strength_thickens_holds_and_thins_to_nothing() -> void:
	assert_float(SmokePlume.strength(-0.1, 6.0)).is_equal(0.0)
	assert_float(SmokePlume.strength(0.0, 6.0)).is_equal(0.0)
	assert_float(SmokePlume.strength(0.15, 6.0)).is_equal_approx(1.0, 0.001)
	assert_float(SmokePlume.strength(1.0, 6.0)).is_equal_approx(1.0, 0.001)
	assert_float(SmokePlume.strength(3.0, 6.0)).is_between(0.2, 0.8)
	assert_float(SmokePlume.strength(5.9, 6.0)).is_less(0.01)
	assert_float(SmokePlume.strength(6.0, 6.0)).is_equal(0.0)


func test_rise_slows_evenly_to_the_kept_share() -> void:
	assert_float(SmokePlume.rise_speed(12.0, 0.0, 6.0, 0.4)).is_equal_approx(12.0, 0.001)
	assert_float(SmokePlume.rise_speed(12.0, 3.0, 6.0, 0.4)).is_equal_approx(8.4, 0.001)
	assert_float(SmokePlume.rise_speed(12.0, 6.0, 6.0, 0.4)).is_equal_approx(4.8, 0.001)
	assert_float(SmokePlume.rise_speed(12.0, 9.0, 6.0, 0.4)).is_equal_approx(4.8, 0.001)


func test_a_puff_rises_swells_and_fades() -> void:
	var p := _lone_puff()
	p.step(FRAME, WIND)
	var first: Array[Vector4] = _live(p)
	assert_int(first.size()).is_equal(1)
	# Born inside the first pot, below its mouth.
	assert_float(first[0].y).is_greater(SmokePlume.MOUTHS[0].y)
	var prev: Vector4 = first[0]
	var peak: float = 0.0
	for i: int in int(p.life_s * 1.2 / FRAME):
		p.step(FRAME, WIND)
		var live: Array[Vector4] = _live(p)
		if live.is_empty():
			break
		var now: Vector4 = live[0]
		assert_float(now.y).is_less(prev.y)
		assert_float(now.z).is_greater(prev.z)
		peak = maxf(peak, now.w)
		prev = now
	assert_float(peak).is_greater(0.6)
	# It has thinned away and its slot is free again.
	assert_int(p.alive()).is_equal(0)
	assert_float(prev.y).is_less(SmokePlume.MOUTHS[0].y - 30.0)


func test_wind_leans_the_smoke_with_the_rain() -> void:
	var still := _lone_puff()
	var windy := _lone_puff()
	var back := _lone_puff()
	for i: int in 90:
		still.step(FRAME, 0.0)
		windy.step(FRAME, WIND)
		back.step(FRAME, -WIND)
	var x0: float = _live(still)[0].x
	# The rain leans left (positive slant), and so does the smoke.
	assert_float(_live(windy)[0].x).is_less(x0 - 5.0)
	assert_float(_live(back)[0].x).is_greater(x0 + 5.0)


func test_the_column_never_breaks_at_either_pot() -> void:
	var p := SmokePlume.new(_rng(3))
	p.prewarm(p.life_s, WIND)
	for i: int in int(20.0 / FRAME):
		p.step(FRAME, WIND)
		for m: Vector2 in SmokePlume.MOUTHS:
			var near: bool = false
			for v: Vector4 in p.puffs:
				if v.w > 0.3 and absf(v.x - m.x) < 3.0 and v.y > m.y - 5.0 and v.y <= m.y + SmokePlume.BIRTH_DEPTH_PX:
					near = true
					break
			assert_bool(near).override_failure_message("no smoke at the pot %s on frame %d" % [m, i]).is_true()


func test_the_plume_stays_full_and_within_its_slots() -> void:
	var p := SmokePlume.new(_rng(5))
	p.prewarm(p.life_s * 1.2, WIND)
	assert_int(p.puffs.size()).is_equal(SmokePlume.MAX_PUFFS)
	for i: int in int(30.0 / FRAME):
		p.step(FRAME, WIND)
		assert_int(p.alive()).is_between(12, SmokePlume.MAX_PUFFS)


func test_the_plume_stays_inside_the_smoke_layer() -> void:
	# Strongest gust: the rain's slant leans about a quarter harder.
	var area: Rect2 = SmokeLayer.AREA
	var p := SmokePlume.new(_rng(11))
	p.prewarm(p.life_s, WIND * 1.25)
	for i: int in int(30.0 / FRAME):
		p.step(FRAME, WIND * 1.25)
		for v: Vector4 in p.puffs:
			if v.w > 0.1:
				assert_float(v.x - v.z).is_greater_equal(area.position.x)
				assert_float(v.x + v.z).is_less_equal(area.end.x)
				assert_float(v.y - v.z).is_less(area.end.y)


func test_reduced_motion_plays_slower() -> void:
	var full := _lone_puff()
	var calm := _lone_puff(true)
	for i: int in 30:
		full.step(FRAME, WIND)
		calm.step(FRAME, WIND)
	var start: float = SmokePlume.MOUTHS[0].y + SmokePlume.BIRTH_DEPTH_PX
	var full_rise: float = start - _live(full)[0].y
	var calm_rise: float = start - _live(calm)[0].y
	assert_float(calm_rise).is_equal_approx(full_rise * calm.reduced_speed, full_rise * 0.1)
	# Fewer puffs leave per real second, too.
	var a := SmokePlume.new(_rng())
	var b := SmokePlume.new(_rng())
	b.configure({}, true)
	a.step(4.0, WIND)
	b.step(4.0, WIND)
	assert_int(b.alive()).is_less(a.alive())


func test_same_seed_same_plume() -> void:
	var a := SmokePlume.new(_rng(21))
	var b := SmokePlume.new(_rng(21))
	for i: int in 120:
		a.step(FRAME, WIND)
		b.step(FRAME, WIND)
	assert_that(a.puffs).is_equal(b.puffs)


func test_configure_reads_balance_keys() -> void:
	var p := SmokePlume.new(_rng())
	p.configure({"puff_s": 0.5, "life_s": 4.0, "rise_px_s": 9.0, "radius_px": [1.0, 2.0], "reduced_speed_scale": 0.3}, true)
	assert_float(p.puff_s).is_equal(0.5)
	assert_float(p.life_s).is_equal(4.0)
	assert_float(p.rise_px_s).is_equal(9.0)
	assert_vector(p.radius_px).is_equal(Vector2(1.0, 2.0))
	assert_float(p.reduced_speed).is_equal(0.3)
	assert_bool(p.reduced).is_true()
	# Nonsense is clamped, missing keys keep their defaults.
	p.configure({"puff_s": 0.0, "rise_keep": 3.0}, false)
	assert_float(p.puff_s).is_greater(0.0)
	assert_float(p.rise_keep).is_equal(1.0)
	assert_float(p.life_s).is_equal(4.0)
