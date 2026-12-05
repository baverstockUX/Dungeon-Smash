class_name LanternKeeperBrain
extends BossBrain
## The Lantern-Keeper (ai lantern_keeper, Hal Coalhand bound; never killed).
## The player breaks three chains of 750 HP each on his lantern: damage past
## the glowing chain is discarded, the lantern swings low (reachable from the
## floor) for 1.2 s after each of his attacks, and a chain breaking mid-attack
## lets the attack finish before the 1.5 s PHASE_SHIFT. Banked Fire (Finesse,
## half) from the second chain.

## Seconds the lantern still hangs low.
var lantern_low_left: float = 0.0


func _after_tick(s: EnemySenses, delta: float) -> void:
	lantern_low_left = maxf(0.0, lantern_low_left - delta)
	super._after_tick(s, delta)


func _finish_attack() -> void:
	super._finish_attack()
	lantern_low_left = def.pf("lantern_low_s", 1.2)


## True while the lantern can be hit from the floor.
func lantern_low() -> bool:
	return lantern_low_left > 0.0 or state == State.DAZED


## Chains broken so far (0 to 3).
func chains_broken() -> int:
	return phase - 1


func clamp_damage(amount: int, hp: int, max_hp: int) -> int:
	var chains: int = maxi(1, int(def.param("chains", 3)))
	var per: int = max_hp / chains
	var floor_hp: int = max_hp - per * phase
	if phase >= chains:
		floor_hp = 0
	return clampi(amount, 0, maxi(0, hp - floor_hp))


func _defer_phase_shift() -> bool:
	return is_attacking()
