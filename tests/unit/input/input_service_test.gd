extends GdUnitTestSuite
## InputService: builds the InputMap from a controls fixture, applies
## overrides, and classifies devices (ADR-0006 validation criterion).

const CONTROLS: Dictionary = {
	"actions": [
		{"id": "test_jump", "keys": ["Space", "Z"], "pad_buttons": ["south"]},
		{"id": "test_left", "keys": ["A"], "pad_axes": [{"axis": "left_x", "dir": -1}], "deadzone": 0.3},
		{"id": "test_debug", "keys": ["F1"], "debug_only": true},
	],
	"menu": [{"id": "ui_test_tab", "keys": ["Q"]}],
}

var _svc: InputService


func before_test() -> void:
	_svc = InputService.new()


func after_test() -> void:
	for action: StringName in [&"test_jump", &"test_left", &"test_debug", &"ui_test_tab"]:
		if InputMap.has_action(action):
			InputMap.erase_action(action)


func _key(name: String) -> InputEventKey:
	var k := InputEventKey.new()
	k.physical_keycode = OS.find_keycode_from_string(name)
	return k


func test_actions_get_their_default_events() -> void:
	assert_int(_svc.apply_controls(CONTROLS, false)).is_equal(2)
	assert_bool(InputMap.action_has_event(&"test_jump", _key("Space"))).is_true()
	assert_bool(InputMap.action_has_event(&"test_jump", _key("Z"))).is_true()
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	assert_bool(InputMap.action_has_event(&"test_jump", pad)).is_true()
	assert_float(InputMap.action_get_deadzone(&"test_left")).is_equal_approx(0.3, 0.001)


func test_debug_actions_only_in_debug() -> void:
	_svc.apply_controls(CONTROLS, false)
	assert_bool(InputMap.has_action(&"test_debug")).is_false()
	_svc.apply_controls(CONTROLS, true)
	assert_bool(InputMap.has_action(&"test_debug")).is_true()


func test_menu_actions_are_added() -> void:
	_svc.apply_controls(CONTROLS, false)
	assert_bool(InputMap.action_has_event(&"ui_test_tab", _key("Q"))).is_true()


func test_keyboard_override_replaces_keys_and_keeps_pad() -> void:
	_svc.apply_controls(CONTROLS, false)
	_svc.apply_overrides({"keyboard": {"test_jump": ["K"]}})
	assert_bool(InputMap.action_has_event(&"test_jump", _key("K"))).is_true()
	assert_bool(InputMap.action_has_event(&"test_jump", _key("Space"))).is_false()
	assert_int(InputMap.action_get_events(&"test_jump").size()).is_equal(2)


func test_reset_restores_defaults() -> void:
	_svc.apply_controls(CONTROLS, false)
	_svc.apply_overrides({"keyboard": {"test_jump": ["K"]}})
	_svc.reset_to_defaults()
	assert_bool(InputMap.action_has_event(&"test_jump", _key("Space"))).is_true()
	assert_bool(InputMap.action_has_event(&"test_jump", _key("K"))).is_false()


func test_device_classification() -> void:
	var key: InputEventKey = _key("A")
	key.pressed = true
	var motion := InputEventJoypadMotion.new()
	motion.axis_value = 0.12
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	assert_that(_svc.classify(key)).is_equal(InputService.SCHEME_KEYBOARD_MOUSE)
	assert_that(_svc.classify(motion)).is_equal(&"")
	motion.axis_value = 0.8
	assert_that(_svc.classify(motion)).is_equal(InputService.SCHEME_GAMEPAD)
	assert_that(_svc.classify(touch)).is_equal(InputService.SCHEME_TOUCH)


func test_observe_emits_only_on_change() -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	assert_bool(_svc.observe(touch)).is_true()
	assert_bool(_svc.observe(touch)).is_false()
	assert_that(_svc.scheme).is_equal(InputService.SCHEME_TOUCH)


func test_touch_layout_scale_matches_gdd_example() -> void:
	# input-and-controls.md: 568x320 CSS phone, S = 0.8875, c = 1.24.
	assert_float(TouchControls.layout_scale(1.0, 44.0, 20.0, 0.8875)).is_equal_approx(1.239, 0.001)
	assert_float(TouchControls.layout_scale(1.0, 44.0, 20.0, 1.6)).is_equal(1.0)
