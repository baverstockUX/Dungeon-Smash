class_name PoiseMeter
extends RefCounted
## Elite poise (combat.md F6): points accumulate until they reach
## [member poise], which breaks (stagger) and resets; the accumulator also
## resets after [member reset_s] seconds without a hit. Poise 0 breaks on
## every hit with points.

var poise: float = 0.0
var reset_s: float = 2.0
var points: float = 0.0
var _last_hit: float = -1000.0


func _init(p_poise: float, p_reset_s: float) -> void:
	poise = p_poise
	reset_s = p_reset_s


## Adds [param amount] points at time [param now]; true when poise breaks.
func add(amount: float, now: float) -> bool:
	if amount <= 0.0:
		return false
	if now - _last_hit > reset_s:
		points = 0.0
	_last_hit = now
	if poise <= 0.0:
		return true
	points += amount
	if points >= poise:
		points = 0.0
		return true
	return false
