class_name DiceImpBrain
extends StandardBrain
## Dice Imp (ai dice_imp): blinks every 3 s to a point 160 to 400 px from the
## target (pips flicker at the destination for 0.40 s first), and throws a
## die whose face (d6, ai stream) is shown for the whole 0.60 s tell; the
## burst deals 12 + 2 x face in a radius of 48 + 16 x face px.


func _choose_attack(s: EnemySenses) -> EnemyAttack:
	var blink: EnemyAttack = def.attack("blink")
	if blink != null and cooldown_left("blink") <= 0.0:
		return blink
	return _pick_attack(s)


func _attack_allowed(a: EnemyAttack, s: EnemySenses) -> bool:
	return a.kind != &"blink" and super._attack_allowed(a, s)
