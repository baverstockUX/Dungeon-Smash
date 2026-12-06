extends GdUnitTestSuite
## PlayerMotor kinematics and state machine (player-controller.md acceptance
## criteria 1 to 11), stepped at a fixed 60 Hz on a simulated flat floor.

const DT: float = 1.0 / 60.0

var motor: PlayerMotor
var f: PlayerInputFrame
## Simulated feet height: 0 is the floor, negative is up.
var y: float
var x: float
var floor_on: bool
## When true the floor exists under the body (false = walked off a ledge).
var ground_exists: bool
var one_way: bool


func before_test() -> void:
	motor = PlayerMotor.new(CombatTestData.params(), AttackRunner.new())
	f = PlayerInputFrame.new()
	y = 0.0
	x = 0.0
	floor_on = true
	ground_exists = true
	one_way = false
	_tick()


## One tick: motor step, then a minimal move_and_slide against the floor.
func _tick() -> int:
	var ev: int = motor.step(f, floor_on, one_way and floor_on, DT)
	f.consume()
	x += motor.move_velocity.x * DT
	y += motor.move_velocity.y * DT
	if ground_exists and y >= 0.0 and motor.drop_timer <= 0.0:
		y = 0.0
		motor.velocity.y = 0.0
		floor_on = true
	else:
		floor_on = false
	return ev


func _ticks(n: int) -> int:
	var ev: int = 0
	for i: int in n:
		ev |= _tick()
	return ev


func _jump_peak(hold: bool) -> Array:
	f.jump_pressed = true
	f.jump_held = hold
	var peak: float = 0.0
	var peak_t: float = 0.0
	var t: float = 0.0
	for i: int in 120:
		if not hold and i == 0:
			f.jump_released = true
		_tick()
		t += DT
		if y < peak:
			peak = y
			peak_t = t
		if floor_on and i > 2:
			break
	return [-peak, peak_t]


func test_full_jump_peaks_at_114_6_px_at_0_347_s() -> void:
	var r: Array = _jump_peak(true)
	assert_float(r[0]).is_equal_approx(114.6, 2.0)
	assert_float(r[1]).is_equal_approx(0.347, DT)


func test_double_jump_at_apex_reaches_203_px() -> void:
	f.jump_pressed = true
	f.jump_held = true
	var peak: float = 0.0
	var fired: bool = false
	for i: int in 200:
		var vy_before: float = motor.velocity.y
		if not fired and i > 3 and vy_before >= 0.0:
			f.jump_pressed = true
			fired = true
		_tick()
		peak = minf(peak, y)
		if floor_on and i > 3:
			break
	assert_bool(fired).is_true()
	assert_float(-peak).is_equal_approx(203.2, 4.0)


## Acceptance 5 with the tap released on the press frame (the GDD's 23.2 px
## tap and its touch edge case); a release one frame later peaks near 31.7 px.
func test_tap_jump_peaks_below_28_px() -> void:
	var r: Array = _jump_peak(false)
	assert_float(r[0]).is_less(28.0)


func test_coyote_jump_at_0_10_s_is_a_full_jump() -> void:
	ground_exists = false
	_ticks(6)
	f.jump_pressed = true
	var ev: int = _tick()
	assert_int(ev & PlayerMotor.EV_JUMPED).is_not_zero()
	assert_float(motor.velocity.y).is_less(-600.0)


func test_jump_at_0_12_s_after_ledge_is_the_double_jump() -> void:
	ground_exists = false
	_ticks(7)
	f.jump_pressed = true
	var ev: int = _tick()
	assert_int(ev & PlayerMotor.EV_DOUBLE_JUMPED).is_not_zero()
	assert_int(ev & PlayerMotor.EV_JUMPED).is_zero()


func test_buffered_jump_fires_on_landing_frame() -> void:
	f.jump_pressed = true
	f.jump_held = false
	_tick()
	f.jump_released = true
	var landed_ev: int = 0
	var pressed: bool = false
	var t_press: float = 0.0
	var t: float = 0.0
	for i: int in 200:
		# Press 0.10 s before the landing we expect (tap jump lands quickly; use the double jump off).
		motor.air_jumps_left = 0
		if not pressed and motor.velocity.y > 0.0 and y > -12.0:
			f.jump_pressed = true
			pressed = true
			t_press = t
		var ev: int = _tick()
		t += DT
		if pressed and ev & PlayerMotor.EV_JUMPED:
			landed_ev = ev
			break
	assert_bool(pressed).is_true()
	assert_int(landed_ev & PlayerMotor.EV_JUMPED).is_not_zero()
	assert_float(t - t_press).is_less_equal(0.12 + DT)


func test_roll_covers_151_px_and_is_invulnerable_every_frame() -> void:
	f.dash_pressed = true
	var start: float = x
	var ev: int = _tick()
	assert_int(ev & PlayerMotor.EV_ROLLED).is_not_zero()
	var frames: int = 1
	var all_invuln: bool = motor.is_invulnerable()
	while motor.dash_time > 0.0 and frames < 60:
		_tick()
		frames += 1
		if motor.dash_time > 0.0:
			all_invuln = all_invuln and motor.is_invulnerable()
	# Distance covered at roll speed during the roll (excluding the exit velocity).
	assert_float(x - start).is_equal_approx(151.2, 4.0 + 300.0 * DT)
	assert_bool(all_invuln).is_true()


func test_held_dash_rolls_no_closer_than_0_35_s_with_vulnerable_gap() -> void:
	var starts: Array[float] = []
	var t: float = 0.0
	var vulnerable_frames: int = 0
	for i: int in 120:
		f.dash_pressed = true
		var ev: int = _tick()
		t += DT
		if ev & PlayerMotor.EV_ROLLED:
			starts.append(t)
		if starts.size() == 1 and not motor.is_invulnerable() and motor.dash_time <= 0.0:
			vulnerable_frames += 1
	assert_int(starts.size()).is_greater_equal(2)
	for i: int in range(1, starts.size()):
		assert_float(starts[i] - starts[i - 1]).is_greater_equal(0.35 - 0.001)
	assert_float(vulnerable_frames * DT).is_greater_equal(0.07 - DT)


func test_air_dash_once_per_airtime_and_refreshes_on_landing() -> void:
	f.jump_pressed = true
	f.jump_held = true
	_ticks(5)
	f.dash_pressed = true
	assert_int(_tick() & PlayerMotor.EV_AIR_DASHED).is_not_zero()
	_ticks(30)
	f.dash_pressed = true
	assert_int(_tick() & PlayerMotor.EV_AIR_DASHED).is_zero()
	for i: int in 120:
		_tick()
		if floor_on:
			break
	# The second press was buffered and may roll on landing; let the cooldown pass.
	_ticks(30)
	f.jump_pressed = true
	_ticks(5)
	f.dash_pressed = true
	assert_int(_tick() & PlayerMotor.EV_AIR_DASHED).is_not_zero()


func test_air_dash_iframes_scale_with_finesse() -> void:
	var p: PlayerParams = CombatTestData.params()
	p.apply_stats(0)
	assert_float(p.air_dash_iframes).is_equal_approx(0.10, 0.0001)
	p.apply_stats(4)
	assert_float(p.air_dash_iframes).is_equal_approx(0.14, 0.0001)
	p.apply_stats(2)
	assert_float(p.air_dash_iframes).is_equal_approx(0.12, 0.0001)


func test_dash_speed_mult_f2_examples_and_clamp() -> void:
	var p: PlayerParams = CombatTestData.params()
	assert_float(p.compute_dash_mult(3, 1, 0.0)).is_equal_approx(1.24, 0.0001)
	assert_float(p.compute_dash_mult(-1, 0, 0.0)).is_equal_approx(0.96, 0.0001)
	assert_float(p.compute_dash_mult(5, 2, 0.2)).is_equal_approx(1.40, 0.0001)


func test_down_jump_on_one_way_drops_and_on_solid_jumps() -> void:
	one_way = true
	f.down = true
	f.jump_pressed = true
	var ev: int = _tick()
	assert_int(ev & PlayerMotor.EV_DROP_STARTED).is_not_zero()
	assert_int(ev & PlayerMotor.EV_JUMPED).is_zero()
	before_test()
	one_way = false
	f.down = true
	f.jump_pressed = true
	ev = _tick()
	assert_int(ev & PlayerMotor.EV_JUMPED).is_not_zero()


func test_hurt_stuns_0_25_s_and_protects_0_8_s() -> void:
	motor.hurt(1)
	assert_int(motor.state).is_equal(PlayerMotor.State.HURT)
	f.jump_pressed = true
	assert_int(_tick() & PlayerMotor.EV_JUMPED).is_zero()
	_ticks(13)
	assert_float(motor.stun).is_greater(0.0)
	_ticks(2)
	assert_float(motor.stun).is_equal(0.0)
	assert_bool(motor.is_invulnerable()).is_true()
	_ticks(30)
	assert_bool(motor.is_invulnerable()).is_true()
	_ticks(3)
	assert_bool(motor.is_invulnerable()).is_false()


func test_dash_while_stunned_is_ignored_not_buffered() -> void:
	motor.hurt(1)
	f.dash_pressed = true
	_tick()
	_ticks(16)
	assert_float(motor.dash_time).is_equal(0.0)
	assert_int(motor.state).is_not_equal(PlayerMotor.State.ROLL)


func test_death_emits_died_exactly_after_1_5_s_and_ignores_input() -> void:
	motor.die()
	var t: float = 0.0
	var died_at: float = -1.0
	for i: int in 120:
		f.jump_pressed = true
		f.dash_pressed = true
		var ev: int = _tick()
		t += DT
		assert_int(ev & (PlayerMotor.EV_JUMPED | PlayerMotor.EV_ROLLED)).is_zero()
		if ev & PlayerMotor.EV_DIED:
			died_at = t
	assert_float(died_at).is_equal_approx(1.5, DT)


func test_attack_startup_locks_jump_and_recovery_allows_cancel() -> void:
	motor.runner.load_weapon(CombatTestData.shortsword())
	f.attack_pressed = true
	_tick()
	f.jump_pressed = true
	f.jump_held = true
	assert_int(_tick() & PlayerMotor.EV_JUMPED).is_zero()
	motor.jump_buffer = 0.0
	_ticks(8)
	assert_int(motor.runner.phase).is_equal(AttackRunner.Phase.RECOVERY)
	f.jump_pressed = true
	var ev: int = _tick()
	assert_int(ev & PlayerMotor.EV_JUMPED).is_not_zero()
	assert_bool(motor.runner.is_busy()).is_false()


func test_dash_cancels_attack() -> void:
	motor.runner.load_weapon(CombatTestData.shortsword())
	f.attack_pressed = true
	_tick()
	f.dash_pressed = true
	var ev: int = _tick()
	assert_int(ev & PlayerMotor.EV_ROLLED).is_not_zero()
	assert_bool(motor.runner.is_busy()).is_false()


func test_hub_mode_ignores_combat_actions() -> void:
	motor.hub_mode = true
	motor.runner.load_weapon(CombatTestData.shortsword())
	f.attack_pressed = true
	f.dash_pressed = true
	_tick()
	assert_bool(motor.runner.is_busy()).is_false()
	assert_float(motor.dash_time).is_equal(0.0)


func test_session_never_breaks_the_transition_table() -> void:
	motor.runner.load_weapon(CombatTestData.shortsword())
	var script: Array = ["attack", "", "attack", "", "", "", "jump", "", "dash", "", "", "", "", "", "", "", "",
		"heavy", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "",
		"jump", "", "", "dash", "", "", "", "", "", "", "", "", "", "attack", "", "", "", ""]
	for step: String in script:
		match step:
			"attack":
				f.attack_pressed = true
			"heavy":
				f.heavy_pressed = true
			"jump":
				f.jump_pressed = true
				f.jump_held = true
			"dash":
				f.dash_pressed = true
		_tick()
	motor.hurt(-1)
	_ticks(40)
	motor.die()
	_ticks(10)
	assert_int(motor.illegal_transitions).is_equal(0)


func test_params_reject_dash_cooldown_below_guard() -> void:
	var p := PlayerParams.new()
	var bad: Dictionary = CombatTestData.player_balance()
	bad["dash_cooldown"] = 0.30
	p.load_dict(bad)
	assert_int(p.check().size()).is_equal(1)
	assert_str(p.check()[0]).contains("dash_cooldown")
	assert_float(p.effective_dash_cooldown()).is_equal_approx(0.35, 0.0001)
	assert_int(CombatTestData.params().check().size()).is_equal(0)


func test_params_reject_world_scale() -> void:
	var raw: Dictionary = CombatTestData.player_balance()
	raw["world_scale"] = 2
	assert_str(PlayerParams.check_raw(raw)[0]).contains("unknown key world_scale")


func test_iframe_share_is_0_80() -> void:
	assert_float(CombatTestData.params().iframe_share()).is_equal_approx(0.80, 0.0001)


func test_locked_mid_stride_stops_horizontal_motion() -> void:
	f.move_x = 1.0
	_ticks(30)
	assert_float(motor.move_velocity.x).is_greater(0.0)
	motor.set_locked(true)
	assert_float(motor.velocity.x).is_zero()
	assert_float(motor.move_velocity.x).is_zero()
	var start_x: float = x
	_ticks(30)
	assert_float(x).is_equal_approx(start_x, 0.0001)
	assert_float(motor.move_velocity.x).is_zero()


func test_locked_step_zeroes_horizontal_velocity_set_while_locked() -> void:
	motor.set_locked(true)
	motor.velocity.x = 250.0
	motor.move_velocity.x = 250.0
	_tick()
	assert_float(motor.velocity.x).is_zero()
	assert_float(motor.move_velocity.x).is_zero()


func test_unlock_after_lock_runs_again() -> void:
	f.move_x = 1.0
	_ticks(20)
	motor.set_locked(true)
	_ticks(5)
	motor.set_locked(false)
	_ticks(20)
	assert_float(motor.move_velocity.x).is_greater(0.0)
	assert_int(motor.illegal_transitions).is_equal(0)
