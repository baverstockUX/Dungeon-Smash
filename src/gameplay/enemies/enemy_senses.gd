class_name EnemySenses
extends RefCounted
## Read-only snapshot the body hands its brain each tick (architecture 8.2).
## One instance per enemy, refilled in place (no per-tick allocation).

var self_pos: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var has_target: bool = false
var target_pos: Vector2 = Vector2.ZERO
var target_alive: bool = false
var on_floor: bool = true
var on_wall: bool = false
## Arena rectangle in world space; the floor is [code]arena.end.y[/code].
var arena: Rect2 = Rect2(-640, -720, 1280, 720)
## HP as a ratio of max HP.
var hp_ratio: float = 1.0
## Summons of this enemy still alive.
var summons_alive: int = 0


## Horizontal offset to the target.
func dx() -> float:
	return target_pos.x - self_pos.x


## Vertical offset to the target (negative when the target is above).
func dy() -> float:
	return target_pos.y - self_pos.y


## True when the target is valid and alive.
func engaged() -> bool:
	return has_target and target_alive


## Distance from the floor of the arena to the target's feet.
func target_height() -> float:
	return arena.end.y - target_pos.y
## Horizontal push away from overlapping allies (px/s), filled by the body.
var separation: float = 0.0
## True while the enemy stands in water (Eel Lurker rooms).
var in_water: bool = false
