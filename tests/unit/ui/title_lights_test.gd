extends GdUnitTestSuite
## TitleLights: the title's windows and lamps flicker clearly but gently
## (never faster than about 3 Hz), each in its own time, with soft dips;
## reflections and halos follow their light; someone now and then walks past
## a downstairs window; reduced motion and Reduce flashing calm it all down.

const FRAME: float = 1.0 / 60.0
const NO_DIPS: Dictionary = {"window": {"dip_steps": 0.0}, "lamp": {"dip_steps": 0.0}}


func _rng(seed: int = 5) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


func _lights(reduced: bool = false, gentle: bool = false, cfg: Dictionary = {}) -> TitleLights:
	var l := TitleLights.new(_rng())
	l.configure(cfg, reduced, gentle)
	return l


## Each light's palette steps, frame by frame, for [param seconds].
func _series(l: TitleLights, seconds: float) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	for i: int in TitleLights.KINDS.size():
		out.append(PackedFloat32Array())
	for f: int in int(seconds / FRAME):
		l.step(FRAME)
		for i: int in TitleLights.KINDS.size():
			out[i].append(l.steps(i))
	return out


func _range(s: PackedFloat32Array) -> float:
	var lo: float = INF
	var hi: float = -INF
	for v: float in s:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	return hi - lo


func _min(s: PackedFloat32Array) -> float:
	var lo: float = INF
	for v: float in s:
		lo = minf(lo, v)
	return lo


func test_tables_line_up() -> void:
	assert_int(TitleLights.GLOWS.size()).is_equal(TitleLights.KINDS.size())
	assert_int(TitleLights.REGION_LIGHT.size()).is_equal(TitleLights.REGIONS.size())
	assert_int(TitleLights.REGION_REFLECTS.size()).is_equal(TitleLights.REGIONS.size())
	for r: int in TitleLights.REGIONS.size():
		assert_int(TitleLights.REGION_LIGHT[r]).is_between(0, TitleLights.KINDS.size() - 1)
	# Every light repaints its own glass or lamp.
	for i: int in TitleLights.KINDS.size():
		var panes: int = 0
		for r: int in TitleLights.REGIONS.size():
			if TitleLights.REGION_LIGHT[r] == i and TitleLights.REGION_REFLECTS[r] == 0:
				panes += 1
		assert_int(panes).is_greater_equal(1)


func test_regions_lie_on_the_art_without_overlapping() -> void:
	var screen := Rect2(0, 0, 640, 360)
	for a: int in TitleLights.REGIONS.size():
		var ra: Rect2 = TitleLights.REGIONS[a]
		assert_bool(screen.encloses(ra)).is_true()
		for b: int in range(a + 1, TitleLights.REGIONS.size()):
			assert_bool(ra.intersects(TitleLights.REGIONS[b])).override_failure_message("regions %d and %d overlap" % [a, b]).is_false()


func test_reflections_lie_on_the_road_below_their_light() -> void:
	for r: int in TitleLights.REGIONS.size():
		if TitleLights.REGION_REFLECTS[r] == 0:
			continue
		var glow: Vector3 = TitleLights.GLOWS[TitleLights.REGION_LIGHT[r]]
		var rect: Rect2 = TitleLights.REGIONS[r]
		assert_float(rect.position.y).is_greater(glow.y)
		assert_float(rect.position.y).is_greater_equal(RainModel.ground_y(rect.get_center().x))
		# Roughly under it: the reflection's span reaches its light's x.
		assert_float(absf(rect.get_center().x - glow.x)).is_less(rect.size.x)


func test_steps_and_halo_alpha_formulas() -> void:
	assert_float(TitleLights.steps_for(1.0, 0.2, 1.2)).is_equal_approx(0.0, 0.0001)
	assert_float(TitleLights.steps_for(1.2, 0.2, 1.2)).is_equal_approx(1.2, 0.0001)
	assert_float(TitleLights.steps_for(0.8, 0.2, 1.2)).is_equal_approx(-1.2, 0.0001)
	assert_float(TitleLights.glow_alpha_for(0.0, 0.5, 0.16)).is_equal_approx(0.5, 0.0001)
	assert_float(TitleLights.glow_alpha_for(1.0, 0.5, 0.16)).is_equal_approx(0.66, 0.0001)
	assert_float(TitleLights.glow_alpha_for(-9.0, 0.5, 0.16)).is_equal(0.05)
	assert_float(TitleLights.glow_alpha_for(9.0, 0.5, 0.16)).is_equal(1.0)


func test_every_light_flickers_clearly_and_within_bounds() -> void:
	var l := _lights()
	var series := _series(l, 60.0)
	for i: int in series.size():
		# Clearly visible: at least a palette step and a half between its
		# dimmest and brightest moments in a minute.
		assert_float(_range(series[i])).is_greater(1.5)
		for v: float in series[i]:
			assert_float(v).is_between(-4.0, 3.0)


func test_lights_keep_their_own_time() -> void:
	var series := _series(_lights(), 20.0)
	for a: int in series.size():
		for b: int in range(a + 1, series.size()):
			var same: int = 0
			for f: int in series[a].size():
				if absf(series[a][f] - series[b][f]) < 0.05:
					same += 1
			assert_float(float(same) / series[a].size()).is_less(0.5)


func test_flicker_never_strobes_faster_than_three_hertz() -> void:
	var series := _series(_lights(), 60.0)
	for i: int in series.size():
		# Count rises and falls of more than a tenth of a step (hysteresis):
		# a full flicker is one rise and one fall.
		var turns: int = 0
		var anchor: float = series[i][0]
		var rising: int = 0
		for v: float in series[i]:
			if rising >= 0 and v < anchor - 0.1:
				if rising == 1:
					turns += 1
				rising = -1
				anchor = v
			elif rising <= 0 and v > anchor + 0.1:
				if rising == -1:
					turns += 1
				rising = 1
				anchor = v
			elif (rising == 1 and v > anchor) or (rising == -1 and v < anchor):
				anchor = v
		assert_float(float(turns) / 2.0 / 60.0).override_failure_message("light %d flickers at %.2f Hz" % [i, turns / 120.0]).is_less(3.0)


func test_dips_pull_lights_below_what_the_noise_reaches() -> void:
	var with_dips := _series(_lights(), 60.0)
	var no_dips := _series(_lights(false, false, NO_DIPS), 60.0)
	var deeper: int = 0
	for i: int in with_dips.size():
		if _min(with_dips[i]) < _min(no_dips[i]) - 0.2:
			deeper += 1
	assert_int(deeper).is_greater_equal(with_dips.size() - 1)


func test_reduce_flashing_smooths_every_change() -> void:
	var sharp := _series(_lights(), 60.0)
	var gentle := _series(_lights(false, true), 60.0)
	var sharp_max: float = 0.0
	var gentle_max: float = 0.0
	for i: int in sharp.size():
		for f: int in range(1, sharp[i].size()):
			sharp_max = maxf(sharp_max, absf(sharp[i][f] - sharp[i][f - 1]))
			gentle_max = maxf(gentle_max, absf(gentle[i][f] - gentle[i][f - 1]))
	assert_float(gentle_max).is_less(sharp_max / 3.0)
	# A palette step takes at least a quarter of a second: no jumps.
	assert_float(gentle_max / FRAME).is_less(4.0)


func test_reduced_motion_is_gentler_with_no_dips_or_walkers() -> void:
	var l := _lights(true)
	var series := _series(l, 120.0)
	for i: int in series.size():
		var swing: float = float((l.lamp_cfg if TitleLights.KINDS[i] == TitleLights.Kind.LAMP else l.window_cfg)["swing_steps"])
		for v: float in series[i]:
			assert_float(absf(v)).is_less_equal(swing * l.reduced_swing + 0.01)
	assert_int(l.walker_light()).is_equal(-1)
	l.start_walk(7)
	assert_int(l.walker_light()).is_equal(-1)


func test_a_walker_crosses_a_downstairs_window() -> void:
	var l := _lights()
	l.start_walk(7, 1.0)
	assert_int(l.walker_light()).is_equal(7)
	var head: Vector2 = l.walker()
	assert_float(head.y).is_equal(241.0)
	var pane: Rect2 = TitleLights.REGIONS[8]
	assert_float(head.x).is_less(pane.position.x)
	var covered: bool = false
	var reflection_dimmed: bool = false
	var prev_x: float = head.x
	var t: float = 0.0
	while l.walker_light() == 7 and t < 10.0:
		l.step(FRAME)
		t += FRAME
		if l.walker_light() != 7:
			break
		assert_float(l.walker().x).is_greater_equal(prev_x)
		prev_x = l.walker().x
		if l.walker_cover(7) > 0.99:
			covered = true
			# The reflection under the window (region 15) dims with the glass.
			reflection_dimmed = reflection_dimmed or l.region_steps(15) < l.steps(7) - 0.5
	assert_bool(covered).is_true()
	assert_bool(reflection_dimmed).is_true()
	# Across the glass at walking pace, then gone.
	var expected: float = (pane.size.x + TitleLights.WALKER_HALF_W * 2.0) / l.walk_px_s
	assert_float(t).is_equal_approx(expected, 0.2)
	assert_float(l.walker().x).is_equal(-1.0)
	assert_float(l.walker_cover(7)).is_equal(0.0)


func test_walkers_pass_every_ten_to_twenty_five_seconds() -> void:
	var l := _lights()
	var starts: int = 0
	var was: int = -1
	for f: int in int(300.0 / FRAME):
		l.step(FRAME)
		var w: int = l.walker_light()
		if w >= 0 and was < 0:
			starts += 1
			assert_bool(TitleLights.WALK_PAST.any(func(p: Vector2i) -> bool: return p.x == w)).is_true()
		was = w
	# Five minutes: one walker per 10 to 25 s plus about 4 s to cross.
	assert_int(starts).is_between(300 / 29, 300 / 10 + 1)


func test_upstairs_windows_and_lamps_have_no_walkers() -> void:
	var l := _lights()
	for i: int in [0, 1, 2, 3, 5, 6, 9]:
		l.start_walk(i)
		assert_int(l.walker_light()).is_equal(-1)


func test_halos_follow_their_light() -> void:
	var l := _lights()
	for f: int in 600:
		l.step(FRAME)
		for i: int in TitleLights.KINDS.size():
			assert_float(l.glow_alpha(i)).is_equal_approx(TitleLights.glow_alpha_for(l.steps(i), l.glow_alpha_base, l.glow_alpha_per_step), 0.0001)
