extends GdUnitTestSuite
## UiThemeBuilder: text roles for crisp full-resolution text (canvas_items
## stretch), outlines on world text and readable disabled buttons.


func test_role_sizes_are_comfortable_and_never_below_minimum() -> void:
	assert_int(UiThemeBuilder.role_size(&"body")).is_greater_equal(13)
	assert_int(UiThemeBuilder.role_size(&"micro")).is_greater_equal(11)
	assert_int(UiThemeBuilder.role_size(&"heading")).is_greater(UiThemeBuilder.role_size(&"body"))
	assert_int(UiThemeBuilder.role_size(&"title")).is_greater(UiThemeBuilder.role_size(&"heading"))
	for role: StringName in UiThemeBuilder.ROLE_SIZES:
		for pct: int in UiFormat.SCALE_STEPS:
			assert_int(UiThemeBuilder.role_size(role, pct)).is_greater_equal(UiThemeBuilder.MIN_FONT_SIZE)


func test_role_size_scales_with_text_size() -> void:
	assert_int(UiThemeBuilder.role_size(&"body", 150)).is_equal(20)
	assert_int(UiThemeBuilder.role_size(&"heading", 125)).is_equal(23)
	assert_int(UiThemeBuilder.role_size(&"unknown")).is_equal(UiThemeBuilder.role_size(&"body"))


func test_built_theme_uses_role_sizes() -> void:
	var t: Theme = UiThemeBuilder.build(125)
	assert_int(t.get_font_size(&"font_size", &"LabelBody")).is_equal(UiThemeBuilder.role_size(&"body", 125))
	assert_int(t.get_font_size(&"font_size", &"LabelHud")).is_equal(UiThemeBuilder.role_size(&"hud", 125))
	assert_int(t.default_font_size).is_equal(UiThemeBuilder.role_size(&"body", 125))


func test_world_text_has_outline_shadow_and_tabular_figures() -> void:
	var t: Theme = UiThemeBuilder.build()
	for v: StringName in [&"LabelHud", &"LabelTitle"]:
		assert_int(t.get_constant(&"outline_size", v)).is_greater_equal(UiThemeBuilder.WORLD_OUTLINE)
		assert_float(t.get_color(&"font_shadow_color", v).a).is_greater(0.0)
	var f: Font = t.get_font(&"font", &"LabelHud")
	assert_bool(f is FontVariation).is_true()
	var tag: int = TextServerManager.get_primary_interface().name_to_tag("tnum")
	assert_int(int((f as FontVariation).opentype_features.get(tag, 0))).is_equal(1)


func test_wrapped_text_has_line_spacing() -> void:
	var t: Theme = UiThemeBuilder.build()
	assert_int(t.get_constant(&"line_spacing", &"Label")).is_equal(UiThemeBuilder.LINE_SPACING)
	assert_int(t.get_constant(&"line_separation", &"RichTextLabel")).is_equal(UiThemeBuilder.LINE_SPACING)


func test_button_text_passes_aa_on_its_faces() -> void:
	var t: Theme = UiThemeBuilder.build()
	assert_float(UiPalette.contrast_ratio(t.get_color(&"font_disabled_color", &"Button"), UiPalette.UMBRA)).is_greater_equal(UiPalette.AA_BODY)
	assert_float(UiPalette.contrast_ratio(t.get_color(&"font_color", &"Button"), UiPalette.DARK_OAK)).is_greater_equal(UiPalette.AA_BODY)


func test_tag_face_is_soot_so_coloured_tags_pass() -> void:
	var img: Image = UiThemeBuilder.tag_image()
	assert_that(img.get_pixel(6, 6)).is_equal(UiPalette.SOOT)


func test_rich_text_follows_the_body_role() -> void:
	var t: Theme = UiThemeBuilder.build(150)
	assert_int(t.get_font_size(&"normal_font_size", &"RichTextLabel")).is_equal(UiThemeBuilder.role_size(&"body", 150))
	assert_int(t.get_font_size(&"bold_font_size", &"RichTextLabel")).is_equal(UiThemeBuilder.role_size(&"body", 150))


func test_live_role_size_matches_the_text_size_setting() -> void:
	assert_int(UiThemeBuilder.live_role_size(&"body")).is_equal(UiThemeBuilder.role_size(&"body", UiThemeBuilder.live_text_pct()))
	assert_bool(UiFormat.SCALE_STEPS.has(UiThemeBuilder.live_text_pct())).is_true()


func test_world_label_is_outlined_shadowed_and_role_sized() -> void:
	var l: Label = auto_free(Label.new())
	UiThemeBuilder.style_world_label(l, &"micro", UiPalette.BONE)
	assert_int(l.get_theme_font_size(&"font_size")).is_equal(UiThemeBuilder.live_role_size(&"micro"))
	assert_int(l.get_theme_constant(&"outline_size")).is_equal(UiThemeBuilder.WORLD_OUTLINE)
	assert_that(l.get_theme_color(&"font_outline_color")).is_equal(UiPalette.INK)
	assert_that(l.get_theme_color(&"font_color")).is_equal(UiPalette.BONE)
	assert_float(l.get_theme_color(&"font_shadow_color").a).is_greater(0.0)


func test_text_width_grows_with_size() -> void:
	assert_float(UiThemeBuilder.text_width("Wave 2 / 3", 18)).is_greater(UiThemeBuilder.text_width("Wave 2 / 3", 11))
	assert_float(UiThemeBuilder.text_width("", 13)).is_zero()
