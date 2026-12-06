class_name PlayerMotor
extends RefCounted
## Pure player kinematics and state machine (player-controller.md R1 to R13,
## combat.md R1 to R3). No nodes: the body feeds it a [PlayerInputFrame], the
## floor contact from the last [code]move_and_slide()[/code] and the hit-stop
## scaled delta, and applies the returned [member velocity]. Nothing here
## allocates per tick (control manifest rule 29).
##
## Frame priority (GDD): Dead, Locked, Hurt stun, dash input, ongoing dash,
## attack or cast input, horizontal movement, jump and drop-through, gravity.
##
## Usage:
## [codeblock]
## var motor := PlayerMotor.new(PlayerParams.from_db(db), runner)
## var ev: int = motor.step(frame, on_floor, on_one_way, delta)
## body.velocity = motor.velocity
## [/codeblock]

## Emitted when [member state] changes.
signal state_changed(from: State, to: State)

enum State { IDLE, RUN, RISE, FALL, ROLL, AIR_DASH, ATTACK, CAST, HURT, DEAD, LOCKED }

const EV_JUMPED: int = 1
const EV_DOUBLE_JUMPED: int = 2
const EV_LANDED: int = 4
const EV_ROLLED: int = 8
const EV_AIR_DASHED: int = 16
const EV_DROP_STARTED: int = 32
const EV_DROP_ENDED: int = 64
const EV_ATTACK_STARTED: int = 128
const EV_ATTACK_ACTIVE: int = 256
const EV_ATTACK_ENDED: int = 512
const EV_CAST_STARTED: int = 1024
const EV_CAST_DONE: int = 2048
const EV_CAST_CANCELLED: int = 4096
const EV_DIED: int = 8192
const EV_DASH_ENDED: int = 16384
const EV_ATTACK_RECOVERY: int = 32768
## Float tolerance for timers that should expire on a whole frame.
const TIME_EPS: float = 0.000001

## Explicit transition table (GDD States and Transitions). LOCKED may return
## to any state; DEAD is terminal.
const TRANSITIONS: Dictionary = {
	State.IDLE: [State.RUN, State.RISE, State.FALL, State.ATTACK, State.CAST, State.ROLL, State.HURT, State.DEAD, State.LOCKED],
	State.RUN: [State.IDLE, State.RISE, State.FALL, State.ATTACK, State.CAST, State.ROLL, State.HURT, State.DEAD, State.LOCKED],
	State.RISE: [State.FALL, State.IDLE, State.RUN, State.ATTACK, State.CAST, State.AIR_DASH, State.HURT, State.DEAD, State.LOCKED],
	State.FALL: [State.IDLE, State.RUN, State.RISE, State.ROLL, State.ATTACK, State.CAST, State.AIR_DASH, State.HURT, State.DEAD, State.LOCKED],
	State.ATTACK: [State.IDLE, State.RUN, State.RISE, State.FALL, State.ROLL, State.AIR_DASH, State.HURT, State.DEAD, State.LOCKED],
	State.CAST: [State.IDLE, State.RUN, State.RISE, State.FALL, State.ROLL, State.AIR_DASH, State.HURT, State.DEAD, State.LOCKED],
	State.ROLL: [State.RUN, State.IDLE, State.FALL, State.HURT, State.DEAD, State.LOCKED],
	State.AIR_DASH: [State.FALL, State.IDLE, State.RUN, State.HURT, State.DEAD, State.LOCKED],
	State.HURT: [State.IDLE, State.RUN, State.RISE, State.FALL, State.DEAD, State.LOCKED],
	State.DEAD: [],
	State.LOCKED: [State.IDLE, State.RUN, State.RISE, State.FALL, State.ATTACK, State.CAST, State.ROLL, State.AIR_DASH, State.HURT, State.DEAD],
}

var params: PlayerParams
var runner: AttackRunner
## Movement speed in use (weapon traits may lower it; Warhammer 270).
var run_speed: float = 300.0
## Hub mode (R13b): attack, heavy, cast and dash are ignored.
var hub_mode: bool = false
## Set by the body each tick from the SpellCaster: a spell is equipped and affordable.
var cast_available: bool = false
## Cast time of the equipped spell, seconds (0 is instant).
var cast_time: float = 0.0

var state: State = State.IDLE
var velocity: Vector2 = Vector2.ZERO
## Velocity to move by this tick: the vertical component is the average of the
## start and end of the tick, so a jump arc under constant gravity lands on
## the analytic heights of F1 at any tick rate. Pass it to move_and_slide()
## and hand the result back through [method absorb_collision].
var move_velocity: Vector2 = Vector2.ZERO
var facing: int = 1
var on_floor: bool = false
## Count of transitions that broke [constant TRANSITIONS] (tests assert 0).
var illegal_transitions: int = 0

var coyote: float = 0.0
var jump_buffer: float = 0.0
var dash_buffer: float = 0.0
var heavy_buffer: float = 0.0
var cast_buffer: float = 0.0
var air_jumps_left: int = 1
var air_dash_used: bool = false
var drop_timer: float = 0.0
var dash_time: float = 0.0
var dash_speed: float = 0.0
var dash_cooldown: float = 0.0
var rolling: bool = false
var invuln: float = 0.0
var stun: float = 0.0
var casting: bool = false
var cast_t: float = 0.0
var death_t: float = 0.0
var locked: bool = false
## Seconds since the last roll ended (Twin Daggers' Roll Out trait).
var since_roll_end: float = 1000.0
## Highest point of the current airtime (for landing dust).
var air_peak_y: float = 0.0
var _died_emitted: bool = false
var _state_before_lock: State = State.IDLE


func _init(p_params: PlayerParams, p_runner: AttackRunner = null) -> void:
	params = p_params
	runner = p_runner if p_runner != null else AttackRunner.new()
	run_speed = params.run_speed
	air_jumps_left = params.air_jumps


## One physics tick. [param floor_contact] and [param on_one_way] come from
## the last move; [param dt] is the hit-stop scaled delta. Returns EV_* flags.
func step(f: PlayerInputFrame, floor_contact: bool, on_one_way: bool, dt: float) -> int:
	var ev: int = 0
	if state == State.DEAD:
		return _step_dead(dt)
	if locked:
		# A locked hero stands still: without this the body would keep moving
		# by its last move_velocity (a hub conversation opened mid-stride).
		velocity.x = 0.0
		move_velocity.x = 0.0
		return 0
	_tick_timers(dt)
	if drop_timer > 0.0:
		drop_timer -= dt
		if drop_timer <= 0.0:
			drop_timer = 0.0
			ev |= EV_DROP_ENDED

	var was_on_floor: bool = on_floor
	on_floor = floor_contact
	if on_floor:
		if not was_on_floor:
			ev |= EV_LANDED
		coyote = params.coyote_time
		air_jumps_left = params.air_jumps
		air_dash_used = false
	elif not was_on_floor:
		# Coyote time counts from the frame the floor is lost (R3).
		coyote = maxf(coyote - dt, 0.0)

	var can_act: bool = stun <= 0.0
	if f.jump_pressed:
		jump_buffer = params.jump_buffer
	if can_act and not hub_mode:
		if f.dash_pressed:
			dash_buffer = params.dash_buffer
		if f.heavy_pressed:
			heavy_buffer = params.heavy_buffer
		if f.cast_pressed:
			cast_buffer = params.cast_buffer

	# Dash or roll cancels anything except being hit (R7, R8, R9).
	if can_act and dash_buffer > 0.0 and dash_cooldown <= 0.0 and dash_time <= 0.0 and (on_floor or not air_dash_used):
		ev |= _start_dash(f.move_x)

	if dash_time > 0.0:
		var vy_dash: float = velocity.y
		ev |= _step_dash(dt)
		move_velocity = Vector2(velocity.x, (vy_dash + velocity.y) * 0.5)
		_refresh_state(f.move_x, false)
		return ev

	# Attacks and casts.
	if can_act and not hub_mode:
		ev |= _handle_attack_input(f)
	var rev: int = runner.step(dt)
	if rev & AttackRunner.EV_ACTIVE:
		ev |= EV_ATTACK_ACTIVE
		if runner.move != null and runner.move.lunge > 0.0:
			velocity.x = facing * runner.move.lunge
	if rev & AttackRunner.EV_RECOVERY:
		ev |= EV_ATTACK_RECOVERY
	if rev & AttackRunner.EV_STARTED:
		ev |= EV_ATTACK_STARTED
	if rev & AttackRunner.EV_ENDED:
		ev |= EV_ATTACK_ENDED
	if casting:
		cast_t -= dt
		if cast_t <= 0.0:
			casting = false
			ev |= EV_CAST_DONE

	var attacking: bool = runner.is_busy()
	if can_act and not attacking and not casting and f.move_x != 0.0:
		facing = 1 if f.move_x > 0.0 else -1

	# Horizontal movement (R1, R10, R11).
	if stun > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, params.hurt_stun_friction * dt)
	elif attacking or casting:
		velocity.x = move_toward(velocity.x, f.move_x * run_speed * params.attack_move_factor, params.ground_friction * params.attack_friction_factor * dt)
	else:
		var target: float = f.move_x * run_speed
		var rate: float
		if on_floor:
			rate = params.ground_accel if f.move_x != 0.0 else params.ground_friction
		else:
			rate = params.air_accel if f.move_x != 0.0 else params.air_friction
		velocity.x = move_toward(velocity.x, target, rate * dt)

	# Jump, double jump and drop-through (R3 to R6).
	var left_floor: bool = false
	var jump_locked: bool = casting or (attacking and not runner.can_jump_cancel())
	if can_act and not jump_locked and on_floor and on_one_way and (f.drop_pressed or (jump_buffer > 0.0 and f.down)):
		drop_timer = params.drop_through_time
		jump_buffer = 0.0
		ev |= EV_DROP_STARTED
		left_floor = true
	elif jump_buffer > 0.0 and can_act and not jump_locked:
		if coyote > TIME_EPS:
			if runner.cancel():
				ev |= EV_ATTACK_ENDED
			velocity.y = params.jump_velocity
			coyote = 0.0
			jump_buffer = 0.0
			ev |= EV_JUMPED
			left_floor = true
		elif air_jumps_left > 0:
			if runner.cancel():
				ev |= EV_ATTACK_ENDED
			velocity.y = params.double_jump_velocity
			air_jumps_left -= 1
			jump_buffer = 0.0
			ev |= EV_DOUBLE_JUMPED
	if f.jump_released and velocity.y < 0.0:
		velocity.y *= params.jump_cut

	var vy_start: float = velocity.y
	_apply_gravity(dt)
	move_velocity = Vector2(velocity.x, (vy_start + velocity.y) * 0.5)
	_refresh_state(f.move_x, left_floor)
	return ev


## The player took a hit that reached HP (R11). [param from_dir] is +1 when
## the source is to the left (knock to the right), -1 otherwise.
func hurt(from_dir: int) -> int:
	if state == State.DEAD:
		return 0
	var ev: int = 0
	invuln = maxf(invuln, params.hurt_invuln)
	stun = params.hurt_stun
	ev |= _cancel_actions()
	dash_time = 0.0
	rolling = false
	velocity = Vector2(params.hurt_knock.x * signf(from_dir if from_dir != 0 else -facing), params.hurt_knock.y)
	_refresh_state(0.0, true)
	return ev


## Takes the post-collision velocity [param slid] from move_and_slide() (which
## was given [member move_velocity]) and zeroes the components a floor, wall
## or ceiling stopped.
func absorb_collision(slid: Vector2) -> void:
	if absf(slid.x) + 0.01 < absf(move_velocity.x):
		velocity.x = slid.x
	if absf(slid.y) + 0.01 < absf(move_velocity.y):
		velocity.y = slid.y


## Invulnerability from another source (Ward 0.4 s, Blink 0.15 s, Last Stand
## 1.0 s); overlapping sources never add, the longest remaining wins (combat.md R10).
func grant_invuln(seconds: float) -> void:
	invuln = maxf(invuln, seconds)


## True while hits are ignored.
func is_invulnerable() -> bool:
	return invuln > 0.0 or state == State.DEAD


## HP reached 0 (R12): inputs ignored, gravity and friction apply, and
## EV_DIED fires after death_delay.
func die() -> void:
	if state == State.DEAD:
		return
	_cancel_actions()
	dash_time = 0.0
	rolling = false
	stun = 0.0
	death_t = params.death_delay
	_died_emitted = false
	_set_state(State.DEAD)


## Spear pogo hit: bounce up and optionally refresh the double jump.
func pogo_bounce(bounce_velocity: float, refresh_double_jump: bool) -> void:
	velocity.y = bounce_velocity
	if refresh_double_jump:
		air_jumps_left = params.air_jumps


## Locked state (R13) for UI that does not pause the tree; timers freeze and
## horizontal velocity stops, so the hero does not slide on while locked.
func set_locked(value: bool) -> void:
	if value == locked or state == State.DEAD:
		return
	locked = value
	if locked:
		_state_before_lock = state
		velocity.x = 0.0
		move_velocity.x = 0.0
		_set_state(State.LOCKED)
	else:
		_set_state(_state_before_lock)


## Ends a cast early (dash or hurt); no mana is spent.
func cancel_cast() -> bool:
	if not casting:
		return false
	casting = false
	cast_t = 0.0
	return true


## Clears every buffer (a menu opened: input-and-controls.md rule 7).
func clear_buffers() -> void:
	jump_buffer = 0.0
	dash_buffer = 0.0
	heavy_buffer = 0.0
	cast_buffer = 0.0


## True when [param from] may move to [param to] by the GDD table.
static func can_transition(from: State, to: State) -> bool:
	if from == to:
		return true
	return (TRANSITIONS[from] as Array).has(to)


## Name of a state for animation and debug.
static func state_name(s: State) -> String:
	return String(State.keys()[s]).to_lower()


func _tick_timers(dt: float) -> void:
	invuln = maxf(invuln - dt, 0.0)
	stun = maxf(stun - dt, 0.0)
	dash_cooldown = maxf(dash_cooldown - dt, 0.0)
	jump_buffer = maxf(jump_buffer - dt, 0.0)
	dash_buffer = maxf(dash_buffer - dt, 0.0)
	heavy_buffer = maxf(heavy_buffer - dt, 0.0)
	cast_buffer = maxf(cast_buffer - dt, 0.0)
	since_roll_end += dt


func _start_dash(move_x: float) -> int:
	var ev: int = _cancel_actions()
	if move_x != 0.0:
		facing = 1 if move_x > 0.0 else -1
	rolling = on_floor
	if rolling:
		dash_time = params.roll_time
		dash_speed = params.roll_speed * params.dash_speed_mult
		invuln = maxf(invuln, params.roll_time)
		ev |= EV_ROLLED
	else:
		dash_time = params.air_dash_time
		dash_speed = params.air_dash_speed * params.dash_speed_mult
		air_dash_used = true
		invuln = maxf(invuln, params.air_dash_iframes)
		ev |= EV_AIR_DASHED
	dash_cooldown = params.effective_dash_cooldown()
	dash_buffer = 0.0
	return ev


func _step_dash(dt: float) -> int:
	var ev: int = 0
	var used: float = minf(dt, dash_time)
	dash_time -= dt
	velocity.x = facing * dash_speed
	if rolling:
		velocity.y = minf(velocity.y + params.gravity * used, params.max_fall)
	else:
		velocity.y = 0.0
	if dash_time <= 0.0:
		dash_time = 0.0
		if rolling:
			since_roll_end = 0.0
		rolling = false
		velocity.x = facing * run_speed
		ev |= EV_DASH_ENDED
	return ev


func _handle_attack_input(f: PlayerInputFrame) -> int:
	var ev: int = 0
	if f.attack_pressed and not casting:
		if not runner.is_busy() and not on_floor and f.down and runner.has_pogo():
			runner.press_pogo()
		else:
			runner.press_light()
	if heavy_buffer > 0.0 and not casting and not runner.is_busy():
		if runner.press_heavy():
			heavy_buffer = 0.0
	if cast_buffer > 0.0 and not casting and not runner.is_busy() and cast_available:
		cast_buffer = 0.0
		casting = true
		cast_t = cast_time
		ev |= EV_CAST_STARTED
	return ev


func _cancel_actions() -> int:
	var ev: int = 0
	if runner.cancel():
		ev |= EV_ATTACK_ENDED
	if cancel_cast():
		ev |= EV_CAST_CANCELLED
	return ev


func _apply_gravity(dt: float) -> void:
	var g: float = params.gravity * (params.fall_gravity_mult if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * dt, params.max_fall)


func _step_dead(dt: float) -> int:
	velocity.y = minf(velocity.y + params.gravity * dt, params.max_fall)
	velocity.x = move_toward(velocity.x, 0.0, params.ground_friction * dt)
	move_velocity = velocity
	if _died_emitted:
		return 0
	death_t -= dt
	if death_t <= 0.0:
		_died_emitted = true
		return EV_DIED
	return 0


func _refresh_state(move_x: float, left_floor: bool) -> void:
	var airborne: bool = left_floor or not on_floor or velocity.y < 0.0
	var next: State
	if stun > 0.0:
		next = State.HURT
	elif dash_time > 0.0:
		next = State.ROLL if rolling else State.AIR_DASH
	elif runner.is_busy():
		next = State.ATTACK
	elif casting:
		next = State.CAST
	elif airborne:
		next = State.RISE if velocity.y < 0.0 else State.FALL
	elif move_x != 0.0:
		next = State.RUN
	else:
		next = State.IDLE
	_set_state(next)


func _set_state(next: State) -> void:
	if next == state:
		return
	if not can_transition(state, next):
		illegal_transitions += 1
	var prev: State = state
	state = next
	state_changed.emit(prev, next)
