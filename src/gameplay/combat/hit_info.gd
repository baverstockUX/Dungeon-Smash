class_name HitInfo
extends RefCounted
## One hit, passed from a [Hitbox] to a [Hurtbox] (combat.md). CONTRACT: other
## modules read these fields; add fields, never rename or remove them.
##
## Player hits: [member damage] is combat.md F1 with the target's damage-taken
## multiplier T at 1.0. A target with its own T calls [method damage_for].
## [member knockback] is the move knockback times the roll factor (F5 K_move x k_R);
## the target multiplies by its own knock multiplier k_E and may use
## [method stagger_time_for] for F5.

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

## Unrounded F1 damage before the target's T, so T applies before rounding.
## 0 means "use [member damage]" (enemy hits).
var raw_damage: float = 0.0
## The swing's single d20 (d20-resolution.md R4); null for enemy hits.
var roll: RollResult = null
## Move id, e.g. &"light_3", &"heavy", &"firebolt".
var move_id: StringName = &""
## Increments per swing or cast; one roll and one hit list per swing.
var swing_id: int = 0
## Hit-stop this hit asks for (combat.md R12, before accessibility scaling).
var hit_stop_s: float = 0.0
## Screen shake in screen px this hit asks for.
var shake: float = 0.0
## Frost Nova: seconds frozen (enemies) or slowed (bosses, [member slow_pct]).
var freeze_s: float = 0.0
## Fraction of speed removed while slowed (bosses under Frost Nova).
var slow_pct: float = 0.0
## Stagger time constants (F5), copied from balance.combat by the attacker.
var stagger_base: float = 0.22
var stagger_per_knock: float = 2800.0
## Enemy hazards with a saving throw (d20-resolution.md R6): stat name, final
## DC and &"half" or &"negate". Empty [member save_stat] means no save.
var save_stat: StringName = &""
var save_dc: int = 0
var on_save: StringName = &"half"
## Enemy id of the attacker (enemy hits) for relic hooks and death stats.
var attacker_id: String = ""


## F1 damage against a target with damage-taken multiplier [param taken_mult]
## (enemies.md T), rounded half away from zero and clamped 1 to 999.
func damage_for(taken_mult: float = 1.0) -> int:
	if raw_damage <= 0.0:
		return maxi(damage, 0)
	return clampi(roundi(raw_damage * taken_mult), 1, 999)


## F5 knockback after the target's knock multiplier [param knock_mult].
func knockback_for(knock_mult: float = 1.0) -> Vector2:
	return knockback * knock_mult


## F5 stagger time for a target with knock multiplier [param knock_mult].
func stagger_time_for(knock_mult: float = 1.0) -> float:
	return stagger_base + knockback_for(knock_mult).length() / maxf(stagger_per_knock, 1.0)


## True when the hit carries [param tag].
func has_tag(tag: StringName) -> bool:
	return tags.has(tag)
