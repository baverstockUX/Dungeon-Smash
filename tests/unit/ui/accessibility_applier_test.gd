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
	assert_int(t.get_font_size(&"font_size", &"LabelBody")).is_equal(UiThemeBuilder.role_size(&"body", 150))
	assert_int(t.get_font_size(&"font_size", &"LabelMicro")).is_equal(UiThemeBuilder.role_size(&"micro", 150))
	a.apply({"text_scale_pct": 100})
	assert_int(t.get_font_size(&"font_size", &"LabelMicro")).is_equal(UiThemeBuilder.ROLE_SIZES[&"micro"])
	for type_name: StringName in UiThemeBuilder.TYPE_ROLES:
		assert_int(t.get_font_size(&"font_size", type_name)).is_greater_equal(UiThemeBuilder.MIN_FONT_SIZE)


func test_content_stretch_follows_pixel_perfect() -> void:
	assert_int(AccessibilityApplier.content_stretch(true, "fractional")).is_equal(Window.CONTENT_SCALE_STRETCH_INTEGER)
	assert_int(AccessibilityApplier.content_stretch(false, "integer")).is_equal(Window.CONTENT_SCALE_STRETCH_FRACTIONAL)


func test_content_stretch_auto_uses_project_mode() -> void:
	assert_int(AccessibilityApplier.content_stretch("auto", "integer")).is_equal(Window.CONTENT_SCALE_STRETCH_INTEGER)
	assert_int(AccessibilityApplier.content_stretch("auto", "fractional")).is_equal(Window.CONTENT_SCALE_STRETCH_FRACTIONAL)
	assert_int(AccessibilityApplier.content_stretch(null, "fractional")).is_equal(Window.CONTENT_SCALE_STRETCH_FRACTIONAL)


func test_reduce_motion_reads_its_own_key_only() -> void:
	assert_bool(AccessibilityApplier.reduce_motion({"reduce_motion": true})).is_true()
	assert_bool(AccessibilityApplier.reduce_motion({"reduce_motion": false})).is_false()
	assert_bool(AccessibilityApplier.reduce_motion({})).is_false()
	# Independent of Reduce flashing and of the shake slider.
	assert_bool(AccessibilityApplier.reduce_motion({"reduce_flashing": true})).is_false()
	assert_bool(AccessibilityApplier.reduce_flashing({"reduce_motion": true})).is_false()
	assert_float(AccessibilityApplier.shake_multiplier({"reduce_motion": true, "screen_shake_pct": 75})).is_equal(0.75)


func test_only_a_definite_system_preference_reduces_motion() -> void:
	# The DisplayServer answers 1 yes, 0 no, -1 unknown.
	assert_bool(AccessibilityApplier.system_reduces_motion(1)).is_true()
	assert_bool(AccessibilityApplier.system_reduces_motion(0)).is_false()
	assert_bool(AccessibilityApplier.system_reduces_motion(-1)).is_false()
	assert_bool(AccessibilityApplier.motion_reduced({}, -1)).is_false()
	assert_bool(AccessibilityApplier.motion_reduced({"reduce_motion": true}, 0)).is_true()
	assert_bool(AccessibilityApplier.motion_reduced({}, 1)).is_true()
