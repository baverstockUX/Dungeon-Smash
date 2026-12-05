# PROTOTYPE - NOT FOR PRODUCTION
# Question: Is moving and fighting in one room fun for 60 seconds?
# Date: 2026-12-05
#
# The adventurer: run, jump (coyote time, jump buffer, variable height, one
# double jump), drop through one-way platforms, ground roll with i-frames,
# air dash, a three-hit light combo and a heavy attack. Every tuning value is
# a constant at the top so a feel pass is one edit.
extends CharacterBody2D

const MAX_HEALTH := 100

const RUN_SPEED := 150.0
const GROUND_ACCEL := 1400.0
const GROUND_FRICTION := 1600.0
const AIR_ACCEL := 1000.0
const AIR_FRICTION := 500.0
const GRAVITY := 950.0
const FALL_GRAVITY_MULT := 1.35
const MAX_FALL := 420.0
const JUMP_VELOCITY := -330.0
const DOUBLE_JUMP_VELOCITY := -290.0
const JUMP_CUT := 0.45
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.12

const ROLL_SPEED := 270.0
const ROLL_TIME := 0.28
const AIR_DASH_SPEED := 380.0
const AIR_DASH_TIME := 0.14
const DASH_COOLDOWN := 0.35

const HURT_INVULN := 0.8
const HURT_STUN := 0.25

const ATTACKS := {
	"light1": {"startup": 0.05, "active": 0.08, "recovery": 0.16, "damage": 10, "knock": Vector2(110, -60), "size": Vector2(32, 22), "offset": Vector2(16, -14), "stop": 0.045, "shake": 1.5, "lunge": 60.0},
	"light2": {"startup": 0.05, "active": 0.08, "recovery": 0.16, "damage": 10, "knock": Vector2(110, -60), "size": Vector2(32, 22), "offset": Vector2(16, -14), "stop": 0.045, "shake": 1.5, "lunge": 60.0},
	"light3": {"startup": 0.08, "active": 0.1, "recovery": 0.26, "damage": 20, "knock": Vector2(240, -150), "size": Vector2(36, 26), "offset": Vector2(18, -15), "stop": 0.08, "shake": 3.0, "lunge": 110.0},
	"heavy": {"startup": 0.26, "active": 0.12, "recovery": 0.34, "damage": 35, "knock": Vector2(320, -190), "size": Vector2(44, 30), "offset": Vector2(20, -16), "stop": 0.11, "shake": 5.0, "lunge": 150.0},
}

var main
var health := MAX_HEALTH
var dead := false
var facing := 1

var coyote := 0.0
var jump_buffer := 0.0
var air_jumps := 1
var drop_timer := 0.0

var dash_time := 0.0
var dash_speed := 0.0
var dash_cooldown := 0.0
var air_dash_used := false
var rolling := false

var invuln := 0.0
var hurt_time := 0.0

var attack_kind := ""
var attack_phase := ""
var attack_t := 0.0
var combo := 0
var queued_attack := false
var hit_ids: Array = []
var swing_roll := 10
var damage_mult := 1.0
var blessing_next := 1.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	floor_snap_length = 4.0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 24)
	shape.shape = rect
	shape.position = Vector2(0, -12)
	add_child(shape)


func hurt_rect() -> Rect2:
	return Rect2(position.x - 6, position.y - 24, 12, 24)


func attack_rect() -> Rect2:
	var data: Dictionary = ATTACKS[attack_kind]
	var centre: Vector2 = position + Vector2(data.offset.x * facing, data.offset.y)
	return Rect2(centre - data.size / 2.0, data.size)


func _physics_process(delta: float) -> void:
	if dead:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		velocity.x = move_toward(velocity.x, 0.0, GROUND_FRICTION * delta)
		move_and_slide()
		queue_redraw()
		return

	invuln = maxf(invuln - delta, 0.0)
	hurt_time = maxf(hurt_time - delta, 0.0)
	dash_cooldown = maxf(dash_cooldown - delta, 0.0)
	jump_buffer = maxf(jump_buffer - delta, 0.0)
	if drop_timer > 0.0:
		drop_timer -= delta
		if drop_timer <= 0.0:
			set_collision_mask_value(2, true)

	var on_floor := is_on_floor()
	if on_floor:
		coyote = COYOTE_TIME
		air_jumps = 1
		air_dash_used = false
	else:
		coyote = maxf(coyote - delta, 0.0)

	var input_x := Input.get_axis("move_left", "move_right")
	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER

	var can_act := hurt_time <= 0.0

	# Dash or roll cancels anything except being hit.
	if can_act and Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0 and dash_time <= 0.0:
		if on_floor or not air_dash_used:
			if input_x != 0.0:
				facing = 1 if input_x > 0.0 else -1
			_end_attack()
			rolling = on_floor
			if on_floor:
				dash_time = ROLL_TIME
				dash_speed = ROLL_SPEED
				invuln = maxf(invuln, ROLL_TIME)
			else:
				dash_time = AIR_DASH_TIME
				dash_speed = AIR_DASH_SPEED
				air_dash_used = true
				invuln = maxf(invuln, 0.1)
			dash_cooldown = DASH_COOLDOWN
			main.puff(position + Vector2(-facing * 6, -4), Color(0.8, 0.75, 0.7, 0.6), 6)

	if dash_time > 0.0:
		dash_time -= delta
		velocity.x = facing * dash_speed
		if rolling:
			velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		else:
			velocity.y = 0.0
		if dash_time <= 0.0:
			rolling = false
			velocity.x = facing * RUN_SPEED
		move_and_slide()
		queue_redraw()
		return

	# Attacks.
	if can_act:
		if Input.is_action_just_pressed("attack"):
			if attack_kind == "":
				_start_attack("light1")
			elif attack_kind.begins_with("light") and attack_phase != "startup":
				queued_attack = true
		elif Input.is_action_just_pressed("heavy") and attack_kind == "":
			_start_attack("heavy")
	_update_attack(delta)

	if can_act and attack_kind == "" and input_x != 0.0:
		facing = 1 if input_x > 0.0 else -1

	# Horizontal movement.
	if hurt_time > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, AIR_FRICTION * delta)
	elif attack_kind != "":
		velocity.x = move_toward(velocity.x, input_x * RUN_SPEED * 0.2, GROUND_FRICTION * 0.6 * delta)
	else:
		var target := input_x * RUN_SPEED
		var rate: float
		if on_floor:
			rate = GROUND_ACCEL if input_x != 0.0 else GROUND_FRICTION
		else:
			rate = AIR_ACCEL if input_x != 0.0 else AIR_FRICTION
		velocity.x = move_toward(velocity.x, target, rate * delta)

	# Jumping, double jumping and dropping through platforms.
	var attack_locks_jump := attack_kind != "" and attack_phase != "recovery"
	if jump_buffer > 0.0 and can_act and not attack_locks_jump:
		if Input.is_action_pressed("move_down") and on_floor and _on_one_way():
			set_collision_mask_value(2, false)
			drop_timer = 0.22
			jump_buffer = 0.0
			position.y += 2.0
		elif coyote > 0.0:
			_end_attack()
			velocity.y = JUMP_VELOCITY
			coyote = 0.0
			jump_buffer = 0.0
		elif air_jumps > 0:
			_end_attack()
			velocity.y = DOUBLE_JUMP_VELOCITY
			air_jumps -= 1
			jump_buffer = 0.0
			main.puff(position, Color(0.9, 0.9, 1.0, 0.5), 7)
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	var g := GRAVITY * (FALL_GRAVITY_MULT if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * delta, MAX_FALL)

	move_and_slide()
	queue_redraw()


func _on_one_way() -> bool:
	for r in main.oneway_rects:
		if absf(position.y - r.position.y) < 3.0 and position.x > r.position.x - 4.0 and position.x < r.end.x + 4.0:
			return true
	return false


func _start_attack(kind: String) -> void:
	attack_kind = kind
	attack_phase = "startup"
	attack_t = 0.0
	queued_attack = false
	hit_ids.clear()
	if kind.begins_with("light"):
		combo = int(kind.substr(5))


func _end_attack() -> void:
	attack_kind = ""
	attack_phase = ""
	queued_attack = false
	combo = 0


func _update_attack(delta: float) -> void:
	if attack_kind == "":
		return
	var data: Dictionary = ATTACKS[attack_kind]
	attack_t += delta
	if attack_phase == "startup":
		if attack_t >= data.startup:
			attack_phase = "active"
			attack_t = 0.0
			velocity.x = facing * data.lunge
			# Every swing rolls a d20: 20 is a critical hit, 1 a fumble.
			swing_roll = main.roll_d20()
	elif attack_phase == "active":
		_check_hits(data)
		if attack_t >= data.active:
			attack_phase = "recovery"
			attack_t = 0.0
	elif attack_phase == "recovery":
		if queued_attack and combo < 3:
			_start_attack("light%d" % (combo + 1))
		elif attack_t >= data.recovery:
			_end_attack()


func _check_hits(data: Dictionary) -> void:
	var rect := attack_rect()
	for e in main.enemies.duplicate():
		if e.alive and not hit_ids.has(e) and rect.intersects(e.hurt_rect()):
			hit_ids.append(e)
			var spark_pos: Vector2 = e.hurt_rect().get_center()
			var dmg: float = data.damage * damage_mult
			var knock := Vector2(data.knock.x * facing, data.knock.y)
			if swing_roll == 20:
				e.take_hit(int(round(dmg * 2.0)), knock * 1.5)
				main.hit_stop(data.stop * 2.5)
				main.add_shake(data.shake + 4.0)
				main.spark(spark_pos, Color(1.0, 0.8, 0.2))
				main.puff(spark_pos, Color(1.0, 0.85, 0.3, 0.8), 12)
				main.float_text(spark_pos + Vector2(0, -14), "NAT 20! CRIT", Color(1.0, 0.85, 0.3))
			elif swing_roll == 1:
				e.take_hit(int(round(dmg * 0.5)), knock * 0.3)
				main.float_text(spark_pos + Vector2(0, -14), "Fumble...", Color(0.7, 0.7, 0.75))
			else:
				e.take_hit(int(round(dmg)), knock)
				main.hit_stop(data.stop)
				main.add_shake(data.shake)
				main.spark(spark_pos, Color(1.0, 0.95, 0.7) if damage_mult <= 1.0 else Color(0.6, 0.85, 1.0))
	# A well-timed swing cuts arrows out of the air.
	for a in main.projectiles.duplicate():
		if rect.has_point(a.position):
			main.spark(a.position, Color(0.7, 0.9, 1.0))
			main.remove_arrow(a)


func take_damage(amount: int, from_x: float) -> void:
	if dead or invuln > 0.0:
		return
	health -= amount
	invuln = HURT_INVULN
	hurt_time = HURT_STUN
	_end_attack()
	dash_time = 0.0
	rolling = false
	var dir := 1.0 if position.x >= from_x else -1.0
	velocity = Vector2(dir * 180.0, -160.0)
	main.hit_stop(0.09)
	main.add_shake(5.0)
	main.puff(position + Vector2(0, -12), Color(0.9, 0.2, 0.2, 0.8), 8)
	if health <= 0:
		dead = true
		main.on_player_died()


func _draw() -> void:
	if not dead and invuln > 0.0 and not rolling and int(Time.get_ticks_msec() / 60) % 2 == 0:
		return
	var f := float(facing)
	var cloak := Color(0.2, 0.45, 0.55)
	var tunic := Color(0.78, 0.52, 0.24)
	var skin := Color(0.95, 0.78, 0.62)
	var boots := Color(0.25, 0.17, 0.12)
	if dead:
		draw_rect(Rect2(-12, -6, 24, 6), tunic)
		draw_circle(Vector2(12 * f, -4), 4, skin)
		return
	if rolling:
		draw_circle(Vector2(0, -8), 8, cloak)
		draw_circle(Vector2(2 * f, -9), 5, tunic)
		return

	# Legs, body, cloak, head, eye.
	var stride := 0.0
	if absf(velocity.x) > 10.0 and is_on_floor():
		stride = sin(Time.get_ticks_msec() / 70.0) * 2.0
	draw_rect(Rect2(-5 + stride, -8, 4, 8), boots)
	draw_rect(Rect2(1 - stride, -8, 4, 8), boots)
	draw_rect(Rect2(-6 - 2 * f, -20, 4, 13), cloak)
	draw_rect(Rect2(-5, -20, 10, 12), tunic)
	draw_rect(Rect2(-5, -11, 10, 2), Color(0.3, 0.2, 0.12))
	draw_circle(Vector2(0, -24), 5, skin)
	draw_rect(Rect2(-5, -29, 10, 3), cloak)
	draw_rect(Rect2(2 * f - 0.5, -25, 1.5, 1.5), Color(0.1, 0.1, 0.15))

	# Sword: raised in wind-up, swept arc when active, at the side otherwise.
	var steel := Color(0.85, 0.88, 0.95)
	if attack_kind == "":
		draw_line(Vector2(5 * f, -12), Vector2(12 * f, -4), steel, 2.0)
	elif attack_phase == "startup":
		var back := -1.0 if attack_kind == "heavy" else -0.6
		draw_line(Vector2(3 * f, -16), Vector2(back * 12 * f, -28), steel, 2.0)
	else:
		var heavy := attack_kind == "heavy" or attack_kind == "light3"
		var radius := 22.0 if heavy else 17.0
		var colour := Color(1.0, 0.8, 0.4, 0.9) if heavy else Color(1.0, 1.0, 1.0, 0.85)
		var a0: float
		var a1: float
		if facing > 0:
			a0 = -1.3
			a1 = 1.0
		else:
			a0 = PI - 1.0
			a1 = PI + 1.3
		var alpha := 1.0 if attack_phase == "active" else 0.35
		colour.a *= alpha
		draw_arc(Vector2(2 * f, -14), radius, a0, a1, 12, colour, 3.0 if heavy else 2.0)
		draw_line(Vector2(3 * f, -14), Vector2(3 * f, -14) + Vector2(cos(a1 if facing > 0 else a0), sin(a1 if facing > 0 else a0)) * radius, steel, 2.0)

	if main.show_boxes:
		var hr := hurt_rect()
		draw_rect(Rect2(hr.position - position, hr.size), Color(0, 1, 0, 0.5), false, 1.0)
		if attack_kind != "" and attack_phase == "active":
			var ar := attack_rect()
			draw_rect(Rect2(ar.position - position, ar.size), Color(1, 0, 0, 0.6), false, 1.0)
