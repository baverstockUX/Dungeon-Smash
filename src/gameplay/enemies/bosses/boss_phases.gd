class_name BossPhases
extends RefCounted
## Boss phase thresholds (enemies.md Bosses). Thresholds are HP ratios in
## descending order; a boss is in phase 1 + the number of thresholds its HP
## ratio is strictly below. Phases only ever advance.

signal phase_changed(phase: int)

var thresholds: Array[float] = []
var phase: int = 1


func _init(p_thresholds: Array[float] = []) -> void:
	thresholds = p_thresholds.duplicate()
	thresholds.sort()
	thresholds.reverse()


## Phase for an HP [param ratio] with [param list] (descending thresholds).
static func phase_for(ratio: float, list: Array[float]) -> int:
	var p: int = 1
	for t: float in list:
		if ratio < t:
			p += 1
	return p


## Number of phases.
func count() -> int:
	return thresholds.size() + 1


## Updates from HP; returns the new phase when it advanced, else 0.
func update(hp: int, max_hp: int) -> int:
	var p: int = phase_for(float(hp) / float(maxi(1, max_hp)), thresholds)
	if p > phase:
		phase = p
		phase_changed.emit(p)
		return p
	return 0
