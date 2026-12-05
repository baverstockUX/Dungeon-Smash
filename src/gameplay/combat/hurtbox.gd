class_name Hurtbox
extends Area2D
## Receives hits. CONTRACT: owners connect [signal hurt]; the hurtbox does not
## apply damage itself. Collision layers come from [PhysicsLayers].

signal hurt(info: HitInfo)

## &"player" or &"enemy"; hits from the same team are ignored.
@export var team: StringName = &"enemy"
## While true, hits are ignored (i-frames).
var invulnerable: bool = false


## Called by a [Hitbox]. Returns true if the hit landed.
func receive(info: HitInfo) -> bool:
	if invulnerable or info.team == team:
		return false
	hurt.emit(info)
	return true
