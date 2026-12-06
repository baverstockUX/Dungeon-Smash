class_name AmbienceBed
extends RefCounted
## One looping ambience bed that lives across scenes (the rain), as pure
## state: [code]AudioDirector[/code] owns the player and feeds this the
## scene changes; this says how loud and how muffled the bed is each frame.
##
## Rules:
## [br]- [method request] asks for a level in dB and a muffle (0 open air,
##   1 heard through walls and glass). The level moves linearly in amplitude
##   and the muffle linearly, both over the same fade time, so the title's
##   rain walks indoors with the player rather than cutting.
## [br]- A bed that is silent takes the new muffle at once (nothing is
##   audible to sweep), then fades in.
## [br]- [member scale] is a second, slower multiplier (the tavern's rain
##   easing with the Hands won) that eases towards [member scale_target] with
##   time constant [member scale_smoothing_s], so it never steps. The first
##   [method set_scale] after a request that started from silence takes
##   effect at once (the bed is still near silent, and the scene's own
##   weather should not swell in).
## [br]- [method cutoff_hz] maps the muffle to a low-pass cutoff on a log
##   scale between the open and the muffled frequency.
##
## Usage:
## [codeblock]
## var bed := AmbienceBed.new()
## bed.request(-15.0, 0.0, 2.0)          # the title: modest, open air
## func _process(delta: float) -> void:
##     bed.step(delta)
##     player.volume_db = bed.volume_db(duck_db)
##     lowpass.cutoff_hz = bed.cutoff_hz(20000.0, 750.0)
## [/codeblock]

## Levels at or below this are silence.
const SILENT_DB: float = -80.0
## A fade this close to its target has arrived.
const EPSILON: float = 0.000001

## Current amplitude from the fade (linear, 0 silent to 1 full scale).
var gain: float = 0.0
## Current muffle (0 open air, 1 fully muffled).
var muffle: float = 0.0
## Current intensity multiplier (linear amplitude, 0 to 1).
var scale: float = 1.0
## Where [member scale] is heading.
var scale_target: float = 1.0
## Time constant of the [member scale] ease in seconds (0 jumps).
var scale_smoothing_s: float = 1.0

var _gain_target: float = 0.0
var _gain_rate: float = 0.0
var _muffle_target: float = 0.0
var _muffle_rate: float = 0.0
var _fresh: bool = false


## Asks for [param level_db] (at or below [constant SILENT_DB] is silence)
## with [param p_muffle] (0 to 1), reached over [param fade_s] seconds
## (0 or less jumps).
func request(level_db: float, p_muffle: float, fade_s: float) -> void:
	_gain_target = 0.0 if level_db <= SILENT_DB else db_to_linear(level_db)
	_muffle_target = clampf(p_muffle, 0.0, 1.0)
	_fresh = gain <= 0.0 and _gain_target > 0.0
	if gain <= 0.0:
		# Nothing audible to sweep: start from the new muffle.
		muffle = _muffle_target
	if fade_s <= 0.0:
		gain = _gain_target
		muffle = _muffle_target
		_gain_rate = 0.0
		_muffle_rate = 0.0
		return
	_gain_rate = absf(_gain_target - gain) / fade_s
	_muffle_rate = absf(_muffle_target - muffle) / fade_s


## Sets the intensity multiplier's target to [param target] (0 to 1): at
## once when the bed is starting from silence, else eased.
func set_scale(target: float) -> void:
	scale_target = clampf(target, 0.0, 1.0)
	if _fresh or not is_active():
		scale = scale_target
	_fresh = false


## Back to full intensity: at once while the bed is silent, else eased.
func reset_scale() -> void:
	scale_target = 1.0
	if not is_active():
		scale = 1.0


## Fades to silence over [param fade_s] seconds (the muffle stays).
func silence(fade_s: float) -> void:
	request(SILENT_DB, muffle, fade_s)


## Advances the fades by [param delta] seconds.
func step(delta: float) -> void:
	if delta <= 0.0:
		return
	gain = move_toward(gain, _gain_target, _gain_rate * delta)
	muffle = move_toward(muffle, _muffle_target, _muffle_rate * delta)
	# Float crumbs must not keep a finished fade alive.
	if absf(gain - _gain_target) < EPSILON:
		gain = _gain_target
	if absf(muffle - _muffle_target) < EPSILON:
		muffle = _muffle_target
	if scale_smoothing_s <= 0.0:
		scale = scale_target
	else:
		scale = lerpf(scale, scale_target, 1.0 - exp(-delta / scale_smoothing_s))


## True while the bed is audible or fading in.
func is_active() -> bool:
	return gain > 0.0 or _gain_target > 0.0


## The target amplitude of the fade (linear).
func target_gain() -> float:
	return _gain_target


## The bed's level in dB with [param extra_db] (a duck) added. Silence
## reads as [constant SILENT_DB].
func volume_db(extra_db: float = 0.0) -> float:
	var amp: float = gain * clampf(scale, 0.0, 1.0)
	if amp <= 0.0001:
		return SILENT_DB
	return maxf(SILENT_DB, linear_to_db(amp) + extra_db)


## The low-pass cutoff for the current muffle: [param open_hz] at 0,
## [param muffled_hz] at 1, geometric in between (equal steps sound equal).
func cutoff_hz(open_hz: float, muffled_hz: float) -> float:
	return muffled_cutoff(muffle, open_hz, muffled_hz)


## The cutoff for [param p_muffle] between [param open_hz] and
## [param muffled_hz] on a log scale.
static func muffled_cutoff(p_muffle: float, open_hz: float, muffled_hz: float) -> float:
	var lo: float = maxf(muffled_hz, 1.0)
	var hi: float = maxf(open_hz, lo)
	return hi * pow(lo / hi, clampf(p_muffle, 0.0, 1.0))


## The bed for scene [param scene_id] from [param scenes] (a
## [code]balance.audio.ambience.rain.scenes[/code] table of
## [code]{"db": float, "muffle": float}[/code]): the entry with both keys
## as floats, or {} when the scene is unlisted (silence).
static func scene_entry(scenes: Dictionary, scene_id: StringName) -> Dictionary:
	var e: Variant = scenes.get(String(scene_id))
	if not (e is Dictionary):
		return {}
	var d: Dictionary = e
	return {"db": _num(d, "db", SILENT_DB), "muffle": clampf(_num(d, "muffle", 0.0), 0.0, 1.0)}


## The amplitude multiplier for a visual [param intensity] (0 to 1, the
## tavern's rain): [code]intensity ^ exponent[/code], so an exponent under 1
## keeps light rain audible.
static func intensity_scale(intensity: float, exponent: float) -> float:
	var i: float = clampf(intensity, 0.0, 1.0)
	if i <= 0.0:
		return 0.0
	return pow(i, maxf(exponent, 0.0))


## The file to load for an ambience loop at [param path]: the path itself
## when it exists, else the same name with an .mp3 extension (the raw
## download), else "" (play nothing). [param exists] checks a path
## (defaults to [code]ResourceLoader.exists[/code]; tests pass a fake).
static func loop_path(path: String, exists: Callable = Callable()) -> String:
	if path.is_empty():
		return ""
	var check: Callable = exists if exists.is_valid() else Callable(ResourceLoader, &"exists")
	if bool(check.call(path)):
		return path
	var mp3: String = path.get_basename() + ".mp3"
	if mp3 != path and bool(check.call(mp3)):
		return mp3
	return ""


## Loads the ambience loop at [param path] ([method loop_path]) with its
## loop flag forced on, or null when there is no file yet. Never warns.
static func load_loop(path: String) -> AudioStream:
	var p: String = loop_path(path)
	if p.is_empty():
		return null
	var s: AudioStream = load(p) as AudioStream
	if s != null and "loop" in s:
		s.set(&"loop", true)
	return s


static func _num(d: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = d.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback
