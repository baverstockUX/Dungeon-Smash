extends GdUnitTestSuite
## WavePlanner: budgets, splits and capped composition (rooms-and-floors.md F1 to F3,
## rules 3 and 4, Acceptance Criteria 1 to 3 and 7).

const SEED: int = 777
const WAVES_PER_ACT: int = 10000
const RANGED: Array = ["cellar_archer", "mould_caster", "choir_wisp", "dice_imp"]


func _enemy(id: String, act: int) -> Dictionary:
	return DataFactory.make_enemy({"id": id, "act": act})


func _db() -> GameDb:
	var ids: Dictionary = {
		"cellar_grunt": 1, "rat_swarm": 1, "cellar_archer": 1, "mould_caster": 1, "cinder_guest": 1,
		"drowned_thrall": 2, "eel_lurker": 2, "choir_wisp": 2, "card_knight": 3, "dice_imp": 3,
		"barrel_brute": 1, "cellar_warden": 1, "rat_king": 1, "debt_collector": 3,
	}
	var enemies: Array = []
	for id: String in ids:
		enemies.append(_enemy(id, ids[id]))
	return DataFactory.db({
		"enemies.json": DataFactory.envelope("enemies", enemies),
		"balance/rooms.json": DataFactory.balance_file("rooms", {
			"budget_base": 8, "budget_per_row": 2, "wave_count_min_budget": {"two": 8, "three": 14},
			"wave_shares": {"1": [1.0], "2": [0.45, 0.55], "3": [0.30, 0.33, 0.37]},
			"elite_support_budget": 6, "max_ranged_per_wave": 2,
			"first_room": {"waves": [["cellar_grunt"], ["cellar_grunt", "cellar_grunt"]]},
			"pools": {
				"1": {"cellar_grunt": {"cost": 2, "weight": 40}, "rat_swarm": {"cost": 3, "weight": 25, "bodies": 3},
					"cellar_archer": {"cost": 2, "weight": 25, "ranged": true}, "mould_caster": {"cost": 3, "weight": 10, "ranged": true, "max_per_wave": 1}},
				"2": {"drowned_thrall": {"cost": 3, "weight": 35}, "eel_lurker": {"cost": 2, "weight": 25, "requires_tag": "water"},
					"choir_wisp": {"cost": 2, "weight": 40, "ranged": true}},
				"3": {"card_knight": {"cost": 3, "weight": 35}, "dice_imp": {"cost": 2, "weight": 30, "ranged": true},
					"cellar_archer": {"cost": 2, "weight": 15, "ranged": true}, "choir_wisp": {"cost": 2, "weight": 20, "ranged": true}}},
			"tale_hooks": {"ember_wedding": {"swaps": {"1": {"cellar_grunt": "cinder_guest"}}}},
		}),
	})


func _planner() -> WavePlanner:
	var s := RngStreams.new()
	s.begin_run(SEED)
	return WavePlanner.new(_db(), s)


func _room(kind: String, waves: Array, tags: Array = []) -> Dictionary:
	return {"id": "r", "act": 1, "kind": kind, "tags": tags, "grid": ["#P#"], "weight": 1, "waves": waves}


func test_budget_by_row_matches_f1() -> void:
	var got: Array[int] = []
	for row: int in range(1, 7):
		got.append(WavePlanner.budget(row, 8, 2))
	assert_array(got).is_equal([8, 10, 12, 14, 16, 18])


func test_wave_count_by_row_matches_f2() -> void:
	var got: Array[int] = []
	for row: int in range(1, 7):
		got.append(WavePlanner.wave_count(WavePlanner.budget(row, 8, 2), 8, 14))
	assert_array(got).is_equal([2, 2, 2, 3, 3, 3])
	assert_int(WavePlanner.wave_count(7, 8, 14)).is_equal(1)


func test_split_16_into_three_waves_is_4_5_7() -> void:
	assert_array(WavePlanner.split(16, [0.30, 0.33, 0.37])).is_equal([4, 5, 7])
	assert_array(WavePlanner.split(10, [0.45, 0.55])).is_equal([4, 6])


func test_composition_respects_caps_over_many_waves() -> void:
	var planner: WavePlanner = _planner()
	for act: int in range(1, 4):
		var pool: Array[Dictionary] = planner.pool_for(act, [])
		for i: int in WAVES_PER_ACT:
			var wave: Array[Dictionary] = planner.compose(4 + i % 6, pool, 2, i % 2 == 0)
			var ranged: int = 0
			var casters: int = 0
			for e: Dictionary in wave:
				assert_str(e["id"]).is_not_equal("eel_lurker")
				if RANGED.has(e["id"]):
					ranged += 1
				if e["id"] == "mould_caster":
					casters += 1
			assert_int(ranged).is_less_equal(2)
			assert_int(casters).is_less_equal(1)


func test_eel_only_in_water_rooms() -> void:
	var planner: WavePlanner = _planner()
	var ids: Array = []
	for e: Dictionary in planner.pool_for(2, ["water"]):
		ids.append(e["id"])
	assert_array(ids).contains(["eel_lurker"])


func test_first_wave_has_a_melee_enemy() -> void:
	var planner: WavePlanner = _planner()
	var pool: Array[Dictionary] = planner.pool_for(1, [])
	for i: int in 500:
		var wave: Array[Dictionary] = planner.compose(4, pool, 2, true)
		assert_bool(RANGED.has(wave[0]["id"])).is_false()


func test_leftover_budget_is_discarded() -> void:
	var planner: WavePlanner = _planner()
	var wave: Array[Dictionary] = planner.compose(1, planner.pool_for(2, []), 2, true)
	assert_array(wave).is_empty()


func test_fight_plan_spends_row_budget() -> void:
	var planner: WavePlanner = _planner()
	var waves: Array[Dictionary] = planner.plan(_room("fight", [{"delay_s": 0.5, "spawns": [{"enemy_id": "cellar_grunt", "count": 1, "spawn_point": "1"}]}]), {"act": 1, "row": 4})
	assert_int(waves.size()).is_equal(3)
	var pool: Dictionary = {"cellar_grunt": 2, "rat_swarm": 3, "cellar_archer": 2, "mould_caster": 3}
	var parts: Array[int] = WavePlanner.split(14, [0.30, 0.33, 0.37])
	for i: int in waves.size():
		var cost: int = 0
		for s: Dictionary in waves[i]["spawns"]:
			cost += pool[s["enemy_id"]]
			assert_str(s["spawn_point"]).is_equal("1")
		assert_int(cost).is_less_equal(parts[i])
		assert_int(parts[i] - cost).is_less(2)


func test_same_seed_gives_same_plan() -> void:
	var room: Dictionary = _room("fight", [])
	assert_array(_planner().plan(room, {"act": 1, "row": 5})).is_equal(_planner().plan(room, {"act": 1, "row": 5}))


func test_first_room_is_scripted_one_then_two_grunts() -> void:
	var waves: Array[Dictionary] = _planner().plan(_room("fight", []), {"act": 1, "row": 1, "first_room": true})
	assert_int(waves.size()).is_equal(2)
	assert_int((waves[0]["spawns"] as Array).size()).is_equal(1)
	assert_int((waves[1]["spawns"] as Array).size()).is_equal(2)
	assert_str(waves[1]["spawns"][1]["enemy_id"]).is_equal("cellar_grunt")


func test_elite_room_adds_support_budget() -> void:
	var waves: Array[Dictionary] = _planner().plan(_room("elite", [{"delay_s": 0.0, "spawns": [{"enemy_id": "barrel_brute", "count": 1, "spawn_point": "1"}, {"enemy_id": "barrel_brute", "count": 2, "spawn_point": "2"}]}]), {"act": 1})
	assert_int(waves.size()).is_equal(1)
	var spawns: Array = waves[0]["spawns"]
	assert_str(spawns[0]["enemy_id"]).is_equal("barrel_brute")
	assert_int(spawns.size()).is_greater(1)
	var support_cost: int = 0
	var costs: Dictionary = {"cellar_grunt": 2, "rat_swarm": 3, "cellar_archer": 2, "mould_caster": 3}
	for i: int in range(1, spawns.size()):
		support_cost += costs[spawns[i]["enemy_id"]]
	assert_int(support_cost).is_less_equal(6)


func test_boss_override_swaps_the_boss() -> void:
	var room: Dictionary = _room("boss", [{"delay_s": 0.0, "spawns": [{"enemy_id": "cellar_warden", "count": 1, "spawn_point": "1"}]}])
	var waves: Array[Dictionary] = _planner().plan(room, {"act": 1, "boss_id": "rat_king"})
	assert_str(waves[0]["spawns"][0]["enemy_id"]).is_equal("rat_king")


func test_tale_swap_replaces_grunts() -> void:
	var ids: Array = []
	for e: Dictionary in _planner().pool_for(1, [], "ember_wedding"):
		ids.append(e["id"])
	assert_array(ids).contains(["cinder_guest"])
	assert_array(ids).not_contains(["cellar_grunt"])


func test_extra_wave_ignores_cap() -> void:
	var waves: Array[Dictionary] = _planner().plan(_room("fight", []), {"act": 1, "row": 1, "extra_wave_enemy_id": "debt_collector"})
	var last: Dictionary = waves[waves.size() - 1]
	assert_bool(last["ignore_cap"]).is_true()
	assert_str(last["spawns"][0]["enemy_id"]).is_equal("debt_collector")
