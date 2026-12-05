class_name ChargeAction
extends EnemyAction
## Body attacks (charge) and the full-arena dash slash (line_dash): the tell
## lays Ember red chevrons along the floor ahead (charge) or flashes a line
## across the arena (line_dash); live, the body runs at [code]speed[/code]
## with its hitbox on until the active time ends or it meets a wall, which
## stuns it for [code]wall_stun_s[/code] when authored (Barrel Brute 1.2 s).

var _dir: float = 1.0
var _line_y: float = 0.0
var _stopped: bool = false


func _on_tell() -> void:
	_dir = float(body.facing)
	global_position = Vector2(body.global_position.x, body.global_position.y)
	_line_y = -attack.pv("box", Vector2(64, 64)).y * 0.5


func _on_release() -> void:
	if not _body_ok():
		return
	var info: HitInfo = body.make_hit(attack.damage, Vector2(_dir * attack.pf("knock_x", 360.0), -220.0), [&"body_attack"])
	var box: Vector2 = attack.pv("box", Vector2(64, 64))
	body.swing(box, Vector2(box.x * 0.25, -box.y * 0.5), info, attack.active_s)
	if attack.params.has("shake"):
		body.shake(attack.pf("shake") * 0.5, 0.2)


func steer_body(_delta: float) -> void:
	if released and not finished and not _stopped and _body_ok():
		body.velocity.x = _dir * attack.pf("speed", 440.0) * body.brain.speed_mult


func body_moved(_delta: float) -> void:
	if not released or finished or _stopped or not _body_ok():
		return
	var x: float = body.global_position.x
	var at_edge: bool = (x <= ctx.arena.position.x + 8.0 and _dir < 0.0) or (x >= ctx.arena.end.x - 8.0 and _dir > 0.0)
	if body.is_on_wall() or at_edge:
		_stopped = true
		body.velocity.x = -_dir * 120.0
		body.stop_swing()
		var stun: float = attack.pf("wall_stun_s", 0.0)
		body.shake(attack.pf("shake", 4.0), 0.3)
		body.spawn_world(EnemyFx.spark(body.global_position + Vector2(_dir * body.def.body_size.x * 0.5, -body.def.body_size.y * 0.5), P.CANDLE, 10.0))
		if stun > 0.0:
			body.brain.stun_after_attack(stun)
			done()
		else:
			body.velocity.x = 0.0


func _on_finish() -> void:
	if body != null and is_instance_valid(body):
		body.stop_swing()


func _on_cancel() -> void:
	_on_finish()


func _draw() -> void:
	if released:
		return
	var k: float = tell_k()
	if attack.kind == &"line_dash":
		var a: Rect2 = ctx.arena
		var y: float = _line_y
		var x0: float = a.position.x - global_position.x
		var x1: float = a.end.x - global_position.x
		var flick: bool = fmod(t, 0.12) < 0.07
		draw_line(Vector2(x0, y), Vector2(x1, y), P.INK, 4.0)
		draw_line(Vector2(x0, y), Vector2(x1, y), P.TELL if flick else P.CANDLE, 2.0 if k < 0.7 else 3.0)
		return
	for i: int in 5:
		var x: float = _dir * (24.0 + float(i) * 22.0 + fmod(t * 120.0, 22.0))
		var c := Color(P.TELL, (0.3 + 0.7 * k) * (1.0 - float(i) / 6.0))
		draw_line(Vector2(x, -10), Vector2(x + _dir * 8.0, -4), c, 2.0)
		draw_line(Vector2(x + _dir * 8.0, -4), Vector2(x, 2), c, 2.0)
