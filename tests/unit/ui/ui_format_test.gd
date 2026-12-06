extends GdUnitTestSuite
## UiFormat: hud-and-menus.md Formulas 1 to 6 and display strings.


func test_bar_fill_one_hp_shows_one_pixel() -> void:
	assert_int(UiFormat.bar_fill(120, 1, 110)).is_equal(1)


func test_bar_fill_zero_and_full() -> void:
	assert_int(UiFormat.bar_fill(120, 0, 110)).is_equal(0)
	assert_int(UiFormat.bar_fill(120, 110, 110)).is_equal(120)
	assert_int(UiFormat.bar_fill(120, 200, 110)).is_equal(120)


func test_bar_fill_floors() -> void:
	assert_int(UiFormat.bar_fill(120, 84, 110)).is_equal(91)


func test_touch_target_examples_from_formula_2() -> void:
	assert_int(UiFormat.touch_target(0.8875)).is_equal(50)
	assert_int(UiFormat.touch_target(1.0417)).is_equal(43)
	assert_int(UiFormat.touch_target(1.6)).is_equal(28)


func test_auto_ui_scale_small_phone_is_125() -> void:
	assert_int(UiFormat.auto_ui_scale_pct(0.8875)).is_equal(125)


func test_auto_ui_scale_desktop_is_100() -> void:
	assert_int(UiFormat.auto_ui_scale_pct(2.0)).is_equal(100)


func test_auto_ui_scale_uses_the_body_role() -> void:
	# Body 13 px at S = 0.95 is 12.35 CSS px: no bump needed.
	assert_int(UiFormat.auto_ui_scale_pct(0.95)).is_equal(100)
	assert_int(UiFormat.auto_ui_scale_pct(0.9)).is_equal(125)


func test_auto_ui_scale_tiny_screen_caps_at_150() -> void:
	assert_int(UiFormat.auto_ui_scale_pct(0.5)).is_equal(150)


func test_right_edge_with_and_without_touch() -> void:
	assert_float(UiFormat.right_edge(640, false)).is_equal(634.0)
	assert_float(UiFormat.right_edge(640, true, 1.24)).is_equal_approx(517.44, 0.01)


func test_odds_text_dc12_charm2() -> void:
	assert_str(UiFormat.odds_text(12, 2)).is_equal("need 10+, 55%")


func test_odds_text_dc20_no_mod() -> void:
	assert_str(UiFormat.odds_text(20, 0)).is_equal("need 20, 5%")


func test_odds_text_easy_floors_at_need_2() -> void:
	assert_str(UiFormat.odds_text(8, 9)).is_equal("need 2+, 95%")


func test_signed_and_fraction() -> void:
	assert_str(UiFormat.signed(2)).is_equal("+2")
	assert_str(UiFormat.signed(-1)).is_equal("-1")
	assert_str(UiFormat.signed(0)).is_equal("+0")
	assert_str(UiFormat.fraction(84, 110)).is_equal("84/110")


func test_is_low_threshold() -> void:
	assert_bool(UiFormat.is_low(27, 110, 0.25)).is_true()
	assert_bool(UiFormat.is_low(28, 110, 0.25)).is_false()
	assert_bool(UiFormat.is_low(0, 110, 0.25)).is_false()


func test_strip_overflow() -> void:
	assert_dict(UiFormat.strip_overflow(4, 10)).is_equal({"shown": 4, "extra": 0})
	assert_dict(UiFormat.strip_overflow(10, 10)).is_equal({"shown": 10, "extra": 0})
	assert_dict(UiFormat.strip_overflow(13, 10)).is_equal({"shown": 9, "extra": 4})


func test_act_row() -> void:
	assert_str(UiFormat.act_row(2, 5)).is_equal("Act 2, row 5")
	assert_str(UiFormat.act_row(1, 0)).is_equal("Act 1")


func test_dc_label_uses_tiers() -> void:
	var tiers: Array = [{"max": 8, "name": "Easy"}, {"max": 12, "name": "Medium"}, {"max": 16, "name": "Hard"}, {"max": 99, "name": "Heroic"}]
	assert_str(UiFormat.dc_label(16, tiers)).is_equal("DC 16 (Hard)")
	assert_str(UiFormat.dc_label(8, tiers)).is_equal("DC 8 (Easy)")
	assert_str(UiFormat.dc_label(20, tiers)).is_equal("DC 20 (Heroic)")
	assert_str(UiFormat.dc_label(14, [])).is_equal("DC 14")


func test_xp_fraction() -> void:
	assert_float(UiFormat.xp_fraction(10, 20)).is_equal(0.5)
	assert_float(UiFormat.xp_fraction(30, 20)).is_equal(1.0)
	assert_float(UiFormat.xp_fraction(5, 0)).is_equal(1.0)
