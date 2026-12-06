class_name MusicProximity
extends RefCounted
## Volume by distance for sound played from a place in the world (Tobin's
## lute in the tavern, and the fires through [AmbienceField]): loud and
## present beside the source, quieter across the room, never silent.
##
## Gain (linear amplitude) for a listener [code]d[/code] pixels away:
## [codeblock]
## g(d) = floor + (1 - floor) * (near / max(d, near)) ^ rolloff
## [/codeblock]
## Full level inside [code]near[/code]; an inverse-distance fall beyond it
## (rolloff 1 loses about 6 dB per doubling of distance) that settles on
## [code]floor[/code] far away. The result is in decibels via
## [method gain_db]. [method follow] eases a live level towards its target so
## a jump in distance never zips.
##
## Usage:
## [codeblock]
## var curve := MusicProximity.new({"near_px": 56, "rolloff": 1.0, "floor_db": -18})
## var db: float = curve.gain_db(absf(listener_x - source_x))
## [/codeblock]

## Distance in pixels inside which the music plays at full level.
var near_px: float = 56.0
## Exponent of the inverse-distance fall (1 = inverse distance).
var rolloff: float = 1.0
## Level the music settles towards far away, in dB (never silent).
var floor_db: float = -18.0
## Seconds for [method follow] to cover about 63% of a change.
var smoothing_s: float = 0.25


## Reads near_px, rolloff, floor_db and smoothing_s from [param cfg]
## (balance.audio.lute); missing keys keep the defaults.
func _init(cfg: Dictionary = {}) -> void:
	near_px = maxf(1.0, _f(cfg, "near_px", near_px))
	rolloff = maxf(0.0, _f(cfg, "rolloff", rolloff))
	floor_db = minf(0.0, _f(cfg, "floor_db", floor_db))
	smoothing_s = maxf(0.0, _f(cfg, "smoothing_s", smoothing_s))


## Linear gain (0 to 1) at [param distance] pixels.
func gain_linear(distance: float) -> float:
	var floor_lin: float = db_to_linear(floor_db)
	var ratio: float = near_px / maxf(absf(distance), near_px)
	return floor_lin + (1.0 - floor_lin) * pow(ratio, rolloff)


## Gain in dB (0 at the source, falling towards [member floor_db]).
func gain_db(distance: float) -> float:
	return linear_to_db(gain_linear(distance))


## Moves [param current_db] towards [param target_db] over [param delta]
## seconds with an exponential ease of time constant [member smoothing_s].
func follow(current_db: float, target_db: float, delta: float) -> float:
	if smoothing_s <= 0.0:
		return target_db
	var k: float = 1.0 - exp(-maxf(delta, 0.0) / smoothing_s)
	return lerpf(current_db, target_db, k)


static func _f(cfg: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = cfg.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback
