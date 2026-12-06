class_name WalkToTarget
extends RefCounted
## Walk-then-use for tapped things (owner playtest 2026-12-06): the hero walks
## along the floor to a tapped target and uses it on arrival. A pure state
## machine: the scene feeds it the hero's x every physics tick and copies the
## returned intent into the hero's scripted input frame, so the hero moves with
## its own motor, speed and animation, exactly as if the stick were held.
##
## States and transitions (explicit table in [constant TRANSITIONS]):
## IDLE -> WALKING (tap out of reach) or ARRIVED (tap within reach);
## WALKING -> ARRIVED (close enough, or walked past the target),
## CANCELLED (any movement input from the player), FAILED (no progress for
## [member give_up_s], a wall or a ledge in the way) or WALKING (retargeted);
## every end state -> WALKING or ARRIVED on the next tap, or IDLE on reset.
##
## While walking and blocked for [member stall_s], the intent asks for one
## hop, so a low step or a crate does not stop the walk.
##
## Usage:
## [codeblock]
## var walk := WalkToTarget.new()
## walk.configure(db.balance("meta")["meta"]["tavern"]["tap"])
## if walk.start("mara", 250.0, hero.position.x, 48.0) == WalkToTarget.State.ARRIVED:
##     use("mara")
## # each physics tick:
## var intent: Dictionary = walk.step(hero.position.x, delta, moved_by_player)
## frame.move_x = intent["move_x"]
## [/codeblock]

enum State { IDLE, WALKING, ARRIVED, CANCELLED, FAILED }

## Allowed transitions: from -> [to, ...].
const TRANSITIONS: Dictionary = {
	State.IDLE: [State.WALKING, State.ARRIVED],
	State.WALKING: [State.WALKING, State.ARRIVED, State.CANCELLED, State.FAILED, State.IDLE],
	State.ARRIVED: [State.WALKING, State.ARRIVED, State.IDLE],
	State.CANCELLED: [State.WALKING, State.ARRIVED, State.IDLE],
	State.FAILED: [State.WALKING, State.ARRIVED, State.IDLE],
}

## Stop this close to the target, in px (never further than the reach).
var arrive_px: float = 20.0
## Ease off the stick inside this distance, so the hero settles, not skids.
var slow_px: float = 16.0
## Slowest eased stick value.
var min_stick: float = 0.35
## No progress for this long asks for a hop.
var stall_s: float = 0.35
## Progress smaller than this does not count, in px.
var progress_px: float = 2.0
## No progress for this long gives up (FAILED).
var give_up_s: float = 2.5
## How long a hop holds the jump button (a full jump, not a cut one).
var hop_hold_s: float = 0.25

var state: State = State.IDLE
## The target being walked to ("" for a bare floor point).
var target_id: String = ""
## The target's x in world px (update with [method retarget_x] if it moves).
var target_x: float = 0.0

var _stop_px: float = 0.0
var _best_dx: float = INF
var _since_progress: float = 0.0
var _hopped: bool = false
var _hold_left: float = 0.0
var _dir: float = 0.0


## Reads tuning from a balance dictionary; absent keys keep their defaults.
func configure(cfg: Dictionary) -> void:
	arrive_px = float(cfg.get("arrive_px", arrive_px))
	slow_px = float(cfg.get("slow_px", slow_px))
	min_stick = float(cfg.get("min_stick", min_stick))
	stall_s = float(cfg.get("stall_s", stall_s))
	progress_px = float(cfg.get("progress_px", progress_px))
	give_up_s = float(cfg.get("give_up_s", give_up_s))
	hop_hold_s = float(cfg.get("hop_hold_s", hop_hold_s))


## Begins a walk to [param id] at [param to_x] from [param from_x].
## Returns ARRIVED at once when the target is already within
## [param reach_px] (use it now), otherwise WALKING.
func start(id: String, to_x: float, from_x: float, reach_px: float) -> State:
	target_id = id
	target_x = to_x
	_stop_px = minf(arrive_px, reach_px)
	_best_dx = absf(to_x - from_x)
	_since_progress = 0.0
	_hopped = false
	_hold_left = 0.0
	_dir = signf(to_x - from_x)
	if absf(to_x - from_x) <= reach_px:
		_go(State.ARRIVED)
	else:
		_go(State.WALKING)
	return state


## Moves the target (a patron who wanders while the hero walks).
func retarget_x(x: float) -> void:
	target_x = x


## Stops walking without arriving (a menu opened, the scene changed).
func cancel() -> void:
	if state == State.WALKING:
		_go(State.CANCELLED)


## Back to IDLE (after the scene has acted on an end state).
func reset() -> void:
	_go(State.IDLE)
	target_id = ""


## True while walking.
func is_walking() -> bool:
	return state == State.WALKING


## One physics tick. [param x] is the hero's x; [param manual] is true when
## the player pressed any movement input this tick (that cancels).
## Returns [code]{"move_x": float, "jump": bool, "jump_held": bool}[/code]:
## the stick to hold, whether to start a hop this tick and whether the jump
## button is still held. After an end state the intent is neutral.
func step(x: float, dt: float, manual: bool) -> Dictionary:
	var out: Dictionary = {"move_x": 0.0, "jump": false, "jump_held": false}
	if state != State.WALKING:
		return out
	if manual:
		_go(State.CANCELLED)
		return out
	var dx: float = target_x - x
	var dist: float = absf(dx)
	# Arrived, or walked past it (a sign flip against the walk's direction).
	if dist <= _stop_px or (not is_zero_approx(_dir) and signf(dx) != _dir and dist <= _stop_px * 2.0 + slow_px):
		_go(State.ARRIVED)
		return out
	_dir = signf(dx)
	if dist < _best_dx - progress_px:
		_best_dx = dist
		_since_progress = 0.0
		_hopped = false
	else:
		_since_progress += dt
	if _since_progress >= give_up_s:
		_go(State.FAILED)
		return out
	_hold_left = maxf(0.0, _hold_left - dt)
	if _since_progress >= stall_s and not _hopped:
		_hopped = true
		_hold_left = hop_hold_s
		out["jump"] = true
	out["jump_held"] = _hold_left > 0.0
	out["move_x"] = _dir * stick_for(dist - _stop_px, slow_px, min_stick)
	return out


## The eased stick value for [param remaining] px to go: full until
## [param slow] px out, then down to [param floor_value].
## [codeblock]
## WalkToTarget.stick_for(100.0, 16.0, 0.35)  # 1.0
## WalkToTarget.stick_for(8.0, 16.0, 0.35)    # 0.5
## [/codeblock]
static func stick_for(remaining: float, slow: float, floor_value: float) -> float:
	if slow <= 0.0 or remaining >= slow:
		return 1.0
	return clampf(remaining / slow, floor_value, 1.0)


## True when [param from] may move to [param to] (see [constant TRANSITIONS]).
static func can_transition(from: State, to: State) -> bool:
	return to in (TRANSITIONS.get(from, []) as Array)


func _go(next: State) -> void:
	if not can_transition(state, next):
		push_warning("WalkToTarget: %s -> %s is not a transition" % [State.keys()[state], State.keys()[next]])
		return
	state = next
