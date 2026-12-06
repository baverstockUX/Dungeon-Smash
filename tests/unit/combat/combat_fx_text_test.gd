extends GdUnitTestSuite
## CombatFx damage numbers and words: role sizes, semantic colours that read
## against the Ink outline, and the pop-in curve (combat.md R12,
## hud-and-menus.md rule 1).


func test_crit_numbers_are_gold_and_bigger_than_normal() -> void:
	assert_that(CombatFx.number_colour(true, false, false)).is_equal(UiPalette.semantic(&"crit"))
	assert_that(CombatFx.number_colour(true, false, false)).is_equal(UiPalette.GOLD)
	assert_int(CombatFx.text_size(&"heading")).is_greater(CombatFx.text_size(&"body"))


func test_number_colours_read_on_the_ink_outline() -> void:
	for safe: bool in [false, true]:
		for flags: Array in [[false, false, false], [true, false, false], [false, true, false], [false, false, true]]:
			var c: Color = CombatFx.number_colour(flags[0], flags[1], flags[2], safe)
			assert_float(UiPalette.contrast_ratio(c, UiPalette.INK)).is_greater_equal(UiPalette.AA_BODY)


func test_damage_to_player_is_the_damage_taken_family() -> void:
	assert_that(CombatFx.number_colour(false, false, true)).is_not_equal(UiPalette.CANDLE)
	assert_that(CombatFx.number_colour(false, false, true, true)).is_equal(UiPalette.semantic_text(&"damage_taken", UiPalette.INK, true))


func test_number_text_is_never_below_the_minimum_size() -> void:
	for role: StringName in [&"hud", &"body", &"heading"]:
		assert_int(CombatFx.text_size(role)).is_greater_equal(UiThemeBuilder.MIN_FONT_SIZE)


func test_pop_starts_at_peak_and_settles_to_one() -> void:
	assert_float(CombatFx.pop_scale(0.0, 1.8, 0.12)).is_equal_approx(1.8, 0.0001)
	var mid: float = CombatFx.pop_scale(0.06, 1.8, 0.12)
	assert_float(mid).is_less(1.8)
	assert_float(mid).is_greater(1.0)
	assert_float(CombatFx.pop_scale(0.12, 1.8, 0.12)).is_equal(1.0)
	assert_float(CombatFx.pop_scale(0.5, 1.8, 0.12)).is_equal(1.0)
	assert_float(CombatFx.pop_scale(0.05, 1.8, 0.0)).is_equal(1.0)


func test_outline_is_thick_and_grows_with_size() -> void:
	assert_int(CombatFx.outline_for(13)).is_greater(UiThemeBuilder.WORLD_OUTLINE)
	assert_int(CombatFx.outline_for(36)).is_greater(CombatFx.outline_for(13))


func test_numbers_and_words_queue_as_text_effects() -> void:
	var fx: CombatFx = auto_free(CombatFx.new())
	fx.number(Vector2(10, 10), 12)
	fx.number(Vector2(10, 10), 40, true)
	fx.word(Vector2(10, 10), "CRIT!", UiPalette.GOLD, 2)
	assert_int(fx.count()).is_equal(3)
	assert_bool(CombatFx.bold_font() is FontVariation).is_true()
