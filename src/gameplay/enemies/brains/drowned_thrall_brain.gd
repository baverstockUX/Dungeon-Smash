class_name DrownedThrallBrain
extends StandardBrain
## Drowned Thrall (ai drowned_thrall): slow tank with a two-handed swipe. On
## its first death it collapses (DOWNED, 2.0 s) and rises once at 40% HP,
## unless the killing blow or a hit while down was a heavy, a crit or fire.

var went_down: bool = false


func intercept_lethal(finisher: bool) -> bool:
	if finisher or went_down:
		return false
	went_down = true
	return true
