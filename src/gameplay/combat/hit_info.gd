class_name HitInfo
extends RefCounted
## One hit, passed from a [Hitbox] to a [Hurtbox] (combat.md). CONTRACT: other
## modules read these fields; add fields, never rename or remove them.

var damage: int = 0
var source: Node2D = null
## Knockback velocity in px/s applied to the target (already directional).
var knockback: Vector2 = Vector2.ZERO
var is_crit: bool = false
var is_fumble: bool = false
## Whether this hit may stagger (combat.md R8; poise decides for elites).
var can_stagger: bool = true
## Poise damage dealt (enemies.md elites).
var poise_damage: float = 0.0
## &"physical", &"fire", &"frost", &"arcane", &"poison".
var element: StringName = &"physical"
## Free-form tags for relic hooks, e.g. &"heavy", &"spell", &"projectile".
var tags: Array[StringName] = []
## Team of the attacker: &"player" or &"enemy".
var team: StringName = &"player"
