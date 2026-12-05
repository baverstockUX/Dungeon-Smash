class_name BossBrain
extends StandardBrain
## Base for every boss (enemies.md Bosses): holds its own attack token,
## advances [BossPhases] on damage (1.5 s invulnerable PHASE_SHIFT that clears
## projectiles), applies Daze (F6), schedules the save special
## ([code]special[/code], [code]special_every_s[/code],
## [code]special_on_phase[/code], [code]special_once_per_phase[/code]) and the
## per-phase tell multiplier ([code]tell_mult_by_phase[/code]).

var phases: BossPhases
var daze_meter: BossDaze
## The special forced as the next attack, or null.
var forced: EnemyAttack = null
var _special_timer: float = 0.0
var _pending_phase: int = 0


func _setup() -> void:
	super._setup()
	tokens = null
	phases = BossPhases.new(def.phases)
	daze_meter = BossDaze.new(tune.f("boss_daze_pct"), tune.f("boss_daze_window_s"), tune.f("boss_daze_s"), tune.f("boss_daze_immunity_s"))
	_special_timer = def.pf("special_every_s", 0.0)
	_apply_phase_tells(1)
	if bool(def.param("special_once_per_phase", false)):
		_special_timer = def.pf("special_delay_s", 8.0)


func on_damaged(amount: int, hp: int, max_hp: int) -> void:
	super.on_damaged(amount, hp, max_hp)
	if state == State.DEAD or hp <= 0:
		return
	var p: int = phases.update(hp, max_hp)
	if p > 0:
		if _defer_phase_shift():
			_pending_phase = p
		else:
			_shift(p)
		return
	if state != State.PHASE_SHIFT and daze_meter.record(amount, clock, max_hp):
		daze(tune.f("boss_daze_s"))
		action_requested.emit(&"dazed", {})


## True while a phase shift should wait for the current attack (Lantern-Keeper).
func _defer_phase_shift() -> bool:
	return false


func _shift(p: int) -> void:
	begin_phase_shift(p, tune.f("phase_shift_s"))
	action_requested.emit(&"clear_projectiles", {})


func _on_phase(new_phase: int) -> void:
	_apply_phase_tells(new_phase)
	var on_phase: Array = def.param("special_on_phase", [])
	var sp: EnemyAttack = _special()
	if sp != null and on_phase.has(new_phase) and sp.in_phase(new_phase):
		forced = sp
	if bool(def.param("special_once_per_phase", false)):
		_special_timer = def.pf("special_delay_s", 8.0)


func _apply_phase_tells(p: int) -> void:
	var mults: Array = def.param("tell_mult_by_phase", [])
	if p - 1 < mults.size():
		tell_mult = float(mults[p - 1])


func _special() -> EnemyAttack:
	var sid: String = String(def.param("special", ""))
	return def.attack(sid) if sid != "" else null


func _choose_attack(s: EnemySenses) -> EnemyAttack:
	if forced != null and forced.in_phase(phase):
		var f: EnemyAttack = forced
		forced = null
		return f
	return _pick_attack(s)


func _after_tick(_s: EnemySenses, delta: float) -> void:
	if _pending_phase > 0 and not is_attacking():
		var p: int = _pending_phase
		_pending_phase = 0
		_shift(p)
	var sp: EnemyAttack = _special()
	if sp == null or state == State.INTRO or state == State.SPAWNING:
		return
	if _special_timer > 0.0:
		_special_timer -= delta
		if _special_timer <= 0.0 and sp.in_phase(phase):
			forced = sp
			_special_timer = 0.0 if bool(def.param("special_once_per_phase", false)) else def.pf("special_every_s", 0.0)
