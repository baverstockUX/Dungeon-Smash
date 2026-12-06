class_name EnemyVisual
extends Node2D
## The look of one enemy: the sprite from [SpriteLibrary] when art exists,
## otherwise [ProceduralEnemyArt]; both share one [code]enemy_fx[/code]
## ShaderMaterial for the hit flash (Candle, 0.12 s), the tell flash (Candle
## for 2 frames, art bible 4.3), the elite Gold rim pulse (1 Hz), status tints
## and the death dissolve. Flip with [method set_facing].

const FX_SHADER: Shader = preload("res://src/gameplay/enemies/visuals/enemy_fx.gdshader")
const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

## The sprite when art exists, else null.
var sprite: AnimatedSprite2D = null
## The procedural fallback when there is no art, else null.
var art: ProceduralEnemyArt = null
var material_fx: ShaderMaterial = null
var elite_rim: bool = false
var _flash_left: float = 0.0
var _flash_frames: int = 0
var _flash_color: Color = P.CANDLE
var _anim: StringName = &""
var _t: float = 0.0
var _base_tint: Color = Color.WHITE
var _base_tint_amount: float = 0.0
var _status_tint: Color = Color.WHITE
var _status_tint_amount: float = 0.0


## Builds the look for [param def]; [param use_art] false forces the fallback.
func build(def: EnemyDef, use_art: bool = true) -> void:
	material_fx = ShaderMaterial.new()
	material_fx.shader = FX_SHADER
	material_fx.set_shader_parameter(&"flash_color", P.CANDLE)
	material_fx.set_shader_parameter(&"outline_color", P.GOLD)
	material_fx.set_shader_parameter(&"dissolve_edge", P.FLAME)
	if use_art:
		sprite = SpriteLibrary.make_sprite(def.art_id)
	if sprite != null:
		sprite.material = material_fx
		sprite.centered = true
		add_child(sprite)
	else:
		art = ProceduralEnemyArt.new()
		art.archetype = def.id
		art.act = def.home_act
		art.elite = def.is_elite()
		art.body_size = def.body_size
		art.material = material_fx
		add_child(art)
	elite_rim = def.is_elite()
	match String(def.param("tint", "")):
		"ember":
			_base_tint = P.HEARTH[3]
			_base_tint_amount = 0.55
	_apply_tint()


## True when real art is shown.
func has_art() -> bool:
	return sprite != null


## Faces right (1) or left (-1).
func set_facing(f: int) -> void:
	scale.x = float(f)


## Plays [param anim]. With [param length_s] > 0 a non-looping animation
## that is longer than that is sped up to fit it; a shorter one plays at its
## authored frame times (sprite.json frame_ms) and holds its last frame, the
## tell glint, for the rest (tells match their data time).
func play(anim: StringName, length_s: float = -1.0) -> void:
	if anim == _anim:
		return
	_anim = anim
	if sprite != null:
		var frames: SpriteFrames = sprite.sprite_frames
		var use: StringName = anim if frames.has_animation(anim) else &"idle"
		sprite.speed_scale = 1.0
		if length_s > 0.0 and frames.has_animation(use) and not frames.get_animation_loop(use):
			var n: int = frames.get_frame_count(use)
			var natural: float = float(n) / maxf(0.001, frames.get_animation_speed(use))
			if natural > length_s:
				sprite.speed_scale = natural / length_s
		sprite.play(use)
	elif art != null:
		art.play(anim)


## Current animation.
func current() -> StringName:
	return _anim


## A flash of [param color] for [param seconds].
func flash(color: Color, seconds: float) -> void:
	_flash_color = color
	_flash_left = maxf(_flash_left, seconds)
	_flash_frames = 0


## A flash of [param color] for exactly [param frames] rendered frames (tell flash).
func flash_frames(color: Color, frames: int) -> void:
	_flash_color = color
	_flash_frames = frames
	_flash_left = 0.0


## A status tint (frost blue, daze gold); amount 0 clears.
func set_status_tint(color: Color, amount: float) -> void:
	_status_tint = color
	_status_tint_amount = amount
	_apply_tint()


## Dissolve 0 (whole) to 1 (gone).
func set_dissolve(v: float) -> void:
	material_fx.set_shader_parameter(&"dissolve", clampf(v, 0.0, 1.0))


## Pauses or resumes sprite animation (hit-stop).
func set_paused(paused: bool) -> void:
	if sprite != null:
		if paused:
			sprite.pause()
		elif not sprite.is_playing() and sprite.frame < sprite.sprite_frames.get_frame_count(sprite.animation) - 1:
			sprite.play()


## Per frame update; [param delta] is world time (0 during hit-stop).
func tick(delta: float) -> void:
	_t += delta
	if art != null:
		art.advance(delta)
	var amount: float = 0.0
	if _flash_frames > 0:
		_flash_frames -= 1
		amount = 1.0
	elif _flash_left > 0.0:
		_flash_left -= maxf(delta, 1.0 / 60.0)
		amount = 1.0
	material_fx.set_shader_parameter(&"flash_color", _flash_color)
	material_fx.set_shader_parameter(&"flash_amount", amount)
	if elite_rim:
		material_fx.set_shader_parameter(&"outline_amount", 0.55 + 0.45 * sin(_t * TAU))


func _apply_tint() -> void:
	if _status_tint_amount > 0.0:
		material_fx.set_shader_parameter(&"tint_color", _status_tint)
		material_fx.set_shader_parameter(&"tint_amount", _status_tint_amount)
	else:
		material_fx.set_shader_parameter(&"tint_color", _base_tint)
		material_fx.set_shader_parameter(&"tint_amount", _base_tint_amount)
