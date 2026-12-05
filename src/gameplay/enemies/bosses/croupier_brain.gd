class_name CroupierBrain
extends BossBrain
## The Croupier (ai croupier, the Final Hand). Three hands, one per HP third:
## Dice (die bursts), Cards (Card Knight guard plus Deal), Wheel (Roulette Floor
## plus Wheel Sweep). Last Wager once per hand (Fold circle or Call a Charm
## save at DC 16). A won Call staggers him 3 s and he takes +50% damage.

## Damage taken multiplier while a won Call's stagger lasts.
var wager_bonus_left: float = 0.0


func _after_tick(s: EnemySenses, delta: float) -> void:
	wager_bonus_left = maxf(0.0, wager_bonus_left - delta)
	super._after_tick(s, delta)


## The hand being played: &"dice", &"cards" or &"wheel".
func hand() -> StringName:
	match phase:
		1:
			return &"dice"
		2:
			return &"cards"
	return &"wheel"


## A won Call: stagger [param seconds] and take extra damage meanwhile.
func lose_wager(seconds: float) -> void:
	wager_bonus_left = seconds
	daze(seconds)


func guard_check(attacker_pos: Vector2, self_pos: Vector2, breaks: bool) -> StringName:
	if phase != int(def.param("guard_phase", 2)) or state == State.DAZED or state == State.STAGGER or state == State.DEAD:
		return &"none"
	var rel: Vector2 = attacker_pos - self_pos
	if rel.x * float(facing) <= 0.0 or rel.y < -def.body_size.y * 0.75:
		return &"none"
	return &"break" if breaks else &"block"


func damage_taken_extra() -> float:
	if wager_bonus_left > 0.0:
		var a: EnemyAttack = def.attack("last_wager")
		return 1.0 + (a.pf("damage_taken_bonus", 0.5) if a != null else 0.0)
	return 1.0
