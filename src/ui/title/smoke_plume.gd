class_name SmokePlume
extends RefCounted
## The chimney smoke over the title art as a stream of soft puffs, in art
## pixels (far.png, 640 x 360): each puff leaves one of the two chimney pots
## small and quick, slows as it rises, swells, is caught by the wind that
## slants the rain ([method RainLayer.wind]) and thins away. Puffs are born
## at slightly irregular intervals with their own size, speed, life and
## sideways drift, so the plume never repeats. Pure arithmetic on packed
## arrays with an injected [RandomNumberGenerator], unit-tested without a
## scene; [code]canvas_vfx_chimney_smoke.gdshader[/code] draws [member puffs]
## as pixel-art smoke. Nothing is allocated per step.
## [codeblock]
## var plume := SmokePlume.new(rng)
## plume.configure(cfg.get("smoke", {}), reduced_motion)
## func _process(delta: float) -> void:
##     plume.step(delta, rain.wind())
##     material.set_shader_parameter("puffs", plume.puffs)
## [/codeblock]

## Most puffs alive at once (the size of the shader's puff array).
const MAX_PUFFS: int = 48
## The two chimney pots' mouths on far.png (art px, the top of the dark
## opening).
const MOUTHS: PackedVector2Array = [Vector2(147, 66), Vector2(156, 65)]
## Puffs are born this far down inside the pot, so they are already dense
## when they clear the rim and the column always meets the pot.
const BIRTH_DEPTH_PX: float = 3.0

## Seconds between puffs from each pot (each gap varies by a quarter
## either way).
var puff_s: float = 0.3
## Seconds a puff lives (varies by 15% either way).
var life_s: float = 6.5
## Rise speed at the mouth in px per second (varies by 15%).
var rise_px_s: float = 12.0
## Share of the rise speed a puff still has at the end of its life.
var rise_keep: float = 0.4
## Sideways speed in px per second per unit of wind (the rain's slant,
## about 0.24): the smoke leans the way the rain does.
var wind_px_s: float = 34.0
## Seconds for a puff leaving the pot to take up the wind.
var catch_s: float = 1.3
## Radius at birth in px [min, max].
var radius_px: Vector2 = Vector2(2.0, 3.0)
## Growth of the radius in px per second.
var swell_px_s: float = 0.85
## Largest random sideways drift of a puff in px per second (turbulence).
var sway_px_s: float = 2.2
## Reduced motion: the plume plays at this share of real time (slower,
## same shape) and drifts this much less sideways.
var reduced_speed: float = 0.5
var reduced_sway: float = 0.4
## True while reduced motion is in effect; set with [method configure].
var reduced: bool = false
## Per puff: x, y (centre, art px), radius (px), strength (0 for a free
## slot, up to 1). Fixed size [constant MAX_PUFFS]; the shader skips 0.
## Two buffers take turns, so the one handed to the material last frame is
## never written (no copy on write, no allocation per step).
var puffs: PackedVector4Array:
	get:
		return _out_b if _use_b else _out_a

var _rng: RandomNumberGenerator
var _out_a := PackedVector4Array()
var _out_b := PackedVector4Array()
var _use_b: bool = false
var _x := PackedFloat32Array()
var _y := PackedFloat32Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _vx := PackedFloat32Array()
var _rise := PackedFloat32Array()
var _r0 := PackedFloat32Array()
var _swell := PackedFloat32Array()
var _sway := PackedFloat32Array()
var _dens := PackedFloat32Array()
var _wait := PackedFloat32Array()


func _init(rng: RandomNumberGenerator = null) -> void:
	_rng = rng
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = 424242
	# Packed arrays are values: each is resized in place.
	_age.resize(MAX_PUFFS)
	_life.resize(MAX_PUFFS)
	_vx.resize(MAX_PUFFS)
	_rise.resize(MAX_PUFFS)
	_r0.resize(MAX_PUFFS)
	_swell.resize(MAX_PUFFS)
	_sway.resize(MAX_PUFFS)
	_dens.resize(MAX_PUFFS)
	_x.resize(MAX_PUFFS)
	_y.resize(MAX_PUFFS)
	_out_a.resize(MAX_PUFFS)
	_out_b.resize(MAX_PUFFS)
	_wait.resize(MOUTHS.size())
	clear()


## Applies balance.ui.title.smoke [param cfg] (keys as the members, e.g.
## [code]"puff_s"[/code], [code]"radius_px": [2, 3][/code]) and reduced
## motion.
func configure(cfg: Dictionary, p_reduced: bool) -> void:
	puff_s = maxf(0.05, float(cfg.get("puff_s", puff_s)))
	life_s = maxf(0.5, float(cfg.get("life_s", life_s)))
	rise_px_s = float(cfg.get("rise_px_s", rise_px_s))
	rise_keep = clampf(float(cfg.get("rise_keep", rise_keep)), 0.0, 1.0)
	wind_px_s = float(cfg.get("wind_px_s", wind_px_s))
	catch_s = maxf(0.01, float(cfg.get("catch_s", catch_s)))
	var r: Variant = cfg.get("radius_px", [])
	if r is Array and (r as Array).size() >= 2:
		radius_px = Vector2(float(r[0]), float(r[1]))
	swell_px_s = float(cfg.get("swell_px_s", swell_px_s))
	sway_px_s = float(cfg.get("sway_px_s", sway_px_s))
	reduced_speed = clampf(float(cfg.get("reduced_speed_scale", reduced_speed)), 0.05, 1.0)
	reduced_sway = clampf(float(cfg.get("reduced_sway_scale", reduced_sway)), 0.0, 1.0)
	reduced = p_reduced


## Empties the sky (every slot free, the first puffs due at once).
func clear() -> void:
	for i: int in MAX_PUFFS:
		_age[i] = 0.0
		_life[i] = 0.0
		_out_a[i] = Vector4.ZERO
		_out_b[i] = Vector4.ZERO
	for m: int in MOUTHS.size():
		# The pots start out of step.
		_wait[m] = puff_s * float(m) / float(MOUTHS.size())


## Runs [param seconds] of smoke at once in coarse steps, so the plume is
## already up when the screen opens.
func prewarm(seconds: float, wind: float) -> void:
	var left: float = seconds
	while left > 0.0:
		var dt: float = minf(0.1, left)
		step(dt / (reduced_speed if reduced else 1.0), wind)
		left -= dt


## Advances [param delta] real seconds with the wind at [param wind] (the
## rain's slant, positive leaning left) and refreshes [member puffs].
func step(delta: float, wind: float) -> void:
	var dt: float = maxf(delta, 0.0) * (reduced_speed if reduced else 1.0)
	for m: int in MOUTHS.size():
		_wait[m] -= dt
		while _wait[m] <= 0.0:
			_spawn(MOUTHS[m])
			_wait[m] += puff_s * _rng.randf_range(0.75, 1.25)
	var catch_k: float = 1.0 - exp(-dt / catch_s)
	var sway_k: float = reduced_sway if reduced else 1.0
	var wind_vx: float = -wind * wind_px_s
	# Write the buffer the material is not holding, then hand it over.
	_use_b = not _use_b
	for i: int in MAX_PUFFS:
		var v := Vector4.ZERO
		var life: float = _life[i]
		if life > 0.0:
			var age: float = _age[i] + dt
			if age >= life:
				_life[i] = 0.0
			else:
				_age[i] = age
				var y: float = _y[i] - rise_speed(_rise[i], age, life, rise_keep) * dt
				_y[i] = y
				var vx: float = _vx[i]
				vx += (wind_vx + _sway[i] * sway_k - vx) * catch_k
				_vx[i] = vx
				var x: float = _x[i] + vx * dt
				_x[i] = x
				v = Vector4(x, y, _r0[i] + _swell[i] * age, _dens[i] * strength(age, life))
		if _use_b:
			_out_b[i] = v
		else:
			_out_a[i] = v


## Puffs in the air now.
func alive() -> int:
	var n: int = 0
	for i: int in MAX_PUFFS:
		if _life[i] > 0.0:
			n += 1
	return n


## Rise speed in px per second of a puff born rising at [param rise],
## [param age] seconds into a [param life]: it slows evenly to
## [param keep] of that by the end.
static func rise_speed(rise: float, age: float, life: float, keep: float) -> float:
	return rise * lerpf(1.0, keep, clampf(age / maxf(life, 0.001), 0.0, 1.0))


## How dense a puff is (0 to 1) [param age] seconds into a [param life]: it
## thickens over its first 0.15 s (inside the pot), holds for a sixth of its
## life, then thins smoothly to nothing.
static func strength(age: float, life: float) -> float:
	if age < 0.0 or age >= life:
		return 0.0
	return smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(life / 6.0, life, age))


func _spawn(mouth: Vector2) -> void:
	# A free slot, or else the puff nearest the end of its life (by then
	# a faint wisp at the top), so the column at the pots never breaks.
	var slot: int = 0
	var oldest: float = -1.0
	for i: int in MAX_PUFFS:
		if _life[i] <= 0.0:
			slot = i
			break
		var spent: float = _age[i] / _life[i]
		if spent > oldest:
			oldest = spent
			slot = i
	_age[slot] = 0.0
	_life[slot] = life_s * _rng.randf_range(0.85, 1.15)
	_vx[slot] = 0.0
	_rise[slot] = rise_px_s * _rng.randf_range(0.85, 1.15)
	_r0[slot] = _rng.randf_range(radius_px.x, radius_px.y)
	_swell[slot] = swell_px_s * _rng.randf_range(0.8, 1.2)
	_sway[slot] = sway_px_s * _rng.randf_range(-1.0, 1.0)
	# Some puffs are thicker than others: the plume rises in lumps.
	_dens[slot] = _rng.randf_range(0.65, 1.0)
	_x[slot] = mouth.x + _rng.randf_range(-1.0, 1.0)
	_y[slot] = mouth.y + BIRTH_DEPTH_PX
