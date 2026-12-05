@abstract
class_name EnemyBrain
extends RefCounted
## Shared enemy state machine (enemies.md States and Transitions; proven in
## prototypes/feel-room-concept/enemy.gd). Pure logic: the [EnemyBody] view
## feeds it [EnemySenses] each physics tick and applies the returned
## [EnemyIntent]; the brain announces attacks through signals and never
## touches nodes. Subclasses (one per ai id, see [BrainRegistry]) supply
## steering and attack choice.

enum State { SPAWNING, INTRO, MOVE, WINDUP, ATTACK, RECOVER, STAGGER, FROZEN, DAZED, PHASE_SHIFT, DOWNED, DEAD }

## Emitted on every state change.
signal state_changed(from: State, to: State)
## The tell of [param attack] starts; it lasts [param tell_s] seconds.
signal attack_started(attack: EnemyAttack, tell_s: float)
## The tell finished and the attack becomes live.
signal attack_released(attack: EnemyAttack)
## The live part of the attack ended normally.
signal attack_finished(attack: EnemyAttack)
## A tell or live attack was interrupted (stagger, freeze, daze, phase, death).
signal attack_cancelled(attack: EnemyAttack)
## A one-off request for the body (summon, rise, blink and so on).
signal action_requested(action: StringName, args: Dictionary)
## Boss phase changed (1 based).
signal phase_changed(phase: int)

var def: EnemyDef
var tune: EnemyTuning
## The [code]ai[/code] stream (d20 R12), injected.
var rng: RandomNumberGenerator
## Shared token pool, or null (bosses hold their own token).
var tokens: AttackTokens
## Id used for the token pool (the body's instance id).
var holder_id: int = 0
var state: State = State.SPAWNING
## Seconds left in a timed state, and seconds spent in the current one.
var state_left: float = 0.0
var state_time: float = 0.0
## Seconds since spawn (brain time, frozen during hit-stop).
var clock: float = 0.0
## The attack in its tell, live part or recovery; null otherwise.
var current: EnemyAttack = null
## Tell length actually used for [member current].
var current_tell: float = 0.0
var facing: int = -1
## Boss phase, 1 based (normal enemies stay at 1).
var phase: int = 1
## Multiplier on tells (Champion P3 0.85), floored by [method EnemyDef.tell_floor].
var tell_mult: float = 1.0
## Movement multiplier (Frost Nova slows bosses).
var speed_mult: float = 1.0
var intent: EnemyIntent = EnemyIntent.new()

var _cooldowns: Dictionary = {}
var _global_cd: float = 0.0
var _retry_left: float = 0.0
var _hop_left: float = 0.0
var _slow_left: float = 0.0
var _history: Array[String] = []
var _cands: Array[EnemyAttack] = []


func _init(p_def: EnemyDef, p_tune: EnemyTuning, p_rng: RandomNumberGenerator, p_tokens: AttackTokens = null, p_holder: int = 0) -> void:
	def = p_def
	tune = p_tune
	rng = p_rng
	tokens = p_tokens
	holder_id = p_holder
	state_left = tune.f("spawn_s")
	intent.accel = tune.f("accel")
	_setup()


## Advances the machine by [param delta] seconds and returns the intent.
func tick(s: EnemySenses, delta: float) -> EnemyIntent:
	clock += delta
	state_time += delta
	state_left -= delta
	intent.clear_one_shots()
	_tick_timers(delta)
	match state:
		State.SPAWNING:
			_brake(tune.f("brake"))
			if state_left <= 0.0:
				_enter(State.MOVE, 0.0)
		State.INTRO, State.DEAD:
			_brake(tune.f("brake"))
		State.MOVE:
			if not s.engaged():
				_brake(tune.f("brake"))
			else:
				_steer(s, delta)
				if _retry_left <= 0.0 and _global_cd <= 0.0:
					var a: EnemyAttack = _choose_attack(s)
					if a != null:
						_try_begin(a, s)
		State.WINDUP:
			_brake(tune.f("windup_brake"))
			_windup_tick(current, s, delta)
			if state == State.WINDUP and state_left <= 0.0:
				_release(s)
		State.ATTACK:
			_attack_tick(current, s, delta)
			if state == State.ATTACK and state_left <= 0.0:
				_finish_attack()
		State.RECOVER:
			_brake(tune.f("brake"))
			_recover_tick(s, delta)
			if state == State.RECOVER and state_left <= 0.0:
				current = null
				_enter(State.MOVE, 0.0)
		State.STAGGER:
			_brake(tune.f("stagger_friction"))
			if state_left <= 0.0 and (s.on_floor or not intent.use_gravity):
				_enter(State.MOVE, 0.0)
		State.FROZEN:
			intent.move_x = 0.0
			intent.accel = tune.f("stagger_friction") * 4.0
			if state_left <= 0.0:
				_enter(State.MOVE, 0.0)
		State.DAZED, State.PHASE_SHIFT:
			_brake(tune.f("stagger_friction"))
			if state_left <= 0.0:
				_enter(State.MOVE, 0.0)
		State.DOWNED:
			_brake(tune.f("stagger_friction"))
			if state_left <= 0.0:
				_enter(State.MOVE, 0.0)
				action_requested.emit(&"rise", {})
	intent.facing = facing
	_after_tick(s, delta)
	return intent


# --- External events (called by the body) ---------------------------------

## A hit landed. [param staggers] is the poise outcome (combat.md R8);
## [param stagger_s] its F5 time. Fumbles pass false and change nothing.
func notify_hit(staggers: bool, stagger_s: float) -> void:
	if not staggers or not _can_be_interrupted():
		return
	_cancel_attack()
	_global_cd = maxf(_global_cd, tune.f("stagger_min_cooldown_s"))
	_enter(State.STAGGER, stagger_s)


## Frost Nova (non-boss): cancels the attack and freezes for [param seconds].
func freeze(seconds: float) -> void:
	if not _can_be_interrupted():
		return
	_cancel_attack()
	_enter(State.FROZEN, seconds)


## Boss Daze (F6) or a stun: cancels the attack, no action for [param seconds].
func daze(seconds: float) -> void:
	if not _can_be_interrupted():
		return
	_cancel_attack()
	_enter(State.DAZED, seconds)


## Ends a live attack early (charge into a wall) and stuns for [param seconds].
func stun_after_attack(seconds: float) -> void:
	if state == State.ATTACK:
		var a: EnemyAttack = current
		_release_token()
		_cooldowns[a.id] = a.cooldown_s
		attack_finished.emit(a)
		current = null
	_enter(State.STAGGER, seconds)


## Frost Nova on a boss: movement x [param mult] for [param seconds].
func slow(mult: float, seconds: float) -> void:
	speed_mult = mult
	_slow_left = seconds


## Enters PHASE_SHIFT into [param new_phase] for [param seconds] (invulnerable).
func begin_phase_shift(new_phase: int, seconds: float) -> void:
	if state == State.DEAD:
		return
	_cancel_attack()
	phase = new_phase
	_enter(State.PHASE_SHIFT, seconds)
	_on_phase(new_phase)
	phase_changed.emit(new_phase)


## The Drowned Thrall collapse (DOWNED) for [param seconds].
func go_down(seconds: float) -> void:
	_cancel_attack()
	_enter(State.DOWNED, seconds)


## Holds the boss in INTRO (harmless, invulnerable) until [method finish_intro].
func start_intro() -> void:
	_enter(State.INTRO, 0.0)


## Ends the intro; the fight starts.
func finish_intro() -> void:
	if state == State.INTRO:
		_enter(State.MOVE, 0.0)


## HP reached 0.
func kill() -> void:
	_cancel_attack()
	_enter(State.DEAD, 0.0)


## Damage was dealt ([param amount] after multipliers); bosses track phases and Daze here.
func on_damaged(_amount: int, _hp: int, _max_hp: int) -> void:
	pass


## True while hits can land (not spawning, in intro, phase shifting or dead).
func is_vulnerable() -> bool:
	return state != State.SPAWNING and state != State.INTRO and state != State.PHASE_SHIFT and state != State.DEAD


## True in WINDUP or ATTACK.
func is_attacking() -> bool:
	return state == State.WINDUP or state == State.ATTACK


## Name of a state for debug overlays.
static func state_name(st: State) -> String:
	return State.keys()[st]


# --- Subclass hooks --------------------------------------------------------

## Called once from _init; set up per-ai fields here.
func _setup() -> void:
	pass


## Fills [member intent] while in MOVE.
@abstract func _steer(s: EnemySenses, delta: float) -> void


## Chooses the next attack, or null to keep moving.
@abstract func _choose_attack(s: EnemySenses) -> EnemyAttack


## Tell started.
func _on_windup(_a: EnemyAttack, _s: EnemySenses) -> void:
	pass


## Each tick of the tell.
func _windup_tick(_a: EnemyAttack, _s: EnemySenses, _delta: float) -> void:
	pass


## The attack goes live.
func _on_release(_a: EnemyAttack, _s: EnemySenses) -> void:
	pass


## Each tick of the live part.
func _attack_tick(_a: EnemyAttack, _s: EnemySenses, _delta: float) -> void:
	intent.move_x = 0.0


## Each tick of recovery.
func _recover_tick(_s: EnemySenses, _delta: float) -> void:
	pass


## Boss phase entered.
func _on_phase(_new_phase: int) -> void:
	pass


## End of every tick.
func _after_tick(_s: EnemySenses, _delta: float) -> void:
	pass


# --- Helpers for subclasses ------------------------------------------------

## Starts [param a] if a token is free (Core Rule 5); otherwise retries later.
func _try_begin(a: EnemyAttack, s: EnemySenses) -> bool:
	if tokens != null and not tokens.try_take(holder_id):
		_retry_left = tune.f("token_retry_s")
		return false
	current = a
	current_tell = EnemyScaling.tell_time(a.telegraph_s, tell_mult, def.tell_floor(a, tune))
	_enter(State.WINDUP, current_tell)
	_on_windup(a, s)
	attack_started.emit(a, current_tell)
	return true


func _release(s: EnemySenses) -> void:
	_enter(State.ATTACK, current.active_s)
	_on_release(current, s)
	attack_released.emit(current)


func _finish_attack() -> void:
	var a: EnemyAttack = current
	_release_token()
	_cooldowns[a.id] = a.cooldown_s
	_history.append(a.id)
	if _history.size() > 4:
		_history.remove_at(0)
	_enter(State.RECOVER, a.recover_s)
	attack_finished.emit(a)


func _cancel_attack() -> void:
	if (state == State.WINDUP or state == State.ATTACK) and current != null:
		var a: EnemyAttack = current
		_release_token()
		_cooldowns[a.id] = maxf(float(_cooldowns.get(a.id, 0.0)), tune.f("stagger_min_cooldown_s"))
		current = null
		attack_cancelled.emit(a)
	elif state == State.RECOVER:
		current = null


func _release_token() -> void:
	if tokens != null:
		tokens.release(holder_id)


func _can_be_interrupted() -> bool:
	return state != State.DEAD and state != State.DOWNED and state != State.PHASE_SHIFT \
		and state != State.SPAWNING and state != State.INTRO


func _enter(to: State, seconds: float) -> void:
	var from: State = state
	state = to
	state_left = seconds
	state_time = 0.0
	if from != to:
		state_changed.emit(from, to)


func _tick_timers(delta: float) -> void:
	_global_cd = maxf(0.0, _global_cd - delta)
	_retry_left = maxf(0.0, _retry_left - delta)
	_hop_left = maxf(0.0, _hop_left - delta)
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			speed_mult = 1.0
	for k: String in _cooldowns:
		_cooldowns[k] = maxf(0.0, float(_cooldowns[k]) - delta)


func _brake(rate: float) -> void:
	intent.move_x = 0.0
	intent.move_y = 0.0
	intent.accel = rate


## Seconds of cooldown left on [param attack_id].
func cooldown_left(attack_id: String) -> float:
	return float(_cooldowns.get(attack_id, 0.0))


## Sets the cooldown of [param attack_id] (tests and scripted openers).
func set_cooldown(attack_id: String, seconds: float) -> void:
	_cooldowns[attack_id] = seconds


## Weighted pick among attacks that are ready, in phase and in range,
## honouring the [code]no_repeat[/code] parameter (elites never use one attack
## three times in a row).
func _pick_attack(s: EnemySenses) -> EnemyAttack:
	_cands.clear()
	var total: float = 0.0
	var no_repeat: int = int(def.param("no_repeat", 0))
	for a: EnemyAttack in def.attacks:
		if a.weight <= 0.0 or cooldown_left(a.id) > 0.0 or not a.in_phase(phase):
			continue
		if not a.in_range(s.dx(), s.dy()) or not _attack_allowed(a, s):
			continue
		if no_repeat > 0 and _repeats(a.id, no_repeat):
			continue
		_cands.append(a)
		total += a.weight
	if _cands.is_empty():
		return null
	if _cands.size() == 1:
		return _cands[0]
	var roll: float = rng.randf() * total
	for a: EnemyAttack in _cands:
		roll -= a.weight
		if roll <= 0.0:
			return a
	return _cands[_cands.size() - 1]


## Extra per-ai gate on an attack (summon caps and the like).
func _attack_allowed(_a: EnemyAttack, _s: EnemySenses) -> bool:
	return true


func _repeats(attack_id: String, n: int) -> bool:
	if _history.size() < n:
		return false
	for k: int in n:
		if _history[_history.size() - 1 - k] != attack_id:
			return false
	return true


func _speed() -> float:
	return def.speed * speed_mult


func _face_target(s: EnemySenses) -> void:
	if absf(s.dx()) > 1.0:
		facing = 1 if s.dx() > 0.0 else -1


## Walks towards the target until within [param stop_px] (prototype grunt).
func _approach(s: EnemySenses, stop_px: float) -> void:
	_face_target(s)
	var want: float = float(facing) * _speed() if absf(s.dx()) > stop_px else 0.0
	_maybe_hop(s, want)
	intent.move_x = want + s.separation
	intent.accel = tune.f("accel")


## Keeps [param near_px] to [param far_px] away; stands when cornered (prototype archer).
func _kite(s: EnemySenses, near_px: float, far_px: float) -> void:
	_face_target(s)
	var dist: float = absf(s.dx())
	var want: float = 0.0
	if dist < near_px:
		want = -float(facing) * _speed()
		var wall_px: float = def.pf("wall_stand_px", 80.0)
		if (s.self_pos.x < s.arena.position.x + wall_px and want < 0.0) or (s.self_pos.x > s.arena.end.x - wall_px and want > 0.0):
			want = 0.0
	elif dist > far_px:
		want = float(facing) * _speed()
	_maybe_hop(s, want)
	intent.move_x = want + s.separation
	intent.accel = tune.f("accel")


## Floats at [param near_px] to [param far_px] away and [param hover_px] above the target.
func _fly(s: EnemySenses, near_px: float, far_px: float, hover_px: float) -> void:
	_face_target(s)
	intent.use_gravity = false
	var dist: float = absf(s.dx())
	var want_x: float = 0.0
	if dist < near_px:
		want_x = -float(facing) * _speed()
	elif dist > far_px:
		want_x = float(facing) * _speed()
	var goal_y: float = minf(s.target_pos.y - hover_px, s.arena.end.y - hover_px)
	var dy: float = goal_y - s.self_pos.y
	intent.move_x = want_x + s.separation
	intent.move_y = clampf(dy * 3.0, -_speed(), _speed())
	intent.accel = tune.f("fly_accel")


## Hops walls and up to platforms the target stands on (prototype grunt).
func _maybe_hop(s: EnemySenses, want: float) -> void:
	if not bool(def.param("hop", false)) or not s.on_floor or _hop_left > 0.0:
		return
	var wall: bool = s.on_wall and want != 0.0
	var up: bool = s.dy() < -tune.f("hop_trigger_dy") and absf(s.dx()) < tune.f("hop_trigger_dx")
	if wall or up:
		intent.jump_v = -tune.f("hop_velocity")
		_hop_left = tune.f("hop_cooldown_s")
