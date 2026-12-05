class_name AttackMove
extends RefCounted
## One move row of a weapon (combat.md R6), converted once from
## [code]data/weapons.json[/code] so nothing is parsed per tick.

var id: StringName = &""
var startup: float = 0.0
var active: float = 0.0
var recovery: float = 0.0
var damage: int = 0
## Knockback in px/s: x away from the player, y up negative.
var knock: Vector2 = Vector2.ZERO
## Hitbox size w x h px.
var size: Vector2 = Vector2.ZERO
## Hitbox centre from the feet: x forward, y up negative.
var offset: Vector2 = Vector2.ZERO
var hit_stop: float = 0.0
var shake: float = 0.0
## Horizontal velocity set on the first active frame; 0 keeps the current velocity.
var lunge: float = 0.0
var is_heavy: bool = false
var is_pogo: bool = false
## Last hit of the light combo, or the heavy (amber swing arc).
var is_finisher: bool = false
## Hitbox mirrored behind the player as well (Staff Sweep).
var both_sides: bool = false
## Light combo index from 0, or -1 for heavy and pogo.
var combo_index: int = -1
## Sprite animation for this move (attack_1, attack_2, attack_3, heavy).
var anim: StringName = &"attack_1"


## Total time of the move.
func total() -> float:
	return startup + active + recovery


## Builds a move from one weapons.json attack entry.
static func from_dict(move_id: StringName, d: Dictionary) -> AttackMove:
	var m := AttackMove.new()
	m.id = move_id
	m.startup = float(d.get("startup_s", 0.0))
	m.active = float(d.get("active_s", 0.0))
	m.recovery = float(d.get("recovery_s", 0.0))
	m.damage = int(d.get("damage", 0))
	m.knock = _vec(d.get("knock", [0, 0]))
	m.size = _vec(d.get("size", [0, 0]))
	m.offset = _vec(d.get("offset", [0, 0]))
	m.hit_stop = float(d.get("hit_stop_s", 0.0))
	m.shake = float(d.get("shake", 0.0))
	m.lunge = float(d.get("lunge", 0.0))
	return m


static func _vec(a: Variant) -> Vector2:
	if a is Array and (a as Array).size() >= 2:
		return Vector2(float(a[0]), float(a[1]))
	return Vector2.ZERO
