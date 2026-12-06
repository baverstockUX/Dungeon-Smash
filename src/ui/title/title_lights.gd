class_name TitleLights
extends RefCounted
## The lit windows and lamps of the title art (far.png, 640 x 360) and how
## they flicker. Each light has a [FireFlicker] (layered low-frequency
## noise, smoothed, with its own seed so no two windows move together) plus
## an occasional soft dip, as a draught gutters the candles; the result is a
## number of palette steps (+1 one step brighter and yellower on the
## Hearthlight ramp, -1 one step dimmer and redder) that
## [code]canvas_vfx_window_flicker.gdshader[/code] applies to the lit pane
## pixels themselves, to the wet-road reflection under the window and, as
## a brightness, to the window's soft halo, so pane, halo and reflection
## always agree. Now and then someone inside walks past a downstairs window
## (a dark shape crossing the glass). Pure arithmetic with an injected
## [RandomNumberGenerator]; unit-tested without a scene.
##
## Reduced motion makes every flicker slower and shallower, with no dips and
## nobody walking past. Reduce flashing keeps the dips and the flicker but
## smooths them so nothing jumps between frames.
## [codeblock]
## var lights := TitleLights.new(rng)
## lights.configure(cfg.get("lights", {}), reduced_motion, reduce_flashing)
## func _process(delta: float) -> void:
##     lights.step(delta)
##     glow.modulate.a = lights.glow_alpha(i)
## [/codeblock]

enum Kind { WINDOW, LAMP }

## The lights: kind, then the halo's centre x, y and radius (art px).
## 0 left gable, 1 and 2 the dormers, 3 right gable, 4 downstairs left,
## 5 the narrow window by the door, 6 the door lamp (its light on the door
## and the step), 7 downstairs middle, 8 downstairs right, 9 the lantern by
## the outbuilding.
const KINDS: Array[Kind] = [
	Kind.WINDOW, Kind.WINDOW, Kind.WINDOW, Kind.WINDOW, Kind.WINDOW,
	Kind.WINDOW, Kind.LAMP, Kind.WINDOW, Kind.WINDOW, Kind.LAMP,
]
const GLOWS: Array[Vector3] = [
	Vector3(126, 157, 14), Vector3(235, 180, 11), Vector3(290, 180, 11), Vector3(375, 187, 12),
	Vector3(135, 238, 18), Vector3(167, 241, 10), Vector3(195, 229, 14), Vector3(271, 245, 18),
	Vector3(351, 245, 18), Vector3(453, 272, 16),
]
## Rects of far.png the flicker shader repaints (art px, measured on the
## warm pixels with a pixel or two to spare), the light each one follows,
## and whether it is a reflection in the wet road (it ripples).
const REGIONS: Array[Rect2] = [
	Rect2(118, 141, 17, 33), Rect2(229, 170, 13, 20), Rect2(284, 170, 14, 20), Rect2(367, 176, 17, 23),
	Rect2(123, 222, 25, 32), Rect2(162, 228, 11, 28), Rect2(174, 222, 46, 38), Rect2(174, 286, 36, 16),
	Rect2(258, 232, 27, 26), Rect2(338, 232, 28, 26), Rect2(440, 257, 26, 30),
	Rect2(131, 298, 18, 31), Rect2(163, 301, 11, 20), Rect2(182, 305, 26, 33), Rect2(226, 307, 12, 16),
	Rect2(258, 312, 28, 31), Rect2(337, 312, 28, 36), Rect2(431, 313, 28, 46),
]
const REGION_LIGHT: PackedInt32Array = [0, 1, 2, 3, 4, 5, 6, 6, 7, 8, 9, 4, 5, 6, 1, 7, 8, 9]
const REGION_REFLECTS: PackedByteArray = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1]
## Downstairs windows someone may walk past: light, and the row of the
## walker's head (art px).
const WALK_PAST: Array[Vector2i] = [Vector2i(4, 231), Vector2i(7, 241), Vector2i(8, 241)]
## Half the walker's width in px (shoulders), for the reflection's dimming.
const WALKER_HALF_W: float = 6.5

## Flicker per kind: noise samples per second, smoothing time constant (s),
## depth (the FireFlicker swing), palette steps at full swing, seconds
## between dips [min, max], dip size in steps.
var window_cfg: Dictionary = {"rate_hz": 1.2, "smoothing_s": 0.16, "depth": 0.2, "swing_steps": 1.2, "dip_s": [5.0, 13.0], "dip_steps": 2.0}
var lamp_cfg: Dictionary = {"rate_hz": 1.9, "smoothing_s": 0.11, "depth": 0.2, "swing_steps": 1.3, "dip_s": [3.0, 9.0], "dip_steps": 1.6}
## Halo alpha at rest and per palette step.
var glow_alpha_base: float = 0.5
var glow_alpha_per_step: float = 0.16
## Seconds between walkers [min, max] and their pace in px per second.
var walk_s: Vector2 = Vector2(10.0, 25.0)
var walk_px_s: float = 9.0
## Reduced motion: multipliers for the flicker's rate and swing.
var reduced_rate: float = 0.5
var reduced_swing: float = 0.5
## Reduce flashing: multiplier for the smoothing time constants, and the
## share of each dip kept.
var gentle_smoothing: float = 4.0
var gentle_dip: float = 0.6
## Reduced motion and Reduce flashing as last configured.
var reduced: bool = false
var gentle: bool = false

var _rng: RandomNumberGenerator
var _flicker: Array[FireFlicker] = []
var _swing := PackedFloat32Array()
var _dip_wait := PackedFloat32Array()
var _steps := PackedFloat32Array()
var _walk_i: int = -1
var _walk_x: float = 0.0
var _walk_dir: float = 1.0
var _walk_wait: float = 0.0


func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = 9091
	_swing.resize(KINDS.size())
	_dip_wait.resize(KINDS.size())
	_steps.resize(KINDS.size())
	configure({}, false, false)


## Applies balance.ui.title.lights [param cfg] ("window" and "lamp"
## dictionaries with the keys of [member window_cfg], "glow_alpha",
## "glow_alpha_per_step", "walk_s", "walk_px_s", "reduced_rate_scale",
## "reduced_swing_scale", "gentle_smoothing_scale", "gentle_dip_scale"),
## reduced motion [param p_reduced] and Reduce flashing [param p_gentle].
## The flickers restart from their seeds (a settings change may jump once).
func configure(cfg: Dictionary, p_reduced: bool, p_gentle: bool) -> void:
	window_cfg = _merged(window_cfg, cfg.get("window", {}))
	lamp_cfg = _merged(lamp_cfg, cfg.get("lamp", {}))
	glow_alpha_base = float(cfg.get("glow_alpha", glow_alpha_base))
	glow_alpha_per_step = float(cfg.get("glow_alpha_per_step", glow_alpha_per_step))
	var ws: Variant = cfg.get("walk_s", [])
	if ws is Array and (ws as Array).size() >= 2:
		walk_s = Vector2(float(ws[0]), float(ws[1]))
	walk_px_s = maxf(1.0, float(cfg.get("walk_px_s", walk_px_s)))
	reduced_rate = clampf(float(cfg.get("reduced_rate_scale", reduced_rate)), 0.05, 1.0)
	reduced_swing = clampf(float(cfg.get("reduced_swing_scale", reduced_swing)), 0.0, 1.0)
	gentle_smoothing = maxf(1.0, float(cfg.get("gentle_smoothing_scale", gentle_smoothing)))
	gentle_dip = clampf(float(cfg.get("gentle_dip_scale", gentle_dip)), 0.0, 1.0)
	reduced = p_reduced
	gentle = p_gentle
	_flicker.clear()
	for i: int in KINDS.size():
		var k: Dictionary = lamp_cfg if KINDS[i] == Kind.LAMP else window_cfg
		var rate: float = float(k["rate_hz"]) * (reduced_rate if reduced else 1.0)
		var smoothing: float = float(k["smoothing_s"]) * (gentle_smoothing if gentle else 1.0)
		var f := FireFlicker.new(1009 + i * 7919, rate, smoothing, float(k["depth"]))
		# A dip recovers over about half a second (longer when gentle); the
		# smoothing rounds its onset, so about 0.6 of it shows.
		f.kick_decay_s = 0.6 * (gentle_smoothing * 0.5 if gentle else 1.0)
		_flicker.append(f)
		_swing[i] = float(k["swing_steps"]) * (reduced_swing if reduced else 1.0)
		_dip_wait[i] = _next_dip(i)
		_steps[i] = 0.0
	_walk_i = -1
	_walk_wait = _rng.randf_range(walk_s.x * 0.5, walk_s.y * 0.5)


## Advances every light by [param delta] seconds.
func step(delta: float) -> void:
	if delta <= 0.0:
		return
	for i: int in KINDS.size():
		var f: FireFlicker = _flicker[i]
		if not reduced:
			_dip_wait[i] -= delta
			if _dip_wait[i] <= 0.0:
				_dip_wait[i] = _next_dip(i)
				var k: Dictionary = lamp_cfg if KINDS[i] == Kind.LAMP else window_cfg
				var dip: float = float(k["dip_steps"]) * _rng.randf_range(0.6, 1.0) * (gentle_dip if gentle else 1.0)
				# The kick is in level units; steps_for() turns it back.
				f.kick(-dip * f.depth / maxf(_swing[i], 0.001))
		_steps[i] = steps_for(f.step(delta), f.depth, _swing[i])
	_step_walker(delta)


## Palette steps of light [param i] now (0 as painted, + brighter).
func steps(i: int) -> float:
	return _steps[i]


## Palette steps of region [param r] ([constant REGIONS]): its light's,
## and for a reflection a little less while someone blocks the window.
func region_steps(r: int) -> float:
	var i: int = REGION_LIGHT[r]
	var s: float = _steps[i]
	if REGION_REFLECTS[r] == 1 and i == _walk_i:
		s -= 1.0 * walker_cover(i)
	return s


## Alpha of light [param i]'s halo now.
func glow_alpha(i: int) -> float:
	return glow_alpha_for(_steps[i], glow_alpha_base, glow_alpha_per_step)


## Sends someone past downstairs window [param light] (one of
## [constant WALK_PAST]) now, walking right when [param dir] is positive.
## Ignored for other lights and under reduced motion.
func start_walk(light: int, dir: float = 1.0) -> void:
	if reduced or not WALK_PAST.any(func(w: Vector2i) -> bool: return w.x == light):
		return
	_walk_i = light
	_walk_dir = 1.0 if dir >= 0.0 else -1.0
	var r: Rect2 = REGIONS[_pane_region(light)]
	_walk_x = r.position.x - WALKER_HALF_W if _walk_dir > 0.0 else r.end.x + WALKER_HALF_W


## The walker passing a downstairs window now: x, y of the head's centre
## (art px), or (-1, -1) when nobody is.
func walker() -> Vector2:
	if _walk_i < 0:
		return Vector2(-1, -1)
	for w: Vector2i in WALK_PAST:
		if w.x == _walk_i:
			return Vector2(floorf(_walk_x), w.y)
	return Vector2(-1, -1)


## The light whose window the walker is crossing, or -1.
func walker_light() -> int:
	return _walk_i


## How much of light [param i]'s glass the walker covers now (0 to 1).
func walker_cover(i: int) -> float:
	if i != _walk_i:
		return 0.0
	var r: Rect2 = REGIONS[_pane_region(i)]
	var lo: float = maxf(r.position.x, _walk_x - WALKER_HALF_W)
	var hi: float = minf(r.end.x, _walk_x + WALKER_HALF_W)
	return clampf((hi - lo) / (WALKER_HALF_W * 2.0), 0.0, 1.0)


## The flicker level of a [FireFlicker] (about 1.0, [param depth] either
## way) as palette steps: the full swing is [param swing] steps.
static func steps_for(level: float, depth: float, swing: float) -> float:
	return (level - 1.0) / maxf(depth, 0.001) * swing


## Halo alpha for [param p_steps] palette steps: [param base] at rest,
## [param per_step] more for each step brighter, kept within 0.05 to 1.
static func glow_alpha_for(p_steps: float, base: float, per_step: float) -> float:
	return clampf(base + per_step * p_steps, 0.05, 1.0)


func _next_dip(i: int) -> float:
	var k: Dictionary = lamp_cfg if KINDS[i] == Kind.LAMP else window_cfg
	var r: Variant = k.get("dip_s", [5.0, 13.0])
	var lo: float = float(r[0]) if r is Array and (r as Array).size() >= 2 else 5.0
	var hi: float = float(r[1]) if r is Array and (r as Array).size() >= 2 else 13.0
	return _rng.randf_range(lo, maxf(lo, hi))


func _step_walker(delta: float) -> void:
	if reduced:
		_walk_i = -1
		return
	if _walk_i >= 0:
		_walk_x += _walk_dir * walk_px_s * delta
		var r: Rect2 = REGIONS[_pane_region(_walk_i)]
		if (_walk_dir > 0.0 and _walk_x > r.end.x + WALKER_HALF_W) or (_walk_dir < 0.0 and _walk_x < r.position.x - WALKER_HALF_W):
			_walk_i = -1
			_walk_wait = _rng.randf_range(walk_s.x, walk_s.y)
		return
	_walk_wait -= delta
	if _walk_wait > 0.0:
		return
	var w: Vector2i = WALK_PAST[_rng.randi_range(0, WALK_PAST.size() - 1)]
	start_walk(w.x, 1.0 if _rng.randf() < 0.5 else -1.0)


static func _pane_region(i: int) -> int:
	for r: int in REGIONS.size():
		if REGION_LIGHT[r] == i and REGION_REFLECTS[r] == 0:
			return r
	return 0


static func _merged(base: Dictionary, over: Variant) -> Dictionary:
	var out: Dictionary = base.duplicate()
	if over is Dictionary:
		for k: Variant in (over as Dictionary):
			out[k] = over[k]
	return out
