class_name CombatClock
extends RefCounted
## Hit-stop as a scaled delta (combat.md R12, architecture 8.3). Each combat
## entity owns one clock and listens to [code]Bus.hit_stop_requested[/code]
## through [method bind]; every clock gets the same requests, so the world
## freezes together while UI, tweens and audio run on. Engine.time_scale is
## never touched (control manifest rule 21).
##
## Usage:
## [codeblock]
## var clock := CombatClock.new(db.balance_float("combat", "stop_cap", 0.3))
## clock.bind(Bus)
## func _physics_process(delta):
##     var dt: float = clock.advance(delta)   # 0.0 while frozen
## [/codeblock]

## Emitted when a freeze starts and when it ends.
signal stop_started(duration_s: float)
signal stop_ended

## Longest single hit-stop (combat.md stop_cap).
var cap_s: float = 0.30
var _remaining: float = 0.0
## Scaled delta returned by the last [method advance].
var last_dt: float = 0.0


func _init(stop_cap_s: float = 0.30) -> void:
	cap_s = stop_cap_s


## Connects to [param bus]'s [code]hit_stop_requested(duration_s)[/code] signal.
func bind(bus: Object) -> void:
	if bus != null and bus.has_signal(&"hit_stop_requested"):
		var c: Callable = request
		if not bus.is_connected(&"hit_stop_requested", c):
			bus.connect(&"hit_stop_requested", c)


## Disconnects from [param bus].
func unbind(bus: Object) -> void:
	if bus != null and bus.is_connected(&"hit_stop_requested", request):
		bus.disconnect(&"hit_stop_requested", request)


## R12: a new hit-stop replaces the remaining time only if longer, never
## summed, and is capped at [member cap_s].
func request(duration_s: float) -> void:
	var d: float = clampf(duration_s, 0.0, cap_s)
	if d <= _remaining:
		return
	var was_running: bool = _remaining > 0.0
	_remaining = d
	if not was_running:
		stop_started.emit(d)


## Advances real time [param real_dt]; returns the delta combat code should
## use this tick (0.0 while frozen; the tick that ends a freeze returns the
## part of the tick left over, so no time is lost or gained).
func advance(real_dt: float) -> float:
	if _remaining <= 0.0:
		last_dt = real_dt
		return last_dt
	_remaining -= real_dt
	if _remaining > 0.0:
		last_dt = 0.0
		return 0.0
	last_dt = -_remaining
	_remaining = 0.0
	stop_ended.emit()
	return last_dt


## True while frozen.
func is_stopped() -> bool:
	return _remaining > 0.0


## Seconds of freeze left.
func remaining() -> float:
	return _remaining


## Ends any freeze at once (room exit, death screen).
func clear() -> void:
	if _remaining > 0.0:
		_remaining = 0.0
		stop_ended.emit()
