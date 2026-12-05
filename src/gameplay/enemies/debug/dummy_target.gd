class_name EnemyArenaDummy
extends CharacterBody2D
## Debug-arena stand-in for the player: a Hurtbox on the player layer with
## Health (it never dies, it refills), 0.8 s hurt invulnerability
## (combat.md R10), a Newcomer sprite or silhouette, floating damage numbers,
## optional pacing, and an optional auto swing (a contract [Hitbox] on the
## player team) so enemy hit reactions can be watched. Debug only.

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

var health: Health = Health.new(130)
var hurtbox: Hurtbox
var hitbox: Hitbox
var pace: bool = false
var auto_swing: bool = false
var swing_every_s: float = 0.6
var facing: int = 1
var _invuln: float = 0.0
var _swing_left: float = 0.4
var _flash: float = 0.0
var _numbers: Array[Dictionary] = []
var _sprite: AnimatedSprite2D = null
var _pace_dir: float = 1.0
var _home_x: float = 0.0


func _ready() -> void:
	_home_x = global_position.x
	collision_layer = PhysicsLayers.PLAYER_BODY
	collision_mask = PhysicsLayers.WORLD_SOLID | PhysicsLayers.WORLD_ONEWAY
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(24, 48)
	cs.shape = r
	cs.position = Vector2(0, -24)
	add_child(cs)
	hurtbox = Hurtbox.new()
	hurtbox.team = &"player"
	hurtbox.collision_layer = PhysicsLayers.PLAYER_HURTBOX
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(24, 48)
	hs.shape = hr
	hs.position = Vector2(0, -24)
	hurtbox.add_child(hs)
	add_child(hurtbox)
	hurtbox.hurt.connect(_on_hurt)
	hitbox = Hitbox.new()
	hitbox.collision_layer = PhysicsLayers.PLAYER_HITBOX
	hitbox.collision_mask = PhysicsLayers.ENEMY_HURTBOX
	var bs := CollisionShape2D.new()
	var br := RectangleShape2D.new()
	br.size = Vector2(64, 44)
	bs.shape = br
	bs.position = Vector2(32, -28)
	hitbox.add_child(bs)
	add_child(hitbox)
	_sprite = SpriteLibrary.make_sprite("newcomer")
	if _sprite != null:
		add_child(_sprite)


func _on_hurt(info: HitInfo) -> void:
	if _invuln > 0.0 and not info.tags.has(&"dot"):
		return
	if info.damage > 0:
		health.apply(info.damage)
		_numbers.append({"v": info.damage, "t": 0.0, "x": float(_numbers.size() % 3) * 6.0})
		_flash = 0.12
		if not info.tags.has(&"dot"):
			_invuln = 0.8
	velocity += info.knockback * 0.5
	if health.hp <= 1:
		health.heal(health.max_hp)


func _physics_process(delta: float) -> void:
	_invuln = maxf(0.0, _invuln - delta)
	_flash = maxf(0.0, _flash - delta)
	velocity.y = minf(velocity.y + 1900.0 * delta, 840.0)
	var want: float = 0.0
	if pace:
		if absf(global_position.x - _home_x) > 120.0:
			_pace_dir = -signf(global_position.x - _home_x)
		want = _pace_dir * 120.0
	velocity.x = move_toward(velocity.x, want, 1800.0 * delta)
	move_and_slide()
	var nearest: Node2D = null
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		var b := e as EnemyBody
		if b != null and not b.is_dead() and (nearest == null or absf(b.global_position.x - global_position.x) < absf(nearest.global_position.x - global_position.x)):
			nearest = b
	if nearest != null:
		facing = 1 if nearest.global_position.x > global_position.x else -1
		hitbox.scale.x = float(facing)
	if auto_swing:
		_swing_left -= delta
		if _swing_left <= 0.0 and nearest != null and absf(nearest.global_position.x - global_position.x) < 110.0:
			_swing_left = swing_every_s
			var info := HitInfo.new()
			info.team = &"player"
			info.damage = 10
			info.source = self
			info.knockback = Vector2(220.0 * float(facing), -120.0)
			hitbox.activate(info, 0.08)
	for n: Dictionary in _numbers:
		n["t"] = float(n["t"]) + delta
	_numbers = _numbers.filter(func(n: Dictionary) -> bool: return float(n["t"]) < 0.8)
	if _sprite != null:
		_sprite.scale.x = float(facing)
		_sprite.modulate = Color(4, 4, 4) if _flash > 0.0 else Color.WHITE
	queue_redraw()


func _draw() -> void:
	if _sprite == null:
		var c: Color = P.CANDLE if _flash > 0.0 else P.STEEL
		draw_rect(Rect2(-9, -40, 18, 30), P.INK)
		draw_rect(Rect2(-8, -39, 16, 28), c)
		draw_rect(Rect2(-8, -26, 16, 3), P.HONEY)
		draw_circle(Vector2(0, -44), 7.0, P.INK)
		draw_circle(Vector2(0, -44), 6.0, P.TAN)
		draw_rect(Rect2(-7, -10, 5, 10), P.DARK_OAK)
		draw_rect(Rect2(2, -10, 5, 10), P.DARK_OAK)
	if _invuln > 0.0 and fmod(_invuln, 0.12) < 0.06:
		draw_rect(Rect2(-14, -52, 28, 52), Color(P.CANDLE, 0.15))
	var font: Font = ThemeDB.fallback_font
	for n: Dictionary in _numbers:
		var tt: float = float(n["t"])
		var p := Vector2(-6.0 + float(n["x"]), -60.0 - tt * 20.0)
		draw_string(font, p + Vector2(1, 1), str(n["v"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, P.INK)
		draw_string(font, p, str(n["v"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, P.EMBER_RED)
	var w: float = 32.0
	draw_rect(Rect2(-w * 0.5 - 1, -70, w + 2, 4), P.INK)
	draw_rect(Rect2(-w * 0.5, -69, w * float(health.hp) / float(health.max_hp), 2), P.LICHEN)
