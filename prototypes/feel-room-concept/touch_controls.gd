# PROTOTYPE - NOT FOR PRODUCTION
# Question: Is moving and fighting in one room fun for 60 seconds?
# Date: 2026-12-05
#
# On-screen touch controls for phones and tablets. Each finger is tracked by
# its touch index, so moving and attacking at the same time works. Sliding a
# finger between the left and right arrows switches direction. Shown on any
# device with a touchscreen, after the first touch, or with `-- --touch`.
extends Node2D

const IDLE := Color(1, 1, 1, 0.16)
const PRESSED := Color(1, 0.85, 0.45, 0.45)
const RING := Color(1, 1, 1, 0.45)
const TEXT := Color(1, 1, 1, 0.85)

var main
# name, action, centre, radius, label
var buttons := [
	{"action": "move_left", "pos": Vector2(46, 304), "r": 28.0, "label": "<"},
	{"action": "move_right", "pos": Vector2(116, 304), "r": 28.0, "label": ">"},
	{"action": "move_down", "pos": Vector2(81, 246), "r": 20.0, "label": "v"},
	{"action": "jump", "pos": Vector2(534, 316), "r": 26.0, "label": "JUMP"},
	{"action": "attack", "pos": Vector2(598, 284), "r": 28.0, "label": "ATK"},
	{"action": "heavy", "pos": Vector2(574, 222), "r": 22.0, "label": "HVY"},
	{"action": "dash", "pos": Vector2(510, 256), "r": 22.0, "label": "DASH"},
	{"action": "restart", "pos": Vector2(618, 22), "r": 14.0, "label": "R"},
]
var touches := {}  # touch index -> action name
var active := false


func _ready() -> void:
	active = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	visible = active


func _button_at(p: Vector2):
	for b in buttons:
		# A little extra reach makes thumbs miss less.
		if p.distance_to(b.pos) <= b.r + 8.0:
			return b
	return null


func _press(index: int, b) -> void:
	var current = touches.get(index, "")
	var next: String = b.action if b != null else ""
	if current == next:
		return
	if current != "" and not _held_elsewhere(index, current):
		Input.action_release(current)
	touches[index] = next
	if next != "":
		Input.action_press(next)


func _held_elsewhere(index: int, action: String) -> bool:
	for i in touches:
		if i != index and touches[i] == action:
			return true
	return false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not active:
			active = true
			visible = true
			main.on_touch_enabled()
		if event.pressed:
			_press(event.index, _button_at(event.position))
		else:
			_press(event.index, null)
			touches.erase(event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and active:
		var current = touches.get(event.index, "")
		# Only movement buttons follow a sliding thumb.
		var b = _button_at(event.position)
		if current in ["move_left", "move_right", "move_down", ""] and (b == null or b.action in ["move_left", "move_right", "move_down"]):
			_press(event.index, b)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for b in buttons:
		var down := Input.is_action_pressed(b.action)
		draw_circle(b.pos, b.r, PRESSED if down else IDLE)
		draw_arc(b.pos, b.r, 0.0, TAU, 32, RING, 1.5)
		var size := 9 if b.label.length() > 1 else 14
		draw_string(font, b.pos + Vector2(-b.r, size * 0.35), b.label, HORIZONTAL_ALIGNMENT_CENTER, b.r * 2.0, size, TEXT)
