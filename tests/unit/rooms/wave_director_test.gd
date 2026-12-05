extends GdUnitTestSuite
## WaveDirector: the room state machine, alive cap and wave pauses
## (rooms-and-floors.md States and Transitions, rules 5 and 7).

const STEP: float = 0.1
const TUNING: Dictionary = {"entry_s": 1.0, "wave_pause_s": 1.6, "spawn_stagger_s": 0.0, "straggler_s": 10.0, "alive_cap": 3}


func _wave(n: int, ignore_cap: bool = false) -> Dictionary:
	var spawns: Array = []
	for i: int in n:
		spawns.append({"enemy_id": "cellar_grunt", "spawn_point": "1", "bodies": 1})
	return {"delay_s": 0.0, "ignore_cap": ignore_cap, "spawns": spawns}


func _run(d: WaveDirector, seconds: float) -> void:
	var t: float = 0.0
	while t < seconds - 0.0001:
		d.tick(STEP)
		t += STEP


func test_enters_then_starts_first_wave_after_entry_delay() -> void:
	var d := WaveDirector.new([_wave(2)] as Array[Dictionary], TUNING)
	var spawned: Array[String] = []
	d.spawn_requested.connect(func(id: String, _p: String, _b: int) -> void: spawned.append(id))
	d.start()
	assert_int(d.state).is_equal(WaveDirector.State.ENTERING)
	_run(d, 0.9)
	assert_array(spawned).is_empty()
	_run(d, 0.2)
	assert_int(d.state).is_equal(WaveDirector.State.WAVE_ACTIVE)
	assert_int(spawned.size()).is_equal(2)


func test_alive_cap_queues_spawns() -> void:
	var d := WaveDirector.new([_wave(5)] as Array[Dictionary], TUNING)
	var count: Array[int] = [0]
	d.spawn_requested.connect(func(_id: String, _p: String, _b: int) -> void: count[0] += 1)
	d.start()
	_run(d, 1.1)
	assert_int(count[0]).is_equal(3)
	assert_int(d.queued()).is_equal(2)
	d.on_enemy_died()
	assert_int(count[0]).is_equal(4)


func test_wave_pause_then_next_wave_then_cleared() -> void:
	var d := WaveDirector.new([_wave(1), _wave(1)] as Array[Dictionary], TUNING)
	var started: Array[int] = []
	var cleared: Array[bool] = [false]
	d.wave_started.connect(func(i: int, _t: int) -> void: started.append(i))
	d.room_cleared.connect(func() -> void: cleared[0] = true)
	d.start()
	_run(d, 1.1)
	d.on_enemy_died()
	assert_int(d.state).is_equal(WaveDirector.State.WAVE_PAUSE)
	_run(d, 1.5)
	assert_array(started).is_equal([0])
	_run(d, 0.2)
	assert_array(started).is_equal([0, 1])
	d.on_enemy_died()
	assert_int(d.state).is_equal(WaveDirector.State.CLEARED)
	assert_bool(cleared[0]).is_true()


func test_ignore_cap_wave_spawns_everything() -> void:
	var d := WaveDirector.new([_wave(5, true)] as Array[Dictionary], TUNING)
	d.start()
	_run(d, 1.1)
	assert_int(d.alive).is_equal(5)
	assert_int(d.queued()).is_equal(0)


func test_straggler_flagged_after_ten_seconds() -> void:
	var d := WaveDirector.new([_wave(2)] as Array[Dictionary], TUNING)
	var flagged: Array[bool] = [false]
	d.straggler_flagged.connect(func() -> void: flagged[0] = true)
	d.start()
	_run(d, 1.1)
	d.on_enemy_died()
	_run(d, 9.8)
	assert_bool(flagged[0]).is_false()
	_run(d, 0.3)
	assert_bool(flagged[0]).is_true()


func test_player_death_stops_the_room() -> void:
	var d := WaveDirector.new([_wave(5)] as Array[Dictionary], TUNING)
	d.start()
	_run(d, 1.1)
	d.player_died()
	assert_int(d.state).is_equal(WaveDirector.State.FAILED)
	d.on_enemy_died()
	assert_int(d.queued()).is_equal(0)


func test_empty_plan_clears_after_entry() -> void:
	var d := WaveDirector.new([] as Array[Dictionary], TUNING)
	d.start()
	_run(d, 1.1)
	assert_int(d.state).is_equal(WaveDirector.State.CLEARED)


func test_pack_counts_its_bodies_against_the_cap() -> void:
	var pack: Dictionary = {"delay_s": 0.0, "ignore_cap": false, "spawns": [
		{"enemy_id": "rat_swarm", "spawn_point": "1", "bodies": 3},
		{"enemy_id": "cellar_grunt", "spawn_point": "1", "bodies": 1}]}
	var d := WaveDirector.new([pack] as Array[Dictionary], TUNING)
	var got: Array[int] = []
	d.spawn_requested.connect(func(_id: String, _p: String, b: int) -> void: got.append(b))
	d.start()
	_run(d, 1.1)
	assert_array(got).is_equal([3])
	for i: int in 3:
		d.on_enemy_died()
	assert_array(got).is_equal([3, 1])
