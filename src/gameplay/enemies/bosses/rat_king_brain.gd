class_name RatKingBrain
extends BossBrain
## The Rat King (ai rat_king, replaces the Warden under The Rat Court's
## Wager). P1 on his throne summons a Rat Swarm every 15 s; P2 he dismounts and
## moves at p2_speed (220 px/s) with unchanged tells. Plague Cough is his save
## special (Might, half, plus poison on a failure).

## True once dismounted (P2); the view drops the throne.
var dismounted: bool = false


func _on_phase(new_phase: int) -> void:
	super._on_phase(new_phase)
	if new_phase >= 2:
		dismounted = true
		base_speed = def.pf("p2_speed", def.speed)
