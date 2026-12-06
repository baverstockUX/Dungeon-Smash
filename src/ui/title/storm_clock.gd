class_name StormClock
extends RefCounted
## When the distant lightning over the title strikes, and how bright the sky
## is at each moment of a strike: a rare, subtle double flicker in whole
## palette steps (0 none, 1 a half step dithered, 2 one full step). Only
## one short full step per strike and at most two flashes in a second, well
## inside the WCAG 2.3.1 limit of three. With
## flashes disabled (Reduce flashing, or the system's reduced-motion
## preference) it never strikes.
## [codeblock]
## var storm := StormClock.new(Vector2(22, 55), allow_flashes, rng)
## func _process(delta: float) -> void:
##     var lift: int = storm.step(delta)
##     if storm.struck:
##         thunder_soon()
## [/codeblock]

## The flicker: [seconds after the strike, sky lift level] pairs, each held
## until the next; it ends at the last pair's time.
const PATTERN: Array[Vector2] = [
	Vector2(0.00, 1), Vector2(0.04, 2), Vector2(0.08, 1), Vector2(0.12, 0),
	Vector2(0.20, 1), Vector2(0.30, 0),
]

## Seconds between strikes [min, max].
var interval_s: Vector2 = Vector2(22.0, 55.0)
## False never strikes.
var enabled: bool = true
## True on the step a strike began.
var struck: bool = false

var _rng: RandomNumberGenerator
var _wait: float = 0.0
var _since: float = -1.0


func _init(p_interval_s: Vector2 = Vector2(22.0, 55.0), p_enabled: bool = true, rng: RandomNumberGenerator = null) -> void:
	interval_s = p_interval_s
	enabled = p_enabled and p_interval_s.y > 0.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	# The first strike comes no sooner than half the minimum, so the title
	# never opens on a flash.
	_wait = _rng.randf_range(interval_s.x * 0.5, interval_s.y * 0.6) if enabled else INF


## Advances [param delta] seconds and returns the sky lift level now.
func step(delta: float) -> int:
	struck = false
	if not enabled:
		return 0
	if _since >= 0.0:
		_since += delta
		if _since > duration():
			_since = -1.0
	else:
		_wait -= delta
		if _wait <= 0.0:
			strike()
	return flash_level(_since)


## Starts a strike now (tests and the screenshot demo); ignored when disabled.
func strike() -> void:
	if not enabled:
		return
	_since = 0.0
	struck = true
	_wait = _rng.randf_range(interval_s.x, interval_s.y)


## Seconds until the next strike (INF when disabled).
func time_to_next() -> float:
	return _wait


## Length of one strike's flicker in seconds.
static func duration() -> float:
	return PATTERN[PATTERN.size() - 1].x


## The sky lift level [param since] seconds after a strike (negative: none).
static func flash_level(since: float) -> int:
	if since < 0.0 or since > duration():
		return 0
	var level: int = 0
	for p: Vector2 in PATTERN:
		if since >= p.x:
			level = int(p.y)
	return level
