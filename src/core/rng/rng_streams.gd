class_name RngStreams
extends RefCounted
## Named, seeded random streams for one run (ADR-0004, d20 R12 and F6).
##
## Each stream is an independent [RandomNumberGenerator] seeded with
## [code]StableHash.fnv1a64(str(run_seed) + ":" + name)[/code], so extra draws in
## one stream (a longer fight) never shift another (the map or loot). State is
## saved as decimal strings because JSON doubles lose precision above 2^53.
##
## The [code]cosmetic[/code] stream is for looks only (particles, shake jitter).
## It is seeded from the clock, never saved, and must never decide an outcome.
##
## Systems receive this object (or one stream) by injection; they never read
## the [code]Rng[/code] autoload themselves.
##
## Usage:
## [codeblock]
## var rng := RngStreams.new()
## rng.begin_run(4815162342)
## var natural: int = rng.range_int(&"attack", 1, 20)
## var saved: Dictionary = rng.get_state()
## var copy := RngStreams.new()
## copy.set_state(saved)  # copy continues exactly where rng left off
## [/codeblock]

## The nine seeded stream names from d20 R12.
const STREAM_NAMES: Array[StringName] = [
	&"map", &"rooms", &"loot", &"perks", &"attack", &"checks", &"fortune", &"events", &"ai",
]
## Unsaved, clock-seeded stream for visual randomness only.
const COSMETIC: StringName = &"cosmetic"

var _run_seed: int = 0
var _running: bool = false
var _streams: Dictionary[StringName, RandomNumberGenerator] = {}
var _cosmetic: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_cosmetic.seed = Time.get_ticks_usec() ^ int(Time.get_unix_time_from_system())


## Creates every stream from [param run_seed]. Discards any previous state.
## [codeblock]
## rng.begin_run(12345)
## [/codeblock]
func begin_run(run_seed: int) -> void:
	_run_seed = run_seed
	_streams.clear()
	for stream_name: StringName in STREAM_NAMES:
		var gen := RandomNumberGenerator.new()
		gen.seed = stream_seed(run_seed, stream_name)
		_streams[stream_name] = gen
	_running = true


## Returns the seed a stream gets for [param run_seed] (d20 F6).
## [codeblock]
## var s: int = RngStreams.stream_seed(4815162342, &"attack")
## [/codeblock]
static func stream_seed(run_seed: int, stream_name: StringName) -> int:
	return StableHash.fnv1a64(str(run_seed) + ":" + String(stream_name))


## True after [method begin_run] or [method set_state].
func is_running() -> bool:
	return _running


## The run seed the streams were built from.
func run_seed() -> int:
	return _run_seed


## True when [param stream_name] is one of [constant STREAM_NAMES] or cosmetic.
func has_stream(stream_name: StringName) -> bool:
	return stream_name == COSMETIC or _streams.has(stream_name)


## Returns the generator for [param stream_name]. An unknown name, or any name
## before [method begin_run], is an error and returns null.
## [codeblock]
## var gen: RandomNumberGenerator = rng.stream(&"loot")
## [/codeblock]
func stream(stream_name: StringName) -> RandomNumberGenerator:
	if stream_name == COSMETIC:
		return _cosmetic
	if not _streams.has(stream_name):
		push_error("RngStreams: unknown or unstarted stream '%s'" % stream_name)
		return null
	return _streams[stream_name]


## The cosmetic generator (never saved; looks only).
func cosmetic() -> RandomNumberGenerator:
	return _cosmetic


## Uniform integer in [param lo] to [param hi] inclusive from [param stream_name].
## Returns [param lo] if the stream is unknown.
## [codeblock]
## var natural: int = rng.range_int(&"checks", 1, 20)
## [/codeblock]
func range_int(stream_name: StringName, lo: int, hi: int) -> int:
	var gen: RandomNumberGenerator = stream(stream_name)
	if gen == null:
		return lo
	return gen.randi_range(lo, hi)


## Uniform float in [param lo] to [param hi] from [param stream_name].
## [codeblock]
## var jitter: float = rng.range_float(&"cosmetic", -1.0, 1.0)
## [/codeblock]
func range_float(stream_name: StringName, lo: float, hi: float) -> float:
	var gen: RandomNumberGenerator = stream(stream_name)
	if gen == null:
		return lo
	return gen.randf_range(lo, hi)


## Weighted pick (game-data formula: P(i) = w_i / sum(w)). Returns the chosen
## index, or -1 when the weights are empty or sum to 0 or less. Negative
## weights count as 0. Always draws exactly one number when it returns >= 0.
## [codeblock]
## var i: int = rng.pick_weighted(&"perks", [10.0, 10.0, 5.0])
## [/codeblock]
func pick_weighted(stream_name: StringName, weights: Array) -> int:
	var total: float = 0.0
	for w: Variant in weights:
		total += maxf(float(w), 0.0)
	if total <= 0.0:
		return -1
	var gen: RandomNumberGenerator = stream(stream_name)
	if gen == null:
		return -1
	var roll: float = gen.randf_range(0.0, total)
	var acc: float = 0.0
	var last_positive: int = -1
	for i: int in weights.size():
		var w: float = maxf(float(weights[i]), 0.0)
		if w <= 0.0:
			continue
		last_positive = i
		acc += w
		if roll < acc:
			return i
	return last_positive


## Snapshot for saving: every value is a decimal string.
## Shape: [code]{"run_seed": "123", "streams": {"map": {"seed": "..", "state": ".."}}}[/code].
## The cosmetic stream is not included.
func get_state() -> Dictionary:
	var streams: Dictionary = {}
	for stream_name: StringName in _streams:
		var gen: RandomNumberGenerator = _streams[stream_name]
		streams[String(stream_name)] = {"seed": str(gen.seed), "state": str(gen.state)}
	return {"run_seed": str(_run_seed), "streams": streams}


## Restores a [method get_state] snapshot. Sets each stream's seed first, then
## its state. Streams missing from the snapshot are rebuilt from the run seed.
## Returns false (and leaves the object unchanged) when the snapshot is malformed.
## [codeblock]
## rng.set_state(run_data.rng)
## [/codeblock]
func set_state(snapshot: Dictionary) -> bool:
	if not snapshot.has("run_seed") or not (snapshot.get("streams") is Dictionary):
		push_error("RngStreams.set_state: snapshot needs run_seed and streams")
		return false
	var seed_text: String = str(snapshot["run_seed"])
	if not seed_text.is_valid_int():
		push_error("RngStreams.set_state: run_seed is not an integer string")
		return false
	var saved: Dictionary = snapshot["streams"]
	begin_run(seed_text.to_int())
	for stream_name: StringName in STREAM_NAMES:
		var key: String = String(stream_name)
		if not (saved.get(key) is Dictionary):
			continue
		var entry: Dictionary = saved[key]
		var gen: RandomNumberGenerator = _streams[stream_name]
		gen.seed = str(entry.get("seed", "0")).to_int()
		gen.state = str(entry.get("state", "0")).to_int()
	return true


## Forgets every stream (between runs).
func clear() -> void:
	_streams.clear()
	_run_seed = 0
	_running = false
