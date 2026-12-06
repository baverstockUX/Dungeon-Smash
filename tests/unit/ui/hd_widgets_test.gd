extends GdUnitTestSuite
## Small pure helpers behind the full-resolution UI: panel fitting, evidence
## shots, the XP ring arc, die numerals and popup sizes.


func test_scale_to_fit_is_one_when_it_fits() -> void:
	assert_float(UiFit.scale_to_fit(Vector2(300, 200), Vector2(628, 348))).is_equal(1.0)


func test_scale_to_fit_shrinks_to_the_tighter_axis() -> void:
	assert_float(UiFit.scale_to_fit(Vector2(340, 400), Vector2(628, 348))).is_equal_approx(0.87, 0.0001)


func test_scale_to_fit_has_a_floor_and_ignores_empty() -> void:
	assert_float(UiFit.scale_to_fit(Vector2(2000, 2000), Vector2(628, 348))).is_equal(UiFit.MIN_SCALE)
	assert_float(UiFit.scale_to_fit(Vector2.ZERO, Vector2(628, 348))).is_equal(1.0)


func test_ui_shot_upscales_only_base_resolution() -> void:
	assert_int(UiShot.upscale_for(Vector2i(640, 360))).is_equal(2)
	assert_int(UiShot.upscale_for(Vector2i(1920, 1080))).is_equal(1)
	assert_int(UiShot.upscale_for(Vector2i(844, 390))).is_equal(1)


func test_ui_shot_resolves_paths() -> void:
	assert_str(UiShot.resolve_path("/tmp/a.png")).is_equal("/tmp/a.png")
	assert_str(UiShot.resolve_path("production/x.png")).is_equal(ProjectSettings.globalize_path("res://production/x.png"))
	assert_str(UiShot.resolve_path("res://x.png")).is_equal(ProjectSettings.globalize_path("res://x.png"))


func test_xp_ring_arc_starts_at_twelve_and_runs_clockwise() -> void:
	var half: Vector2 = XpRing.arc_angles(0.5)
	assert_float(half.x).is_equal_approx(-PI / 2.0, 0.0001)
	assert_float(half.y).is_equal_approx(PI / 2.0, 0.0001)
	assert_float(XpRing.arc_angles(2.0).y - XpRing.arc_angles(2.0).x).is_equal_approx(TAU, 0.0001)


func test_die_numerals_never_below_minimum() -> void:
	assert_int(D20Glyph.numeral_size_for(D20Glyph.MIN_NUMERAL_DIE)).is_greater_equal(UiThemeBuilder.MIN_FONT_SIZE)
	assert_int(D20Glyph.numeral_size_for(64)).is_equal(23)


func test_popup_sizes_rank_crit_over_level_over_plain() -> void:
	var crit: int = RollPopup.font_size_for(&"crit")
	var level: int = RollPopup.font_size_for(&"level")
	var plain: int = RollPopup.font_size_for(&"plain")
	assert_int(crit).is_greater(level)
	assert_int(level).is_greater(plain)
	assert_int(plain).is_greater(UiThemeBuilder.role_size(&"hud"))
	assert_int(RollPopup.font_size_for(&"plain", 150)).is_greater(plain)


func test_rebind_columns_grow_with_text_within_limits() -> void:
	assert_float(RebindScreen.slot_width(20.0)).is_equal(96.0)
	assert_float(RebindScreen.slot_width(100.4)).is_equal(117.0)
	assert_float(RebindScreen.slot_width(400.0)).is_equal(150.0)
