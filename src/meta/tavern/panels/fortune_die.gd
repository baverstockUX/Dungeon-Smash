class_name FortuneDie
extends Control
## Ysolde's d20, drawn: a velvet icosahedron silhouette with gold numerals
## that tumbles across the cloth, bounces, squashes on each landing and
## settles on the rolled face (tavern-hub.md, Fortune Roll presentation).
## A natural 20 flashes gold with a ring of sparks; a natural 1 cracks.
##
## Presentation only: the number is decided by [FortuneSession] before
## [method throw] is called. The flicker of faces during the tumble uses a
## cosmetic generator.
##
## Usage:
## [codeblock]
## var die := FortuneDie.new()
## die.tumble_s = 1.2
## die.landed.connect(_on_landed)
## die.throw(17, Rng.streams.cosmetic())
## [/codeblock]

## The die came to rest showing its final face.
signal landed(face: int)
## The die struck the cloth (for a knock sound).
signal bounced

const P = preload("res://src/meta/tavern/tavern_palette.gd")
const RADIUS: float = 34.0
const FACES: int = 20

## Seconds from throw to rest.
var tumble_s: float = 1.2
## Bounces before it settles.
var bounces: int = 3
## Face changes per second while tumbling.
var face_flicker_hz: float = 14.0

var _face: int = 20
var _final: int = 20
var _rolling: bool = false
var _t: float = 0.0
var _flicker_t: float = 0.0
var _rng: RandomNumberGenerator
var _pos: Vector2 = Vector2.ZERO
var _spin: float = 0.0
var _squash: float = 1.0
var _flash: float = 0.0
var _crack: bool = false
var _glow: float = 0.0
var _last_bounce: int = 0
var _idle_t: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(200, 170)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pos = _rest()


## Throws the die so that it lands on [param face] (1 to 20).
func throw(face: int, rng: RandomNumberGenerator) -> void:
	_final = clampi(face, 1, FACES)
	_rng = rng
	_rolling = true
	_t = 0.0
	_flicker_t = 0.0
	_flash = 0.0
	_crack = false
	_glow = 0.0
	_last_bounce = 0
	_face = _rng.randi_range(1, FACES)


## Shows [param face] at rest with no animation (a reloaded result).
func show_face(face: int) -> void:
	_final = clampi(face, 1, FACES)
	_face = _final
	_rolling = false
	_pos = _rest()
	_spin = 0.0
	_squash = 1.0
	_crack = _final == 1
	_glow = 1.0 if _final == FACES else 0.0
	queue_redraw()


## True while the die is in the air.
func is_rolling() -> bool:
	return _rolling


## Skips the rest of the tumble.
func finish_now() -> void:
	if _rolling:
		_t = tumble_s


func _rest() -> Vector2:
	return Vector2(size.x * 0.5, size.y - RADIUS - 14.0) if size.x > 0.0 else Vector2(100, 122)


func _process(delta: float) -> void:
	_idle_t += delta
	if _rolling:
		_t += delta
		var k: float = clampf(_t / maxf(tumble_s, 0.01), 0.0, 1.0)
		var rest: Vector2 = _rest()
		var start := Vector2(rest.x - size.x * 0.42, rest.y - 90.0)
		# Horizontal travel eases out; height is a run of shrinking arcs.
		var ex: float = 1.0 - pow(1.0 - k, 3.0)
		_pos.x = lerpf(start.x, rest.x, ex)
		var seg: float = k * float(bounces + 1)
		var idx: int = mini(int(seg), bounces)
		var local: float = seg - float(idx)
		var height: float = 90.0 * pow(0.38, float(idx))
		if idx == 0:
			_pos.y = lerpf(start.y, rest.y, local * local)
		else:
			_pos.y = rest.y - height * 4.0 * local * (1.0 - local)
		if idx > _last_bounce:
			_last_bounce = idx
			_squash = 0.72
			bounced.emit()
		_spin = (1.0 - ex) * TAU * 3.0
		_flicker_t += delta
		var step: float = 1.0 / maxf(face_flicker_hz * (1.0 - k * 0.7), 1.0)
		if _flicker_t >= step:
			_flicker_t = 0.0
			_face = _rng.randi_range(1, FACES)
		if k >= 1.0:
			_rolling = false
			_pos = rest
			_spin = 0.0
			_face = _final
			_squash = 0.7
			_crack = _final == 1
			if _final == FACES:
				_flash = 1.0
			landed.emit(_final)
	_squash = move_toward(_squash, 1.0, delta * 3.0)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 1.4)
		_glow = minf(1.0, _glow + delta * 2.0)
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = _pos
	if not _rolling:
		c.y += sin(_idle_t * 2.0) * 0.5
	# Shadow on the cloth.
	var rest: Vector2 = _rest()
	var lift: float = clampf((rest.y - _pos.y) / 90.0, 0.0, 1.0)
	_ellipse(Vector2(c.x, rest.y + RADIUS - 2.0), RADIUS * (0.9 - lift * 0.4), 5.0, Color(P.N1, 0.55 - lift * 0.3))
	if _glow > 0.0:
		for i: int in 3:
			draw_circle(c, RADIUS + 10.0 + float(i) * 7.0, Color(P.H5, 0.10 * _glow))
	var sx: float = 1.0 + (1.0 - _squash) * 0.6
	var sy: float = _squash
	var xf := Transform2D(_spin, Vector2(sx, sy), 0.0, c + Vector2(0, RADIUS * (1.0 - sy)))
	draw_set_transform_matrix(xf)
	var hexagon := PackedVector2Array()
	for i: int in 6:
		var a: float = TAU * float(i) / 6.0 - PI / 2.0
		hexagon.append(Vector2(cos(a), sin(a)) * RADIUS)
	var outline := PackedVector2Array()
	for v: Vector2 in hexagon:
		outline.append(v * 1.08)
	draw_colored_polygon(outline, P.N1)
	draw_colored_polygon(hexagon, P.V2)
	# Facets: the central face and its three neighbours, lit from the hearth side.
	var tri := PackedVector2Array([Vector2(0, -RADIUS * 0.62), Vector2(RADIUS * 0.56, RADIUS * 0.36), Vector2(-RADIUS * 0.56, RADIUS * 0.36)])
	draw_colored_polygon(PackedVector2Array([hexagon[0], hexagon[1], tri[1], tri[0]]), P.V4)
	draw_colored_polygon(PackedVector2Array([hexagon[0], tri[0], tri[2], hexagon[5]]), P.V3)
	draw_colored_polygon(PackedVector2Array([hexagon[2], hexagon[3], tri[2], tri[1]]), P.V2)
	draw_colored_polygon(PackedVector2Array([hexagon[3], hexagon[4], tri[2]]), P.V1)
	draw_colored_polygon(PackedVector2Array([hexagon[1], hexagon[2], tri[1]]), P.V3)
	draw_colored_polygon(tri, P.V4.lerp(P.V5, 0.35))
	var edge := Color(P.V6, 0.55)
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), edge, 1.0)
	for i: int in 6:
		draw_line(hexagon[i], tri[[0, 1, 1, 2, 2, 0][i]], Color(P.V1, 0.8), 1.0)
	draw_polyline(PackedVector2Array([hexagon[0], hexagon[1], hexagon[2], hexagon[3], hexagon[4], hexagon[5], hexagon[0]]), Color(P.V5, 0.7), 1.0)
	# Gold numerals on the face.
	var font: Font = get_theme_default_font()
	var text: String = str(_face)
	var fs: int = 18
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var num_col: Color = P.H5 if _face != 1 or _rolling else P.N6
	if _face == FACES and not _rolling:
		num_col = P.H6
	var base := Vector2(-tw * 0.5, RADIUS * 0.18)
	draw_string(font, base + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, P.N1)
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, num_col)
	if _crack:
		var crack := PackedVector2Array([Vector2(-6, -RADIUS * 0.9), Vector2(-2, -12), Vector2(-9, -2), Vector2(-3, 8), Vector2(-7, RADIUS * 0.85)])
		draw_polyline(crack, P.N1, 2.0)
		draw_polyline(crack, Color(P.N6, 0.6), 1.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _flash > 0.0:
		var r: float = RADIUS + (1.0 - _flash) * 60.0
		draw_arc(c, r, 0.0, TAU, 40, Color(P.F6, _flash), 2.0)
		for i: int in 12:
			var a: float = TAU * float(i) / 12.0
			var d: float = r + 6.0
			draw_line(c + Vector2(cos(a), sin(a)) * (d - 4.0), c + Vector2(cos(a), sin(a)) * (d + 4.0), Color(P.H6, _flash), 1.0)


func _ellipse(centre: Vector2, rx: float, ry: float, colour: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in 20:
		var a: float = TAU * float(i) / 20.0
		pts.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, colour)
