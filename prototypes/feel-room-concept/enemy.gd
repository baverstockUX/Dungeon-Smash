# PROTOTYPE - NOT FOR PRODUCTION
# Question: Is moving and fighting in one room fun for 60 seconds?
# Date: 2026-12-05
#
# Two enemy types sharing one script:
#   grunt  - walks in, telegraphs with a raised club, then lunges.
#   archer - keeps its distance, aims (shown as a line), then fires an arrow.
# Any hit staggers them, so aggression can interrupt a wind-up.
extends CharacterBody2D

const GRAVITY := 950.0

const STATS := {
	"grunt": {"hp": 40, "speed": 62.0, "range": 30.0, "windup": 0.45, "active": 0.14, "recover": 0.7, "damage": 15, "lunge": 170.0},
	"archer": {"hp": 25, "speed": 58.0, "near": 120.0, "far": 230.0, "windup": 0.75, "recover": 1.1, "damage": 10, "arrow_speed": 240.0},
}

var main
var kind := "grunt"
var hp := 1
var alive := true
var facing := -1
var state := "spawning"
var state_t := 0.0
var spawn_delay := 0.0
var flash := 0.0
var cooldown := 0.6
var hit_player := false
var aim_dir := Vector2.ZERO
var jump_cooldown := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(4, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	floor_snap_length = 4.0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 22)
	shape.shape = rect
	shape.position = Vector2(0, -11)
	add_child(shape)
	hp = STATS[kind].hp
	state_t = 0.6 + spawn_delay


func hurt_rect() -> Rect2:
	return Rect2(position.x - 7, position.y - 22, 14, 22)


func _set_state(s: String, t: float) -> void:
	state = s
	state_t = t


func _physics_process(delta: float) -> void:
	var s: Dictionary = STATS[kind]
	flash = maxf(flash - delta, 0.0)
	cooldown = maxf(cooldown - delta, 0.0)
	jump_cooldown = maxf(jump_cooldown - delta, 0.0)
	state_t -= delta
	velocity.y = minf(velocity.y + GRAVITY * delta, 420.0)

	var player = main.player
	var dx: float = player.position.x - position.x
	var dy: float = player.position.y - position.y

	match state:
		"spawning":
			velocity.x = 0.0
			if state_t <= 0.0:
				_set_state("move", 0.0)
		"stagger":
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			if state_t <= 0.0 and is_on_floor():
				_set_state("move", 0.0)
		"move":
			if player.dead:
				velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			elif kind == "grunt":
				_grunt_move(s, dx, dy)
			else:
				_archer_move(s, dx, dy)
		"windup":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if kind == "archer":
				aim_dir = (player.position + Vector2(0, -12) - (position + Vector2(0, -14))).normalized()
			if state_t <= 0.0:
				if kind == "grunt":
					hit_player = false
					velocity.x = facing * s.lunge
					_set_state("attack", s.active)
				else:
					main.spawn_arrow(position + Vector2(facing * 8, -14), aim_dir * s.arrow_speed)
					_set_state("recover", s.recover)
					cooldown = s.recover + 0.4
		"attack":
			if not hit_player and _club_rect().intersects(player.hurt_rect()):
				hit_player = true
				player.take_damage(s.damage, position.x)
			if state_t <= 0.0:
				_set_state("recover", s.recover)
				cooldown = s.recover + 0.3
		"recover":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if state_t <= 0.0:
				_set_state("move", 0.0)

	move_and_slide()
	queue_redraw()


func _grunt_move(s: Dictionary, dx: float, dy: float) -> void:
	facing = 1 if dx > 0.0 else -1
	if absf(dx) < s.range and absf(dy) < 28.0 and cooldown <= 0.0:
		_set_state("windup", s.windup)
		return
	var want: float = facing * s.speed if absf(dx) > 18.0 else 0.0
	# Hop over the raised block, or up to a platform the player stands on.
	if is_on_floor() and jump_cooldown <= 0.0:
		if (is_on_wall() and want != 0.0) or (dy < -40.0 and absf(dx) < 48.0):
			velocity.y = -390.0
			jump_cooldown = 1.2
	velocity.x = move_toward(velocity.x, want + _separation(), 600.0 * get_physics_process_delta_time())


func _archer_move(s: Dictionary, dx: float, dy: float) -> void:
	facing = 1 if dx > 0.0 else -1
	var dist := absf(dx)
	var want := 0.0
	if dist < s.near:
		want = -facing * s.speed
		# Cornered against a wall: stand and shoot instead of grinding.
		if (position.x < 40.0 and want < 0.0) or (position.x > main.ROOM_W - 40.0 and want > 0.0):
			want = 0.0
	elif dist > s.far:
		want = facing * s.speed
	if is_on_floor() and is_on_wall() and want != 0.0 and jump_cooldown <= 0.0:
		velocity.y = -390.0
		jump_cooldown = 1.2
	velocity.x = move_toward(velocity.x, want + _separation(), 600.0 * get_physics_process_delta_time())
	if cooldown <= 0.0 and dist < 320.0 and absf(dy) < 140.0:
		_set_state("windup", s.windup)


func _separation() -> float:
	var push := 0.0
	for e in main.enemies:
		if e != self and absf(e.position.x - position.x) < 14.0 and absf(e.position.y - position.y) < 20.0:
			push += 40.0 if position.x >= e.position.x else -40.0
	return push


func _club_rect() -> Rect2:
	return Rect2(position.x + (2 if facing > 0 else -26), position.y - 20, 24, 18)


func take_hit(damage: int, knock: Vector2) -> void:
	if not alive:
		return
	hp -= damage
	flash = 0.12
	velocity = knock
	_set_state("stagger", 0.22 + knock.length() / 1400.0)
	cooldown = maxf(cooldown, 0.35)
	if hp <= 0:
		alive = false
		main.on_enemy_killed(self)


func _draw() -> void:
	var f := float(facing)
	if state == "spawning":
		var k := clampf(1.0 - state_t / 0.6, 0.0, 1.0)
		draw_circle(Vector2(0, -10), 12.0 * (1.0 - k) + 2.0, Color(0.6, 0.3, 0.8, 0.35 + 0.4 * k))
		if state_t > 0.6:
			return
	var white := flash > 0.0
	if kind == "grunt":
		var skin := Color(0.42, 0.6, 0.3) if not white else Color.WHITE
		var hide := Color(0.4, 0.27, 0.16) if not white else Color.WHITE
		draw_rect(Rect2(-7, -6, 5, 6), hide)
		draw_rect(Rect2(2, -6, 5, 6), hide)
		draw_rect(Rect2(-8, -18, 16, 13), hide)
		draw_circle(Vector2(2 * f, -19), 6, skin)
		draw_rect(Rect2(6 * f - 1, -22, 2, 2), Color(1.0, 0.2, 0.1))
		var club := Color(0.5, 0.35, 0.2)
		if state == "windup":
			draw_line(Vector2(-2 * f, -14), Vector2(-10 * f, -32), club, 4.0)
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 40.0)
			draw_circle(Vector2(0, -36), 2.5, Color(1.0, 0.3, 0.2, pulse))
		elif state == "attack":
			draw_line(Vector2(4 * f, -14), Vector2(22 * f, -8), club, 4.0)
		else:
			draw_line(Vector2(6 * f, -12), Vector2(12 * f, -2), club, 4.0)
	else:
		var robe := Color(0.42, 0.3, 0.55) if not white else Color.WHITE
		draw_rect(Rect2(-5, -6, 4, 6), Color(0.2, 0.15, 0.2))
		draw_rect(Rect2(1, -6, 4, 6), Color(0.2, 0.15, 0.2))
		draw_rect(Rect2(-6, -19, 12, 14), robe)
		draw_circle(Vector2(0, -22), 5, robe)
		draw_rect(Rect2(2 * f - 1, -23, 2, 2), Color(0.9, 0.9, 0.3))
		var bow := Color(0.6, 0.45, 0.25)
		if facing > 0:
			draw_arc(Vector2(6 * f, -14), 7, -PI / 2.0, PI / 2.0, 8, bow, 1.5)
		else:
			draw_arc(Vector2(6 * f, -14), 7, PI / 2.0, 3.0 * PI / 2.0, 8, bow, 1.5)
		if state == "windup":
			var k2 := clampf(1.0 - state_t / STATS.archer.windup, 0.0, 1.0)
			var start := Vector2(6 * f, -14)
			draw_line(start, start + aim_dir * 260.0, Color(1.0, 0.3, 0.3, 0.15 + 0.5 * k2), 1.0)

	if hp < STATS[kind].hp and alive:
		var w := 16.0 * float(hp) / float(STATS[kind].hp)
		draw_rect(Rect2(-8, -34, 16, 2), Color(0.1, 0.05, 0.05))
		draw_rect(Rect2(-8, -34, w, 2), Color(0.9, 0.25, 0.2))

	if main.show_boxes:
		var hr := hurt_rect()
		draw_rect(Rect2(hr.position - position, hr.size), Color(0, 1, 0, 0.5), false, 1.0)
		if state == "attack":
			var cr := _club_rect()
			draw_rect(Rect2(cr.position - position, cr.size), Color(1, 0, 0, 0.6), false, 1.0)
