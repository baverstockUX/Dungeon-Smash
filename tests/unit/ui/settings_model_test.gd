extends GdUnitTestSuite
## SettingsModel: ranges, steps, display, Cancel and Back
## (save-and-settings.md Settings, hud-and-menus.md rule 10).


func _model() -> SettingsModel:
	return SettingsModel.new({"volume_music": 70, "hit_stop": "full", "text_scale_pct": 100}, {"roll_speed": "fast", "show_all_rolls": false})


func test_defaults_fill_from_ui_defaults() -> void:
	var m: SettingsModel = _model()
	assert_str(str(m.value("roll_speed"))).is_equal("fast")
	assert_int(int(m.value("volume_music"))).is_equal(70)


func test_slider_steps_and_stops_at_ends() -> void:
	var m: SettingsModel = _model()
	assert_bool(m.step("volume_music", 1)).is_true()
	assert_int(int(m.value("volume_music"))).is_equal(75)
	m.set_value("volume_music", 100)
	assert_bool(m.step("volume_music", 1)).is_false()
	assert_str(m.display("volume_music")).is_equal("100%")


func test_slider_snaps_to_step() -> void:
	var m: SettingsModel = _model()
	m.set_value("screen_shake_pct", 60)
	assert_int(int(m.value("screen_shake_pct"))).is_equal(50)
	m.set_value("touch_button_scale_pct", 10)
	assert_int(int(m.value("touch_button_scale_pct"))).is_equal(75)


func test_choice_cycles_and_displays() -> void:
	var m: SettingsModel = _model()
	m.step("hit_stop", 1)
	assert_str(m.display("hit_stop")).is_equal("Reduced")
	m.step("hit_stop", 1)
	m.step("hit_stop", 1)
	assert_str(str(m.value("hit_stop"))).is_equal("full")
	m.step("hit_stop", -1)
	assert_str(str(m.value("hit_stop"))).is_equal("off")


func test_unknown_choice_falls_back_to_first_option() -> void:
	var m := SettingsModel.new({"text_scale_pct": 130})
	assert_int(int(m.value("text_scale_pct"))).is_equal(100)


func test_toggle_flips() -> void:
	var m: SettingsModel = _model()
	m.step("show_all_rolls", 1)
	assert_bool(m.value("show_all_rolls")).is_true()
	assert_str(m.display("show_all_rolls")).is_equal("On")


func test_cancel_reverts_only_that_tab() -> void:
	var m: SettingsModel = _model()
	m.set_value("volume_music", 30)
	m.set_value("hit_stop", "off")
	var restored: PackedStringArray = m.revert(&"audio")
	assert_array(Array(restored)).contains_exactly(["volume_music"])
	assert_int(int(m.value("volume_music"))).is_equal(70)
	assert_str(str(m.value("hit_stop"))).is_equal("off")


func test_back_keeps_changes() -> void:
	var m: SettingsModel = _model()
	m.set_value("volume_music", 30)
	m.mark_clean()
	assert_int(m.revert().size()).is_equal(0)
	assert_int(int(m.value("volume_music"))).is_equal(30)


func test_keys_in_tab_hides_desktop_and_touch_only() -> void:
	assert_bool(SettingsModel.keys_in_tab(&"display", false, true).has("display_mode")).is_false()
	assert_bool(SettingsModel.keys_in_tab(&"display", true, true).has("display_mode")).is_true()
	assert_int(SettingsModel.keys_in_tab(&"controls", true, false).size()).is_equal(0)


func test_pixel_perfect_is_auto_on_off_on_display_tab() -> void:
	var m: SettingsModel = _model()
	assert_str(str(m.value("pixel_perfect"))).is_equal("auto")
	assert_str(m.display("pixel_perfect")).is_equal("Auto")
	m.step("pixel_perfect", 1)
	assert_bool(m.value("pixel_perfect") is bool and m.value("pixel_perfect")).is_true()
	assert_str(m.display("pixel_perfect")).is_equal("On")
	m.step("pixel_perfect", 1)
	assert_str(m.display("pixel_perfect")).is_equal("Off")
	assert_bool(SettingsModel.keys_in_tab(&"display", false, false).has("pixel_perfect")).is_true()


func test_pixel_perfect_keeps_saved_bool_and_drops_junk() -> void:
	assert_str(SettingsModel.new({"pixel_perfect": false}).display("pixel_perfect")).is_equal("Off")
	assert_str(str(SettingsModel.new({"pixel_perfect": "sharp"}).value("pixel_perfect"))).is_equal("auto")


func test_reduce_motion_sits_next_to_reduce_flashing_on_display() -> void:
	var keys: PackedStringArray = SettingsModel.keys_in_tab(&"display", true, false)
	assert_int(keys.find("reduce_motion")).is_equal(keys.find("reduce_flashing") + 1)
	# Shown on every platform, like Reduce flashing.
	assert_bool(SettingsModel.keys_in_tab(&"display", false, false).has("reduce_motion")).is_true()
	assert_str(str(SettingsModel.spec("reduce_motion")["kind"])).is_equal("toggle")


func test_reduce_motion_toggles_and_cancel_reverts_it() -> void:
	var m := SettingsModel.new({"reduce_motion": false})
	assert_str(m.display("reduce_motion")).is_equal("Off")
	assert_bool(m.step("reduce_motion", 1)).is_true()
	assert_bool(m.value("reduce_motion")).is_true()
	assert_str(m.display("reduce_motion")).is_equal("On")
	m.revert(&"display")
	assert_bool(m.value("reduce_motion")).is_false()


func test_reduce_motion_keeps_a_saved_value_and_drops_junk() -> void:
	assert_bool(SettingsModel.new({"reduce_motion": true}).value("reduce_motion")).is_true()
	assert_bool(SettingsModel.new({"reduce_motion": "yes"}).value("reduce_motion")).is_false()
	assert_bool(SettingsModel.new({}).value("reduce_motion")).is_false()
