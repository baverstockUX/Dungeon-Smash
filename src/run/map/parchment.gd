class_name Parchment
extends ColorRect
## A ColorRect painted as aged parchment with burnt edges by
## parchment.gdshader. Noise comes from [FastNoiseLite] images made
## synchronously (no threads on the web build).
##
## Usage:
## [codeblock]
## var paper := Parchment.new()
## add_child(paper)
## paper.setup(Vector2(456, 600), 1234)
## [/codeblock]

const SHADER: Shader = preload("res://src/run/map/parchment.gdshader")
const NOISE_PX: int = 256

var _mat: ShaderMaterial
var _t: float = 0.0


## Sizes the sheet and seeds its look ([param look_seed] only changes appearance).
func setup(sheet_size: Vector2, look_seed: int, burn_px: float = 14.0) -> void:
	size = sheet_size
	custom_minimum_size = sheet_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"noise_a", _noise(look_seed, 0.012, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 4))
	_mat.set_shader_parameter(&"noise_b", _noise(look_seed + 7, 0.03, FastNoiseLite.TYPE_PERLIN, 3))
	_mat.set_shader_parameter(&"rect_size", sheet_size)
	_mat.set_shader_parameter(&"burn_px", burn_px)
	material = _mat


func _process(delta: float) -> void:
	if _mat != null:
		_t += delta
		_mat.set_shader_parameter(&"time_s", _t)


static func _noise(noise_seed: int, freq: float, kind: FastNoiseLite.NoiseType, octaves: int) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = noise_seed & 0x7FFFFFFF
	n.noise_type = kind
	n.frequency = freq
	n.fractal_octaves = octaves
	var img: Image = n.get_seamless_image(NOISE_PX, NOISE_PX, false, false, 0.1, true)
	return ImageTexture.create_from_image(img)
