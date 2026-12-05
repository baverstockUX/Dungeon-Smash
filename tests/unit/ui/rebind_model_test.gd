extends GdUnitTestSuite
## RebindModel: slots, swaps, protected bindings, reset and overrides
## (input-and-controls.md rule 6).


func _defaults() -> Array:
	return [
		{"id": "jump", "keys": ["Space", "Z"], "pad_buttons": ["south"], "pad_axes": [], "contexts": ["run", "tavern"]},
		{"id": "heavy", "keys": ["K", "C"], "pad_buttons": ["north"], "pad_axes": [], "contexts": ["run"]},
		{"id": "move_down", "keys": ["S", "Down"], "pad_buttons": ["dpad_down"], "pad_axes": [{"axis": "left_y", "dir": 1}], "contexts": ["run", "tavern"]},
		{"id": "drop", "keys": [], "pad_buttons": [], "pad_axes": [], "contexts": ["run", "tavern"]},
		{"id": "pause", "keys": ["Escape", "P"], "pad_buttons": ["start"], "pad_axes": [], "contexts": []},
		{"id": "debug_hitboxes", "keys": ["F1"], "debug_only": true},
	]


func test_defaults_load_and_debug_actions_are_skipped() -> void:
	var m := RebindModel.new(_defaults())
	assert_array(Array(m.actions)).contains_exactly(["jump", "heavy", "move_down", "drop", "pause"])
	assert_array(m.keys("jump")).contains_exactly(["Space", "Z"])
	assert_array(m.pad("move_down")).contains_exactly(["dpad_down", "left_y+"])


func test_free_key_assigns_to_slot() -> void:
	var m := RebindModel.new(_defaults())
	var r: Dictionary = m.assign("jump", RebindModel.KEYBOARD, 1, "U")
	assert_bool(r["ok"]).is_true()
	assert_array(m.keys("jump")).contains_exactly(["Space", "U"])


func test_conflict_in_shared_context_asks_then_swaps() -> void:
	var m := RebindModel.new(_defaults())
	var r: Dictionary = m.assign("jump", RebindModel.KEYBOARD, 0, "K")
	assert_bool(r["ok"]).is_false()
	assert_str(r["conflict"]).is_equal("heavy")
	assert_str(r["message"]).is_equal("K is Heavy. Swap them?")
	r = m.assign("jump", RebindModel.KEYBOARD, 0, "K", true)
	assert_bool(r["ok"]).is_true()
	assert_array(m.keys("jump")).contains_exactly(["K", "Z"])
	assert_array(m.keys("heavy")).contains_exactly(["Space", "C"])


func test_escape_cannot_be_bound() -> void:
	var m := RebindModel.new(_defaults())
	var r: Dictionary = m.assign("jump", RebindModel.KEYBOARD, 0, "Escape")
	assert_bool(r["ok"]).is_false()
	assert_array(m.keys("jump")).contains_exactly(["Space", "Z"])


func test_last_binding_cannot_be_cleared() -> void:
	var m := RebindModel.new(_defaults())
	assert_bool(m.clear("jump", RebindModel.KEYBOARD, 1)["ok"]).is_true()
	var r: Dictionary = m.clear("jump", RebindModel.KEYBOARD, 0)
	assert_bool(r["ok"]).is_false()
	assert_str(r["message"]).is_equal("Jump needs at least one binding.")
	assert_bool(m.clear("jump", RebindModel.GAMEPAD, 0)["ok"]).is_false()


func test_gamepad_slot_replaces_button_and_keeps_stick() -> void:
	var m := RebindModel.new(_defaults())
	m.assign("move_down", RebindModel.GAMEPAD, 0, "left_shoulder")
	assert_array(m.pad("move_down")).contains_exactly(["left_shoulder", "left_y+"])
	assert_str(m.slot_text("move_down", RebindModel.GAMEPAD, 0)).is_equal("LB")


func test_reset_per_device_and_overrides_only_hold_changes() -> void:
	var m := RebindModel.new(_defaults())
	m.assign("jump", RebindModel.KEYBOARD, 1, "U")
	m.assign("jump", RebindModel.GAMEPAD, 0, "east")
	assert_dict(m.to_overrides()).is_equal({"keyboard": {"jump": ["Space", "U"]}, "gamepad": {"jump": ["east"]}})
	m.reset(RebindModel.KEYBOARD)
	assert_dict(m.to_overrides()).is_equal({"gamepad": {"jump": ["east"]}})


func test_saved_overrides_are_loaded() -> void:
	var m := RebindModel.new(_defaults(), {"keyboard": {"jump": ["U"]}, "gamepad": {"nope": ["south"]}})
	assert_array(m.keys("jump")).contains_exactly(["U"])


func test_pad_labels() -> void:
	assert_str(RebindModel.pad_label("south")).is_equal("A")
	assert_str(RebindModel.pad_label("left_y+")).is_equal("Left stick down")
	assert_str(RebindModel.pad_label("trigger_right+")).is_equal("RT")


func test_escape_slot_on_pause_is_protected() -> void:
	var m := RebindModel.new(_defaults())
	assert_bool(m.assign("pause", RebindModel.KEYBOARD, 0, "U")["ok"]).is_false()
	assert_bool(m.clear("pause", RebindModel.KEYBOARD, 0)["ok"]).is_false()
	assert_bool(m.assign("pause", RebindModel.KEYBOARD, 1, "U")["ok"]).is_true()
	assert_array(m.keys("pause")).contains_exactly(["Escape", "U"])


func test_action_names_read_as_sentences() -> void:
	assert_str(RebindModel.action_name("use_item")).is_equal("Use item")
	assert_str(RebindModel.action_name("jump")).is_equal("Jump")
