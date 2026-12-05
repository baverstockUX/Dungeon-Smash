class_name Hitbox
extends Area2D
## Deals a [HitInfo] to each [Hurtbox] it overlaps while active, once per
## activation. CONTRACT: [method activate] and [signal landed] are stable.
##
## Additions (combat owner): [member clock] freezes the active timer during
## hit-stop; [member cuts_projectiles] destroys enemy projectiles (combat.md
## R11). A cuttable projectile is any Area2D in group [code]&"cuttable"[/code]
## with a [code]cut(by: Node2D)[/code] method on the [code]enemy_hitbox[/code]
## layer; the hitbox masks that layer while cutting is on.

signal landed(target: Hurtbox, info: HitInfo)
## A cuttable enemy projectile was destroyed by this hitbox.
signal projectile_cut(projectile: Area2D)

## Group an enemy projectile joins to be cut by player swings.
const CUTTABLE_GROUP: StringName = &"cuttable"

var info: HitInfo = null
## Optional hit-stop clock; while it is stopped the active timer does not run.
var clock: CombatClock = null
## When true, enemy projectiles in [constant CUTTABLE_GROUP] are cut.
var cuts_projectiles: bool = false
var _time_left: float = 0.0
var _already: Array[Hurtbox] = []


func _ready() -> void:
	monitoring = false
	area_entered.connect(_on_area_entered)


## Starts a strike carrying [param hit] for [param duration_s] seconds.
func activate(hit: HitInfo, duration_s: float) -> void:
	info = hit
	_time_left = duration_s
	_already.clear()
	monitoring = true
	for a: Area2D in get_overlapping_areas():
		_on_area_entered(a)


func deactivate() -> void:
	monitoring = false
	_time_left = 0.0


func is_active() -> bool:
	return monitoring


## Re-checks every overlapping area (after a shape moved within one swing).
func rescan() -> void:
	if not monitoring:
		return
	for a: Area2D in get_overlapping_areas():
		_on_area_entered(a)


func _physics_process(delta: float) -> void:
	if not monitoring:
		return
	if clock != null and clock.is_stopped():
		return
	_time_left -= delta
	if _time_left <= 0.0:
		deactivate()


func _on_area_entered(area: Area2D) -> void:
	if not monitoring or info == null:
		return
	if cuts_projectiles and area.is_in_group(CUTTABLE_GROUP) and area.has_method(&"cut"):
		area.call(&"cut", self)
		projectile_cut.emit(area)
		return
	var hb: Hurtbox = area as Hurtbox
	if hb == null or _already.has(hb):
		return
	_already.append(hb)
	if hb.receive(info):
		landed.emit(hb, info)
