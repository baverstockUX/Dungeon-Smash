# PROTOTYPE - NOT FOR PRODUCTION
# Question: Is moving and fighting in one room fun for 60 seconds?
# Date: 2026-12-05
#
# Builds the whole test room in code: input map, level geometry, player,
# enemy waves, hit-stop, screen shake, simple effects and the HUD.
extends Node2D

const PlayerScript = preload("res://player.gd")
const EnemyScript = preload("res://enemy.gd")
const ArrowScript = preload("res://arrow.gd")
const DiceScript = preload("res://dice.gd")
const TouchScript = preload("res://touch_controls.gd")

const ROOM_W := 1280.0
const ROOM_H := 360.0
const FLOOR_Y := 320.0
const WAVE_PAUSE := 1.6
const FORTUNE_PAUSE := 3.6

var player: CharacterBody2D
var enemies: Array = []
var projectiles: Array = []
var effects: Array = []
var solid_rects: Array = []
var oneway_rects: Array = []

var wave := 0
var kills := 0
var time_alive := 0.0
var game_over := false
var show_boxes := false
var wave_timer := 1.0
var spawn_side := 0
var extra_foes := 0
var dice

var camera: Camera2D
var shake := 0.0
var hit_stop_until := 0

var hud_label: Label
var centre_label: Label
var centre_timer := 0.0
var bar_fill: ColorRect
var hint: Label
var touch


func _ready() -> void:
	Engine.time_scale = 1.0
	_setup_input()
	_build_room()

	player = PlayerScript.new()
	player.main = self
	player.position = Vector2(320, FLOOR_Y)
	add_child(player)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(ROOM_W)
	camera.limit_bottom = int(ROOM_H)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.position = player.position
	add_child(camera)
	camera.make_current()

	_build_hud()
	if centre_label.text == "":
		announce("Last orders! Survive the cellar.\nEvery swing rolls a d20: 20 crits, 1 fumbles.", 3.0)

	if "--autoplay" in OS.get_cmdline_user_args():
		var auto = load("res://autoplay.gd").new()
		auto.main = self
		add_child(auto)


# ---------------------------------------------------------------- input

func _setup_input() -> void:
	_action("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_action("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_action("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_action("jump", [KEY_SPACE, KEY_Z], [JOY_BUTTON_A])
	_action("attack", [KEY_J, KEY_X], [JOY_BUTTON_X])
	_action("heavy", [KEY_K, KEY_C], [JOY_BUTTON_Y])
	_action("dash", [KEY_L, KEY_SHIFT], [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER])
	_action("restart", [KEY_R], [JOY_BUTTON_START])
	_action("toggle_boxes", [KEY_F1], [])


func _action(action_name: String, keys: Array, buttons: Array, axis: int = -1, axis_value: float = 0.0) -> void:
	if InputMap.has_action(action_name):
		InputMap.erase_action(action_name)
	InputMap.add_action(action_name, 0.4)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action_name, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action_name, jb)
	if axis >= 0:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axis
		jm.axis_value = axis_value
		InputMap.action_add_event(action_name, jm)


# ---------------------------------------------------------------- level

func _build_room() -> void:
	# Solid geometry: floor, walls and a raised block in the middle.
	_add_block(Rect2(-40, FLOOR_Y, ROOM_W + 80, 60), false)
	_add_block(Rect2(-40, -200, 40, ROOM_H + 200), false)
	_add_block(Rect2(ROOM_W, -200, 40, ROOM_H + 200), false)
	_add_block(Rect2(576, 288, 128, 32), false)
	# One-way platforms: jump up through them, hold down and jump to drop.
	_add_block(Rect2(200, 248, 128, 8), true)
	_add_block(Rect2(952, 248, 128, 8), true)
	_add_block(Rect2(560, 200, 160, 8), true)
	_add_block(Rect2(360, 152, 96, 8), true)
	_add_block(Rect2(824, 152, 96, 8), true)


func _add_block(r: Rect2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_collision_layer_value(2 if one_way else 1, true)
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = r.size
	shape.shape = rect_shape
	shape.position = r.position + r.size / 2.0
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)
	if one_way:
		oneway_rects.append(r)
	else:
		solid_rects.append(r)


# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.08, 0.06, 0.08)
	bar_bg.position = Vector2(8, 8)
	bar_bg.size = Vector2(104, 10)
	layer.add_child(bar_bg)

	bar_fill = ColorRect.new()
	bar_fill.color = Color(0.85, 0.2, 0.22)
	bar_fill.position = Vector2(10, 10)
	bar_fill.size = Vector2(100, 6)
	layer.add_child(bar_fill)

	hud_label = Label.new()
	hud_label.position = Vector2(120, 4)
	hud_label.add_theme_font_size_override("font_size", 12)
	hud_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	layer.add_child(hud_label)

	centre_label = Label.new()
	centre_label.position = Vector2(0, 120)
	centre_label.size = Vector2(640, 60)
	centre_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centre_label.add_theme_font_size_override("font_size", 16)
	centre_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	centre_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.05))
	centre_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(centre_label)

	hint = Label.new()
	hint.position = Vector2(8, 340)
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.7, 0.66, 0.6))
	hint.text = "Move A/D  Jump Space  Attack J  Heavy K  Dash/Roll L  Drop S+Jump  Restart R  Hitboxes F1"
	layer.add_child(hint)

	dice = DiceScript.new()
	dice.main = self
	layer.add_child(dice)

	touch = TouchScript.new()
	touch.main = self
	layer.add_child(touch)
	if touch.active:
		on_touch_enabled()

	# Phones held upright get a nudge to turn sideways.
	var size := DisplayServer.window_get_size()
	if touch.active and size.y > size.x:
		announce("Turn your phone sideways to play.", 4.0)


func on_touch_enabled() -> void:
	hint.visible = false


func announce(text: String, duration: float) -> void:
	centre_label.text = text
	centre_timer = duration


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if hit_stop_until > 0 and Time.get_ticks_msec() >= hit_stop_until:
		Engine.time_scale = 1.0
		hit_stop_until = 0

	if Input.is_action_just_pressed("restart"):
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()
		return
	if Input.is_action_just_pressed("toggle_boxes"):
		show_boxes = not show_boxes

	# Camera follows the player with a little look-ahead.
	camera.position = player.position + Vector2(player.facing * 40.0, -40.0)
	shake = move_toward(shake, 0.0, 30.0 * delta)
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake

	if centre_timer > 0.0:
		centre_timer -= delta
		if centre_timer <= 0.0 and not game_over:
			centre_label.text = ""

	bar_fill.size.x = 100.0 * max(player.health, 0) / float(player.MAX_HEALTH)
	var secs := int(time_alive)
	hud_label.text = "Wave %d   Kills %d   %d:%02d" % [wave, kills, secs / 60, secs % 60]
	if player.damage_mult > 1.0:
		hud_label.text += "   Blessed blade"

	for e in effects:
		e.t += delta
	effects = effects.filter(func(e): return e.t < e.life)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if game_over:
		return
	time_alive += delta
	if enemies.is_empty():
		wave_timer -= delta
		if wave_timer <= 0.0:
			_start_wave()


func _start_wave() -> void:
	wave += 1
	player.damage_mult = player.blessing_next
	player.blessing_next = 1.0
	var grunts := mini(1 + wave + extra_foes, 7)
	extra_foes = 0
	var archers := mini(maxi(wave - 1, 0), 4)
	announce("Wave %d" % wave, 1.2)
	var delay := 0.0
	for i in grunts:
		_spawn("grunt", delay)
		delay += 0.35
	for i in archers:
		_spawn("archer", delay)
		delay += 0.35
	wave_timer = WAVE_PAUSE


func _spawn(kind: String, delay: float) -> void:
	var e = EnemyScript.new()
	e.main = self
	e.kind = kind
	spawn_side = 1 - spawn_side
	var x := 64.0 if spawn_side == 0 else ROOM_W - 64.0
	x += randf_range(-24.0, 24.0)
	e.position = Vector2(x, FLOOR_Y)
	e.spawn_delay = delay
	enemies.append(e)
	add_child(e)


func spawn_arrow(pos: Vector2, vel: Vector2) -> void:
	var a = ArrowScript.new()
	a.main = self
	a.position = pos
	a.vel = vel
	projectiles.append(a)
	add_child(a)


func remove_arrow(a) -> void:
	projectiles.erase(a)
	a.queue_free()


func on_enemy_killed(e) -> void:
	enemies.erase(e)
	kills += 1
	puff(e.position + Vector2(0, -10), Color(0.9, 0.8, 0.6), 14)
	e.queue_free()
	if enemies.is_empty() and not game_over:
		wave_timer = FORTUNE_PAUSE
		announce("Wave %d cleared" % wave, 1.0)
		dice.roll(roll_d20())


# ---------------------------------------------------------------- d20

func roll_d20() -> int:
	return randi_range(1, 20)


# The Fortune Roll between waves. Returns [caption, colour] for the die.
func apply_fortune(r: int) -> Array:
	if r == 1:
		extra_foes += 2
		return ["Natural 1! Cursed: two more foes come for you.", Color(0.75, 0.75, 0.8)]
	if r <= 7:
		extra_foes += 1
		return ["%d. Bad luck: an extra foe joins the next wave." % r, Color(0.85, 0.6, 0.55)]
	if r <= 13:
		_heal(20)
		return ["%d. A swig of ale: +20 health." % r, Color(0.95, 0.8, 0.5)]
	if r <= 19:
		player.blessing_next = 1.5
		return ["%d. Blessed blade: +50%% damage next wave." % r, Color(0.7, 0.85, 1.0)]
	_heal(player.MAX_HEALTH)
	player.blessing_next = 1.5
	return ["Natural 20! Fully healed and blessed.", Color(1.0, 0.85, 0.3)]


func _heal(amount: int) -> void:
	player.health = mini(player.health + amount, player.MAX_HEALTH)
	puff(player.position + Vector2(0, -12), Color(0.5, 1.0, 0.5, 0.7), 12)


func float_text(pos: Vector2, text: String, colour: Color) -> void:
	effects.append({"kind": "text", "pos": pos, "text": text, "colour": colour, "r": 0.0, "t": 0.0, "life": 0.8})


func on_player_died() -> void:
	game_over = true
	var secs := int(time_alive)
	announce("You fell on wave %d with %d kills (%d:%02d).\nPress R, Start or the R button to try again." % [wave, kills, secs / 60, secs % 60], 999.0)


# ---------------------------------------------------------------- juice

func hit_stop(duration: float) -> void:
	Engine.time_scale = 0.05
	hit_stop_until = Time.get_ticks_msec() + int(duration * 1000.0)


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func puff(pos: Vector2, colour: Color, radius: float) -> void:
	effects.append({"kind": "puff", "pos": pos, "colour": colour, "r": radius, "t": 0.0, "life": 0.35})


func spark(pos: Vector2, colour: Color) -> void:
	effects.append({"kind": "spark", "pos": pos, "colour": colour, "r": 10.0, "t": 0.0, "life": 0.15})


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	# Cellar back wall: dark stone with a brick pattern and pillars.
	draw_rect(Rect2(0, 0, ROOM_W, ROOM_H), Color(0.11, 0.09, 0.13))
	for row in range(0, int(FLOOR_Y), 16):
		var offset := 0 if (row / 16) % 2 == 0 else 16
		for col in range(-16 + offset, int(ROOM_W), 32):
			draw_rect(Rect2(col + 1, row + 1, 30, 14), Color(0.14, 0.12, 0.16))
	for px in [96, 480, 800, 1184]:
		draw_rect(Rect2(px, 0, 24, FLOOR_Y), Color(0.09, 0.07, 0.1))
		# Torch with a warm glow.
		var torch := Vector2(px + 12, 96)
		draw_circle(torch, 40, Color(1.0, 0.6, 0.2, 0.06))
		draw_circle(torch, 22, Color(1.0, 0.6, 0.2, 0.1))
		draw_rect(Rect2(torch.x - 2, torch.y, 4, 12), Color(0.35, 0.22, 0.12))
		var flicker := 3.0 + sin(Time.get_ticks_msec() / 90.0 + px) * 0.8
		draw_circle(torch + Vector2(0, -2), flicker, Color(1.0, 0.75, 0.3))
	# Barrels near the walls for a tavern-cellar feel.
	for bx in [24, 48, 1216, 1240]:
		draw_rect(Rect2(bx - 10, FLOOR_Y - 22, 20, 22), Color(0.36, 0.22, 0.12))
		draw_rect(Rect2(bx - 10, FLOOR_Y - 16, 20, 2), Color(0.2, 0.2, 0.22))
		draw_rect(Rect2(bx - 10, FLOOR_Y - 7, 20, 2), Color(0.2, 0.2, 0.22))

	for r in solid_rects:
		draw_rect(r, Color(0.27, 0.24, 0.3))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(0.4, 0.36, 0.42))
	for r in oneway_rects:
		draw_rect(r, Color(0.45, 0.3, 0.17))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(0.6, 0.42, 0.24))

	for e in effects:
		var k: float = e.t / e.life
		var c: Color = e.colour
		c.a = 1.0 - k
		if e.kind == "puff":
			draw_circle(e.pos, e.r * (0.4 + k), c)
		elif e.kind == "text":
			var tp: Vector2 = e.pos + Vector2(-60, -18.0 * k)
			draw_string_outline(ThemeDB.fallback_font, tp, e.text, HORIZONTAL_ALIGNMENT_CENTER, 120, 10, 3, Color(0.05, 0.02, 0.02, c.a))
			draw_string(ThemeDB.fallback_font, tp, e.text, HORIZONTAL_ALIGNMENT_CENTER, 120, 10, c)
		else:
			draw_line(e.pos - Vector2(e.r * (1.0 - k), 0), e.pos + Vector2(e.r * (1.0 - k), 0), c, 2.0)
			draw_line(e.pos - Vector2(0, e.r * (1.0 - k)), e.pos + Vector2(0, e.r * (1.0 - k)), c, 2.0)
