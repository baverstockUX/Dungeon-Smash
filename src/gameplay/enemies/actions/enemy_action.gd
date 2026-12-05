class_name EnemyAction
extends Node2D
## One use of one attack, in world space (ground markers do not flip with the
## body). Lifecycle driven by the body from brain signals:
## [method begin_tell] (tell start: draw markers), [method release] (the
## attack goes live), [method finish] (the live part ended), [method cancel]
## (interrupted). An action may linger after finish (a keg in flight, a
## flood) and frees itself with [method done]. Time is the room's hit-stop
## clock.

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

var body: EnemyBody = null
var attack: EnemyAttack = null
var ctx: EnemyContext = null
var tell_s: float = 0.4
## Seconds since tell start, and since release.
var t: float = 0.0
var live_t: float = 0.0
var released: bool = false
var finished: bool = false
var _done: bool = false


## Binds to [param p_body] and [param a].
func setup(p_body: EnemyBody, a: EnemyAttack) -> void:
	body = p_body
	attack = a
	ctx = p_body.ctx


## The tell starts and lasts [param seconds].
func begin_tell(seconds: float) -> void:
	tell_s = seconds
	_on_tell()
	queue_redraw()


## The attack goes live.
func release() -> void:
	released = true
	live_t = 0.0
	_on_release()
	queue_redraw()


## The brain's live time ended.
func finish() -> void:
	finished = true
	_on_finish()
	if not _lingers():
		done()


## Interrupted before or during the live part.
func cancel() -> void:
	_on_cancel()
	done()


## Leaves the world and tells the body.
func done() -> void:
	if _done:
		return
	_done = true
	if body != null and is_instance_valid(body):
		body.action_done(self)
	queue_free()


## Called while the body applies its intent (override velocity here).
func steer_body(_delta: float) -> void:
	pass


## Called after the body moved this tick.
func body_moved(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	var d: float = ctx.clock.scaled(delta)
	if d <= 0.0:
		return
	t += d
	if released:
		live_t += d
	_tick(d)
	queue_redraw()


func _body_ok() -> bool:
	return body != null and is_instance_valid(body) and not body.is_dead()


# --- Hooks --------------------------------------------------------------------------

func _on_tell() -> void:
	pass


func _on_release() -> void:
	pass


func _on_finish() -> void:
	pass


func _on_cancel() -> void:
	pass


func _lingers() -> bool:
	return false


func _tick(_d: float) -> void:
	pass


# --- Drawing helpers for ground telegraphs (rings or bars with tick marks) ------------

## Tell progress 0..1.
func tell_k() -> float:
	return clampf(t / maxf(0.01, tell_s), 0.0, 1.0)


## A ground dome at local [param c] (a point on the floor): the half of the
## hit circle above the floor, with an Ember red rim, ticks, a floor line and
## a closing inner arc. The floor hides nothing, so the dome is the honest
## shape of the area a jump must clear. [param progress] (0 to 1) drives the
## closing arc; below 0 it follows the tell.
func draw_ground_ring(c: Vector2, r: float, rim: Color = P.TELL, fill_alpha: float = 0.18, progress: float = -1.0) -> void:
	var k: float = tell_k() if progress < 0.0 else clampf(progress, 0.0, 1.0)
	var dome := PackedVector2Array()
	for i: int in 25:
		var a: float = PI + PI * float(i) / 24.0
		dome.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(dome, Color(rim, fill_alpha + 0.12 * k))
	draw_arc(c, r, PI, TAU, 24, P.INK, 3.0)
	draw_arc(c, r, PI, TAU, 24, rim, 1.0)
	draw_line(c + Vector2(-r, -1.0), c + Vector2(r, -1.0), rim, 2.0)
	for i: int in 5:
		var a: float = PI + PI * float(i + 0.5) / 5.0
		draw_line(c + Vector2(cos(a), sin(a)) * (r - 4.0), c + Vector2(cos(a), sin(a)) * r, rim, 2.0)
	if k < 1.0:
		draw_arc(c, r * (1.0 - k), PI, TAU, 16, Color(P.CANDLE, 0.7), 1.0)


## A vertical floor bar region (lane, band, segment) in local coordinates.
func draw_floor_zone(r: Rect2, rim: Color, alpha: float) -> void:
	draw_rect(r, Color(rim, alpha))
	draw_rect(Rect2(r.position.x, r.end.y - 3.0, r.size.x, 3.0), rim)
	draw_line(Vector2(r.position.x, r.position.y), Vector2(r.position.x, r.end.y), Color(rim, 0.8), 1.0)
	draw_line(Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Color(rim, 0.8), 1.0)
	var n: int = maxi(2, int(r.size.x / 16.0))
	for i: int in n:
		var x: float = r.position.x + r.size.x * (float(i) + 0.5) / float(n)
		draw_line(Vector2(x, r.end.y - 3.0), Vector2(x, r.end.y - 9.0), rim, 1.0)
