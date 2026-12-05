class_name CardKnightBrain
extends StandardBrain
## Card Knight (ai card_knight): a card shield guards its facing side.
## Frontal light hits deal 0 and push the attacker back; a heavy or a crit
## breaks guard (stagger 1.0 s); hits from behind or above land in full. It
## turns its guard upwards after the target has been above it for 1.0 s.

var _above_s: float = 0.0
var guard_up: bool = false


func _after_tick(s: EnemySenses, delta: float) -> void:
	if s.engaged() and s.dy() < -def.body_size.y * 0.75 and absf(s.dx()) < def.body_size.x * 2.0:
		_above_s += delta
	else:
		_above_s = 0.0
	guard_up = _above_s >= def.pf("turn_up_s", 1.0)


func _guard_active() -> bool:
	return bool(def.param("guard", false))


func guard_check(attacker_pos: Vector2, self_pos: Vector2, breaks: bool) -> StringName:
	if not _guard_active() or state == State.STAGGER or state == State.DEAD or state == State.FROZEN:
		return &"none"
	var rel: Vector2 = attacker_pos - self_pos
	var from_above: bool = rel.y < -def.body_size.y * 0.75
	var frontal: bool = (rel.x * float(facing) > 0.0 and not from_above) or (from_above and guard_up)
	if not frontal:
		return &"none"
	return &"break" if breaks else &"block"
