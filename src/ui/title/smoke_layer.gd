class_name SmokeLayer
extends SubViewportContainer
## The chimney smoke over the title art: a [SmokePlume] drawn by
## [code]canvas_vfx_chimney_smoke.gdshader[/code] into a SubViewport of
## [constant AREA] (one texel per art pixel, around and above the chimney)
## and scaled up with nearest filtering, as the rain is, so it is crisp
## pixel art on the art's own grid at any window size and the shader runs
## once per art pixel rather than once per screen pixel. The wind and the
## lightning come from the title's rain ([member rain]): gusts that lean the
## rain lean the smoke, and a strike lifts its tones with the sky.
##
## The plume moves on a fixed tick ([member tick_hz], 30 by default: smoke
## this slow looks the same, at half the script cost of every frame at
## 60 fps) and the viewport only redraws on a tick. Per tick: one plume
## step over 48 puffs and two or three shader parameters, no allocations.
## [codeblock]
## smoke.rain = rain_layer
## smoke.configure(cfg.get("smoke", {}), reduced_motion, rng, art_texture)
## [/codeblock]

const SHADER: Shader = preload("res://src/ui/title/canvas_vfx_chimney_smoke.gdshader")
## The rect the smoke may fill (art px): the plume leans left with the wind.
const AREA := Rect2(40, 0, 140, 70)
## Wind used before the rain has blown (the rain's resting slant).
const CALM_WIND: float = 0.24

## Where the wind and the lightning lift come from; null: a steady breeze
## and no lift.
var rain: RainLayer
## The puffs.
var plume: SmokePlume
## Plume updates per second (balance smoke.tick_hz).
var tick_hz: float = 30.0

var _vp: SubViewport
var _mat: ShaderMaterial
var _t: float = 0.0
var _lift: int = 0
var _due: float = 0.0


## Sets up the plume from balance.ui.title.smoke [param cfg] with reduced
## motion [param reduced], a cosmetic [param rng] and the title art
## [param art] (the chimney and roof are drawn in front of the smoke), and
## runs it for a while so the plume is already up.
func configure(cfg: Dictionary, reduced: bool, rng: RandomNumberGenerator, art: Texture2D) -> void:
	plume = SmokePlume.new(rng)
	plume.configure(cfg, reduced)
	plume.prewarm(plume.life_s * 1.2, CALM_WIND)
	tick_hz = clampf(float(cfg.get("tick_hz", tick_hz)), 10.0, 240.0)
	_build()
	_mat.set_shader_parameter("art", art)
	_mat.set_shader_parameter("origin_px", AREA.position)
	_mat.set_shader_parameter("size_px", AREA.size)
	_mat.set_shader_parameter("billow_rise_px_s", plume.rise_px_s * 0.8)
	_mat.set_shader_parameter("mouth_a", SmokePlume.MOUTHS[0])
	_mat.set_shader_parameter("mouth_b", SmokePlume.MOUTHS[1])
	_mat.set_shader_parameter("puffs", plume.puffs)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## Reduced motion on or off, live: the plume slows to its reduced pace.
func set_reduced_motion(on: bool) -> void:
	if plume != null:
		plume.reduced = on


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func _build() -> void:
	if _vp != null:
		return
	position = AREA.position
	size = AREA.size
	stretch = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The smoke is opaque or clear per pixel; premultiplied blending keeps
	# the clear texels clear (as the rain's viewport does).
	var premult := CanvasItemMaterial.new()
	premult.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = premult
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.gui_disable_input = true
	_vp.size = Vector2i(AREA.size)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	var rect := ColorRect.new()
	rect.size = AREA.size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	rect.material = _mat
	_vp.add_child(rect)


func _process(delta: float) -> void:
	if plume == null:
		return
	var lift: int = rain.lift_level() if rain != null else 0
	if lift != _lift:
		_lift = lift
		_mat.set_shader_parameter("lift", lift)
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_due += delta
	# A tenth early, so 60 fps ticks every other frame despite rounding.
	if _due < 0.9 / tick_hz:
		return
	var dt: float = _due
	_due = 0.0
	var wind: float = rain.wind() if rain != null else CALM_WIND
	plume.step(dt, wind)
	# The billows ride up at the plume's own pace (slower when reduced).
	_t += dt * (plume.reduced_speed if plume.reduced else 1.0)
	_mat.set_shader_parameter("puffs", plume.puffs)
	_mat.set_shader_parameter("t", _t)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
