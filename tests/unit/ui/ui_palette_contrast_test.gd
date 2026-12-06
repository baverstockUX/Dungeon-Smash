extends GdUnitTestSuite
## UiPalette contrast helpers: WCAG 2.1 ratios and the AA text fix-ups that
## keep coloured text readable now that it renders crisp at full resolution.


func test_contrast_ratio_extremes_and_symmetry() -> void:
	assert_float(UiPalette.contrast_ratio(Color.BLACK, Color.WHITE)).is_equal_approx(21.0, 0.01)
	assert_float(UiPalette.contrast_ratio(Color.WHITE, Color.WHITE)).is_equal_approx(1.0, 0.001)
	var ab: float = UiPalette.contrast_ratio(UiPalette.CANDLE, UiPalette.SOOT)
	assert_float(ab).is_equal_approx(UiPalette.contrast_ratio(UiPalette.SOOT, UiPalette.CANDLE), 0.0001)
	assert_float(ab).is_between(15.0, 15.4)


func test_readable_on_keeps_a_passing_colour() -> void:
	assert_that(UiPalette.readable_on(UiPalette.CANDLE, UiPalette.SOOT)).is_equal(UiPalette.CANDLE)
	assert_that(UiPalette.readable_on(UiPalette.LICHEN, UiPalette.SOOT)).is_equal(UiPalette.LICHEN)


func test_readable_on_lightens_along_the_ramp_on_dark() -> void:
	# Ember red on Soot is 2.9:1; Flame is the next step of its ramp at 5.0:1.
	assert_that(UiPalette.readable_on(UiPalette.EMBER_RED, UiPalette.SOOT)).is_equal(UiPalette.FLAME)
	assert_that(UiPalette.readable_on(UiPalette.ASH, UiPalette.SOOT)).is_equal(UiPalette.PEWTER)


func test_readable_on_darkens_along_the_ramp_on_light() -> void:
	assert_that(UiPalette.readable_on(UiPalette.STRAW, UiPalette.STRAW)).is_equal(UiPalette.DARK_OAK)


func test_readable_on_falls_back_to_candle_or_ink() -> void:
	assert_that(UiPalette.readable_on(Color(0.2, 0.2, 0.2), UiPalette.INK)).is_equal(UiPalette.CANDLE)
	assert_that(UiPalette.readable_on(Color(0.6, 0.6, 0.6), UiPalette.STRAW)).is_equal(UiPalette.INK)


func test_every_semantic_text_colour_passes_aa_on_soot() -> void:
	for safe: bool in [false, true]:
		for key: StringName in UiPalette.SEMANTIC:
			var c: Color = UiPalette.semantic_text(key, UiPalette.SOOT, safe)
			assert_float(UiPalette.contrast_ratio(c, UiPalette.SOOT)).override_failure_message(
				"%s (safe %s) fails AA" % [key, safe]).is_greater_equal(UiPalette.AA_BODY)
