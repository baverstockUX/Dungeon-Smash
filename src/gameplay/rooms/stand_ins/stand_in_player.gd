extends CharacterBody2D
## Minimal stand-in for the PlayerBody contract (res://src/gameplay/player/
## player.tscn), used by the combat room only while that scene is missing, so
## rooms stay playable and testable on their own. It honours the contract
## surface ([member health], [member mana], [signal died], [signal hp_changed],
## [signal mana_changed], [method setup]) and reads the player controller's
## own balance section for movement, but has none of its feel or rules.

signal died
signal hp_changed(hp: int, max_hp: int)
signal mana_changed(mana: int, max_mana: int)

var health: Health
var mana: int = 0
var facing: int = 1

var _p: Dictionary = {}
var _s: Dictionary = {}
var _drop_t: float = 0.0
var _roll_t: float = 0.0
var _attack_cd: float = 0.0
var _hurt_t: float = 0.0
var _hurtbox: Hurtbox
var _hitbox: Hitbox
var _visual: Node2D
var _dead: bool = false


## Contract: [param run] for HP, [param db] for numbers. Streams and mods are unused here.
func setup(run: RunData, db: GameDb, _streams: RngStreams, _mods: Dictionary) -> void:
	_p = db.balance("player") if db.balance_sections().has("player") else {}
	_s = db.balance_value("rooms", "stand_in", {})
	var max_hp: int = run.max_hp if run.max_hp > 0 else int(_s.get("player_hp", 100))
	health = Health.new(max_hp, run.hp if run.hp > 0 else max_hp)
	health.died.connect(_on_died)
	health.changed.connect(func(hp: int, mx: int) -> void: hp_changed.emit(hp, mx))


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = PhysicsLayers.PLAYER_BODY
	collision_mask = PhysicsLayers.WORLD_SOLID | PhysicsLayers.WORLD_ONEWAY
	floor_snap_length = 8.0
	var body := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 11.0
	cap.height = 46.0
	body.shape = cap
	body.position = Vector2(0, -23)
	add_child(body)
	_visual = _build_visual()
	add_child(_visual)
	_hurtbox = Hurtbox.new()
	_hurtbox.team = &"player"
	_hurtbox.collision_layer = PhysicsLayers.PLAYER_HURTBOX
	_hurtbox.collision_mask = 0
	_hurtbox.add_child(_box(Vector2(20, 42), Vector2(0, -22)))
	add_child(_hurtbox)
	_hurtbox.hurt.connect(_on_hurt)
	_hitbox = Hitbox.new()
	_hitbox.collision_layer = PhysicsLayers.PLAYER_HITBOX
	_hitbox.collision_mask = PhysicsLayers.ENEMY_HURTBOX
	_hitbox.add_child(_box(Vector2(float(_s.get("attack_reach_px", 34)), 34), Vector2(24, -24)))
	add_child(_hitbox)
	var lantern := PointLight2D.new()
	lantern.texture = preload("res://src/gameplay/rooms/room_light.gd").radial_texture(72)
	lantern.color = RoomPalette.ramp("H", 5)
	lantern.energy = 0.55
	lantern.position = Vector2(0, -26)
	add_child(lantern)


func _physics_process(delta: float) -> void:
	if _dead or health == null:
		return
	_attack_cd -= delta
	_hurt_t -= delta
	_drop_t -= delta
	var g: float = float(_p.get("gravity", 1900.0))
	if velocity.y > 0.0:
		g *= float(_p.get("fall_gravity_mult", 1.35))
	velocity.y = minf(velocity.y + g * delta, float(_p.get("max_fall", 840.0)))
	var dir: float = Input.get_axis(&"move_left", &"move_right") if InputMap.has_action(&"move_left") else 0.0
	if dir != 0.0:
		facing = int(signf(dir))
	if _roll_t > 0.0:
		_roll_t -= delta
		velocity.x = facing * float(_p.get("roll_speed", 540.0))
		_hurtbox.invulnerable = _roll_t > 0.0
	elif _hurt_t <= 0.0:
		velocity.x = move_toward(velocity.x, dir * float(_p.get("run_speed", 300.0)), float(_p.get("ground_accel", 2800.0)) * delta)
	if _pressed(&"jump") and is_on_floor():
		if Input.is_action_pressed(&"move_down"):
			_drop_t = float(_p.get("drop_through_time", 0.22))
			position.y += 2.0
		else:
			velocity.y = float(_p.get("jump_velocity", -660.0))
	if _pressed(&"dash") and _roll_t <= 0.0:
		_roll_t = float(_p.get("roll_time", 0.28))
	if _pressed(&"attack") and _attack_cd <= 0.0:
		_attack()
	set_collision_mask_value(PhysicsLayers.BIT_WORLD_ONEWAY, _drop_t <= 0.0)
	move_and_slide()
	_visual.scale.x = facing
	_hitbox.scale.x = facing


func _pressed(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_just_pressed(action)


func _attack() -> void:
	_attack_cd = float(_s.get("attack_cooldown_s", 0.32))
	var info := HitInfo.new()
	info.damage = int(_s.get("attack_damage", 14))
	info.source = self
	info.team = &"player"
	info.knockback = Vector2(facing * 220.0, -120.0)
	_hitbox.activate(info, float(_s.get("attack_active_s", 0.12)))
	var swing := Polygon2D.new()
	swing.polygon = PackedVector2Array([Vector2(8, -40), Vector2(38, -30), Vector2(42, -18), Vector2(10, -10)])
	swing.color = Color(RoomPalette.CANDLE, 0.8)
	_visual.add_child(swing)
	var t: Tween = swing.create_tween()
	t.tween_property(swing, "modulate:a", 0.0, 0.12)
	t.tween_callback(swing.queue_free)


func _on_hurt(info: HitInfo) -> void:
	if _dead:
		return
	health.apply(info.damage)
	velocity = info.knockback if info.knockback != Vector2.ZERO else Vector2(-facing * 200.0, -200.0)
	_hurt_t = float(_p.get("hurt_stun", 0.25))
	_hurtbox.invulnerable = true
	var t: Tween = create_tween()
	_visual.modulate = Color(3, 3, 3)
	t.tween_property(_visual, "modulate", Color.WHITE, 0.15)
	t.tween_interval(maxf(float(_p.get("hurt_invuln", 0.8)) - 0.15, 0.0))
	t.tween_callback(func() -> void: _hurtbox.invulnerable = false)


func _on_died() -> void:
	_dead = true
	var t: Tween = create_tween()
	t.tween_property(_visual, "rotation", -PI * 0.5 * facing, 0.3)
	died.emit()


static func _box(size: Vector2, pos: Vector2) -> CollisionShape2D:
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	s.shape = r
	s.position = pos
	return s


## A 24 x 48 Newcomer silhouette: Ink outline, Steel tunic, Honey scarf, Straw rim.
func _build_visual() -> Node2D:
	var v := Node2D.new()
	var parts: Array = [
		[RoomPalette.INK, [Vector2(-9, 0), Vector2(-9, -30), Vector2(-7, -36), Vector2(-6, -47), Vector2(6, -47), Vector2(7, -36), Vector2(9, -30), Vector2(9, 0)]],
		[RoomPalette.STEEL, [Vector2(-8, -12), Vector2(-8, -30), Vector2(8, -30), Vector2(8, -12)]],
		[RoomPalette.CHAR, [Vector2(-7, -1), Vector2(-7, -12), Vector2(-1, -12), Vector2(-1, -1)]],
		[RoomPalette.CHAR, [Vector2(1, -1), Vector2(1, -12), Vector2(7, -12), Vector2(7, -1)]],
		[RoomPalette.TAN, [Vector2(-5, -35), Vector2(-5, -46), Vector2(5, -46), Vector2(5, -35)]],
		[RoomPalette.DARK_OAK, [Vector2(-6, -42), Vector2(-6, -47), Vector2(6, -47), Vector2(6, -44)]],
		[RoomPalette.HONEY, [Vector2(-7, -30), Vector2(-7, -34), Vector2(7, -34), Vector2(7, -30), Vector2(-3, -30), Vector2(-5, -24), Vector2(-7, -24)]],
		[RoomPalette.STRAW, [Vector2(5, -46), Vector2(6, -46), Vector2(6, -36), Vector2(5, -36)]],
		[RoomPalette.CANDLE, [Vector2(2, -41), Vector2(4, -41), Vector2(4, -39), Vector2(2, -39)]],
		[RoomPalette.PEWTER, [Vector2(8, -22), Vector2(20, -30), Vector2(21, -28), Vector2(9, -20)]],
	]
	for p: Array in parts:
		var poly := Polygon2D.new()
		poly.color = p[0]
		poly.polygon = PackedVector2Array(p[1])
		v.add_child(poly)
	return v
