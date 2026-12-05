extends CharacterBody2D
## Minimal stand-in for the EnemyBody contract, used by the combat room only
## while EnemyFactory is missing. It walks at the target, raises a readable
## tell (Candle flash then an Ember red pip, enemies.md rule 3), strikes, and
## dies; numbers come from balance.rooms.stand_in. Shapes are tinted with the
## act's accent ramp so stand-ins look deliberate, not like debug boxes.

signal killed(body: CharacterBody2D)

var enemy_id: String = ""
var display_name: String = ""
var health: Health
var xp_value: int = 0
var gold_value: int = 0
var is_boss: bool = false

var _target: Node2D
var _s: Dictionary = {}
var _ramp: String = "M"
var _visual: Node2D
var _pip: Polygon2D
var _hitbox: Hitbox
var _hurtbox: Hurtbox
var _windup: float = -1.0
var _cooldown: float = 0.0
var _stun: float = 0.0
var _dead: bool = false
var _facing: int = -1


## Builds the stand-in for [param id] in [param act] from [param db].
func configure(id: String, act: int, db: GameDb, boss: bool) -> void:
	enemy_id = id
	is_boss = boss
	_s = db.balance_value("rooms", "stand_in", {})
	_ramp = ["M", "T", "V"][clampi(act, 1, 3) - 1]
	var e: Dictionary = db.enemy(id)
	display_name = str(e.get("name", id.capitalize()))
	var hp: int = int(e.get("hp", _s.get("enemy_hp", 30)))
	health = Health.new(hp)
	xp_value = int(e.get("xp", _s.get("enemy_xp", 5)))
	gold_value = int(_s.get("enemy_gold", 3))
	health.died.connect(_on_died)


func set_target(target: Node2D) -> void:
	_target = target


func _ready() -> void:
	collision_layer = PhysicsLayers.ENEMY_BODY
	collision_mask = PhysicsLayers.WORLD_SOLID | PhysicsLayers.WORLD_ONEWAY
	var body := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 38)
	body.shape = r
	body.position = Vector2(0, -19)
	add_child(body)
	_visual = _build_visual()
	if is_boss:
		_visual.scale = Vector2(2, 2)
	add_child(_visual)
	_hurtbox = Hurtbox.new()
	_hurtbox.team = &"enemy"
	_hurtbox.collision_layer = PhysicsLayers.ENEMY_HURTBOX
	_hurtbox.collision_mask = 0
	_hurtbox.add_child(_shape(Vector2(24, 40) * (2.0 if is_boss else 1.0), Vector2(0, -20) * (2.0 if is_boss else 1.0)))
	add_child(_hurtbox)
	_hurtbox.hurt.connect(_on_hurt)
	_hitbox = Hitbox.new()
	_hitbox.collision_layer = PhysicsLayers.ENEMY_HITBOX
	_hitbox.collision_mask = PhysicsLayers.PLAYER_HURTBOX
	_hitbox.add_child(_shape(Vector2(float(_s.get("enemy_reach_px", 40)), 30), Vector2(22, -20)))
	add_child(_hitbox)
	_spawn_puff()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	velocity.y += float(_s.get("gravity", 1900.0)) * delta
	_cooldown -= delta
	_stun -= delta
	if _target != null and is_instance_valid(_target) and _stun <= 0.0:
		var dx: float = _target.global_position.x - global_position.x
		if _windup >= 0.0:
			_windup -= delta
			velocity.x = 0.0
			if _windup < 0.0:
				_strike()
		elif absf(dx) < float(_s.get("enemy_reach_px", 40)) and _cooldown <= 0.0:
			_windup = float(_s.get("enemy_windup_s", 0.45))
			_tell()
		else:
			_facing = int(signf(dx)) if absf(dx) > 2.0 else _facing
			velocity.x = _facing * float(_s.get("enemy_speed", 110))
	elif _stun > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, float(_s.get("friction", 900.0)) * delta)
	move_and_slide()
	_visual.scale.x = absf(_visual.scale.x) * -_facing
	_hitbox.scale.x = _facing


func _tell() -> void:
	_pip.visible = true
	_visual.modulate = Color(2.2, 2.2, 2.2)
	var t: Tween = create_tween()
	t.tween_property(_visual, "modulate", Color.WHITE, 0.1)


func _strike() -> void:
	_pip.visible = false
	_cooldown = float(_s.get("enemy_cooldown_s", 1.2))
	var info := HitInfo.new()
	info.damage = int(_s.get("enemy_damage", 8))
	info.source = self
	info.team = &"enemy"
	info.knockback = Vector2(_facing * 260.0, -180.0)
	_hitbox.activate(info, 0.1)


func _on_hurt(info: HitInfo) -> void:
	if _dead:
		return
	health.apply(info.damage)
	_windup = -1.0
	_pip.visible = false
	_stun = float(_s.get("stun_s", 0.25))
	velocity = info.knockback if not is_boss else Vector2.ZERO
	_visual.modulate = Color(3, 3, 3)
	var t: Tween = create_tween()
	t.tween_property(_visual, "modulate", Color.WHITE, 0.12)


func _on_died() -> void:
	_dead = true
	_hurtbox.set_deferred("monitorable", false)
	killed.emit(self)
	var t: Tween = create_tween()
	t.tween_property(_visual, "scale:y", 0.1, 0.18)
	t.parallel().tween_property(_visual, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)


func _spawn_puff() -> void:
	var p := CPUParticles2D.new()
	p.amount = 12
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.6
	p.position = Vector2(0, -6)
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 70.0
	p.gravity = Vector2(0, -20)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 2.0
	p.color = RoomPalette.PEWTER
	add_child(p)
	p.emitting = true


static func _shape(size: Vector2, pos: Vector2) -> CollisionShape2D:
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	s.shape = r
	s.position = pos
	return s


## A hunched brute: Ink outline, the act ramp for body and rim, Ember red eye.
func _build_visual() -> Node2D:
	var v := Node2D.new()
	var parts: Array = [
		[RoomPalette.INK, [Vector2(-12, 0), Vector2(-13, -22), Vector2(-9, -34), Vector2(2, -38), Vector2(11, -32), Vector2(13, -18), Vector2(12, 0)]],
		[RoomPalette.ramp(_ramp, 3), [Vector2(-11, -2), Vector2(-12, -21), Vector2(-8, -32), Vector2(2, -36), Vector2(10, -31), Vector2(11, -18), Vector2(10, -2)]],
		[RoomPalette.ramp(_ramp, 2), [Vector2(-11, -2), Vector2(-11, -12), Vector2(10, -12), Vector2(10, -2)]],
		[RoomPalette.BONE, [Vector2(-8, -32), Vector2(2, -36), Vector2(10, -31), Vector2(9, -29), Vector2(2, -34), Vector2(-7, -30)]],
		[RoomPalette.EMBER_RED, [Vector2(-8, -27), Vector2(-4, -27), Vector2(-4, -24), Vector2(-8, -24)]],
		[RoomPalette.DARK_OAK, [Vector2(-14, -10), Vector2(-24, -30), Vector2(-20, -32), Vector2(-11, -14)]],
	]
	for p: Array in parts:
		var poly := Polygon2D.new()
		poly.color = p[0]
		poly.polygon = PackedVector2Array(p[1])
		v.add_child(poly)
	_pip = Polygon2D.new()
	_pip.polygon = PackedVector2Array([Vector2(-3, -48), Vector2(3, -48), Vector2(0, -42)])
	_pip.color = RoomPalette.EMBER_RED
	_pip.visible = false
	v.add_child(_pip)
	return v
