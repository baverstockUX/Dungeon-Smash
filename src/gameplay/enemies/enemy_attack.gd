class_name EnemyAttack
extends RefCounted
## One authored attack of an enemy (an entry of [code]attacks[/code] in
## data/enemies.json), with damage already scaled to the spawn act (F1).

## Attack id, unique within its enemy.
var id: String = ""
## Executor kind: melee, charge, projectile, lob, die, ground_aoe, shockwave,
## ring, lanes, bands, segments, half_arena, zone_safe, flood, cone, hook,
## emerge, line_dash, blink, summon, wager.
var kind: StringName = &"melee"
## Damage at the spawn act (F1 applied).
var damage: int = 0
## Authored tell in seconds (the played tell is never below the tier floor).
var telegraph_s: float = 0.4
var active_s: float = 0.1
var recover_s: float = 0.5
## Seconds after the attack ends before this attack may be chosen again.
var cooldown_s: float = 1.0
## Horizontal distance band to the target in which the attack may start.
var range_min: float = 0.0
var range_max: float = 9999.0
## Largest vertical distance to the target at which the attack may start.
var range_dy: float = 9999.0
var weight: float = 1.0
## First and last boss phase (1 based) in which the attack is used.
var phase_min: int = 1
var phase_max: int = 99
## Saving throw: stat (&"" when the attack has no save), base D and outcome.
var save_stat: StringName = &""
var save_dc: int = 0
var on_save: StringName = &""
## Damage on a successful save at the spawn act (-1 means half, rounded down).
var save_success_damage: int = -1
## Kind specific parameters (raw dictionary from data; never mutate).
var params: Dictionary = {}


## Builds from a data entry; [param dmg_scale] is the F1 damage ratio.
static func from_entry(e: Dictionary, dmg_scale: float) -> EnemyAttack:
	var a := EnemyAttack.new()
	a.id = String(e.get("id", ""))
	a.kind = StringName(String(e.get("kind", "melee")))
	a.damage = roundi(float(e.get("damage", 0)) * dmg_scale)
	a.telegraph_s = float(e.get("telegraph_s", 0.4))
	a.active_s = float(e.get("active_s", 0.1))
	a.recover_s = float(e.get("recover_s", 0.5))
	a.cooldown_s = float(e.get("cooldown_s", 1.0))
	var r: Array = e.get("range", [0, 9999])
	if r.size() == 2:
		a.range_min = float(r[0])
		a.range_max = float(r[1])
	a.range_dy = float(e.get("range_dy", 9999))
	a.weight = float(e.get("weight", 1))
	a.phase_min = int(e.get("phase", 1))
	a.params = e.get("params", {})
	a.phase_max = int(a.params.get("phase_max", 99))
	var sv: Variant = e.get("save", null)
	if sv is Dictionary:
		a.save_stat = StringName(String(sv.get("stat", "")))
		a.save_dc = int(sv.get("dc", 12))
		a.on_save = StringName(String(sv.get("on_save", "half")))
		var sd: int = int(sv.get("success_damage", -1))
		a.save_success_damage = roundi(float(sd) * dmg_scale) if sd >= 0 else -1
	return a


## True when the attack carries a saving throw.
func is_save() -> bool:
	return save_stat != &""


## True when the target offset ([param dx], [param dy]) is inside the start band.
func in_range(dx: float, dy: float) -> bool:
	var ax: float = absf(dx)
	return ax >= range_min and ax <= range_max and absf(dy) <= range_dy


## True when the attack is used in boss [param phase].
func in_phase(phase: int) -> bool:
	return phase >= phase_min and phase <= phase_max


## A kind parameter as float.
func pf(key: String, fallback: float = 0.0) -> float:
	return float(params.get(key, fallback))


## A kind parameter as int.
func pi(key: String, fallback: int = 0) -> int:
	return int(params.get(key, fallback))


## A kind parameter as Vector2 (from a two-number list).
func pv(key: String, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	var v: Variant = params.get(key, null)
	if v is Array and (v as Array).size() == 2:
		return Vector2(float(v[0]), float(v[1]))
	return fallback
