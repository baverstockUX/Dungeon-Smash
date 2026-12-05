class_name Health
extends RefCounted
## Hit points for any combatant. CONTRACT: signatures are stable.

signal changed(hp: int, max_hp: int)
signal died

var hp: int = 1
var max_hp: int = 1


func _init(max_value: int = 1, current: int = -1) -> void:
	max_hp = maxi(1, max_value)
	hp = max_hp if current < 0 else clampi(current, 0, max_hp)


## Applies [param amount] damage (negative heals). Returns the hp change actually dealt.
func apply(amount: int) -> int:
	if hp <= 0:
		return 0
	var before: int = hp
	hp = clampi(hp - amount, 0, max_hp)
	if hp != before:
		changed.emit(hp, max_hp)
	if hp == 0 and before > 0:
		died.emit()
	return before - hp


## Heals by [param amount]; returns the amount healed.
func heal(amount: int) -> int:
	return -apply(-maxi(0, amount))


func is_dead() -> bool:
	return hp <= 0


func set_max(value: int, keep_ratio: bool = false) -> void:
	var ratio: float = float(hp) / float(max_hp)
	max_hp = maxi(1, value)
	hp = clampi(roundi(ratio * max_hp) if keep_ratio else hp, 0, max_hp)
	changed.emit(hp, max_hp)
