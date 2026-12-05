class_name EnemyProjectile
extends Area2D
## An enemy projectile (combat.md R11, enemies.md): arrows, homing orbs,
## thrown cards and crowns (boomerang), rolling barrels and ground waves.
## Hits the player's [Hurtbox] once (rolls pass through: an invulnerable
## hurtbox refuses the hit), pops on solid tiles, and if [member cuttable] a
## child [Hurtbox] on the enemy_hurtbox layer lets any player attack cut it
## ("tink", pale blue spark). Counts against the room's projectile cap (40).

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

var ctx: EnemyContext = null
var owner_body: EnemyBody = null
var velocity: Vector2 = Vector2.ZERO
var damage: int = 0
var radius: float = 6.0
var life: float = 3.0
var style: StringName = &"arrow"
var cuttable: bool = false
## Homing turn rate in rad/s (0 for none) and its target.
var homing: float = 0.0
var target: Node2D = null
var boomerang: bool = false
## Floor-hugging projectiles (barrels, waves) keep this y and break at the arena edge.
var floor_y: float = NAN
## Ground waves: height of the hit box (0 for normal shots).
var wave_height: float = 0.0
## Patch left where a card lands (The Ember Wedding).
var land_patch: Dictionary = {}
var _t: float = 0.0
var _origin: Vector2 = Vector2.ZERO
var _returning: bool = false
var _spin: float = 0.0
var _popped: bool = false
var _shape: CollisionShape2D = null
var _cut_box: Hurtbox = null
var _knock: Vector2 = Vector2.ZERO
var _wave_core: Color = P.CANDLE


## A projectile from [param body]'s attack [param a] at [param at] with [param vel].
static func make(body: EnemyBody, a: EnemyAttack, at: Vector2, vel: Vector2) -> EnemyProjectile:
	var p := EnemyProjectile.new()
	p.ctx = body.ctx
	p.owner_body = body
	p.global_position = at
	p.velocity = vel
	p.damage = a.damage
	p.radius = a.pf("radius", 6.0)
	p.life = a.pf("life_s", 3.0)
	p.style = StringName(String(a.params.get("style", "arrow")))
	p.cuttable = bool(a.params.get("cuttable", false))
	p.homing = deg_to_rad(a.pf("homing_deg_s", 0.0))
	p.boomerang = bool(a.params.get("boomerang", false))
	p.target = body.target
	var patch: Variant = body.def.param("card_patch", null)
	if patch is Dictionary and p.style == &"card":
		p.land_patch = patch
	return p


func _ready() -> void:
	_origin = global_position
	collision_layer = PhysicsLayers.ENEMY_HITBOX
	collision_mask = PhysicsLayers.PLAYER_HURTBOX
	if is_nan(floor_y):
		collision_mask |= PhysicsLayers.WORLD_SOLID
	monitorable = false
	_shape = CollisionShape2D.new()
	if wave_height > 0.0:
		var r := RectangleShape2D.new()
		r.size = Vector2(maxf(16.0, radius * 2.0), wave_height)
		_shape.shape = r
	else:
		var c := CircleShape2D.new()
		c.radius = radius
		_shape.shape = c
	add_child(_shape)
	area_entered.connect(_on_area)
	body_entered.connect(_on_body)
	if cuttable:
		_cut_box = Hurtbox.new()
		_cut_box.team = &"enemy"
		_cut_box.collision_layer = PhysicsLayers.ENEMY_HURTBOX
		_cut_box.collision_mask = 0
		_cut_box.monitoring = false
		var cs := CollisionShape2D.new()
		var cc := CircleShape2D.new()
		cc.radius = 3.0
		cs.shape = cc
		_cut_box.add_child(cs)
		add_child(_cut_box)
		_cut_box.hurt.connect(_on_cut)
	_knock = Vector2(signf(velocity.x) * 200.0, -140.0)
	if is_instance_valid(owner_body) and owner_body.def.home_act == 2:
		_wave_core = P.TEAL[5]
	ctx.projectiles.append(self)
	var cap: int = owner_body.tune.i("projectile_cap") if is_instance_valid(owner_body) else 40
	while ctx.projectiles.size() > cap:
		var oldest: Node = ctx.projectiles[0]
		ctx.projectiles.remove_at(0)
		if is_instance_valid(oldest) and oldest.has_method(&"pop"):
			oldest.call(&"pop")


func _exit_tree() -> void:
	ctx.projectiles.erase(self)


func _physics_process(delta: float) -> void:
	var d: float = ctx.clock.scaled(delta)
	if d <= 0.0 or _popped:
		return
	_t += d
	_spin += d * 14.0
	if homing > 0.0 and target != null and is_instance_valid(target):
		var want: Vector2 = (target.global_position + Vector2(0, -24) - global_position).normalized()
		var ang: float = velocity.angle_to(want)
		velocity = velocity.rotated(clampf(ang, -homing * d, homing * d))
	if boomerang and not _returning and _t >= life * 0.5:
		_returning = true
	if _returning and owner_body != null and is_instance_valid(owner_body):
		var back: Vector2 = owner_body.global_position + Vector2(0, -owner_body.def.body_size.y * 0.6) - global_position
		velocity = back.normalized() * velocity.length()
		if back.length() < 24.0:
			_finish(false)
			return
	global_position += velocity * d
	if not is_nan(floor_y):
		global_position.y = floor_y - (wave_height * 0.5 if wave_height > 0.0 else radius)
		if global_position.x < ctx.arena.position.x or global_position.x > ctx.arena.end.x:
			pop()
			return
	if _t >= life:
		_finish(true)
		return
	queue_redraw()


func _on_area(area: Area2D) -> void:
	var hb: Hurtbox = area as Hurtbox
	if hb == null or _popped or hb.team == &"enemy":
		return
	var info := HitInfo.new()
	info.team = &"enemy"
	info.damage = damage
	info.source = self
	info.knockback = _knock
	info.tags = [&"projectile"]
	if hb.receive(info) and wave_height <= 0.0:
		_finish(true)


func _on_body(_b: Node2D) -> void:
	if not _popped and wave_height <= 0.0:
		_finish(true)


func _on_cut(info: HitInfo) -> void:
	if info.team != &"player" or info.tags.has(&"spell"):
		return
	if is_instance_valid(ctx.spawn_parent):
		ctx.spawn_parent.add_child(EnemyFx.spark(global_position, P.FROST, 7.0))
	ctx.play_cue(&"arrow_cut")
	_finish(false)


## Removes the projectile with a small puff (phase shift, cap, arena edge).
func pop() -> void:
	_finish(false)


func _finish(landed: bool) -> void:
	if _popped:
		return
	_popped = true
	set_deferred(&"monitoring", false)
	if landed and not land_patch.is_empty() and is_instance_valid(owner_body):
		owner_body.spawn_world(HazardPatch.make(owner_body, land_patch, Vector2(global_position.x, ctx.arena.end.y)))
	if is_instance_valid(ctx.spawn_parent):
		ctx.spawn_parent.add_child(EnemyFx.spark(global_position, P.BONE if style == &"arrow" else P.TELL, 5.0))
	queue_free()


func _draw() -> void:
	var dir: Vector2 = velocity.normalized() if velocity.length() > 0.1 else Vector2.RIGHT
	match style:
		&"arrow":
			draw_line(-dir * 20.0, Vector2.ZERO, P.INK, 4.0)
			draw_line(-dir * 20.0, Vector2.ZERO, P.OAK, 2.0)
			draw_line(-dir * 4.0, dir * 2.0, P.CANDLE, 3.0)
			draw_line(-dir * 20.0, -dir * 14.0, P.TELL, 4.0)
		&"orb":
			draw_circle(Vector2.ZERO, radius + 4.0, Color(P.TEAL[4], 0.3))
			draw_circle(Vector2.ZERO, radius + 1.0, P.TELL)
			draw_circle(Vector2.ZERO, radius, P.TEAL[5])
			draw_circle(Vector2(-2, -2), radius * 0.4, P.CANDLE)
			for i: int in 3:
				draw_circle(-dir * (6.0 + 5.0 * float(i)), radius * 0.5 - float(i), Color(P.TEAL[4], 0.6 - 0.2 * float(i)))
		&"card":
			draw_set_transform(Vector2.ZERO, _spin, Vector2.ONE)
			draw_rect(Rect2(-7, -9, 14, 18), P.TELL)
			draw_rect(Rect2(-6, -8, 12, 16), P.BONE)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -4), Vector2(3, 0), Vector2(0, 4), Vector2(-3, 0)]), P.EMBER_RED)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		&"crown":
			draw_set_transform(Vector2.ZERO, _spin, Vector2.ONE)
			var pts := PackedVector2Array([Vector2(-11, 6), Vector2(-10, -6), Vector2(-5, 0), Vector2(0, -9), Vector2(5, 0), Vector2(10, -6), Vector2(11, 6)])
			draw_colored_polygon(pts, P.GOLD)
			pts.append(pts[0])
			draw_polyline(pts, P.TELL, 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		&"barrel":
			draw_set_transform(Vector2.ZERO, _spin * signf(velocity.x) * 0.5, Vector2.ONE)
			draw_circle(Vector2.ZERO, radius + 1.0, P.TELL)
			draw_circle(Vector2.ZERO, radius, P.OAK)
			draw_rect(Rect2(-radius, -2, radius * 2.0, 4), P.ASH)
			draw_rect(Rect2(-2, -radius, 4, radius * 2.0), P.DARK_OAK)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		&"rats":
			for i: int in 6:
				var x: float = -float(i) * 14.0 * signf(velocity.x) + sin(_t * 30.0 + float(i)) * 2.0
				var y: float = wave_height * 0.5 - 6.0 - absf(sin(_t * 20.0 + float(i) * 1.3)) * 4.0
				draw_circle(Vector2(x, y), 6.0, P.INK)
				draw_circle(Vector2(x, y), 5.0, P.ASH if i % 2 == 0 else P.DUSK)
				draw_rect(Rect2(x + 3.0 * signf(velocity.x), y - 2.0, 2, 2), P.TELL)
		_:
			var h: float = wave_height
			var w: float = maxf(16.0, radius * 2.0)
			var s: float = signf(velocity.x)
			var pts := PackedVector2Array([Vector2(-w * 0.5 * s, h * 0.5), Vector2(w * 0.5 * s, h * 0.5), Vector2(w * 0.1 * s, -h * 0.5), Vector2(-w * 0.3 * s, -h * 0.2)])
			draw_colored_polygon(pts, Color(P.TELL, 0.85))
			draw_colored_polygon(PackedVector2Array([pts[0] + Vector2(s * 3, -2), pts[1] + Vector2(-s * 3, -2), pts[2] + Vector2(0, 4)]), _wave_core)
