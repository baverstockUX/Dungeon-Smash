class_name AttackRunner
extends RefCounted
## Swing phases for one weapon (combat.md R1 to R3, player-controller.md R10).
## Pure: the body calls the press methods and [method step] each physics tick
## with the hit-stop scaled delta, then reacts to the returned event flags
## (toggle the hitbox, apply the lunge, roll the d20).
##
## Rules: a light press from neutral starts hit 1; a light press during the
## active or recovery phase of hit n (not startup) queues hit n+1, which
## starts on the first frame of recovery; after the last hit the combo
## resets. Heavy and pogo start from neutral only. Jump may cancel recovery;
## dash or hurt cancel any phase ([method cancel]).
##
## Usage:
## [codeblock]
## var runner := AttackRunner.new()
## runner.load_weapon(db.weapon("shortsword"))
## runner.press_light()
## var ev: int = runner.step(delta)
## if ev & AttackRunner.EV_ACTIVE: hitbox.activate(...)
## [/codeblock]

## Emitted on every phase change. [param phase] is a [enum Phase] value.
signal phase_changed(phase: int, move_id: StringName)

enum Phase { NONE, STARTUP, ACTIVE, RECOVERY }

const EV_STARTED: int = 1
const EV_ACTIVE: int = 2
const EV_RECOVERY: int = 4
const EV_ENDED: int = 8
const EV_CHAINED: int = 16
const EV_CANCELLED: int = 32

const ANIM_LIGHT_A: StringName = &"attack_1"
const ANIM_LIGHT_B: StringName = &"attack_2"
const ANIM_FINISHER: StringName = &"attack_3"
const ANIM_HEAVY: StringName = &"heavy"
const MOVE_HEAVY: StringName = &"heavy"
const MOVE_POGO: StringName = &"pogo"
## Float tolerance so phases that are whole frames end on that frame.
const EPS: float = 0.000001

var weapon_id: String = ""
var combo: Array[AttackMove] = []
var heavy: AttackMove = null
var pogo: AttackMove = null
var phase: Phase = Phase.NONE
var move: AttackMove = null
## Seconds into the current phase.
var t: float = 0.0
var queued: bool = false
## Increments every time a swing enters its active phase.
var swing_id: int = 0


## Converts a weapons.json entry into moves. [param traits] is the weapon's
## entry in [code]balance.combat.weapon_traits[/code] (e.g. heavy_both_sides).
func load_weapon(weapon: Dictionary, traits: Dictionary = {}) -> void:
	cancel()
	weapon_id = String(weapon.get("id", ""))
	combo.clear()
	heavy = null
	pogo = null
	var attacks: Dictionary = weapon.get("attacks", {})
	var ids: Array = weapon.get("combo", [])
	for i: int in ids.size():
		var m: AttackMove = AttackMove.from_dict(StringName(ids[i]), attacks.get(ids[i], {}))
		m.combo_index = i
		m.is_finisher = i == ids.size() - 1 and ids.size() > 1
		m.anim = ANIM_FINISHER if m.is_finisher else (ANIM_LIGHT_A if i % 2 == 0 else ANIM_LIGHT_B)
		combo.append(m)
	if attacks.has(String(MOVE_HEAVY)):
		heavy = AttackMove.from_dict(MOVE_HEAVY, attacks[String(MOVE_HEAVY)])
		heavy.is_heavy = true
		heavy.is_finisher = true
		heavy.anim = ANIM_HEAVY
		heavy.both_sides = bool(traits.get("heavy_both_sides", false))
	if attacks.has(String(MOVE_POGO)):
		pogo = AttackMove.from_dict(MOVE_POGO, attacks[String(MOVE_POGO)])
		pogo.is_pogo = true
		pogo.anim = ANIM_LIGHT_B


## True while a swing is in any phase.
func is_busy() -> bool:
	return phase != Phase.NONE


## True when the weapon has a pogo move (Spear).
func has_pogo() -> bool:
	return pogo != null


## True during active frames (hitbox live).
func is_active() -> bool:
	return phase == Phase.ACTIVE


## Jump may cancel only in recovery (player-controller.md R10).
func can_jump_cancel() -> bool:
	return phase == Phase.RECOVERY


## Light attack input. Returns true when it started or queued a hit.
func press_light() -> bool:
	if combo.is_empty():
		return false
	if phase == Phase.NONE:
		_start(combo[0])
		return true
	if phase == Phase.STARTUP or move == null or move.combo_index < 0:
		return false
	if move.combo_index >= combo.size() - 1:
		return false
	queued = true
	return true


## Heavy input; neutral only (R3). Returns true when it started.
func press_heavy() -> bool:
	if phase != Phase.NONE or heavy == null:
		return false
	_start(heavy)
	return true


## Pogo input (air, move_down + attack); neutral only. Returns true when it started.
func press_pogo() -> bool:
	if phase != Phase.NONE or pogo == null:
		return false
	_start(pogo)
	return true


## Advances by [param dt] seconds; returns EV_* flags for what happened.
func step(dt: float) -> int:
	if phase == Phase.NONE:
		return 0
	var ev: int = 0
	t += dt
	var guard: int = 4
	while guard > 0:
		guard -= 1
		if phase == Phase.STARTUP and t >= move.startup - EPS:
			t -= move.startup
			_set_phase(Phase.ACTIVE)
			swing_id += 1
			ev |= EV_ACTIVE
		elif phase == Phase.ACTIVE and t >= move.active - EPS:
			t -= move.active
			ev |= EV_RECOVERY
			if not _try_chain(t):
				_set_phase(Phase.RECOVERY)
			else:
				ev |= EV_CHAINED | EV_STARTED
		elif phase == Phase.RECOVERY and queued and _try_chain(0.0):
			ev |= EV_CHAINED | EV_STARTED
		elif phase == Phase.RECOVERY and t >= move.recovery - EPS:
			_end()
			ev |= EV_ENDED
			break
		else:
			break
	return ev


## Cancels any swing (dash, hurt, jump in recovery). Returns true if one was running.
func cancel() -> bool:
	if phase == Phase.NONE:
		return false
	_end()
	return true


## Seconds left in the whole current move (for animation timing).
func time_left() -> float:
	if move == null:
		return 0.0
	match phase:
		Phase.STARTUP:
			return move.total() - t
		Phase.ACTIVE:
			return move.active + move.recovery - t
		Phase.RECOVERY:
			return move.recovery - t
	return 0.0


func _try_chain(leftover: float) -> bool:
	if not queued or move == null or move.combo_index < 0 or move.combo_index >= combo.size() - 1:
		return false
	_start(combo[move.combo_index + 1])
	t = leftover
	return true


func _start(m: AttackMove) -> void:
	move = m
	t = 0.0
	queued = false
	_set_phase(Phase.STARTUP)


func _end() -> void:
	move = null
	t = 0.0
	queued = false
	_set_phase(Phase.NONE)


func _set_phase(p: Phase) -> void:
	phase = p
	phase_changed.emit(p, move.id if move != null else &"")
