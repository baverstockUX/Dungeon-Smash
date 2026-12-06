extends GdUnitTestSuite
## HearthFire's pure helpers: presets with data overrides, spawn rates and
## caps under reduced motion, the mote colour ramps (palette only), the bed
## cells and the reduced-motion setting.

const P = preload("res://src/meta/tavern/tavern_palette.gd")


func test_resolve_overrides_known_keys_only() -> void:
	var c: Dictionary = HearthFire.resolve("forge", {"spark_rate": 9, "flame": [20, 18], "bogus": 3, "bed": 5})
	assert_float(float(c["spark_rate"])).is_equal(9.0)
	assert_array(c["flame"]).is_equal([20, 18])
	assert_bool(c.has("bogus")).is_false()
	# A value of the wrong type keeps the preset's.
	assert_str(str(c["bed"])).is_equal("coals")


func test_unknown_preset_falls_back_to_the_hearth() -> void:
	assert_dict(HearthFire.resolve("nope", {})).is_equal(HearthFire.resolve("hearth", {}))


func test_resolve_does_not_touch_the_presets() -> void:
	var c: Dictionary = HearthFire.resolve("hearth", {})
	(c["flame"] as Array)[0] = 999
	assert_int(int((HearthFire.PRESETS["hearth"]["flame"] as Array)[0])).is_not_equal(999)


func test_reduced_motion_lowers_spawn_rates() -> void:
	var c: Dictionary = HearthFire.resolve("hearth", {"spark_rate": 10.0, "ember_rate": 4.0, "smoke_rate": 2.0, "reduced_scale": 0.25})
	var full: Dictionary = HearthFire.rates_for(c, false)
	var calm: Dictionary = HearthFire.rates_for(c, true)
	assert_float(float(full["spark"])).is_equal(10.0)
	assert_float(float(calm["spark"])).is_equal(2.5)
	assert_float(float(calm["ember"])).is_equal(1.0)
	assert_float(float(calm["smoke"])).is_equal(0.5)


func test_reduced_motion_lowers_the_cap_but_keeps_a_few() -> void:
	var c: Dictionary = HearthFire.resolve("hearth", {"cap": 40.0, "reduced_scale": 0.35})
	assert_int(HearthFire.cap_for(c, false)).is_equal(40)
	assert_int(HearthFire.cap_for(c, true)).is_equal(14)
	var tiny: Dictionary = HearthFire.resolve("hearth", {"cap": 2.0, "reduced_scale": 0.1})
	assert_int(HearthFire.cap_for(tiny, true)).is_equal(4)


func test_sparks_cool_through_the_ember_ramp() -> void:
	assert_object(HearthFire.mote_colour(HearthFire.Kind.SPARK, 0.0)).is_equal(P.F6)
	assert_object(HearthFire.mote_colour(HearthFire.Kind.SPARK, 0.3)).is_equal(P.F5)
	assert_object(HearthFire.mote_colour(HearthFire.Kind.SPARK, 0.6)).is_equal(P.F4)
	assert_object(HearthFire.mote_colour(HearthFire.Kind.SPARK, 1.0)).is_equal(P.F3)
	assert_object(HearthFire.mote_colour(HearthFire.Kind.EMBER, 1.0)).is_equal(P.F1)
	assert_object(HearthFire.mote_colour(HearthFire.Kind.SMOKE, 0.1)).is_equal(P.N4)


func test_bed_cells_are_whole_pixels_in_palette() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var palette: Array = (P as Script).get_script_constant_map().values()
	for kind: String in ["logs", "coals"]:
		var cells: Array[Dictionary] = HearthFire.bed_cells(kind, 26, rng)
		assert_int(cells.size()).is_greater(10)
		var glowing: int = 0
		for c: Dictionary in cells:
			var r: Rect2 = c["r"]
			assert_bool(r.position == r.position.round() and r.size == r.size.round()).is_true()
			assert_bool(palette.has(c["c"])).is_true()
			# The bed stays under the flame base (local y <= 0).
			assert_float(r.end.y).is_less_equal(0.0)
			if c.has("glow"):
				glowing += 1
		assert_int(glowing).is_greater(0)
	assert_array(HearthFire.bed_cells("none", 26, rng)).is_empty()


func test_bake_leaves_glowing_cells_out() -> void:
	var cells: Array[Dictionary] = [
		{"r": Rect2(-2, -3, 4, 2), "c": P.W1},
		{"r": Rect2(5, -1, 1, 1), "c": P.F3, "glow": 0.5},
	]
	var baked: Dictionary = HearthFire.bake_bed(cells)
	assert_object(baked["at"]).is_equal(Vector2(-2, -3))
	assert_object((baked["tex"] as Texture2D).get_size()).is_equal(Vector2(4, 2))


func test_palette_lookup() -> void:
	assert_object(HearthFire.palette("H2")).is_equal(P.H2)
	assert_object(HearthFire.palette("zz")).is_equal(P.N1)


func test_reduce_motion_setting_is_read() -> void:
	assert_bool(HearthFire.reduced_motion_from({"reduce_motion": true})).is_true()
