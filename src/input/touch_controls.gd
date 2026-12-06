class_name TouchControls
extends Control
## On-screen multitouch buttons, ported from the feel prototype
## (prototypes/feel-room-concept/touch_controls.gd; input-and-controls.md rule 4,
## ADR-0006).
##
## Each finger is tracked by its touch index, so moving and attacking at once
## works. A finger sliding between the slide actions (move_left, move_right,
## move_down) switches between them; other buttons do not follow a slide, and
## dragging off a button releases it. Buttons press and release real InputMap
## actions with [method Input.action_press], so gameplay reads actions only.
##
## Layout comes from controls.json "touch": anchor corner plus offset in
## 640x360 viewport pixels, scaled by c = max(k_size, (22 / S) / r_min)
## (input-and-controls.md Formulas). Shown when the active scheme is touch or
## the device has a touchscreen; hidden on keyboard or gamepad input.
##
## Instance [code]res://src/input/touch_controls.tscn[/code] in gameplay scenes
## (tavern, combat room), then call [method setup] from the composition root.
##
## Usage:
## [codeblock]
## var touch: TouchControls = $TouchLayer/TouchControls
## touch.setup(GameData.db.controls().get("touch", {}), Profile.data.effective_settings())
## touch.set_action_shown(&"interact", prompt_visible)
## touch.set_hidden_actions(PackedStringArray(["attack", "map"]))  # hub scenes
## touch.set_suppressed(true)  # a conversation or a panel owns the screen
## [/codeblock]

## Emitted when a finger presses a button.
signal button_pressed(action: StringName)

var _buttons: Array[Dictionary] = []    # {action, centre, radius, hit, label, contextual}
var _shown: Dictionary = {}             # action -> bool for contextual buttons
var _touches: Dictionary = {}           # touch index -> action String ("" for none)
var _slide: PackedStringArray = PackedStringArray()
var _reach: float = 8.0
var _idle: Color = Color(1, 1, 1, 0.16)
var _ring: Color = Color(1, 1, 1, 0.45)
var _pressed: Color = Color(1, 0.85, 0.45, 0.45)
var _text: Color = Color(1, 1, 1, 0.85)
var _active: bool = false
var _suppressed: bool = false
var _hidden: PackedStringArray = PackedStringArray()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_active = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	visible = _active
	Bus.input_scheme_changed.connect(_on_scheme_changed)


func _exit_tree() -> void:
	_release_all()


## Builds the layout from the controls.json [param touch] section and the
## player's [param settings] (touch_button_scale_pct, touch_button_opacity_pct,
## touch_mirror). [param viewport_size] is the base viewport (640x360).
func setup(touch: Dictionary, settings: Dictionary = {}, viewport_size: Vector2 = Vector2(640, 360)) -> void:
	_release_all()
	_buttons.clear()
	_reach = float(touch.get("reach_px", 8.0))
	_slide = PackedStringArray(touch.get("slide_actions", ["move_left", "move_right", "move_down"]))
	_idle.a = float(touch.get("idle_opacity", 0.16))
	_ring.a = float(touch.get("ring_opacity", 0.45))
	var pc: Array = touch.get("pressed_colour", [])
	if pc.size() == 4:
		_pressed = Color(float(pc[0]), float(pc[1]), float(pc[2]), float(pc[3]))
	modulate.a = float(settings.get("touch_button_opacity_pct", 100)) / 100.0
	var mirror: bool = settings.get("touch_mirror", false) == true
	var defs: Array = touch.get("buttons", [])
	var r_min: float = INF
	for d: Dictionary in defs:
		r_min = minf(r_min, float(d.get("radius", 20.0)))
	var c: float = layout_scale(float(settings.get("touch_button_scale_pct", 100)) / 100.0,
		float(touch.get("min_target_css_px", 44.0)), r_min, css_scale(viewport_size))
	for d: Dictionary in defs:
		var anchor: String = d.get("anchor", "bottom_left")
		var offset := Vector2(float(d["offset"][0]), float(d["offset"][1]))
		if mirror:
			anchor = anchor.replace("left", "LEFT").replace("right", "left").replace("LEFT", "right")
			offset.x = -offset.x
		var corner := Vector2(0.0 if anchor.ends_with("left") else viewport_size.x,
			0.0 if anchor.begins_with("top") else viewport_size.y)
		var radius: float = float(d.get("radius", 20.0)) * c
		var action: String = d.get("action", "")
		var contextual: bool = d.get("contextual", false)
		_buttons.append({"action": action, "centre": corner + offset * c, "radius": radius,
			"hit": radius + _reach * c, "label": str(d.get("label", "")), "contextual": contextual})
		if contextual and not _shown.has(action):
			_shown[action] = false
	queue_redraw()


## Touch layout scale c (input-and-controls.md): the larger of the player's
## size setting and the factor that keeps the smallest button at least
## [param min_target_css] CSS px wide. [param s] is CSS px per viewport px.
## [codeblock]
## TouchControls.layout_scale(1.0, 44.0, 20.0, 0.8875)  # about 1.24
## [/codeblock]
static func layout_scale(k_size: float, min_target_css: float, r_min: float, s: float) -> float:
	if r_min <= 0.0 or s <= 0.0:
		return k_size
	return maxf(k_size, ((min_target_css * 0.5) / s) / r_min)


## CSS px per viewport px for the current window (S in the GDD formula).
func css_scale(viewport_size: Vector2) -> float:
	var win: Vector2 = Vector2(DisplayServer.window_get_size())
	var screen_scale: float = maxf(DisplayServer.screen_get_scale(), 1.0)
	return minf(win.x / viewport_size.x, win.y / viewport_size.y) / screen_scale


## Shows or hides a contextual button (interact with a live prompt; cast or
## use_item with a filled slot). Hiding releases it if held.
func set_action_shown(action: StringName, shown: bool) -> void:
	_shown[String(action)] = shown
	if not shown:
		for index: int in _touches.keys():
			if _touches[index] == String(action):
				_press(index, "")
	queue_redraw()


## Releases every held button (menus opening).
func release_all() -> void:
	_release_all()


## Hides every button and ignores touches while [param on] (a conversation
## or a service panel owns the screen, so a tap anywhere reaches it). Held
## buttons are released.
func set_suppressed(on: bool) -> void:
	_suppressed = on
	if on:
		_release_all()
	visible = _active and not _suppressed


## Hides the buttons for [param actions] in this scene (the tavern hub has
## no use for attack, heavy, dash, cast, item or map). Held ones are released.
func set_hidden_actions(actions: PackedStringArray) -> void:
	_hidden = actions
	for index: int in _touches.keys():
		if _hidden.has(_touches[index]):
			_press(index, "")
	queue_redraw()


## True while [method set_suppressed] holds the buttons away.
func is_suppressed() -> bool:
	return _suppressed


func _on_scheme_changed(s: StringName) -> void:
	_active = s == InputService.SCHEME_TOUCH
	visible = _active and not _suppressed
	if not _active:
		_release_all()


func _button_at(p: Vector2) -> String:
	var best: String = ""
	var best_d: float = INF
	for b: Dictionary in _buttons:
		if not _is_shown(b):
			continue
		var d: float = p.distance_to(b["centre"])
		# When hit circles overlap, the nearest centre wins.
		if d <= float(b["hit"]) and d < best_d:
			best_d = d
			best = b["action"]
	return best


func _is_shown(b: Dictionary) -> bool:
	if _hidden.has(b["action"]):
		return false
	return not b["contextual"] or _shown.get(b["action"], false)


func _press(index: int, next: String) -> void:
	var current: String = _touches.get(index, "")
	if current == next:
		return
	if not current.is_empty() and not _held_elsewhere(index, current):
		Input.action_release(current)
	_touches[index] = next
	if not next.is_empty():
		Input.action_press(next)
		button_pressed.emit(StringName(next))
	queue_redraw()


func _held_elsewhere(index: int, action: String) -> bool:
	for i: int in _touches:
		if i != index and _touches[i] == action:
			return true
	return false


func _release_all() -> void:
	for index: int in _touches:
		var a: String = _touches[index]
		if not a.is_empty() and InputMap.has_action(a):
			Input.action_release(a)
	_touches.clear()


func _input(event: InputEvent) -> void:
	if _suppressed:
		return
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if not _active:
			_active = true
			visible = true
		if t.pressed:
			var hit: String = _button_at(t.position)
			_press(t.index, hit)
			if not hit.is_empty():
				get_viewport().set_input_as_handled()
		else:
			var had: String = _touches.get(t.index, "")
			_press(t.index, "")
			_touches.erase(t.index)
			if not had.is_empty():
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _active:
		var dr: InputEventScreenDrag = event
		var current: String = _touches.get(dr.index, "")
		var hit: String = _button_at(dr.position)
		if (current.is_empty() or _slide.has(current)) and (hit.is_empty() or _slide.has(hit)):
			_press(dr.index, hit)
		elif not current.is_empty() and hit != current:
			_press(dr.index, "")
		if not current.is_empty():
			get_viewport().set_input_as_handled()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	for b: Dictionary in _buttons:
		if not _is_shown(b):
			continue
		var centre: Vector2 = b["centre"]
		var r: float = b["radius"]
		var label: String = b["label"]
		var down: bool = Input.is_action_pressed(b["action"]) if InputMap.has_action(b["action"]) else false
		draw_circle(centre, r, _pressed if down else _idle)
		draw_arc(centre, r, 0.0, TAU, 32, _ring, 1.0)
		var size: int = 9 if label.length() > 1 else 14
		draw_string(font, centre + Vector2(-r, size * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size, _text)
