class_name WaveDirector
extends RefCounted
## Runs a room's planned waves (rooms-and-floors.md "States and Transitions",
## rules 5 and 7). Pure: the combat room calls [method tick] from
## [code]_physics_process[/code] and reports deaths; the director asks for
## spawns through [signal spawn_requested].
##
## Transition table:
## [codeblock]
## LOADING     --start()-------------------------> ENTERING
## ENTERING    --entry delay + wave 0 delay------> WAVE_ACTIVE (wave 0)
## WAVE_ACTIVE --all of the wave spawned and dead-> WAVE_PAUSE (more waves)
##                                              -> CLEARED     (last wave)
## WAVE_PAUSE  --wave pause + next wave delay----> WAVE_ACTIVE (next wave)
## any         --player_died()-------------------> FAILED
## [/codeblock]
## Spawns beyond the alive cap queue and appear as enemies die; a wave flagged
## [code]ignore_cap[/code] (the Tale's final wave) skips the cap.

enum State { LOADING, ENTERING, WAVE_ACTIVE, WAVE_PAUSE, CLEARED, FAILED }

signal state_changed(state: State)
## A wave began; [param index] counts from 0.
signal wave_started(index: int, total: int)
## Spawn one [param enemy_id] at a marker of [param spawn_point] ("" = any).
## [param bodies] is how many live bodies it counts for against the cap (a
## Rat Swarm pack counts 3); report each of them with [method on_enemy_died].
signal spawn_requested(enemy_id: String, spawn_point: String, bodies: int)
## One enemy has been the last one alive for [code]straggler_s[/code] seconds.
signal straggler_flagged
## The last wave died.
signal room_cleared

var state: State = State.LOADING
var wave_index: int = -1
## Live enemy bodies counted against the cap.
var alive: int = 0

var _waves: Array[Dictionary]
var _entry_s: float
var _pause_s: float
var _stagger_s: float
var _straggler_s: float
var _alive_cap: int
var _timer: float = 0.0
var _queue: Array[Dictionary] = []
var _stagger_left: float = 0.0
var _straggler_t: float = 0.0
var _straggler_sent: bool = false


## [param waves] from [method WavePlanner.plan]; [param tuning]: {"entry_s",
## "wave_pause_s", "spawn_stagger_s", "straggler_s", "alive_cap"}.
func _init(waves: Array[Dictionary], tuning: Dictionary) -> void:
	_waves = waves
	_entry_s = float(tuning.get("entry_s", 0.0))
	_pause_s = float(tuning.get("wave_pause_s", 0.0))
	_stagger_s = float(tuning.get("spawn_stagger_s", 0.0))
	_straggler_s = float(tuning.get("straggler_s", 0.0))
	_alive_cap = int(tuning.get("alive_cap", 8))


## Number of waves in the plan.
func wave_total() -> int:
	return _waves.size()


## Spawns still waiting for their turn in the current wave.
func queued() -> int:
	return _queue.size()


## Starts the room: ENTERING, then the first wave after the entry delay.
func start() -> void:
	if state != State.LOADING:
		return
	_set_state(State.ENTERING)
	_timer = _entry_s + _wave_delay(0)


## Advances timers by [param delta] seconds.
func tick(delta: float) -> void:
	match state:
		State.ENTERING, State.WAVE_PAUSE:
			_timer -= delta
			if _timer <= 0.0:
				_begin_wave(wave_index + 1)
		State.WAVE_ACTIVE:
			_stagger_left -= delta
			_release_queue()
			_track_straggler(delta)
			_check_wave_done()


## An enemy body that counted against the cap died.
func on_enemy_died() -> void:
	alive = maxi(0, alive - 1)
	if state == State.WAVE_ACTIVE:
		_release_queue()
		_check_wave_done()


## Corrects the live count when a spawn produced a different number of bodies
## than planned (for example a pack enemy built as one body).
func adjust_alive(delta_bodies: int) -> void:
	alive = maxi(0, alive + delta_bodies)


## The player died: stop everything.
func player_died() -> void:
	if state == State.CLEARED:
		return
	_queue.clear()
	_set_state(State.FAILED)


func _wave_delay(i: int) -> float:
	if i < 0 or i >= _waves.size():
		return 0.0
	return float(_waves[i].get("delay_s", 0.0))


func _begin_wave(i: int) -> void:
	if i >= _waves.size():
		_set_state(State.CLEARED)
		room_cleared.emit()
		return
	wave_index = i
	_queue = []
	for s: Dictionary in _waves[i]["spawns"]:
		_queue.append(s)
	_stagger_left = 0.0
	_straggler_t = 0.0
	_straggler_sent = false
	_set_state(State.WAVE_ACTIVE)
	wave_started.emit(i, _waves.size())
	_release_queue()


func _release_queue() -> void:
	var ignore_cap: bool = bool(_waves[wave_index].get("ignore_cap", false))
	while not _queue.is_empty() and _stagger_left <= 0.0:
		var next: Dictionary = _queue[0]
		var bodies: int = int(next.get("bodies", 1))
		if not ignore_cap and alive > 0 and alive + bodies > _alive_cap:
			return
		_queue.pop_front()
		alive += bodies
		_stagger_left = _stagger_s
		spawn_requested.emit(str(next["enemy_id"]), str(next.get("spawn_point", "")), bodies)


func _track_straggler(delta: float) -> void:
	if alive == 1 and _queue.is_empty():
		_straggler_t += delta
		if not _straggler_sent and _straggler_t >= _straggler_s:
			_straggler_sent = true
			straggler_flagged.emit()
	else:
		_straggler_t = 0.0


func _check_wave_done() -> void:
	if state != State.WAVE_ACTIVE or alive > 0 or not _queue.is_empty():
		return
	if wave_index + 1 >= _waves.size():
		_set_state(State.CLEARED)
		room_cleared.emit()
	else:
		_set_state(State.WAVE_PAUSE)
		_timer = _pause_s + _wave_delay(wave_index + 1)


func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)
