extends GdUnitTestSuite
## HudLayout: HUD rows grow with the text size instead of overlapping.


func test_row_pitch_never_below_minimum() -> void:
	assert_int(HudLayout.row_pitch(10)).is_equal(HudLayout.MIN_PITCH)
	assert_int(HudLayout.row_pitch(18)).is_equal(20)


func test_left_rows_at_default_size() -> void:
	var rows: PackedFloat32Array = HudLayout.left_rows(12)
	assert_float(rows[0]).is_equal(12.0)
	assert_float(rows[1]).is_equal(26.0)
	# The badge clears the 6 px mana bar (bottom at 29) by 3 px.
	assert_float(rows[2] - HudLayout.BADGE / 2.0).is_greater_equal(rows[1] + 3.0 + 3.0)


func test_left_rows_do_not_overlap_at_150_percent() -> void:
	var fs: int = UiThemeBuilder.role_size(&"hud", 150)
	var rows: PackedFloat32Array = HudLayout.left_rows(fs)
	assert_float(rows[1] - rows[0]).is_greater_equal(float(fs))
	assert_float(rows[2] - rows[1]).is_greater_equal(float(fs))


func test_centred_y_rounds_to_whole_pixels() -> void:
	assert_float(HudLayout.centred_y(12.0, 17.0)).is_equal(4.0)


func test_centre_lines_move_under_the_badge_when_crowded() -> void:
	var top: PackedFloat32Array = HudLayout.centre_lines(12, 17.0, false, 60.0)
	assert_float(top[0]).is_equal(4.0)
	assert_float(top[1] - top[0]).is_equal(float(HudLayout.row_pitch(12)))
	var under: PackedFloat32Array = HudLayout.centre_lines(12, 17.0, true, 60.0)
	assert_float(under[0]).is_equal(64.0)


func test_boss_box_sits_above_bottom_edge() -> void:
	var box: Dictionary = HudLayout.boss_box(360.0, 25.0)
	assert_float(float(box["top"]) + float(box["height"])).is_equal(352.0)
	assert_float(float(box["bar_y"])).is_equal(26.0)
