class_name InputService
extends RefCounted
## Builds the InputMap in code from data/controls.json and the player's
## overrides, and tracks the active device class (input-and-controls.md,
## ADR-0006).
##
## The project InputMap holds only the built-in ui_* actions. Gameplay actions
## ([code]move_left[/code], [code]jump[/code], [code]attack[/code], ...) are
## created here; menu actions in controls.json "menu" are appended to the
## built-in ui_* actions (or created, for ui_tab_prev and ui_tab_next).
## Keys are bound by physical key code so AZERTY and QWERTZ keep positions.
## Gamepad buttons are bound by position name ("south", "east", ...).
##
## The live instance is [code]SceneRouter.input_service[/code]; the router
## feeds it every event, and its [signal scheme_changed] is re-emitted as
## [code]Bus.input_scheme_changed[/code].
##
## Usage:
## [codeblock]
## var svc := InputService.new()
## svc.apply_controls(GameData.db.controls())
## svc.apply_overrides(Profile.data.get_setting("bindings", {}))
## if Input.is_action_just_pressed(&"jump"): ...
## [/codeblock]

## The active device class changed.
signal scheme_changed(scheme: StringName)

## Device classes.
const SCHEME_KEYBOARD_MOUSE: StringName = &"keyboard_mouse"
const SCHEME_GAMEPAD: StringName = &"gamepad"
const SCHEME_TOUCH: StringName = &"touch"

## Gamepad button position names to SDL button indices.
const PAD_BUTTONS: Dictionary = {
	"south": JOY_BUTTON_A, "east": JOY_BUTTON_B, "west": JOY_BUTTON_X, "north": JOY_BUTTON_Y,
	"back": JOY_BUTTON_BACK, "guide": JOY_BUTTON_GUIDE, "start": JOY_BUTTON_START,
	"left_stick": JOY_BUTTON_LEFT_STICK, "right_stick": JOY_BUTTON_RIGHT_STICK,
	"left_shoulder": JOY_BUTTON_LEFT_SHOULDER, "right_shoulder": JOY_BUTTON_RIGHT_SHOULDER,
	"dpad_up": JOY_BUTTON_DPAD_UP, "dpad_down": JOY_BUTTON_DPAD_DOWN,
	"dpad_left": JOY_BUTTON_DPAD_LEFT, "dpad_right": JOY_BUTTON_DPAD_RIGHT,
}
## Gamepad axis names to axis indices.
const PAD_AXES: Dictionary = {
	"left_x": JOY_AXIS_LEFT_X, "left_y": JOY_AXIS_LEFT_Y,
	"right_x": JOY_AXIS_RIGHT_X, "right_y": JOY_AXIS_RIGHT_Y,
	"trigger_left": JOY_AXIS_TRIGGER_LEFT, "trigger_right": JOY_AXIS_TRIGGER_RIGHT,
}

## The active device class.
var scheme: StringName = SCHEME_KEYBOARD_MOUSE
## Stick or trigger travel that counts as a significant gamepad input
## (balance.input.switch_axis_threshold).
var switch_axis_threshold: float = 0.5
## Mouse motion in one event that switches to keyboard and mouse.
var mouse_switch_px: float = 4.0
## Mouse motion switches the scheme only while a menu is open (GDD rule 8).
## Gameplay scenes set this false on entry and true when a menu opens.
var mouse_motion_switches: bool = true
## Deadzone for actions that do not set one (balance.input.stick_deadzone).
var default_deadzone: float = 0.4

var _defaults: Dictionary = {}  # action id -> binding dictionary from controls.json
var _gameplay: PackedStringArray = PackedStringArray()


## Builds every action in [param controls] ("actions" and "menu" lists).
## Debug-only actions are added only when [param include_debug] is true.
## Returns the number of gameplay actions created.
## [codeblock]
## svc.apply_controls(db.controls())
## [/codeblock]
func apply_controls(controls: Dictionary, include_debug: bool = OS.is_debug_build()) -> int:
	_defaults.clear()
	_gameplay.clear()
	for b: Dictionary in controls.get("actions", []):
		if b.get("debug_only", false) and not include_debug:
			continue
		var id := StringName(b.get("id", ""))
		if id == &"":
			continue
		if InputMap.has_action(id):
			InputMap.erase_action(id)
		InputMap.add_action(id, float(b.get("deadzone", default_deadzone)))
		for ev: InputEvent in events_for_binding(b):
			InputMap.action_add_event(id, ev)
		_defaults[String(id)] = b
		_gameplay.append(String(id))
	for b: Dictionary in controls.get("menu", []):
		var id := StringName(b.get("id", ""))
		if id == &"":
			continue
		if not InputMap.has_action(id):
			InputMap.add_action(id, float(b.get("deadzone", default_deadzone)))
		for ev: InputEvent in events_for_binding(b):
			if not InputMap.action_has_event(id, ev):
				InputMap.action_add_event(id, ev)
	return _gameplay.size()


## Applies saved rebinds: [code]{"keyboard": {action: [key names]},
## "gamepad": {action: [button names or "left_y+" / "left_y-"]}}[/code].
## A device class listed for an action replaces that class's default events.
## Unknown actions and names are skipped with a warning.
func apply_overrides(bindings: Variant) -> void:
	if not (bindings is Dictionary):
		return
	var kb: Dictionary = bindings.get("keyboard", {}) if bindings.get("keyboard") is Dictionary else {}
	for action: String in kb:
		if not _gameplay.has(action) or not (kb[action] is Array):
			push_warning("InputService: override for unknown action '%s'" % action)
			continue
		_remove_events(action, SCHEME_KEYBOARD_MOUSE)
		for key_name: Variant in kb[action]:
			var ev: InputEventKey = key_event(str(key_name))
			if ev != null:
				InputMap.action_add_event(action, ev)
	var pad: Dictionary = bindings.get("gamepad", {}) if bindings.get("gamepad") is Dictionary else {}
	for action: String in pad:
		if not _gameplay.has(action) or not (pad[action] is Array):
			push_warning("InputService: override for unknown action '%s'" % action)
			continue
		_remove_events(action, SCHEME_GAMEPAD)
		for token: Variant in pad[action]:
			var ev: InputEvent = pad_event_from_token(str(token))
			if ev != null:
				InputMap.action_add_event(action, ev)


## Restores the controls.json defaults for every gameplay action.
func reset_to_defaults() -> void:
	for action: String in _gameplay:
		InputMap.action_erase_events(action)
		for ev: InputEvent in events_for_binding(_defaults[action]):
			InputMap.action_add_event(action, ev)


## Gameplay action ids created by [method apply_controls], in data order.
func actions() -> PackedStringArray:
	return _gameplay


## The controls.json binding dictionary for [param action], or empty.
func default_binding(action: String) -> Dictionary:
	return _defaults.get(action, {})


## Releases every gameplay action (menus opening, scene changes, focus loss).
func release_all() -> void:
	for action: String in _gameplay:
		Input.action_release(action)


## Feeds one event into device-class tracking. Returns true when the scheme
## changed (and [signal scheme_changed] was emitted). Touch-emulated mouse
## events are ignored.
func observe(event: InputEvent) -> bool:
	var next: StringName = classify(event)
	if next == &"" or next == scheme:
		return false
	scheme = next
	scheme_changed.emit(scheme)
	return true


## The device class [param event] signals, or &"" when it is not significant.
func classify(event: InputEvent) -> StringName:
	if event is InputEventScreenTouch:
		return SCHEME_TOUCH if (event as InputEventScreenTouch).pressed else &""
	if event is InputEventScreenDrag:
		return SCHEME_TOUCH
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return &""
	if event is InputEventKey:
		var k: InputEventKey = event
		return SCHEME_KEYBOARD_MOUSE if k.pressed and not k.echo else &""
	if event is InputEventMouseButton:
		return SCHEME_KEYBOARD_MOUSE if (event as InputEventMouseButton).pressed else &""
	if event is InputEventMouseMotion:
		var m: InputEventMouseMotion = event
		return SCHEME_KEYBOARD_MOUSE if mouse_motion_switches and m.relative.length() >= mouse_switch_px else &""
	if event is InputEventJoypadButton:
		return SCHEME_GAMEPAD if (event as InputEventJoypadButton).pressed else &""
	if event is InputEventJoypadMotion:
		return SCHEME_GAMEPAD if absf((event as InputEventJoypadMotion).axis_value) >= switch_axis_threshold else &""
	return &""


# ---------------------------------------------------------------- event builders

## Every InputEvent a controls.json binding describes.
static func events_for_binding(b: Dictionary) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	for key_name: Variant in b.get("keys", []):
		var k: InputEventKey = key_event(str(key_name))
		if k != null:
			out.append(k)
	for button: Variant in b.get("mouse", []):
		var mb := InputEventMouseButton.new()
		mb.button_index = int(button) as MouseButton
		out.append(mb)
	for button_name: Variant in b.get("pad_buttons", []):
		var jb: InputEventJoypadButton = pad_button_event(str(button_name))
		if jb != null:
			out.append(jb)
	for axis: Variant in b.get("pad_axes", []):
		if axis is Dictionary:
			var jm: InputEventJoypadMotion = pad_axis_event(str(axis.get("axis", "")), int(axis.get("dir", 1)))
			if jm != null:
				out.append(jm)
	return out


## A physical-key event for a Godot key name ("Space", "A", "Shift", "Escape").
## Returns null (with a warning) for an unknown name.
static func key_event(key_name: String) -> InputEventKey:
	var code: Key = OS.find_keycode_from_string(key_name)
	if code == KEY_NONE:
		push_warning("InputService: unknown key name '%s'" % key_name)
		return null
	var k := InputEventKey.new()
	k.physical_keycode = code
	return k


## A gamepad button event for a position name ("south", "dpad_up", ...), or null.
static func pad_button_event(button_name: String) -> InputEventJoypadButton:
	if not PAD_BUTTONS.has(button_name):
		push_warning("InputService: unknown pad button '%s'" % button_name)
		return null
	var jb := InputEventJoypadButton.new()
	jb.button_index = PAD_BUTTONS[button_name]
	return jb


## A gamepad axis event for an axis name and direction (-1 or 1), or null.
static func pad_axis_event(axis_name: String, dir: int) -> InputEventJoypadMotion:
	if not PAD_AXES.has(axis_name):
		push_warning("InputService: unknown pad axis '%s'" % axis_name)
		return null
	var jm := InputEventJoypadMotion.new()
	jm.axis = PAD_AXES[axis_name]
	jm.axis_value = -1.0 if dir < 0 else 1.0
	return jm


## A gamepad event from an override token: a button name, or an axis name
## followed by "+" or "-" ("left_y+"), or "button_<index>" (save GDD example form).
static func pad_event_from_token(token: String) -> InputEvent:
	if token.begins_with("button_") and token.substr(7).is_valid_int():
		var jb := InputEventJoypadButton.new()
		jb.button_index = token.substr(7).to_int() as JoyButton
		return jb
	if token.ends_with("+") or token.ends_with("-"):
		return pad_axis_event(token.left(-1), -1 if token.ends_with("-") else 1)
	return pad_button_event(token)


func _remove_events(action: String, device: StringName) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		var is_kb: bool = ev is InputEventKey or ev is InputEventMouseButton
		var is_pad: bool = ev is InputEventJoypadButton or ev is InputEventJoypadMotion
		if (device == SCHEME_KEYBOARD_MOUSE and is_kb) or (device == SCHEME_GAMEPAD and is_pad):
			InputMap.action_erase_event(action, ev)
