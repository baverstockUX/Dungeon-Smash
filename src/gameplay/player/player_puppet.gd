class_name PlayerPuppet
extends Node2D
## Procedural Newcomer used when no sprite art exists (ADR-0009 fallback):
## the feel prototype's figure at the final 48 px scale, in master palette
## colours (art-bible.md 5.2: Steel tunic, Honey scarf, Dark oak boots, Ink
## outline), drawn on whole pixels. Faces right; the parent flips it.
## A view only: [PlayerAnimator] sets [member pose], [member phase_t] and the
## swing fields each frame.

var pose: StringName = &"idle"
## Seconds in the current pose (drives stride, bob and the death slump).
var phase_t: float = 0.0
## 0 to 1 through the current swing; -1 when not swinging.
var swing_k: float = -1.0
var swing_active: bool = false
var swing_heavy: bool = false
var speed_x: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	queue_redraw()


func _box(r: Rect2, c: Color) -> void:
	draw_rect(Rect2(r.position.round(), r.size.round()), c)


func _outlined(r: Rect2, c: Color) -> void:
	_box(r.grow(1.0), CombatPalette.INK)
	_box(r, c)


func _draw() -> void:
	var p := CombatPalette
	match pose:
		&"death":
			var k: float = clampf(phase_t / 0.6, 0.0, 1.0)
			if k < 1.0:
				_draw_body(0.0, -4.0 * k, 0.0, false)
				return
			_outlined(Rect2(-22, -10, 32, 10), p.STEEL)
			_outlined(Rect2(10, -12, 10, 10), p.TAN)
			_box(Rect2(10, -14, 10, 4), p.SOOT)
			_box(Rect2(-26, -6, 8, 4), p.HONEY)
			return
		&"roll":
			var spin: float = phase_t * 26.0
			_draw_ball(spin)
			return
	var stride: float = 0.0
	var bob: float = 0.0
	if pose == &"run":
		stride = sin(phase_t * 15.0) * 4.0
		bob = absf(sin(phase_t * 15.0)) * -2.0
	elif pose == &"idle":
		bob = -1.0 if fmod(phase_t, 0.9) > 0.45 else 0.0
	var crouch: float = 2.0 if pose == &"fall" else (-2.0 if pose == &"jump" else 0.0)
	_draw_body(stride, bob, crouch, pose == &"hurt")


func _draw_ball(spin: float) -> void:
	var p := CombatPalette
	draw_circle(Vector2(0, -16), 17.0, p.INK)
	draw_circle(Vector2(0, -16), 16.0, p.STEEL)
	draw_circle(Vector2(4, -18), 10.0, p.DAMP)
	var tail := Vector2(cos(spin), sin(spin)) * 14.0
	draw_line(Vector2(0, -16), Vector2(0, -16) - tail, p.HONEY, 4.0)
	draw_circle(Vector2(0, -16) + tail * 0.5, 5.0, p.TAN)


func _draw_body(stride: float, bob: float, crouch: float, hurt: bool) -> void:
	var p := CombatPalette
	var y: float = bob + crouch
	var lean: float = -4.0 if hurt else 0.0
	# Scarf tails trail behind, longer at speed.
	var trail: float = clampf(absf(speed_x) / 300.0, 0.2, 1.0)
	_box(Rect2(-14 - 10 * trail + lean, -34 + y, 10 + 10 * trail, 4), p.HONEY)
	_box(Rect2(-18 - 12 * trail + lean, -30 + y, 8, 3), p.HONEY * Color(0.9, 0.9, 0.9))
	# Legs and boots.
	_outlined(Rect2(-9 + stride, -14 + y * 0.5, 7, 14 - y * 0.5), p.DARK_OAK)
	_outlined(Rect2(2 - stride, -14 + y * 0.5, 7, 14 - y * 0.5), p.DARK_OAK)
	_box(Rect2(-9 + stride, -4, 7, 4), p.CHAR)
	_box(Rect2(2 - stride, -4, 7, 4), p.CHAR)
	# Tunic, belt and light.
	_outlined(Rect2(-10 + lean, -34 + y, 20, 21), p.STEEL)
	_box(Rect2(2 + lean, -32 + y, 6, 16), p.DAMP)
	_box(Rect2(-10 + lean, -18 + y, 20, 4), p.DARK_OAK)
	_box(Rect2(-2 + lean, -18 + y, 4, 4), p.HONEY)
	# Scarf knot and head.
	_box(Rect2(-8 + lean, -36 + y, 16, 4), p.HONEY)
	_outlined(Rect2(-7 + lean, -46 + y, 14, 10), p.TAN)
	_box(Rect2(-8 + lean, -48 + y, 16, 5), p.SOOT)
	_box(Rect2(-8 + lean, -43 + y, 4, 4), p.SOOT)
	_box(Rect2(3 + lean, -41 + y, 2, 2), p.INK if not hurt else p.CANDLE)
	_box(Rect2(2 + lean, -43 + y, 4, 1), p.CHAR)
	_draw_sword(y, lean)


func _draw_sword(y: float, lean: float) -> void:
	var p := CombatPalette
	var hand := Vector2(10 + lean, -24 + y)
	if swing_k < 0.0:
		draw_line(hand, hand + Vector2(14, 14), p.INK, 4.0)
		draw_line(hand, hand + Vector2(13, 13), p.BONE, 2.0)
		return
	if not swing_active and swing_k < 0.35:
		var back: float = -1.0 if swing_heavy else -0.6
		var tip := Vector2(back * 24.0, -28.0 - 8.0 * (1.0 if swing_heavy else 0.0))
		draw_line(Vector2(6 + lean, -28 + y), Vector2(6 + lean, -28 + y) + tip, p.INK, 4.0)
		draw_line(Vector2(6 + lean, -28 + y), Vector2(6 + lean, -28 + y) + tip, p.BONE, 2.0)
		return
	var radius: float = 44.0 if swing_heavy else 34.0
	var colour: Color = p.GOLD if swing_heavy else p.CANDLE
	colour.a = 0.95 if swing_active else 0.35
	var centre := Vector2(4, -26 + y)
	draw_arc(centre, radius, -1.3, 1.0, 16, colour, 6.0 if swing_heavy else 4.0)
	draw_arc(centre, radius - 5.0, -1.1, 0.9, 14, colour * Color(1, 1, 1, 0.5), 2.0)
	var end := centre + Vector2(cos(1.0), sin(1.0)) * radius
	draw_line(centre, end, p.INK, 4.0)
	draw_line(centre, end, p.BONE, 2.0)
