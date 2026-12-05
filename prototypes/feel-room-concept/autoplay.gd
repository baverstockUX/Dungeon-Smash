# PROTOTYPE - NOT FOR PRODUCTION
# Question: Is moving and fighting in one room fun for 60 seconds?
# Date: 2026-12-05
#
# Test driver, only loaded with `-- --autoplay`. A crude bot walks to the
# nearest enemy and attacks, jumps and rolls now and then, logs the state
# every second, saves screenshots to user://shots/ and quits after 60 s.
extends Node

var main
var t := 0.0
var next_log := 1.0
var shots := [1.5, 4.0, 7.0, 10.0, 13.0, 16.0, 19.0, 22.0, 25.0, 28.0, 31.0, 34.0, 37.0, 40.0, 43.0, 46.0, 49.0, 52.0, 55.0, 58.0]
var held: Array = []
var jump_hold := 0
var tap_queue: Array = []
var seconds_limit := 60.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir() + "/shots")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seconds="):
			seconds_limit = float(a.substr(10))


func _tap(action: String) -> void:
	Input.action_press(action)
	tap_queue.append(action)


func _hold(action: String, on: bool) -> void:
	if on and not held.has(action):
		Input.action_press(action)
		held.append(action)
	elif not on and held.has(action):
		Input.action_release(action)
		held.erase(action)


func _physics_process(delta: float) -> void:
	for a in tap_queue:
		if a != "jump":
			Input.action_release(a)
	tap_queue = tap_queue.filter(func(a): return a == "jump")
	if jump_hold > 0:
		jump_hold -= 1
		if jump_hold == 0:
			Input.action_release("jump")
			tap_queue.erase("jump")
	t += delta
	var p = main.player

	if "--idle" in OS.get_cmdline_user_args():
		_log_and_shoot(p)
		return
	var target = null
	var best := 99999.0
	for e in main.enemies:
		var d: float = absf(e.position.x - p.position.x)
		if d < best:
			best = d
			target = e
	if target != null and not p.dead:
		var dx: float = target.position.x - p.position.x
		_hold("move_right", dx > 20.0)
		_hold("move_left", dx < -20.0)
		if absf(dx) < 36.0 and absf(target.position.y - p.position.y) < 30.0:
			if randf() < 0.25:
				_tap("heavy" if randf() < 0.2 else "attack")
		if randf() < 0.01 or (p.is_on_wall() and p.is_on_floor()) or (target.position.y < p.position.y - 30.0 and absf(dx) < 60.0 and randf() < 0.05):
			if jump_hold == 0:
				_tap("jump")
				jump_hold = 18
		if randf() < 0.008:
			_tap("dash")
		if target.state == "windup" and absf(dx) < 60.0 and randf() < 0.1:
			_tap("dash")
	else:
		_hold("move_right", false)
		_hold("move_left", false)

	_log_and_shoot(p)


func _log_and_shoot(p) -> void:
	if t >= next_log:
		next_log += 1.0
		print("AUTOPLAY t=%.0f hp=%d wave=%d kills=%d enemies=%d arrows=%d pos=(%.0f,%.0f) over=%s" % [t, p.health, main.wave, main.kills, main.enemies.size(), main.projectiles.size(), p.position.x, p.position.y, str(main.game_over)])
	if not shots.is_empty() and t >= shots[0]:
		var name := "shot_%02d.png" % int(shots[0])
		shots.pop_front()
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(OS.get_user_data_dir() + "/shots/" + name)
			print("AUTOPLAY saved ", name)
	if t >= seconds_limit or (main.game_over and t > 5.0 and shots.is_empty()):
		print("AUTOPLAY done t=%.1f wave=%d kills=%d hp=%d over=%s" % [t, main.wave, main.kills, p.health, str(main.game_over)])
		get_tree().quit()
