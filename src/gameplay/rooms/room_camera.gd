class_name RoomCamera
extends Camera2D
## The combat room camera (rooms-and-floors.md "Dimensions"): follows the
## target with a look-ahead in its direction of travel, clamps to the room
## bounds (horizontal scrolling only in practice: the 352 px room fills the
## 360 px view with the top 8 px under the HUD strip), and shakes on request.
## The composition root connects [code]Bus.camera_shake_requested[/code] to
## [method shake] and sets [member shake_scale] from the accessibility
## setting [code]screen_shake_pct[/code], so the camera reads no autoloads.

## The node followed (the player).
var target: Node2D = null
## 0 to 1: the screen shake accessibility multiplier.
var shake_scale: float = 1.0
## balance.rooms.camera values.
var look_ahead_px: float = 56.0
var look_ahead_speed: float = 3.0
## Target speed in px/s that earns the full look-ahead.
var look_ahead_full_speed: float = 300.0
var follow_speed: float = 8.0
var vertical_bias_px: float = -24.0
var shake_frequency: float = 30.0
var max_shake_px: float = 10.0

var _look: float = 0.0
var _focus: Vector2 = Vector2.ZERO
var _shake_amp: float = 0.0
var _shake_time: float = 0.0
var _shake_total: float = 0.0
var _shake_seed: float = 0.0
var _last_target_x: float = 0.0


## Applies [param tuning] (balance.rooms.camera) and the room [param bounds]
## in pixels; [param top_band_px] lets the view start above row 0.
func configure(tuning: Dictionary, bounds: Rect2, top_band_px: int) -> void:
	look_ahead_px = float(tuning.get("look_ahead_px", look_ahead_px))
	look_ahead_speed = float(tuning.get("look_ahead_speed", look_ahead_speed))
	look_ahead_full_speed = float(tuning.get("look_ahead_full_speed", look_ahead_full_speed))
	follow_speed = float(tuning.get("follow_speed", follow_speed))
	vertical_bias_px = float(tuning.get("vertical_bias_px", vertical_bias_px))
	shake_frequency = float(tuning.get("shake_frequency", shake_frequency))
	max_shake_px = float(tuning.get("max_shake_px", max_shake_px))
	limit_left = int(bounds.position.x)
	limit_right = int(bounds.end.x)
	limit_top = int(bounds.position.y) - top_band_px
	limit_bottom = int(bounds.end.y)
	position_smoothing_enabled = false
	ignore_rotation = true


## Jumps to the target with no easing (room start).
func snap_to_target() -> void:
	if target == null:
		return
	_last_target_x = target.global_position.x
	_focus = target.global_position + Vector2(0, vertical_bias_px)
	global_position = _focus.round()
	reset_smoothing()


## Starts a shake of [param amplitude] pixels for [param duration_s], scaled
## by [member shake_scale]; a stronger shake replaces a weaker one.
func shake(amplitude: float, duration_s: float) -> void:
	var a: float = minf(amplitude * shake_scale, max_shake_px)
	if a <= 0.0 or duration_s <= 0.0:
		return
	if a >= _shake_amp * (_shake_time / maxf(_shake_total, 0.001)):
		_shake_amp = a
		_shake_time = duration_s
		_shake_total = duration_s
		_shake_seed += 17.0


func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var tx: float = target.global_position.x
	var vx: float = (tx - _last_target_x) / maxf(delta, 0.0001)
	_last_target_x = tx
	var want: float = clampf(vx / maxf(look_ahead_full_speed, 1.0), -1.0, 1.0) * look_ahead_px
	_look = lerpf(_look, want, 1.0 - exp(-look_ahead_speed * delta))
	var goal := Vector2(tx + _look, target.global_position.y + vertical_bias_px)
	_focus = _focus.lerp(goal, 1.0 - exp(-follow_speed * delta))
	var offset_px := Vector2.ZERO
	if _shake_time > 0.0:
		_shake_time -= delta
		var k: float = clampf(_shake_time / _shake_total, 0.0, 1.0)
		var t: float = _shake_time * shake_frequency + _shake_seed
		offset_px = Vector2(sin(t * 1.7) + sin(t * 3.1) * 0.5, cos(t * 2.3) + sin(t * 4.3) * 0.5) * _shake_amp * k * k * 0.67
	global_position = (_focus + offset_px).round()
