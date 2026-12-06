class_name TitleLightsLayer
extends Node2D
## The flickering windows and lamps of the title art. [TitleLights] decides
## each light's palette steps; this node repaints the lit pixels of every
## pane, lamp and wet-road reflection with
## [code]canvas_vfx_window_flicker.gdshader[/code] (one textured rect of
## far.png per region, its light's steps passed in the rect's modulate) and
## sets each soft halo's brightness from the same steps, so glass, halo and
## reflection flicker together. The lights move on a fixed tick
## ([member tick_hz], 30 by default; the flicker stays under 3 Hz, so this
## looks the same as every frame at half the script cost); per tick ten
## flicker steps, 18 rect draws, ten halos and one or two shader
## parameters, no allocations.
## [codeblock]
## lights_layer.configure(cfg.get("lights", {}), reduced_motion, reduce_flashing, rng, art_texture)
## [/codeblock]

const SHADER: Shader = preload("res://src/ui/title/canvas_vfx_window_flicker.gdshader")

## The lights.
var lights: TitleLights
## Reduced motion slows the climbing glow and the reflections' ripple to
## this share.
var reduced_pace: float = 0.4
## Light updates per second (balance lights.tick_hz).
var tick_hz: float = 30.0

var _art: Texture2D
var _mat: ShaderMaterial
var _glows: Array[Sprite2D] = []
var _glow_scale := PackedFloat32Array()
var _t: float = 0.0
var _walker_light: int = -1
var _debug_walk: bool = false
var _due: float = 0.0


## Sets up the lights from balance.ui.title.lights [param cfg] with reduced
## motion [param reduced], Reduce flashing [param gentle], a cosmetic
## [param rng] and the title art [param art] (the pixels repainted).
func configure(cfg: Dictionary, reduced: bool, gentle: bool, rng: RandomNumberGenerator, art: Texture2D) -> void:
	_art = art
	lights = TitleLights.new(rng)
	lights.configure(cfg, reduced, gentle)
	reduced_pace = clampf(float(cfg.get("reduced_pace_scale", reduced_pace)), 0.05, 1.0)
	tick_hz = clampf(float(cfg.get("tick_hz", tick_hz)), 10.0, 240.0)
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		material = _mat
	_mat.set_shader_parameter("grain", float(cfg.get("grain_steps", 0.6)))
	_mat.set_shader_parameter("grain_rise_px_s", float(cfg.get("grain_rise_px_s", 5.0)))
	_mat.set_shader_parameter("ripple_px", float(cfg.get("ripple_px", 1.0)))
	_mat.set_shader_parameter("ripple_hz", float(cfg.get("ripple_hz", 0.35)))
	_mat.set_shader_parameter("ripple_steps", float(cfg.get("ripple_steps", 0.6)))
	_mat.set_shader_parameter("walker_head", Vector2(-1, -1))
	if _glows.is_empty():
		_build_glows()
	queue_redraw()


func _ready() -> void:
	# Debug builds: [code]--title-walker[/code] after [code]--[/code] sends
	# someone past the downstairs middle window at once (evidence frames).
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--title-walker"):
		_debug_walk = true


## Reduced motion and Reduce flashing changed in Settings: the lights take
## them at once.
func set_flags(reduced: bool, gentle: bool) -> void:
	if lights != null and (lights.reduced != reduced or lights.gentle != gentle):
		lights.configure({}, reduced, gentle)


func _process(delta: float) -> void:
	if lights == null:
		return
	_due += delta
	# A tenth early, so 60 fps ticks every other frame despite rounding.
	if _due < 0.9 / tick_hz:
		return
	var dt: float = _due
	_due = 0.0
	if _debug_walk and lights.walker_light() < 0:
		lights.start_walk(7, 1.0)
	lights.step(dt)
	_t += dt * (reduced_pace if lights.reduced else 1.0)
	_mat.set_shader_parameter("t", _t)
	var w: int = lights.walker_light()
	if w >= 0 or _walker_light >= 0:
		if w != _walker_light:
			_walker_light = w
			if w >= 0:
				var r: Rect2 = TitleLights.REGIONS[TitleLights.REGION_LIGHT.find(w)]
				_mat.set_shader_parameter("walker_pane", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		_mat.set_shader_parameter("walker_head", lights.walker())
	for i: int in _glows.size():
		var g: Sprite2D = _glows[i]
		g.modulate.a = lights.glow_alpha(i)
		# The halo breathes a little with the flame as well as brightening.
		g.scale = Vector2.ONE * (_glow_scale[i] * (1.0 + 0.04 * lights.steps(i)))
	queue_redraw()


func _draw() -> void:
	if lights == null or _art == null:
		return
	for r: int in TitleLights.REGIONS.size():
		var rect: Rect2 = TitleLights.REGIONS[r]
		var s: float = clampf(lights.region_steps(r), -4.0, 4.0)
		draw_texture_rect_region(_art, rect, rect, Color(0.5 + s / 8.0, float(TitleLights.REGION_REFLECTS[r]), 0.0, 1.0))


func _build_glows() -> void:
	var tex: GradientTexture2D = glow_texture(64)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_scale.resize(TitleLights.GLOWS.size())
	for i: int in TitleLights.GLOWS.size():
		var l: Vector3 = TitleLights.GLOWS[i]
		var s := Sprite2D.new()
		s.texture = tex
		s.material = add
		s.position = Vector2(l.x, l.y)
		_glow_scale[i] = l.z * 2.0 / 64.0
		s.scale = Vector2.ONE * _glow_scale[i]
		s.modulate = Color(UiPalette.HEARTH_4, lights.glow_alpha_base)
		# Soft light, not pixel art: filter it so the falloff is smooth at
		# full resolution instead of 64 blocky steps.
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(s)
		_glows.append(s)


## A soft round light texture (runtime lights may be soft: art bible 4.6
## rule 5) [param size] px across.
static func glow_texture(size: int) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	g.add_point(0.35, Color(1, 1, 1, 0.35))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = size
	t.height = size
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t
