extends GdUnitTestSuite
## RunData: every field survives to_dict / from_dict and a JSON round trip.

const BIG_SEED: int = 9007199254740993  # 2^53 + 1: a JSON double would lose it


func _full_run() -> RunData:
	var rng := RngStreams.new()
	rng.begin_run(BIG_SEED)
	var r := RunData.new()
	r.run_id = 12
	r.run_seed = BIG_SEED
	r.status = RunData.STATUS_ACTIVE
	r.phase = RunData.PHASE_NODE_ENTERED
	r.rng = rng.get_state()
	r.act = 2
	r.row = 4
	r.node_id = "r4n1"
	r.map_seed = -6148914691236517206
	r.visited.assign(["r0n0", "r1n2"])
	r.tale_id = "missing_brewer"
	r.fortune_value = 17
	r.fortune_result_id = "scroll_under_table"
	r.background_id = "cutpurse"
	r.level = 3
	r.xp = 40
	r.hp = 31
	r.max_hp = 50
	r.mana = 2
	r.luck = 1
	r.stat_mods = {"might": 1, "wits": -1}
	r.perk_ids.assign(["thick_skin", "thick_skin"])
	r.gold = 88
	r.weapon_id = "cudgel"
	r.weapon_tier = 1
	r.spell_id = "spark"
	r.relics.assign([{"id": "rattling_cup", "state": {"crits": 3}}, {"id": "heart_of_hearth", "state": {"inert": true}}])
	r.consumables = ["flagon_ale", null]
	r.pity = {"rare_bonus": 5, "last_fumble": false}
	r.node_state = {"room_id": "cellar_03", "kind": "fight", "dice": [12, 4]}
	r.embers_pending = 14
	r.run_stats = {"fights": 3, "elites": 1}
	r.run_flags = {"met_rat_king": true}
	r.tale_progress = {"barrels": 2}
	r.data_fingerprint = "0123456789abcdef"
	return r


func test_round_trip_keeps_every_field() -> void:
	var original: RunData = _full_run()
	var copy := RunData.new()
	copy.from_dict(original.to_dict())
	assert_dict(copy.to_dict()).is_equal(original.to_dict())


func test_json_round_trip_keeps_64_bit_values() -> void:
	var original: RunData = _full_run()
	var copy := RunData.new()
	copy.from_dict(SaveCodec.decode(SaveCodec.encode(original.to_dict())))
	assert_int(copy.run_seed).is_equal(BIG_SEED)
	assert_int(copy.map_seed).is_equal(-6148914691236517206)
	assert_dict(copy.to_dict()).is_equal(original.to_dict())


func test_round_trip_keeps_rng_continuity() -> void:
	var original: RunData = _full_run()
	var a := RngStreams.new()
	a.set_state(original.rng)
	var copy := RunData.new()
	copy.from_dict(SaveCodec.decode(SaveCodec.encode(original.to_dict())))
	var b := RngStreams.new()
	b.set_state(copy.rng)
	for i: int in 50:
		assert_int(b.range_int(&"attack", 1, 20)).is_equal(a.range_int(&"attack", 1, 20))


func test_seeds_are_written_as_strings() -> void:
	var d: Dictionary = _full_run().to_dict()
	assert_str(d["seed"]).is_equal(str(BIG_SEED))
	assert_bool(d["map"]["seed"] is String).is_true()


func test_empty_dict_gives_an_inactive_fresh_run() -> void:
	var r := RunData.new()
	r.from_dict({})
	assert_bool(r.is_active()).is_false()
	assert_int(r.act).is_equal(1)
	assert_int(r.level).is_equal(1)
	assert_that(r.phase).is_equal(RunData.PHASE_ON_MAP)


func test_active_only_with_id_and_status() -> void:
	var r: RunData = _full_run()
	assert_bool(r.is_active()).is_true()
	r.status = RunData.STATUS_ENDED
	assert_bool(r.is_active()).is_false()


func test_last_result_is_not_saved_and_survives_reset() -> void:
	var r: RunData = _full_run()
	r.last_result = {"outcome": "death"}
	assert_bool(r.to_dict().has("last_result")).is_false()
	r.reset()
	assert_dict(r.last_result).is_equal({"outcome": "death"})
	assert_int(r.run_id).is_equal(0)


func test_mistyped_values_fall_back_to_defaults() -> void:
	var r := RunData.new()
	r.from_dict({"run_id": "x", "gold": 5.0, "relics": [{"id": 3}, {"id": "ok"}], "consumables": [1, "ale"]})
	assert_int(r.run_id).is_equal(0)
	assert_int(r.gold).is_equal(5)
	assert_int(r.relics.size()).is_equal(1)
	assert_array(r.consumables).is_equal([null, "ale"])
