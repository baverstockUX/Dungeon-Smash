class_name EnemyIntent
extends RefCounted
## What a brain wants the body to do this tick. Reused every tick.

## Desired horizontal velocity (px/s) and how fast to reach it (px/s^2).
var move_x: float = 0.0
var accel: float = 1200.0
## Desired vertical velocity for flyers; ignored when [member use_gravity].
var move_y: float = 0.0
var use_gravity: bool = true
## Jump impulse this tick (negative is up); 0 for none.
var jump_v: float = 0.0
## Facing, 1 right or -1 left.
var facing: int = -1


## Resets the per-tick one-shot fields.
func clear_one_shots() -> void:
	jump_v = 0.0
