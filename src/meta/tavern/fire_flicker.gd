class_name FireFlicker
extends RefCounted
## Firelight intensity as smoothed value noise: the level a flame and its
## light share, so the PointLight2D breathes with the flame tongues instead
## of jittering at random.
##
## Three octaves of 1D value noise (deterministic from [member seed]) give a
## target level around 1.0; an exponential smoother with time constant
## [member smoothing_s] follows it, so the level never jumps between frames
## and is the same at 30 and 60 fps. [method kick] adds a short surge (a
## crackle pop, a bellows puff) that decays over [member kick_decay_s].
## [codeblock]
## var f := FireFlicker.new(7, 2.5, 0.09, 0.2)
## func _process(delta: float) -> void:
##     light.energy = base_energy * f.step(delta)
## [/codeblock]

## Noise seed; equal seeds give equal series.
var seed: int = 1
## Noise samples per second (how fast the flame changes its mind).
var rate_hz: float = 2.5
## Time constant of the smoother in seconds (larger is calmer).
var smoothing_s: float = 0.09
## Half the swing around 1.0 before kicks: the level stays in
## [1 - depth, 1 + depth] while nothing kicks it.
var depth: float = 0.2
## Seconds for a kick to fall to about a third.
var kick_decay_s: float = 0.25

var _t: float = 0.0
var _level: float = 1.0
var _kick: float = 0.0


func _init(p_seed: int = 1, p_rate_hz: float = 2.5, p_smoothing_s: float = 0.09, p_depth: float = 0.2) -> void:
	seed = p_seed
	rate_hz = p_rate_hz
	smoothing_s = p_smoothing_s
	depth = p_depth
	_level = target(0.0)


## Advances the clock by [param delta] seconds and returns the smoothed level.
func step(delta: float) -> float:
	if delta <= 0.0:
		return _level
	_t += delta
	_kick *= exp(-delta / maxf(kick_decay_s, 0.001))
	var k: float = 1.0 - exp(-delta / maxf(smoothing_s, 0.001))
	_level = lerpf(_level, target(_t) + _kick, k)
	return _level


## The current smoothed level (about 1.0; brighter above).
func level() -> float:
	return _level


## Seconds advanced so far.
func time() -> float:
	return _t


## A surge of [param amount] on top of the noise (decays on its own).
func kick(amount: float) -> void:
	_kick += amount


## The unsmoothed target level at time [param t] seconds.
func target(t: float) -> float:
	var x: float = t * rate_hz
	var n: float = 0.6 * value_noise(x, seed) + 0.3 * value_noise(x * 2.13 + 17.0, seed + 1) + 0.1 * value_noise(x * 4.37 + 41.0, seed + 2)
	return 1.0 + depth * (2.0 * n - 1.0)


## Smooth 1D value noise in [0, 1] at [param x] (smoothstep between
## integer lattice values from [method hash01]).
static func value_noise(x: float, p_seed: int) -> float:
	var i: int = floori(x)
	var f: float = x - float(i)
	var u: float = f * f * (3.0 - 2.0 * f)
	return lerpf(hash01(i, p_seed), hash01(i + 1, p_seed), u)


## A deterministic hash of an integer lattice point to [0, 1).
static func hash01(i: int, p_seed: int) -> float:
	var h: int = (i * 374761393 + p_seed * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0
