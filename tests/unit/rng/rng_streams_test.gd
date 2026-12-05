extends GdUnitTestSuite
## RngStreams: determinism, stream independence and saveable state (ADR-0004).

const SEED: int = 4815162342
const DRAWS: int = 100


func _draw(rng: RngStreams, stream_name: StringName, n: int) -> Array[int]:
	var out: Array[int] = []
	for i: int in n:
		out.append(rng.range_int(stream_name, 1, 20))
	return out


func test_same_seed_gives_same_sequence() -> void:
	var a := RngStreams.new()
	var b := RngStreams.new()
	a.begin_run(SEED)
	b.begin_run(SEED)
	assert_array(_draw(a, &"attack", DRAWS)).is_equal(_draw(b, &"attack", DRAWS))


func test_different_seeds_give_different_sequences() -> void:
	var a := RngStreams.new()
	var b := RngStreams.new()
	a.begin_run(SEED)
	b.begin_run(SEED + 1)
	assert_array(_draw(a, &"map", DRAWS)).is_not_equal(_draw(b, &"map", DRAWS))


func test_draws_in_one_stream_do_not_shift_another() -> void:
	var a := RngStreams.new()
	var b := RngStreams.new()
	a.begin_run(SEED)
	b.begin_run(SEED)
	_draw(a, &"attack", 37)
	assert_array(_draw(a, &"loot", DRAWS)).is_equal(_draw(b, &"loot", DRAWS))


func test_stream_seed_is_fnv_of_seed_and_name() -> void:
	var rng := RngStreams.new()
	rng.begin_run(SEED)
	var expected: int = StableHash.fnv1a64("4815162342:attack")
	assert_int(RngStreams.stream_seed(SEED, &"attack")).is_equal(expected)
	assert_int(rng.stream(&"attack").seed).is_equal(expected)


func test_state_round_trip_continues_the_same_sequence() -> void:
	var a := RngStreams.new()
	a.begin_run(SEED)
	_draw(a, &"checks", 5)
	_draw(a, &"map", 3)
	var saved: Dictionary = a.get_state()
	var b := RngStreams.new()
	assert_bool(b.set_state(saved)).is_true()
	for stream_name: StringName in RngStreams.STREAM_NAMES:
		assert_array(_draw(b, stream_name, DRAWS)).is_equal(_draw(a, stream_name, DRAWS))


func test_state_round_trip_survives_json() -> void:
	var a := RngStreams.new()
	a.begin_run(SEED)
	_draw(a, &"events", 11)
	var text: String = SaveCodec.encode(a.get_state())
	var b := RngStreams.new()
	b.set_state(SaveCodec.decode(text))
	assert_array(_draw(b, &"events", DRAWS)).is_equal(_draw(a, &"events", DRAWS))


func test_state_values_are_decimal_strings() -> void:
	var rng := RngStreams.new()
	rng.begin_run(SEED)
	var state: Dictionary = rng.get_state()
	assert_str(state["run_seed"]).is_equal("4815162342")
	assert_int(state["streams"].size()).is_equal(RngStreams.STREAM_NAMES.size())
	for key: String in state["streams"]:
		assert_bool(state["streams"][key]["seed"] is String).is_true()
		assert_bool(state["streams"][key]["state"] is String).is_true()


func test_cosmetic_stream_is_not_saved() -> void:
	var rng := RngStreams.new()
	rng.begin_run(SEED)
	assert_bool(rng.get_state()["streams"].has("cosmetic")).is_false()
	assert_object(rng.stream(RngStreams.COSMETIC)).is_not_null()


func test_unknown_stream_returns_null() -> void:
	var rng := RngStreams.new()
	rng.begin_run(SEED)
	assert_object(rng.stream(&"no_such_stream")).is_null()


func test_malformed_state_is_rejected() -> void:
	var rng := RngStreams.new()
	assert_bool(rng.set_state({"streams": {}})).is_false()
	assert_bool(rng.is_running()).is_false()


func test_pick_weighted_with_zero_total_returns_minus_one() -> void:
	var rng := RngStreams.new()
	rng.begin_run(SEED)
	assert_int(rng.pick_weighted(&"perks", [0.0, 0.0])).is_equal(-1)
	assert_int(rng.pick_weighted(&"perks", [])).is_equal(-1)


func test_pick_weighted_never_picks_zero_weight() -> void:
	var rng := RngStreams.new()
	rng.begin_run(SEED)
	for i: int in DRAWS:
		assert_int(rng.pick_weighted(&"perks", [0.0, 5.0, 0.0])).is_equal(1)


func test_pick_weighted_is_deterministic() -> void:
	var a := RngStreams.new()
	var b := RngStreams.new()
	a.begin_run(SEED)
	b.begin_run(SEED)
	for i: int in DRAWS:
		assert_int(a.pick_weighted(&"loot", [10, 10, 5])).is_equal(b.pick_weighted(&"loot", [10, 10, 5]))
