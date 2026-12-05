class_name EnemyFx
extends Node2D
## Short-lived world effects for enemies: sparks, puffs, the death ember
## burst and Pip's assist chime. Each frees itself. Cosmetic only, so the
## spread uses the engine's per-node particle randomness (never a game stream).

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

var _life: float = 0.5
var _t: float = 0.0
var _kind: StringName = &"spark"
var _color: Color = P.CANDLE
var _size: float = 6.0


## A small starburst spark of [param color] (block, impact).
static func spark(at: Vector2, color: Color, size: float) -> EnemyFx:
	var fx := EnemyFx.new()
	fx.global_position = at
	fx._kind = &"spark"
	fx._color = color
	fx._size = size
	fx._life = 0.18
	return fx


## A ring puff (blink, teleport).
static func puff(at: Vector2, color: Color) -> EnemyFx:
	var fx := EnemyFx.new()
	fx.global_position = at
	fx._kind = &"puff"
	fx._color = color
	fx._life = 0.3
	return fx


## A boss phase-shift shockwave: two expanding Flame rings over
## [param seconds], reaching [param radius].
static func shockwave(at: Vector2, radius: float, seconds: float) -> EnemyFx:
	var fx := EnemyFx.new()
	fx.global_position = at
	fx._kind = &"shockwave"
	fx._color = P.FLAME
	fx._size = radius
	fx._life = seconds
	return fx


## Ember particles for a death dissolve sized to the body.
static func burst(at: Vector2, body: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.global_position = at
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = clampi(int(body.x * body.y / 80.0), 12, 64)
	p.lifetime = 0.8
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = body * 0.45
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, -60)
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 70.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, P.SPARK)
	g.add_point(0.4, P.FLAME)
	g.set_color(g.get_point_count() - 1, Color(P.EMBER_RED, 0.0))
	p.color_ramp = g
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


## Pip's chime: a small bell glyph rising for [param seconds] (Final Hand assist).
static func chime(at: Vector2, seconds: float) -> EnemyFx:
	var fx := EnemyFx.new()
	fx.global_position = at
	fx._kind = &"chime"
	fx._color = P.SPARK
	fx._life = seconds
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= _life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k: float = clampf(_t / _life, 0.0, 1.0)
	match _kind:
		&"spark":
			var s: float = _size * (1.0 - k * 0.5)
			for i: int in 4:
				var a: float = PI * 0.25 + PI * 0.5 * float(i)
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * s, _color, 2.0)
			draw_rect(Rect2(-1, -1, 2, 2), P.CANDLE)
		&"shockwave":
			var e: float = 1.0 - pow(1.0 - k, 3.0)
			draw_arc(Vector2.ZERO, _size * e, 0.0, TAU, 48, Color(P.INK, 0.6 * (1.0 - k)), 5.0)
			draw_arc(Vector2.ZERO, _size * e, 0.0, TAU, 48, Color(_color, 1.0 - k), 3.0)
			draw_arc(Vector2.ZERO, _size * e * 0.7, 0.0, TAU, 40, Color(P.SPARK, 0.8 * (1.0 - k)), 1.0)
		&"puff":
			draw_arc(Vector2.ZERO, 6.0 + 18.0 * k, 0.0, TAU, 16, Color(_color, 1.0 - k), 2.0)
		&"chime":
			var y: float = -10.0 * k
			draw_colored_polygon(PackedVector2Array([Vector2(-5, 4 + y), Vector2(-3, -5 + y), Vector2(3, -5 + y), Vector2(5, 4 + y)]), P.INK)
			draw_colored_polygon(PackedVector2Array([Vector2(-4, 3 + y), Vector2(-2, -4 + y), Vector2(2, -4 + y), Vector2(4, 3 + y)]), P.GOLD)
			draw_arc(Vector2(0, y), 9.0 + 4.0 * sin(_t * 20.0), -PI * 0.8, -PI * 0.2, 8, P.SPARK, 1.0)
