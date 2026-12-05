extends GdUnitTestSuite
## AccessibilityApplier: multipliers, scales and theme text sizes.


func test_shake_multiplier() -> void:
	assert_float(AccessibilityApplier.shake_multiplier({"screen_shake_pct": 50})).is_equal(0.5)
	assert_float(AccessibilityApplier.shake_multiplier({})).is_equal(1.0)
	assert_float(AccessibilityApplier.shake_multiplier({"screen_shake_pct": 0})).is_equal(0.0)


func test_hit_stop_multiplier() -> void:
	assert_float(AccessibilityApplier.hit_stop_multiplier({"hit_stop": "full"})).is_equal(1.0)
	assert_float(AccessibilityApplier.hit_stop_multiplier({"hit_stop": "reduced"}, 0.5)).is_equal(0.5)
	assert_float(AccessibilityApplier.hit_stop_multiplier({"hit_stop": "off"})).is_equal(0.0)


func test_scales_reject_unknown_steps() -> void:
	assert_int(AccessibilityApplier.text_scale_pct({"text_scale_pct": 125})).is_equal(125)
	assert_int(AccessibilityApplier.text_scale_pct({"text_scale_pct": 110})).is_equal(100)
	assert_float(AccessibilityApplier.ui_scale({"ui_scale_pct": 150})).is_equal(1.5)


func test_scaled_root_size_fills_viewport() -> void:
	assert_vector(AccessibilityApplier.scaled_root_size(Vector2(640, 360), 1.25)).is_equal(Vector2(512, 288))


func test_apply_scales_theme_font_sizes_and_never_below_10() -> void:
	var t := Theme.new()
	var a := AccessibilityApplier.new(t)
	a.apply({"text_scale_pct": 150})
	assert_int(t.get_font_size(&"font_size", &"LabelBody")).is_equal(18)
	assert_int(t.get_font_size(&"font_size", &"LabelMicro")).is_equal(15)
	a.apply({"text_scale_pct": 100})
	assert_int(t.get_font_size(&"font_size", &"LabelMicro")).is_equal(10)
	for type_name: StringName in UiThemeBuilder.TYPE_ROLES:
		assert_int(t.get_font_size(&"font_size", type_name)).is_greater_equal(10)
