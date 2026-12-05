class_name BossDaze
extends RefCounted
## Boss Daze (enemies.md F6): damage in a rolling window of [member window_s]
## seconds reaching [member pct] of max HP dazes the boss for
## [member daze_s], then it is immune for [member immunity_s].

var pct: float = 0.15
var window_s: float = 5.0
var daze_s: float = 2.0
var immunity_s: float = 10.0
var _times: PackedFloat64Array = PackedFloat64Array()
var _amounts: PackedInt32Array = PackedInt32Array()
var _immune_until: float = -1.0


func _init(p_pct: float, p_window_s: float, p_daze_s: float, p_immunity_s: float) -> void:
	pct = p_pct
	window_s = p_window_s
	daze_s = p_daze_s
	immunity_s = p_immunity_s


## Records [param amount] damage at time [param now]; true when it dazes.
func record(amount: int, now: float, max_hp: int) -> bool:
	_times.append(now)
	_amounts.append(amount)
	while _times.size() > 0 and _times[0] < now - window_s:
		_times.remove_at(0)
		_amounts.remove_at(0)
	if now < _immune_until:
		return false
	if float(window_total()) >= pct * float(max_hp):
		_immune_until = now + daze_s + immunity_s
		_times.clear()
		_amounts.clear()
		return true
	return false


## Damage inside the current window.
func window_total() -> int:
	var sum: int = 0
	for a: int in _amounts:
		sum += a
	return sum


## True while a new Daze cannot trigger.
func is_immune(now: float) -> bool:
	return now < _immune_until
