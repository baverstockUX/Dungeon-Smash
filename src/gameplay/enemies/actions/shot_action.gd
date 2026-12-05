class_name ShotAction
extends EnemyAction
## Projectiles (projectile) and ground waves (shockwave). The archer's aim
## line brightens over the tell (prototype); on release the shots spawn from
## the muzzle aimed at the target (or forward), fanned by
## [code]spread_deg[/code]; waves hug the floor and are jumped.


func _on_tell() -> void:
	global_position = body.global_position


func _on_release() -> void:
	if not _body_ok():
		return
	if attack.kind == &"shockwave":
		spawn_waves(body, attack, attack.params, body.global_position)
		return
	var f: float = float(body.facing)
	var muzzle: Vector2 = attack.pv("muzzle", Vector2(16, -28))
	var from: Vector2 = body.global_position + Vector2(muzzle.x * f, muzzle.y)
	var aim: Vector2 = Vector2(f, 0.0)
	var target: Vector2 = body.target_feet() + Vector2(0, -24)
	if String(attack.params.get("aim", "target")) == "target" and not bool(attack.params.get("floor", false)):
		aim = (target - from).normalized()
	var count: int = maxi(1, attack.pi("count", 1))
	var spread: float = deg_to_rad(attack.pf("spread_deg", 0.0))
	for i: int in count:
		var off: float = (float(i) - float(count - 1) * 0.5) * spread
		var p: EnemyProjectile = EnemyProjectile.make(body, attack, from, aim.rotated(off) * attack.pf("speed", 400.0))
		if bool(attack.params.get("floor", false)):
			p.floor_y = ctx.arena.end.y
			p.global_position = Vector2(from.x, ctx.arena.end.y - attack.pf("radius", 16.0))
		body.spawn_world(p)


## Spawns ground waves for [param a] with wave parameters [param w] at [param at].
static func spawn_waves(owner_body: EnemyBody, a: EnemyAttack, w: Dictionary, at: Vector2) -> void:
	var ctx_: EnemyContext = owner_body.ctx
	var dirs: String = String(w.get("dirs", "both"))
	var speed: float = float(w.get("speed", 300.0))
	var height: float = float(w.get("height", 24.0))
	var range_px: float = float(w.get("range_px", 640.0))
	var list: Array[float] = []
	var start_x: float = at.x
	match dirs:
		"forward":
			list = [float(owner_body.facing)]
		"from_wall":
			var from_left: bool = owner_body.target_feet().x > ctx_.arena.get_center().x
			list = [1.0 if from_left else -1.0]
			start_x = ctx_.arena.position.x + 8.0 if from_left else ctx_.arena.end.x - 8.0
		_:
			list = [-1.0, 1.0]
	for d: float in list:
		var p: EnemyProjectile = EnemyProjectile.make(owner_body, a, Vector2(start_x, ctx_.arena.end.y - height * 0.5), Vector2(d * speed, 0.0))
		p.wave_height = height
		p.style = StringName(String(w.get("style", a.params.get("style", "wave"))))
		p.life = range_px / speed
		p.floor_y = ctx_.arena.end.y
		p.damage = int(w.get("damage", a.damage))
		owner_body.spawn_world(p)


func _draw() -> void:
	if released or attack.kind != &"projectile" or not _body_ok():
		return
	var line_len: float = attack.pf("aim_line", 0.0)
	if line_len <= 0.0:
		return
	global_position = body.global_position
	var f: float = float(body.facing)
	var muzzle: Vector2 = attack.pv("muzzle", Vector2(16, -28))
	var start := Vector2(muzzle.x * f, muzzle.y)
	var dir: Vector2 = (body.target_feet() + Vector2(0, -24) - (global_position + start)).normalized()
	var k: float = tell_k()
	draw_line(start, start + dir * line_len, Color(P.TELL, 0.15 + 0.6 * k), 1.0 if k < 0.6 else 2.0)
	draw_circle(start, 2.0 + 2.0 * k, Color(P.TELL, 0.6 + 0.4 * k))
