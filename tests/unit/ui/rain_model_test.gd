extends GdUnitTestSuite
## RainModel: where the title rain lands against the title art, how the
## drops split into depth layers (and thin out under reduced motion), the
## splash frames and the warm window mask.


func test_ground_follows_the_measured_line() -> void:
	assert_float(RainModel.ground_y(-50.0)).is_equal(226.0)
	assert_float(RainModel.ground_y(0.0)).is_equal(226.0)
	assert_float(RainModel.ground_y(24.0)).is_equal_approx(234.5, 0.01)
	assert_float(RainModel.ground_y(400.0)).is_equal(300.0)
	assert_float(RainModel.ground_y(900.0)).is_equal(325.0)


func test_ground_points_run_left_to_right_on_screen() -> void:
	for i: int in range(1, RainModel.GROUND.size()):
		assert_float(RainModel.GROUND[i].x).is_greater(RainModel.GROUND[i - 1].x)
	for p: Vector2 in RainModel.GROUND:
		assert_float(p.y).is_between(0.0, RainModel.SCREEN.y)


func test_sill_lookup() -> void:
	assert_float(RainModel.sill_y(270.0)).is_equal(258.0)
	assert_float(RainModel.sill_y(10.0)).is_equal(-1.0)


func test_mid_drops_hit_a_sill_half_the_time() -> void:
	assert_float(RainModel.landing_y(RainModel.Layer.MID, 270.0, 0.5, 0.2)).is_equal(258.0)
	var ground: float = RainModel.landing_y(RainModel.Layer.MID, 270.0, 0.0, 0.8)
	assert_float(ground).is_equal(floorf(RainModel.ground_y(270.0)))


func test_landings_stay_on_the_ground_band() -> void:
	for x: float in [0.0, 120.0, 333.0, 500.0, 639.0]:
		for roll: float in [0.0, 0.5, 0.999]:
			var mid: float = RainModel.landing_y(RainModel.Layer.MID, x, roll, 1.0)
			assert_float(mid).is_between(floorf(RainModel.ground_y(x)), RainModel.SCREEN.y - 2.0)
			var near: float = RainModel.landing_y(RainModel.Layer.NEAR, x, roll, 0.0)
			assert_float(near).is_greater_equal(318.0)
			assert_float(near).is_less(RainModel.SCREEN.y)


func test_far_drops_never_splash() -> void:
	assert_float(RainModel.landing_y(RainModel.Layer.FAR, 300.0, 0.5, 0.5)).is_equal(-1.0)
	assert_float(RainModel.fade_y(300.0, 0.0)).is_equal(200.0)
	assert_float(RainModel.fade_y(300.0, 1.0)).is_equal(RainModel.SCREEN.y)


func test_layer_split_and_reduced_motion() -> void:
	var full: Array[int] = RainModel.layer_counts(500)
	assert_int(full[0] + full[1] + full[2]).is_between(499, 501)
	# Far is the densest layer, near the sparsest.
	assert_int(full[0]).is_greater(full[1])
	assert_int(full[1]).is_greater(full[2])
	var calm: Array[int] = RainModel.layer_counts(500, true, 0.4)
	assert_int(calm[0] + calm[1] + calm[2]).is_between(198, 202)
	assert_int(calm[2]).is_greater_equal(1)
	assert_array(RainModel.layer_counts(0)).is_equal([0, 0, 0])


func test_splash_frames() -> void:
	assert_int(RainModel.splash_frame(-0.01)).is_equal(-1)
	assert_int(RainModel.splash_frame(0.0)).is_equal(0)
	assert_int(RainModel.splash_frame(RainModel.SPLASH_FRAME_S * 1.5)).is_equal(1)
	assert_int(RainModel.splash_frame(RainModel.SPLASH_FRAME_S * 2.5)).is_equal(2)
	assert_int(RainModel.splash_frame(RainModel.SPLASH_FRAME_S * 3.0)).is_equal(-1)


func test_warm_mask_marks_lit_windows_only() -> void:
	var mask: PackedByteArray = RainModel.warm_mask()
	assert_int(mask.size()).is_equal(160 * 90)
	assert_bool(RainModel.is_warm(mask, Vector2(270, 240))).is_true()
	assert_bool(RainModel.is_warm(mask, Vector2(600, 40))).is_false()
	assert_bool(RainModel.is_warm(mask, Vector2(-5, 240))).is_false()
	assert_bool(RainModel.is_warm(mask, Vector2(700, 240))).is_false()


func test_drip_points_sit_on_the_eaves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var pts: PackedVector2Array = RainModel.drip_points(9.0, rng)
	assert_int(pts.size()).is_greater(10)
	for p: Vector2 in pts:
		var on_eave: bool = false
		for e: Vector3 in RainModel.EAVES:
			if p.y == e.z and p.x >= e.x and p.x <= e.y:
				on_eave = true
		assert_bool(on_eave).is_true()


func test_reduced_motion_rain_is_fewer_slower_with_no_splashes_or_gusts() -> void:
	var full: Dictionary = RainModel.motion(false)
	assert_dict(full).is_equal({"drops": 1.0, "speed": 1.0, "splashes": true, "gusts": true})
	var calm: Dictionary = RainModel.motion(true, 0.4, 0.55)
	assert_float(float(calm["drops"])).is_equal(0.4)
	assert_float(float(calm["speed"])).is_equal(0.55)
	assert_bool(calm["splashes"]).is_false()
	assert_bool(calm["gusts"]).is_false()
	# Bad data stays inside sane bounds: never faster, never frozen.
	assert_float(float(RainModel.motion(true, 2.0, 3.0)["speed"])).is_equal(1.0)
	assert_float(float(RainModel.motion(true, 0.4, 0.0)["speed"])).is_greater(0.0)


func test_gusts_lean_gently_and_hold_still_under_reduced_motion() -> void:
	var moved: bool = false
	for i: int in 200:
		var t: float = float(i) * 0.25
		var g: float = RainModel.gust(t, false)
		assert_float(g).is_between(-0.25, 0.25)
		if absf(g) > 0.05:
			moved = true
		assert_float(RainModel.gust(t, true)).is_equal(0.0)
	assert_bool(moved).is_true()
