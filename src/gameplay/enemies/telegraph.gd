class_name Telegraph
extends Node2D
## The on-body half of every tell (enemies.md Core Rule 3, art bible 4.3):
## after the body's 2-frame Candle flash, an Ember red glint with a "!" shape
## pulses at the weapon, a ring closes in over the tell's length so the
## timing reads, save attacks add a ring in the save stat's colour, and an
## attacker outside the camera gets an edge arrow for the tell's duration.
## Ground markers belong to the attack's [EnemyAction].

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

## Glint position relative to the feet, facing right.
var glint: Vector2 = Vector2(0, -48)
## Facing of the owner (1 or -1).
var facing: int = 1
## Screen margin for the edge arrow.
var edge_margin: float = 12.0
var _active: bool = false
var _t: float = 0.0
var _len: float = 0.4
var _save_color: Color = Color.TRANSPARENT


## Starts a tell of [param seconds]; [param save_stat] tints the save ring.
func begin(seconds: float, save_stat: StringName = &"") -> void:
	_active = true
	_t = 0.0
	_len = maxf(0.05, seconds)
	_save_color = P.stat_color(save_stat) if save_stat != &"" else Color.TRANSPARENT
	queue_redraw()


## Ends the tell (released or cancelled).
func end() -> void:
	_active = false
	queue_redraw()


## True during a tell.
func is_active() -> bool:
	return _active


## Advances by [param delta] world seconds.
func tick(delta: float) -> void:
	if _active:
		_t += delta
		queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var k: float = clampf(_t / _len, 0.0, 1.0)
	var g := Vector2(glint.x * float(facing), glint.y)
	var pulse: float = 0.5 + 0.5 * sin(_t * 30.0)
	var size: float = 4.0 + 3.0 * pulse
	_star(g, size + 1.0, P.INK)
	_star(g, size, P.TELL)
	draw_rect(Rect2(g - Vector2(1, 1), Vector2(2, 2)), P.CANDLE)
	var ring_r: float = lerpf(18.0, 6.0, k)
	draw_arc(g, ring_r, 0.0, TAU, 20, Color(P.TELL, 0.85), 1.0)
	if _save_color.a > 0.0:
		draw_arc(g, ring_r + 4.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - k), 24, _save_color, 2.0)
	var bang := g + Vector2(0, -16)
	draw_rect(Rect2(bang + Vector2(-2, -9), Vector2(4, 8)), P.INK)
	draw_rect(Rect2(bang + Vector2(-1, -8), Vector2(2, 6)), P.TELL)
	draw_rect(Rect2(bang + Vector2(-2, 0), Vector2(4, 3)), P.INK)
	draw_rect(Rect2(bang + Vector2(-1, 1), Vector2(2, 1)), P.TELL)
	_edge_arrow()


func _star(c: Vector2, s: float, col: Color) -> void:
	var w: float = s * 0.35
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(w, -w), c + Vector2(s, 0), c + Vector2(w, w),
		c + Vector2(0, s), c + Vector2(-w, w), c + Vector2(-s, 0), c + Vector2(-w, -w)]), col)


func _edge_arrow() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var xf: Transform2D = get_global_transform_with_canvas()
	var screen: Vector2 = xf.origin + Vector2(0, glint.y)
	var rect := Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	if rect.has_point(screen):
		return
	var m: float = edge_margin
	var at := Vector2(clampf(screen.x, m, rect.size.x - m), clampf(screen.y, m, rect.size.y - m))
	var dir: Vector2 = (screen - at).normalized()
	draw_set_transform_matrix(xf.affine_inverse())
	var side := Vector2(-dir.y, dir.x)
	var tip: Vector2 = at + dir * 6.0
	var pts := PackedVector2Array([tip, at - dir * 4.0 + side * 6.0, at - dir * 4.0 - side * 6.0])
	draw_colored_polygon(pts, P.INK)
	var inner := PackedVector2Array([at + dir * 4.0, at - dir * 2.0 + side * 4.0, at - dir * 2.0 - side * 4.0])
	draw_colored_polygon(inner, P.TELL if fmod(_t, 0.2) < 0.12 else P.CANDLE)
	draw_set_transform_matrix(Transform2D.IDENTITY)
