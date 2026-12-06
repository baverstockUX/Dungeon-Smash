class_name HearthFire
extends Node2D
## A lively pixel-art fire: layered flame tongues (a shader in the Ember red,
## Flame, Gold and Spark palette steps with hard art-pixel edges) over a
## firelit backing, a bed of logs or coals with glowing cracks, rising
## sparks and embers that drift, smoke wisps going up the flue, crackle pops
## and an optional heat shimmer. One [FireFlicker] drives the flame height,
## the backing glow and [method level], which the owner feeds to the fire's
## PointLight2D so the light breathes in step with the flame.
##
## The origin is the bottom centre of the flames (the corner below the base
## row), in art pixels. Presets in [constant PRESETS] fit the tavern hearth,
## Brenna's forge and the run's campfire; data overrides any key
## (balance.meta.tavern.fire.<preset>).
## [codeblock]
## var fire := HearthFire.new()
## fire.setup("hearth", db.balance("meta")["tavern"]["fire"]["hearth"], reduced_motion, rng)
## fire.position = Vector2(370, 243)
## add_child(fire)
## light.energy = base_energy * fire.level()
## [/codeblock]

## A crackle popped (strength 0..1); audio may answer it.
signal crackled(strength: float)

const P = preload("res://src/meta/tavern/tavern_palette.gd")
const FLAME_SHADER: Shader = preload("res://src/meta/tavern/canvas_vfx_hearth_fire.gdshader")
const SHIMMER_SHADER: Shader = preload("res://src/meta/tavern/canvas_vfx_heat_shimmer.gdshader")

enum Kind { SPARK, EMBER, SMOKE }

## Defaults per fire. Sizes in art px, rates per second.
## flame: width and height at level 1. glow: backing radii (0 for none).
## glow_colours: palette ids of the backing bands, hottest first.
## bed: "logs", "coals" or "none"; bed_w: its width. ceiling: px above the
## base where motes vanish (the lintel or the hood). pop_s: seconds between
## crackle pops [min, max]. reduced_scale: smoke rate and mote cap
## multiplier under reduced motion (sparks and embers stop). flicker:
## [rate Hz, depth, smoothing s]; reduced_flicker: multipliers for those
## three under reduced motion (a gentle, slow flicker).
const PRESETS: Dictionary = {
	"hearth": {
		"flame": [26, 27], "glow": [17, 22], "glow_colours": ["H2", "W1", "H1"], "bed": "logs", "bed_w": 26, "ceiling": 64,
		"spark_rate": 6.0, "ember_rate": 2.5, "smoke_rate": 2.6, "cap": 44,
		"pop_s": [1.2, 3.8], "fps": 12.0, "lean": 1.0, "shimmer": true,
		"flicker": [2.4, 0.2, 0.09], "reduced_scale": 0.35, "reduced_flicker": [0.4, 0.4, 2.5],
	},
	"forge": {
		"flame": [16, 14], "glow": [12, 14], "glow_colours": ["H2", "H1", "H1"], "bed": "coals", "bed_w": 20, "ceiling": 30,
		"spark_rate": 4.0, "ember_rate": 1.2, "smoke_rate": 1.2, "cap": 28,
		"pop_s": [1.6, 4.5], "fps": 12.0, "lean": 0.5, "shimmer": false,
		"flicker": [3.2, 0.24, 0.07], "reduced_scale": 0.35, "reduced_flicker": [0.4, 0.4, 2.5],
	},
	"campfire": {
		"flame": [40, 50], "glow": [0, 0], "glow_colours": ["H2", "W1", "H1"], "bed": "logs", "bed_w": 44, "ceiling": 150,
		"spark_rate": 9.0, "ember_rate": 3.5, "smoke_rate": 3.0, "cap": 60,
		"pop_s": [1.0, 3.2], "fps": 12.0, "lean": 2.0, "shimmer": false,
		"flicker": [2.2, 0.18, 0.1], "reduced_scale": 0.35, "reduced_flicker": [0.4, 0.4, 2.5],
	},
}
## Spark colours by age (young first): Spark, Gold, Flame, Ember red.
const SPARK_RAMP: Array[Color] = [P.F6, P.F5, P.F4, P.F3]
## Ember colours by age: Gold, Flame, Ember red, Wine.
const EMBER_RAMP: Array[Color] = [P.F5, P.F4, P.F3, P.F1]

## The resolved settings (preset plus overrides).
var cfg: Dictionary = {}
## Reduced motion (Settings, Reduce motion): a gentle slow flicker, a slower
## flame, thin smoke only; no sparks, embers, crackle pops or heat shimmer.
## Change it live with [method set_reduced_motion].
var reduced_motion: bool = false
## The flicker that drives flame, glow and light.
var flicker: FireFlicker
## Pauses motes and the flame frame while the fire is off screen (the light
## keeps flickering).
var on_screen: bool = true

var _rng: RandomNumberGenerator
var _seed: float = 0.0
var _flame_rect: ColorRect
var _flame_mat: ShaderMaterial
var _shimmer_rect: ColorRect
var _shimmer_mat: ShaderMaterial
var _shimmer_bbc: BackBufferCopy
var _smoke_layer: Node2D
var _front: Node2D
var _motes: Array[Dictionary] = []
var _pops: Array[Dictionary] = []
var _meters: Dictionary = {}
var _pop_in: float = 0.0
var _t: float = 0.0
var _frame: int = -1
var _flare: float = 0.0
var _bed: Array[Dictionary] = []
var _bed_tex: Texture2D
var _bed_at: Vector2 = Vector2.ZERO
## Ambient tint the shimmer must undo (the room's CanvasModulate colour).
var tint: Color = Color.WHITE


## Resolves [param preset] with [param overrides] and the accessibility
## flag. Call before adding the node to the tree. [param rng] is a cosmetic
## stream (one is made when null).
func setup(preset: String, overrides: Dictionary = {}, reduced: bool = false, rng: RandomNumberGenerator = null) -> void:
	cfg = resolve(preset, overrides)
	reduced_motion = reduced
	_rng = rng if rng != null else RandomNumberGenerator.new()
	_seed = _rng.randf() * 100.0
	var fp: Vector3 = flicker_for(cfg, reduced)
	flicker = FireFlicker.new(_rng.randi() % 100000, fp.x, fp.z, fp.y)
	var rates: Dictionary = rates_for(cfg, reduced)
	for k: String in rates:
		_meters[k] = SpawnMeter.new(float(rates[k]))
	_pop_in = _next_pop()


## Turns reduced motion on or off while the fire burns (the Settings toggle
## applies at once): the flicker eases to its new pace, sparks and embers
## stop or start, and the heat shimmer goes or comes back. Motes already in
## the air finish their short lives.
func set_reduced_motion(on: bool) -> void:
	if cfg.is_empty() or on == reduced_motion:
		reduced_motion = on
		return
	reduced_motion = on
	var fp: Vector3 = flicker_for(cfg, on)
	flicker.rate_hz = fp.x
	flicker.depth = fp.y
	flicker.smoothing_s = fp.z
	var rates: Dictionary = rates_for(cfg, on)
	for k: String in rates:
		var m: SpawnMeter = _meters.get(k)
		if m != null:
			m.rate = float(rates[k])
			m.reset()
	if _flame_mat != null:
		_flame_mat.set_shader_parameter("turbulence", 0.6 if on else 1.0)
		_frame = -1
	if on:
		_pops.clear()
		_free_shimmer()
	elif is_inside_tree() and bool(cfg["shimmer"]) and _shimmer_rect == null:
		var fsz: Array = cfg["flame"]
		_build_shimmer(Vector2(float(fsz[0]), float(fsz[1])))


## [constant PRESETS][param preset] (the hearth when unknown) with every
## key of [param overrides] laid over it.
static func resolve(preset: String, overrides: Dictionary) -> Dictionary:
	var base: Dictionary = (PRESETS.get(preset, PRESETS["hearth"]) as Dictionary).duplicate(true)
	for k: Variant in overrides:
		if base.has(k) and typeof(overrides[k]) in [TYPE_INT, TYPE_FLOAT] and typeof(base[k]) in [TYPE_INT, TYPE_FLOAT]:
			base[k] = float(overrides[k])
		elif base.has(k) and typeof(overrides[k]) == typeof(base[k]):
			base[k] = overrides[k]
	return base


## Spawn rates per second for [param c] (spark, ember, smoke). Under
## reduced motion sparks and embers stop and smoke is scaled by its
## reduced_scale.
static func rates_for(c: Dictionary, reduced: bool) -> Dictionary:
	if reduced:
		return {"spark": 0.0, "ember": 0.0, "smoke": float(c.get("smoke_rate", 0.0)) * float(c.get("reduced_scale", 0.35))}
	return {"spark": float(c.get("spark_rate", 0.0)), "ember": float(c.get("ember_rate", 0.0)),
		"smoke": float(c.get("smoke_rate", 0.0))}


## The flicker for [param c]: (rate Hz, depth, smoothing s) from its
## flicker key, each multiplied by its reduced_flicker entry under reduced
## motion (slower, shallower and smoother: a gentle breathing).
static func flicker_for(c: Dictionary, reduced: bool) -> Vector3:
	var fl: Array = c.get("flicker", [2.4, 0.2, 0.09])
	var v := Vector3(float(fl[0]), float(fl[1]), float(fl[2]))
	if not reduced:
		return v
	var k: Array = c.get("reduced_flicker", [0.4, 0.4, 2.5])
	if k.size() < 3:
		return v
	return Vector3(v.x * float(k[0]), v.y * float(k[1]), v.z * float(k[2]))


## Live mote cap for [param c] under the accessibility flag.
static func cap_for(c: Dictionary, reduced: bool) -> int:
	var cap: int = int(c.get("cap", 40))
	return maxi(4, int(ceil(float(cap) * float(c.get("reduced_scale", 0.35))))) if reduced else cap


## Palette colour of a mote of [param kind] at [param age01] (0 newborn,
## 1 dying). Sparks cool Spark to Ember red; embers Gold to Wine; smoke Dusk
## then Umbra.
static func mote_colour(kind: Kind, age01: float) -> Color:
	var a: float = clampf(age01, 0.0, 0.999)
	match kind:
		Kind.SPARK:
			return SPARK_RAMP[int(a * SPARK_RAMP.size())]
		Kind.EMBER:
			return EMBER_RAMP[int(a * EMBER_RAMP.size())]
	return P.N4 if a < 0.5 else P.N3


## Reduced motion from [param settings] (a profile's effective settings):
## the Reduce motion setting, or the system's reduce-animation preference
## ([method AccessibilityApplier.motion_reduced]; [param system] stands in
## for the system query in tests).
static func reduced_motion_from(settings: Dictionary, system: int = -2) -> bool:
	return AccessibilityApplier.motion_reduced(settings, system)


## The palette colour named [param id] (an art bible id such as "H2" or
## "F4"); Ink for an unknown id.
static func palette(id: String) -> Color:
	var v: Variant = (P as Script).get_script_constant_map().get(id) if id.length() == 2 else null
	return v if v is Color else P.N1


## The live spawn rates per second (spark, ember, smoke).
func spawn_rates() -> Dictionary:
	var out: Dictionary = {}
	for k: String in _meters:
		out[k] = (_meters[k] as SpawnMeter).rate
	return out


## Motes (sparks, embers, smoke) in the air now.
func mote_count() -> int:
	return _motes.size()


## The fire's light level (about 0.8 to 1.3), smoothed; feed it to the light.
func level() -> float:
	return flicker.level() if flicker != null else 1.0


## Where the light should sit relative to its home: it rises with the
## flame and sways a pixel or two with the draught.
func light_offset() -> Vector2:
	if flicker == null:
		return Vector2.ZERO
	var sway: float = (FireFlicker.value_noise(flicker.time() * 0.9, int(_seed) + 7) - 0.5) * (1.5 if reduced_motion else 4.0)
	return Vector2(sway, -(level() - 1.0) * 10.0)


## A roar: the flame jumps and throws a burst of sparks (bellows, a log
## settling, the player tapping the fire).
func flare(strength: float = 1.0) -> void:
	_flare = maxf(_flare, strength)
	flicker.kick(0.25 * strength * (0.5 if reduced_motion else 1.0))
	if reduced_motion:
		return
	for i: int in int(round(12.0 * strength)):
		_spawn(Kind.SPARK, true)


func _ready() -> void:
	if cfg.is_empty():
		setup("hearth")
	var fsz: Array = cfg["flame"]
	var glow: Array = cfg["glow"]
	var flame := Vector2(float(fsz[0]), float(fsz[1]))
	# Room for the tallest flame (level 1.35) and the glow; whole pixels so
	# the shader's pixel grid matches the art grid.
	var half_w: float = ceilf(maxf(flame.x * 0.5 + 4.0, float(glow[0]) + 1.0))
	var tall: float = ceilf(maxf(flame.y * 1.4 + 2.0, float(glow[1]) + 1.0))
	var below: float = 3.0
	_flame_rect = ColorRect.new()
	_flame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flame_rect.position = Vector2(-half_w, -tall)
	_flame_rect.size = Vector2(half_w * 2.0, tall + below)
	_flame_mat = ShaderMaterial.new()
	_flame_mat.shader = FLAME_SHADER
	_flame_mat.set_shader_parameter("size_px", _flame_rect.size)
	_flame_mat.set_shader_parameter("base_px", Vector2(half_w, tall))
	_flame_mat.set_shader_parameter("flame_px", flame)
	_flame_mat.set_shader_parameter("glow_px", Vector2(float(glow[0]), float(glow[1])))
	_flame_mat.set_shader_parameter("seed", _seed)
	_flame_mat.set_shader_parameter("lean_px", float(cfg["lean"]))
	_flame_mat.set_shader_parameter("turbulence", 0.6 if reduced_motion else 1.0)
	var gc: Array = cfg.get("glow_colours", ["H2", "W1", "H1"])
	for i: int in mini(gc.size(), 3):
		_flame_mat.set_shader_parameter(["c_glow_hot", "c_glow", "c_glow_far"][i], palette(str(gc[i])))
	_flame_rect.material = _flame_mat
	add_child(_flame_rect)
	if bool(cfg["shimmer"]) and not reduced_motion:
		_build_shimmer(flame)
	_smoke_layer = Node2D.new()
	_smoke_layer.draw.connect(_draw_smoke)
	add_child(_smoke_layer)
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)
	_bed = bed_cells(str(cfg["bed"]), int(cfg["bed_w"]), _rng)
	var baked: Dictionary = bake_bed(_bed)
	if not baked.is_empty():
		_bed_tex = baked["tex"]
		_bed_at = baked["at"]
	var vis := VisibleOnScreenNotifier2D.new()
	vis.rect = Rect2(-half_w - 8.0, -float(cfg["ceiling"]) - 4.0, half_w * 2.0 + 16.0, float(cfg["ceiling"]) + 8.0)
	vis.screen_entered.connect(func() -> void: on_screen = true)
	vis.screen_exited.connect(func() -> void: on_screen = false)
	add_child(vis)


func _build_shimmer(flame: Vector2) -> void:
	var w: float = ceilf(flame.x * 1.1)
	var h: float = ceilf(flame.y * 0.8)
	var r := Rect2(-w * 0.5, -flame.y * 1.05 - h, w, h)
	var bbc := BackBufferCopy.new()
	bbc.copy_mode = BackBufferCopy.COPY_MODE_RECT
	bbc.rect = r.grow(2.0)
	add_child(bbc)
	_shimmer_bbc = bbc
	_shimmer_rect = ColorRect.new()
	_shimmer_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shimmer_rect.position = r.position
	_shimmer_rect.size = r.size
	_shimmer_mat = ShaderMaterial.new()
	_shimmer_mat.shader = SHIMMER_SHADER
	_shimmer_mat.set_shader_parameter("size_px", r.size)
	_shimmer_mat.set_shader_parameter("seed", _seed)
	_shimmer_rect.material = _shimmer_mat
	add_child(_shimmer_rect)
	if _smoke_layer != null:
		# Rebuilt live: keep the shimmer under the smoke and the front, as at start.
		move_child(_shimmer_bbc, _smoke_layer.get_index())
		move_child(_shimmer_rect, _smoke_layer.get_index())


func _free_shimmer() -> void:
	for n: Node in [_shimmer_rect, _shimmer_bbc]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_shimmer_rect = null
	_shimmer_bbc = null
	_shimmer_mat = null


func _process(delta: float) -> void:
	_t += delta
	flicker.step(delta)
	_flare = maxf(0.0, _flare - delta * 1.5)
	if not on_screen:
		return
	var fps: float = float(cfg["fps"]) * (0.6 if reduced_motion else 1.0)
	var frame: int = floori(_t * fps)
	if frame != _frame:
		_frame = frame
		var t_anim: float = float(frame) / fps * (0.6 if reduced_motion else 1.0)
		var lv: float = flicker.level() + 0.3 * _flare
		_flame_mat.set_shader_parameter("level", lv)
		_flame_mat.set_shader_parameter("t_anim", t_anim)
		if _shimmer_mat != null:
			_shimmer_mat.set_shader_parameter("t_anim", t_anim)
			_shimmer_mat.set_shader_parameter("strength", clampf(lv - 0.55, 0.0, 1.0))
			_shimmer_mat.set_shader_parameter("art_px_uv", _art_px_uv())
			_shimmer_mat.set_shader_parameter("undo_tint", tint)
	_step_motes(delta)
	_smoke_layer.queue_redraw()
	_front.queue_redraw()


## One art pixel in screen UV for this window (canvas_items stretch).
func _art_px_uv() -> Vector2:
	var vp: Viewport = get_viewport()
	if vp == null:
		return Vector2(1.0 / 640.0, 1.0 / 360.0)
	var vis: Vector2 = vp.get_visible_rect().size
	return Vector2(1.0 / maxf(vis.x, 1.0), 1.0 / maxf(vis.y, 1.0))


func _step_motes(delta: float) -> void:
	var cap: int = cap_for(cfg, reduced_motion)
	for i: int in (_meters["spark"] as SpawnMeter).step(delta, _motes.size(), cap):
		_spawn(Kind.SPARK, false)
	for i: int in (_meters["ember"] as SpawnMeter).step(delta, _motes.size(), cap):
		_spawn(Kind.EMBER, false)
	for i: int in (_meters["smoke"] as SpawnMeter).step(delta, _motes.size(), cap):
		_spawn(Kind.SMOKE, false)
	if not reduced_motion:
		_pop_in -= delta
		if _pop_in <= 0.0:
			_pop_in = _next_pop()
			_pop()
	var ceiling: float = -float(cfg["ceiling"])
	for m: Dictionary in _motes:
		var life: float = float(m["life"]) - delta
		m["life"] = life
		var v: Vector2 = m["v"]
		var ph: float = float(m["ph"])
		match int(m["kind"]):
			Kind.SPARK:
				v.y -= 18.0 * delta
				v *= exp(-1.4 * delta)
				v.x += sin(_t * 6.0 + ph) * 26.0 * delta
			Kind.EMBER:
				v.y = lerpf(v.y, -14.0, 1.0 - exp(-1.2 * delta))
				v.x += sin(_t * 2.3 + ph) * 16.0 * delta
			Kind.SMOKE:
				# The flue's draught pulls smoke to the middle as it rises.
				v.x = lerpf(v.x, -float((m["p"] as Vector2).x) * 0.6 + sin(_t * 1.3 + ph) * 3.0, 1.0 - exp(-1.5 * delta))
		m["v"] = v
		m["p"] = (m["p"] as Vector2) + v * delta
		if (m["p"] as Vector2).y < ceiling:
			m["life"] = 0.0
	_motes = _motes.filter(func(m: Dictionary) -> bool: return float(m["life"]) > 0.0)
	for p: Dictionary in _pops:
		p["life"] = float(p["life"]) - delta
	_pops = _pops.filter(func(p: Dictionary) -> bool: return float(p["life"]) > 0.0)


func _next_pop() -> float:
	var r: Array = cfg.get("pop_s", [1.5, 4.0])
	return _rng.randf_range(float(r[0]), float(r[1]))


func _pop() -> void:
	var w: float = float(cfg["bed_w"]) * 0.4
	var at := Vector2(roundf(_rng.randf_range(-w, w)), -_rng.randf_range(2.0, 5.0))
	_pops.append({"p": at, "life": 0.07})
	var strength: float = _rng.randf_range(0.4, 1.0)
	flicker.kick(0.12 * strength)
	for i: int in 2 + int(strength * 5.0):
		var m: Dictionary = _spawn(Kind.SPARK, true)
		m["p"] = at
	crackled.emit(strength)


func _spawn(kind: Kind, burst: bool) -> Dictionary:
	var fl: Array = cfg["flame"]
	var w: float = float(fl[0]) * 0.5
	var h: float = float(fl[1])
	var m: Dictionary = {"kind": kind, "ph": _rng.randf() * TAU}
	match kind:
		Kind.SPARK:
			m["p"] = Vector2(_rng.randf_range(-w, w) * 0.7, -_rng.randf_range(2.0, h * 0.5))
			var speed: float = _rng.randf_range(28.0, 52.0) * (1.7 if burst else 1.0)
			m["v"] = Vector2(_rng.randf_range(-10.0, 10.0) * (2.2 if burst else 1.0), -speed)
			m["life"] = _rng.randf_range(0.5, 1.1)
		Kind.EMBER:
			m["p"] = Vector2(_rng.randf_range(-w, w) * 0.5, -_rng.randf_range(h * 0.3, h * 0.8))
			m["v"] = Vector2(_rng.randf_range(-6.0, 6.0), -_rng.randf_range(10.0, 20.0))
			m["life"] = _rng.randf_range(1.4, 2.6)
		Kind.SMOKE:
			m["p"] = Vector2(_rng.randf_range(-w, w) * 0.4, -h * _rng.randf_range(0.8, 1.05))
			m["v"] = Vector2(_rng.randf_range(-3.0, 3.0), -_rng.randf_range(9.0, 15.0))
			m["life"] = _rng.randf_range(2.0, 3.2)
	m["max"] = m["life"]
	_motes.append(m)
	return m


## The bed's cells for [param kind] ("logs", "coals" or "none") about
## [param width] px wide: rects in local px with a colour and, for glowing
## cells, a pulse phase. Built once: the still cells are baked into a
## texture and only the glowing ones are drawn each frame.
static func bed_cells(kind: String, width: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var half: int = width / 2
	match kind:
		"logs":
			# Ash on the hearth floor with live coals in it.
			out.append({"r": Rect2(-half - 1, -1, width + 2, 1), "c": P.N3})
			for x: int in range(-half - 1, half + 1, 3):
				out.append({"r": Rect2(x, -1, 1, 1), "c": P.N4})
			for x: int in range(-half + 1, half - 1):
				if rng.randf() < 0.6:
					out.append({"r": Rect2(x, -2, 1, 1), "c": P.F3, "glow": rng.randf() * TAU})
			# Two logs leaning in to cross in the middle, in front of the
			# flames' roots.
			_slant_log(out, -half + 1, 3, -3, -6, rng)
			_slant_log(out, half - 2, -4, -3, -6, rng)
		"coals":
			var rows: Array[int] = [width, width - 4, width - 10]
			for row: int in rows.size():
				var w: int = rows[row]
				for x: int in range(-w / 2, w / 2):
					var hot: bool = rng.randf() < (0.3 + 0.18 * float(row))
					if hot:
						out.append({"r": Rect2(x, -1 - row, 1, 1), "c": P.F4 if rng.randf() < 0.5 else P.F3, "glow": rng.randf() * TAU})
					else:
						out.append({"r": Rect2(x, -1 - row, 1, 1), "c": P.N2 if (x + row) % 3 != 0 else P.N3})
	return out


## A log 3 px thick from column [param x0] to [param x1] whose top runs
## from [param y0] to [param y1]: firelit top, Char bark, a Hearthlight
## shadow underneath, a pale cut end at [param x0] and glowing cracks.
static func _slant_log(out: Array[Dictionary], x0: int, x1: int, y0: int, y1: int, rng: RandomNumberGenerator) -> void:
	var step: int = 1 if x1 >= x0 else -1
	var n: int = absi(x1 - x0)
	for i: int in n + 1:
		var x: int = x0 + i * step
		var y: int = roundi(lerpf(float(y0), float(y1), float(i) / maxf(float(n), 1.0)))
		if i == 0:
			out.append({"r": Rect2(x, y, 1, 3), "c": P.W4})
			out.append({"r": Rect2(x, y + 1, 1, 1), "c": P.W3})
			continue
		out.append({"r": Rect2(x, y, 1, 1), "c": P.H3 if i % 5 != 2 else P.H2})
		out.append({"r": Rect2(x, y + 1, 1, 1), "c": P.W1})
		out.append({"r": Rect2(x, y + 2, 1, 1), "c": P.H1})
		if i > 2 and i < n - 1 and rng.randf() < 0.22:
			out.append({"r": Rect2(x, y + 1, 1, 1), "c": P.H4, "glow": rng.randf() * TAU})


## Bakes the still cells of [param cells] into one texture (its top left
## at the returned offset); glowing cells are left out.
static func bake_bed(cells: Array[Dictionary]) -> Dictionary:
	var bounds := Rect2()
	var first: bool = true
	for c: Dictionary in cells:
		if c.has("glow"):
			continue
		bounds = (c["r"] as Rect2) if first else bounds.merge(c["r"])
		first = false
	if first:
		return {}
	var img := Image.create(int(bounds.size.x), int(bounds.size.y), false, Image.FORMAT_RGBA8)
	for c: Dictionary in cells:
		if c.has("glow"):
			continue
		var r: Rect2 = c["r"]
		img.fill_rect(Rect2i(Vector2i(r.position - bounds.position), Vector2i(r.size)), c["c"])
	return {"tex": ImageTexture.create_from_image(img), "at": bounds.position}


func _draw_front() -> void:
	var lv: float = level() + 0.3 * _flare
	if _bed_tex != null:
		_front.draw_texture(_bed_tex, _bed_at)
	for cell: Dictionary in _bed:
		if not cell.has("glow"):
			continue
		# Cracks and coals breathe one palette step with the fire.
		var pulse: float = sin(_t * 2.1 + float(cell["glow"])) * 0.5 + 0.5
		var hot: float = pulse * 0.6 + (lv - 0.85) * 1.2
		var c: Color = cell["c"]
		if hot > 0.8:
			c = P.F5
		elif hot > 0.4:
			c = P.F4
		elif c == P.H4:
			c = P.H3
		_front.draw_rect(cell["r"], c)
	for m: Dictionary in _motes:
		if int(m["kind"]) == Kind.SMOKE:
			continue
		var age: float = 1.0 - float(m["life"]) / float(m["max"])
		var c: Color = mote_colour(int(m["kind"]), age)
		var p: Vector2 = (m["p"] as Vector2).round()
		var v: Vector2 = m["v"]
		# Fast young sparks streak a second pixel behind them.
		var sz := Vector2(1, 2) if int(m["kind"]) == Kind.SPARK and age < 0.35 and v.y < -40.0 else Vector2(1, 1)
		_front.draw_rect(Rect2(p, sz), c)
	for p: Dictionary in _pops:
		var at: Vector2 = p["p"]
		_front.draw_rect(Rect2(at + Vector2(-1, -1), Vector2(2, 2)), P.F6)
		_front.draw_rect(Rect2(at + Vector2(-2, -1), Vector2(1, 1)), P.F5)
		_front.draw_rect(Rect2(at + Vector2(1, -2), Vector2(1, 1)), P.F5)


func _draw_smoke() -> void:
	for m: Dictionary in _motes:
		if int(m["kind"]) != Kind.SMOKE:
			continue
		var age: float = 1.0 - float(m["life"]) / float(m["max"])
		var a: float = 0.5 * sin(PI * clampf(age * 1.3, 0.0, 1.0))
		var sz: float = 2.0 if age < 0.4 else 3.0
		var p: Vector2 = (m["p"] as Vector2).round()
		_smoke_layer.draw_rect(Rect2(p, Vector2(sz, sz - 1.0)), Color(mote_colour(Kind.SMOKE, age), a))
