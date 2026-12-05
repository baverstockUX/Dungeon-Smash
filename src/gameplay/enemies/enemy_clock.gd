class_name EnemyClock
extends RefCounted
## World hit-stop for enemies, their projectiles and hazards (combat.md R12):
## during a stop the scaled delta is 0, so the world freezes while UI and
## audio continue. A new stop replaces the remaining time only if longer.
## [code]Engine.time_scale[/code] is never touched (control manifest 21).

var _left: float = 0.0
var _last_frame: int = -1
var _frame_stopped: bool = false


## Requests a stop of [param seconds] (never summed).
func request(seconds: float) -> void:
	_left = maxf(_left, seconds)


## Delta to use this physics frame: 0 while stopped. The stop counts down once
## per engine physics frame however many nodes ask.
func scaled(delta: float) -> float:
	var frame: int = Engine.get_physics_frames()
	if frame != _last_frame:
		_last_frame = frame
		_frame_stopped = _left > 0.0
		if _frame_stopped:
			_left = maxf(0.0, _left - delta)
	return 0.0 if _frame_stopped else delta


## True while stopped.
func is_stopped() -> bool:
	return _left > 0.0
