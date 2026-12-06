class_name RainLayer
extends Control
## The rain over the title art, drawn as pixel art: every streak, splash and
## drip is rasterised in a 640 x 360 SubViewport (one texel per art pixel)
## and scaled up with nearest filtering, so the lines stay crisp on any
## window instead of turning into thin smooth strokes.
##
## Three depth layers slanted by a gently gusting wind (fine distant
## streaks that fade in the air, mid drops that splash on the ground and on
## the window sills, a few heavy near drops), drips that swell under the
## eaves and fall, puddle ripples, a faint dithered mist band along the
## ground, drops that turn warm as they pass the lit windows, and a rare
## distant lightning flicker that lifts the night colours of the art by
## palette steps ([StormClock], [RainModel]). Reduced motion (Settings,
## Reduce motion, or the system's preference) thins and slows the rain,
## drops the splashes and stills the gusts ([method RainModel.motion]);
## Reduce flashing turns the lightning off. Both apply live.
##
## Debug builds take [code]--title-shot=<png prefix>[/code],
## [code]--title-shot-frames=<n>[/code] and [code]--title-lightning[/code]
## after [code]--[/code] to save evidence frames and quit; the lightning flag
## alone strikes every few seconds (for recordings).

## Lightning struck (the title answers with distant thunder).
signal lightning_struck

const LIFT_SHADER: Shader = preload("res://src/ui/title/canvas_vfx_lightning_lift.gdshader")
const MIST_SHADER: Shader = preload("res://src/ui/title/canvas_vfx_rain_mist.gdshader")
## Streak length in px per layer (far, mid, near).
const LENGTHS: Array[float] = [5.0, 8.0, 13.0]
## Fall speed per layer as a multiple of [member speed].
const SPEEDS: Array[float] = [0.8, 1.25, 1.9]
## Streak colours per layer: cold, warm (in front of a lit window), and
## during a lightning flicker. Opaque palette entries: depth reads from
## length, speed and value (Steel far, Damp mid, Frost near), not from blur
## or transparency.
const COLD: Array[Color] = [Color("#2F5470"), Color("#4C7F94"), Color("#7FB3B8")]
const WARM: Array[Color] = [Color("#A84A18"), Color("#E07B23"), Color("#FFB54D")]
const LIT: Array[Color] = [Color("#4C7F94"), Color("#7FB3B8"), Color("#C2E3DC")]
const ICE := Color("#C2E3DC")
const FROST := Color("#7FB3B8")
const DAMP := Color("#4C7F94")
const STEEL := Color("#2F5470")
const GOLD := Color("#FFB54D")
const FLAME := Color("#E07B23")
## Gravity on falling eave drips, px per second squared.
const DRIP_GRAVITY: float = 520.0
## Splash kinds.
enum Splash { SMALL, HEAVY, RIPPLE }

## Total drops across the three layers (balance.ui.title.rain_drops).
var drops: int = 300:
	set(v):
		drops = v
		_dirty = true
## Fall speed of mid drops in px per second / 1.25 (balance rain_speed_px_s).
var speed: float = 260.0
## Horizontal drift per px of fall (the wind).
var slant: float = 0.28
## Fewer, slower drops, no splashes, no gusts.
var reduced_motion: bool = false:
	set(v):
		reduced_motion = v
		_dirty = true
## Lightning may flicker (false under Reduce flashing).
var allow_flashes: bool = true:
	set(v):
		allow_flashes = v
		_dirty = true
## Seconds between strikes [min, max].
var lightning_s: Vector2 = Vector2(22.0, 55.0)
## Share of the drops kept under reduced motion.
var reduced_scale: float = 0.4
## Fall speed multiplier under reduced motion.
var reduced_speed: float = 0.55
## Distance between eave drips in px.
var drip_spacing: float = 9.0
## The title art the lightning lifts (a TextureRect showing far.png at 1:1).
var sky_art: CanvasItem

var _rng: RandomNumberGenerator
var _dirty: bool = true
var _vp: SubViewport
var _canvas: Node2D
var _mist_mat: ShaderMaterial
var _lift_mat: ShaderMaterial
var _art_material: Material
var _storm: StormClock
var _lift: int = 0
var _mask: PackedByteArray
var _t: float = 0.0
var _wind: float = 0.28
# Drops as parallel arrays: x, y, speed, end y (negative: fades in the air
# at that depth), layer, 1 when aimed at a sill.
var _x := PackedFloat32Array()
var _y := PackedFloat32Array()
var _v := PackedFloat32Array()
var _end := PackedFloat32Array()
var _layer := PackedByteArray()
var _sill := PackedByteArray()
var _splashes: Array[Dictionary] = []
var _drips: Array[Dictionary] = []
var _shot: Dictionary = {}
var _demo_strike_s: float = -1.0
var _motion: Dictionary = RainModel.motion(false)


## Applies balance.ui.title [param cfg] and the accessibility flags.
## [param rng] is a cosmetic stream (a fixed-seed one is made when null).
func configure(cfg: Dictionary, reduced: bool, flashes: bool, rng: RandomNumberGenerator = null) -> void:
	drops = int(cfg.get("rain_drops", drops))
	speed = float(cfg.get("rain_speed_px_s", speed))
	slant = float(cfg.get("rain_slant", slant))
	reduced_scale = float(cfg.get("rain_reduced_scale", reduced_scale))
	reduced_speed = float(cfg.get("rain_reduced_speed_scale", reduced_speed))
	drip_spacing = float(cfg.get("rain_drip_spacing_px", drip_spacing))
	var ls: Variant = cfg.get("lightning_s", [])
	if ls is Array and (ls as Array).size() >= 2:
		lightning_s = Vector2(float(ls[0]), float(ls[1]))
	reduced_motion = reduced
	allow_flashes = flashes
	if rng != null:
		_rng = rng


## The wind now: the slant with its gust (horizontal px per px of fall,
## positive leaning left). The title smoke drifts with it.
func wind() -> float:
	return _wind


## How far lightning lifts the sky now (0 none, 1 half a step, 2 a step).
func lift_level() -> int:
	return _lift


## Starts a lightning strike now (if flashes are allowed).
func strike_now() -> void:
	if _storm != null:
		_storm.strike()
		lightning_struck.emit()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_read_shot_args()
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	# The viewport's texture holds colour already multiplied by alpha (the
	# faint mist), so it is laid over the art with premultiplied blending.
	var premult := CanvasItemMaterial.new()
	premult.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	holder.material = premult
	add_child(holder)
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.gui_disable_input = true
	_vp.size = Vector2i(RainModel.SCREEN)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	holder.add_child(_vp)
	var mist := ColorRect.new()
	mist.position = Vector2(0, 266)
	mist.size = Vector2(640, 60)
	_mist_mat = ShaderMaterial.new()
	_mist_mat.shader = MIST_SHADER
	_mist_mat.set_shader_parameter("size_px", mist.size)
	mist.material = _mist_mat
	_vp.add_child(mist)
	_canvas = Node2D.new()
	_canvas.draw.connect(_draw_rain)
	_vp.add_child(_canvas)
	_lift_mat = ShaderMaterial.new()
	_lift_mat.shader = LIFT_SHADER
	_mask = RainModel.warm_mask()


func _rebuild() -> void:
	_dirty = false
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = 1234567
	_motion = RainModel.motion(reduced_motion, reduced_scale, reduced_speed)
	var counts: Array[int] = RainModel.layer_counts(drops, reduced_motion, reduced_scale)
	var n: int = counts[0] + counts[1] + counts[2]
	# Packed arrays are values: each is resized in place.
	_x.resize(n)
	_y.resize(n)
	_v.resize(n)
	_end.resize(n)
	_layer.resize(n)
	_sill.resize(n)
	var i: int = 0
	for layer: int in 3:
		for k: int in counts[layer]:
			_layer[i] = layer
			_respawn(i, true)
			i += 1
	_drips.clear()
	for p: Vector2 in RainModel.drip_points(drip_spacing, _rng):
		_drips.append({"home": p, "y": p.y, "vy": 0.0, "fall": false, "t": _rng.randf_range(0.0, 2.0), "hang": _rng.randf_range(0.8, 2.6)})
	_storm = StormClock.new(lightning_s, allow_flashes, _rng)


## Puts drop [param i] back above the screen (anywhere on it when
## [param scatter], for the first frame) with a new speed and end.
func _respawn(i: int, scatter: bool) -> void:
	var layer: int = _layer[i]
	var y: float = _rng.randf_range(-10.0, RainModel.SCREEN.y) if scatter else -LENGTHS[layer] - _rng.randf_range(0.0, 40.0)
	# Spawn wide on the windward side so the slant never leaves a gap.
	var x: float = _rng.randf_range(-16.0, RainModel.SCREEN.x + RainModel.SCREEN.y * slant)
	_x[i] = x
	_y[i] = y
	_v[i] = speed * float(_motion["speed"]) * SPEEDS[layer] * _rng.randf_range(0.9, 1.12)
	var x_land: float = x - (300.0 - y) * slant
	if layer == RainModel.Layer.FAR:
		_end[i] = -RainModel.fade_y(x_land, _rng.randf())
	else:
		_end[i] = RainModel.landing_y(layer, x_land, _rng.randf(), _rng.randf())
	_sill[i] = 1 if layer == RainModel.Layer.MID and absf(RainModel.sill_y(x_land) - _end[i]) < 0.5 else 0
	if scatter and absf(_end[i]) < y:
		_y[i] = _rng.randf_range(-10.0, absf(_end[i]))


func _process(delta: float) -> void:
	if _vp == null:
		return
	if _dirty:
		_rebuild()
	_t += delta
	# Gusts: the wind leans a little harder now and then.
	_wind = slant * (1.0 + RainModel.gust(_t, not bool(_motion["gusts"])))
	for i: int in _x.size():
		var dy: float = _v[i] * delta
		var y: float = _y[i] + dy
		var x: float = _x[i] - dy * _wind
		_y[i] = y
		_x[i] = x
		var end: float = _end[i]
		if end < 0.0:
			if y > -end:
				_respawn(i, false)
			continue
		if y >= end:
			if _sill[i] == 1 and absf(RainModel.sill_y(x) - end) > 0.5:
				# Blown past its sill by a gust: fall on to the ground.
				_sill[i] = 0
				_end[i] = RainModel.landing_y(RainModel.Layer.MID, x, _rng.randf(), 1.0)
			else:
				_splash(Vector2(floorf(x), end), _layer[i])
				_respawn(i, false)
	_step_drips(delta)
	for s: Dictionary in _splashes:
		s["age"] = float(s["age"]) + delta
	_splashes = _splashes.filter(func(s: Dictionary) -> bool: return float(s["age"]) < _splash_life(int(s["kind"])))
	var lift: int = _storm.step(delta)
	if _storm.struck:
		lightning_struck.emit()
	if lift != _lift:
		_set_lift(lift)
	_mist_mat.set_shader_parameter("t", _t)
	_mist_mat.set_shader_parameter("flash", 0.5 * float(_lift))
	_canvas.queue_redraw()
	if not _shot.is_empty():
		_step_shot(delta)
	if _demo_strike_s > 0.0:
		_demo_strike_s -= delta
		if _demo_strike_s <= 0.0:
			strike_now()
			_demo_strike_s = 4.0


func _splash_life(kind: int) -> float:
	return RainModel.SPLASH_FRAME_S * float(RainModel.SPLASH_FRAMES) * (2.0 if kind == Splash.RIPPLE else 1.0)


func _splash(at: Vector2, layer: int) -> void:
	if _splashes.size() >= 90 or not bool(_motion["splashes"]):
		return
	var kind: int = Splash.HEAVY if layer == RainModel.Layer.NEAR else Splash.SMALL
	if at.y > 305.0 and _rng.randf() < 0.45:
		kind = Splash.RIPPLE
	_splashes.append({"p": at, "age": 0.0, "kind": kind, "warm": RainModel.is_warm(_mask, at)})


func _step_drips(delta: float) -> void:
	for d: Dictionary in _drips:
		var home: Vector2 = d["home"]
		if not bool(d["fall"]):
			d["t"] = float(d["t"]) + delta
			if float(d["t"]) >= float(d["hang"]):
				d["fall"] = true
				d["y"] = home.y + 1.0
				d["vy"] = 0.0
			continue
		d["vy"] = float(d["vy"]) + DRIP_GRAVITY * delta
		d["y"] = float(d["y"]) + float(d["vy"]) * delta
		var sill: float = RainModel.sill_y(home.x)
		var land: float = sill if sill > home.y else RainModel.ground_y(home.x) + 2.0
		if float(d["y"]) >= land:
			_splash(Vector2(home.x, land), RainModel.Layer.MID)
			d["fall"] = false
			d["t"] = 0.0
			d["hang"] = _rng.randf_range(0.9, 2.8)


func _set_lift(level: int) -> void:
	_lift = level
	if sky_art == null:
		return
	if level > 0:
		if sky_art.material != _lift_mat:
			_art_material = sky_art.material
			sky_art.material = _lift_mat
		_lift_mat.set_shader_parameter("level", level)
	else:
		sky_art.material = _art_material


func _draw_rain() -> void:
	# One batched call for every streak: a colour per segment.
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var heads := PackedVector2Array()
	for i: int in _x.size():
		var layer: int = _layer[i]
		var len: float = LENGTHS[layer]
		var head := Vector2(floorf(_x[i]) + 0.5, floorf(_y[i]) + 0.5)
		if head.y < -len or head.x < -len or head.x > RainModel.SCREEN.x + len:
			continue
		var tail := head + Vector2(roundf(len * _wind), -len)
		var c: Color = LIT[layer] if _lift > 0 else (WARM[layer] if RainModel.is_warm(_mask, head) else COLD[layer])
		pts.append(tail)
		pts.append(head)
		cols.append(c)
		if layer == RainModel.Layer.NEAR:
			# Heavy drops: two pixels wide with a bright head.
			pts.append(tail + Vector2(1, 0))
			pts.append(head + Vector2(1, 0))
			cols.append(c)
			heads.append(head)
	if not pts.is_empty():
		_canvas.draw_multiline_colors(pts, cols, -1.0)
	for h: Vector2 in heads:
		_canvas.draw_rect(Rect2(h - Vector2(0.5, 0.5), Vector2(2, 1)), ICE)
	for d: Dictionary in _drips:
		var home: Vector2 = d["home"]
		if bool(d["fall"]):
			var tall: float = 3.0 if float(d["vy"]) > 160.0 else 2.0
			_canvas.draw_rect(Rect2(home.x, floorf(float(d["y"])), 1, tall), FROST)
		elif float(d["t"]) > float(d["hang"]) * 0.45:
			# A swelling bead under the eave.
			_canvas.draw_rect(Rect2(home.x, home.y, 1, 1), FROST)
			if float(d["t"]) > float(d["hang"]) * 0.8:
				_canvas.draw_rect(Rect2(home.x, home.y + 1, 1, 1), ICE)
	for s: Dictionary in _splashes:
		_draw_splash(s)


func _draw_splash(s: Dictionary) -> void:
	var p: Vector2 = s["p"]
	var kind: int = s["kind"]
	var warm: bool = s["warm"]
	var age: float = float(s["age"]) / (2.0 if kind == Splash.RIPPLE else 1.0)
	var f: int = RainModel.splash_frame(age)
	if f < 0:
		return
	var hi: Color = GOLD if warm else ICE
	var mid: Color = FLAME if warm else FROST
	var lo: Color = FLAME if warm else DAMP
	match kind:
		Splash.SMALL:
			match f:
				0:
					_px(p + Vector2(0, -1), hi)
				1:
					_px(p + Vector2(-1, -1), mid)
					_px(p + Vector2(1, -1), mid)
					_px(p, lo)
				2:
					_px(p + Vector2(-2, -2), lo)
					_px(p + Vector2(2, -2), lo)
		Splash.HEAVY:
			match f:
				0:
					_canvas.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), hi)
				1:
					_px(p + Vector2(-2, -1), mid)
					_px(p + Vector2(2, -1), mid)
					_px(p + Vector2(-1, -2), hi)
					_px(p + Vector2(1, -2), hi)
				2:
					_px(p + Vector2(-3, -2), lo)
					_px(p + Vector2(3, -2), lo)
					_px(p + Vector2(-2, -3), lo)
					_px(p + Vector2(2, -3), lo)
		Splash.RIPPLE:
			match f:
				0:
					_px(p, mid)
				1:
					_canvas.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), lo)
				2:
					_px(p + Vector2(-2, 0), STEEL if not warm else lo)
					_px(p + Vector2(2, 0), STEEL if not warm else lo)


func _px(p: Vector2, c: Color) -> void:
	_canvas.draw_rect(Rect2(p, Vector2.ONE), c)


# --- Debug evidence frames ------------------------------------------------------

func _read_shot_args() -> void:
	if not OS.is_debug_build():
		return
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--title-shot="):
			_shot["prefix"] = a.trim_prefix("--title-shot=")
		elif a.begins_with("--title-shot-frames="):
			_shot["frames"] = int(a.trim_prefix("--title-shot-frames="))
		elif a == "--title-lightning":
			_shot["lightning"] = true
	if not _shot.has("prefix"):
		# Lightning alone: a strike every few seconds, for recordings.
		_demo_strike_s = 3.0 if _shot.has("lightning") else -1.0
		_shot.clear()
		return
	_shot["wait"] = 2.0
	_shot["taken"] = 0
	_shot["busy"] = false


func _step_shot(delta: float) -> void:
	if bool(_shot["busy"]):
		return
	_shot["wait"] = float(_shot["wait"]) - delta
	var n: int = int(_shot.get("frames", 6))
	var taken: int = int(_shot["taken"])
	if bool(_shot.get("lightning", false)) and taken == n / 2 and float(_shot["wait"]) <= 0.08 and float(_shot["wait"]) + delta > 0.08:
		strike_now()
	if float(_shot["wait"]) > 0.0:
		return
	_shot["busy"] = true
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s_%02d.png" % [str(_shot["prefix"]), taken])
	print("title shot saved: %s_%02d.png" % [str(_shot["prefix"]), taken])
	_shot["taken"] = taken + 1
	_shot["wait"] = 0.12
	_shot["busy"] = false
	if taken + 1 >= n:
		get_tree().quit()
