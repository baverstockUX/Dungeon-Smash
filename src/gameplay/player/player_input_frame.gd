class_name PlayerInputFrame
extends RefCounted
## One physics tick of player intent (input-and-controls.md rule 1), read from
## actions only. The body fills it with [method read_actions]; tests fill the
## fields directly. Presses made during hit-stop are latched and delivered on
## the first tick that runs (combat.md R12: the world freezes, input does not).

var move_x: float = 0.0
var down: bool = false
var jump_pressed: bool = false
var jump_held: bool = false
var jump_released: bool = false
var attack_pressed: bool = false
var heavy_pressed: bool = false
var dash_pressed: bool = false
var cast_pressed: bool = false
var drop_pressed: bool = false

var _prev_jump_held: bool = false


## Clears one-shot presses after the motor consumed them.
func consume() -> void:
	jump_pressed = false
	jump_released = false
	attack_pressed = false
	heavy_pressed = false
	dash_pressed = false
	cast_pressed = false
	drop_pressed = false


## Reads the gameplay actions. One-shot presses are OR-ed in, so a press made
## while the motor is frozen is kept until [method consume]. Held jump is
## compared with the last read, so a release during a pause still cuts (R13).
func read_actions() -> void:
	move_x = Input.get_axis(&"move_left", &"move_right")
	down = Input.is_action_pressed(&"move_down")
	jump_held = Input.is_action_pressed(&"jump")
	jump_pressed = jump_pressed or Input.is_action_just_pressed(&"jump")
	if _prev_jump_held and not jump_held:
		jump_released = true
	_prev_jump_held = jump_held
	attack_pressed = attack_pressed or Input.is_action_just_pressed(&"attack")
	heavy_pressed = heavy_pressed or Input.is_action_just_pressed(&"heavy")
	dash_pressed = dash_pressed or Input.is_action_just_pressed(&"dash")
	cast_pressed = cast_pressed or Input.is_action_just_pressed(&"cast")
	if InputMap.has_action(&"drop"):
		drop_pressed = drop_pressed or Input.is_action_just_pressed(&"drop")


## Clears everything (menu opened: input-and-controls.md rule 7).
func clear() -> void:
	consume()
	move_x = 0.0
	down = false
	jump_held = false
	_prev_jump_held = false
