class_name AmbienceField
extends RefCounted
## Several places that make the same sound (the tavern's two hearths and
## Brenna's forge), heard through one player so they never sum into a roar:
## the source that is loudest for the listener wins, and the player takes
## its level and its place.
##
## Each source has a horizontal position and a weight in dB (a small forge
## sounds quieter than a full hearth at the same distance). Its level for a
## listener at x is [code]curve.gain_db(|x - source_x|) + weight_db[/code]
## with [MusicProximity]'s curve: full beside it, an inverse-distance fall,
## a quiet floor across the room. With equal weights the loudest source is
## the nearest one.
##
## Usage:
## [codeblock]
## var field := AmbienceField.new(MusicProximity.new({"near_px": 28, "floor_db": -18}))
## field.add(370.0)            # hearth
## field.add(486.0, -4.0)      # forge, a little quieter
## var i: int = field.pick(player.global_position.x)
## var db: float = field.gain_db(player.global_position.x)
## [/codeblock]

## Level reported when there are no sources.
const SILENT_DB: float = -80.0

## The distance curve every source shares.
var curve: MusicProximity

var _x := PackedFloat32Array()
var _w := PackedFloat32Array()


## [param p_curve] is the shared distance curve (a default one when null).
func _init(p_curve: MusicProximity = null) -> void:
	curve = p_curve if p_curve != null else MusicProximity.new()


## Adds a source at horizontal position [param x] with [param weight_db]
## and returns its index.
func add(x: float, weight_db: float = 0.0) -> int:
	_x.append(x)
	_w.append(weight_db)
	return _x.size() - 1


## Moves source [param i] to [param x] (sources that move).
func set_x(i: int, x: float) -> void:
	if i >= 0 and i < _x.size():
		_x[i] = x


## Number of sources.
func size() -> int:
	return _x.size()


## Horizontal position of source [param i].
func source_x(i: int) -> float:
	return _x[i] if i >= 0 and i < _x.size() else 0.0


## Level of source [param i] alone for a listener at [param listener_x], in dB.
func source_db(i: int, listener_x: float) -> float:
	if i < 0 or i >= _x.size():
		return SILENT_DB
	return curve.gain_db(listener_x - _x[i]) + _w[i]


## Index of the loudest source for a listener at [param listener_x] (the
## nearest when weights are equal; the earlier source on a tie), or -1 when
## there are none.
func pick(listener_x: float) -> int:
	var best: int = -1
	var best_db: float = -INF
	for i: int in _x.size():
		var db: float = source_db(i, listener_x)
		if db > best_db:
			best_db = db
			best = i
	return best


## The level the listener at [param listener_x] hears: the loudest
## source's, in dB ([constant SILENT_DB] with no sources).
func gain_db(listener_x: float) -> float:
	return source_db(pick(listener_x), listener_x)
