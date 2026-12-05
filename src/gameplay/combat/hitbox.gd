class_name Hitbox
extends Area2D
## Deals a [HitInfo] to each [Hurtbox] it overlaps while active, once per
## activation. CONTRACT: [method activate] and [signal landed] are stable.

signal landed(target: Hurtbox, info: HitInfo)

var info: HitInfo = null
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


func _physics_process(delta: float) -> void:
	if not monitoring:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		deactivate()


func _on_area_entered(area: Area2D) -> void:
	if not monitoring or info == null:
		return
	var hb: Hurtbox = area as Hurtbox
	if hb == null or _already.has(hb):
		return
	_already.append(hb)
	if hb.receive(info):
		landed.emit(hb, info)
