class_name RollPanelFlow
extends RefCounted
## The roll panel's state machine (d20-resolution.md R10 and States,
## hud-and-menus.md rule 4). Pure timing and rules, no nodes; [RollPanel]
## animates whatever state this reports. Unit-tested.
##
## TUMBLING (the die tumbles for [member tumble_s]) then REVEALING (one
## modifier line every [member step_s]) then RESOLVED (total, DC and banner).
## From RESOLVED it moves to OFFER when a Luck reroll is allowed
## ([method can_offer]); accept in RESOLVED, or "Keep result" in OFFER, ends
## in CLOSED. Accept after [member skip_after_s] skips the animation to the
## final state in one step (hud-and-menus.md AC 8).
## [codeblock]
## var flow := RollPanelFlow.new(0.8, 0.15, 0.3)
## flow.start(result, 2, true)
## flow.advance(delta)
## [/codeblock]

enum State { IDLE, TUMBLING, REVEALING, RESOLVED, OFFER, CLOSED }

## Emitted on every state change.
signal state_changed(state: State)

var state: State = State.IDLE
var result: RollResult
## Luck tokens the player holds now.
var luck: int = 0
## Tumble length in seconds (0 skips straight to the reveal).
var tumble_s: float = 0.8
## Seconds between modifier lines.
var step_s: float = 0.15
## Input before this many seconds is ignored (stops the press that opened
## the panel from skipping it).
var skip_after_s: float = 0.3
## Modifier lines revealed so far.
var lines_shown: int = 0
## Total modifier lines in the current result.
var line_count: int = 0
## Seconds since [method start].
var elapsed: float = 0.0

var _has_reroll: bool = false
var _phase_t: float = 0.0


func _init(p_tumble_s: float = 0.8, p_step_s: float = 0.15, p_skip_after_s: float = 0.3) -> void:
	tumble_s = maxf(p_tumble_s, 0.0)
	step_s = maxf(p_step_s, 0.0)
	skip_after_s = maxf(p_skip_after_s, 0.0)


## True when a Luck reroll may be offered for [param r] (d20 R8, hud AC 9):
## tokens above 0, a reroll callback, never for attack rolls; a failed check
## or save, or a Fortune Roll not yet rerolled whatever its result.
static func can_offer(r: RollResult, luck_held: int, has_reroll: bool) -> bool:
	if r == null or luck_held <= 0 or not has_reroll or r.kind == &"attack":
		return false
	if r.kind == &"fortune":
		return not r.rerolled
	return not r.success


## Starts presenting [param r]. [param luck_held] tokens; [param has_reroll]
## whether the caller passed a reroll callback.
func start(r: RollResult, luck_held: int, has_reroll: bool) -> void:
	result = r
	luck = luck_held
	_has_reroll = has_reroll
	line_count = RollText.lines(r).size()
	lines_shown = 0
	elapsed = 0.0
	_phase_t = 0.0
	if tumble_s > 0.0:
		_set_state(State.TUMBLING)
	else:
		_enter_reveal()


## Advances time by [param dt].
func advance(dt: float) -> void:
	if state == State.IDLE or state == State.CLOSED:
		return
	elapsed += dt
	_phase_t += dt
	if state == State.TUMBLING:
		if _phase_t < tumble_s:
			return
		var leftover: float = _phase_t - tumble_s
		_enter_reveal()
		_phase_t = leftover
	while state == State.REVEALING and _phase_t >= step_s:
		_phase_t -= step_s
		_reveal_one()


## The accept input. Skips the animation when it is running (after
## [member skip_after_s]); closes from RESOLVED. Returns true when handled.
func accept() -> bool:
	match state:
		State.TUMBLING, State.REVEALING:
			if elapsed < skip_after_s:
				return false
			lines_shown = line_count
			_resolve()
			return true
		State.RESOLVED:
			_set_state(State.CLOSED)
			return true
	return false


## "Keep result" in the offer: closes with the current result.
func keep() -> void:
	if state == State.OFFER or state == State.RESOLVED:
		_set_state(State.CLOSED)


## The player spent a token and the caller rolled [param new_result]:
## replays the panel with it and one token fewer.
func spend(new_result: RollResult) -> void:
	if state != State.OFFER or new_result == null:
		return
	start(new_result, luck - 1, _has_reroll)


## True while the Luck offer buttons should be visible.
func offer_visible() -> bool:
	return state == State.OFFER


func _enter_reveal() -> void:
	_phase_t = 0.0
	if line_count == 0 or step_s <= 0.0:
		lines_shown = line_count
		_resolve()
	else:
		_set_state(State.REVEALING)


# One step: show the next line, or, once all are shown, the verdict.
func _reveal_one() -> void:
	if lines_shown >= line_count:
		_resolve()
		return
	lines_shown += 1
	state_changed.emit(state)


func _resolve() -> void:
	if can_offer(result, luck, _has_reroll):
		_set_state(State.OFFER)
	else:
		_set_state(State.RESOLVED)


func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)
