class_name SpawnMeter
extends RefCounted
## Turns a spawn rate into whole spawns per frame without losing the
## fractions, so a VFX emits the same number of motes per second at any
## frame rate (a 12 per second ember rate gives 12 embers a second at 30,
## 60 or 144 fps). A cap on live motes keeps the cost bounded.
## [codeblock]
## var m := SpawnMeter.new(12.0)
## for i: int in m.step(delta, live_count, 40):
##     _spawn_ember()
## [/codeblock]

## Spawns per second.
var rate: float = 0.0

var _acc: float = 0.0


func _init(p_rate: float = 0.0) -> void:
	rate = p_rate


## Whole spawns due after [param delta] seconds. With [param live] motes
## alive and a [param cap] (0 means none), never returns more than the room
## left under the cap; spawns over the cap are dropped, not saved up.
func step(delta: float, live: int = 0, cap: int = 0) -> int:
	if rate <= 0.0 or delta <= 0.0:
		return 0
	_acc += rate * delta
	var n: int = floori(_acc)
	_acc -= float(n)
	if cap > 0:
		n = clampi(n, 0, maxi(cap - live, 0))
	return n


## Clears the fraction carried over (after a pause or a rate change).
func reset() -> void:
	_acc = 0.0
