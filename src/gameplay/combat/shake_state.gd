class_name ShakeState
extends RefCounted
## Camera shake amplitude rule (combat.md R12): amplitude in screen px is
## added per hit, capped, and halves every half-life. A room camera feeds it
## from [code]Bus.camera_shake_requested[/code] and reads [method step] each frame.
##
## Usage:
## [codeblock]
## var shake := ShakeState.new(8.0, 0.06)
## Bus.camera_shake_requested.connect(func(a: float, _d: float) -> void: shake.add(a))
## camera.offset = shake.offset(delta, rng)
## [/codeblock]

var cap: float = 8.0
var half_life: float = 0.06
var amplitude: float = 0.0


func _init(p_cap: float = 8.0, p_half_life: float = 0.06) -> void:
	cap = p_cap
	half_life = p_half_life


## Adds [param amount] px, capped.
func add(amount: float) -> void:
	amplitude = minf(cap, amplitude + maxf(amount, 0.0))


## Decays by [param dt] and returns the amplitude left.
func step(dt: float) -> float:
	if amplitude <= 0.0:
		return 0.0
	amplitude *= pow(0.5, dt / maxf(half_life, 0.001))
	if amplitude < 0.25:
		amplitude = 0.0
	return amplitude


## Decays and returns a whole-pixel offset drawn from [param rng] (cosmetic stream).
func offset(dt: float, rng: RandomNumberGenerator) -> Vector2:
	var a: float = step(dt)
	if a <= 0.0 or rng == null:
		return Vector2.ZERO
	return Vector2(roundf(rng.randf_range(-a, a)), roundf(rng.randf_range(-a, a)))
