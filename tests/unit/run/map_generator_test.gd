extends GdUnitTestSuite
## MapGenerator: determinism, constraints V1 to V9, crossing edges, combat
## density and Tale pins (run-map.md acceptance criteria 1 to 5).

const SEEDS_PER_ACT: int = 400


func _gen() -> MapGenerator:
	return MapGenerator.new(RunFixture.db())


func test_same_seed_and_act_give_identical_map() -> void:
	var gen := _gen()
	for act: int in [1, 2, 3]:
		var a: String = gen.generate(987654321, act).signature()
		var b: String = MapGenerator.new(RunFixture.db()).generate(987654321, act).signature()
		assert_str(a).is_equal(b)


func test_different_acts_or_seeds_give_different_maps() -> void:
	var gen := _gen()
	assert_str(gen.generate(42, 1).signature()).is_not_equal(gen.generate(42, 2).signature())
	assert_str(gen.generate(42, 1).signature()).is_not_equal(gen.generate(43, 1).signature())


func test_every_map_passes_v1_to_v9_and_fallback_is_rare() -> void:
	var gen := _gen()
	var fallbacks: int = 0
	for act: int in [1, 2, 3]:
		for s: int in SEEDS_PER_ACT:
			var g: MapGraph = gen.generate(s * 7919 + act, act)
			if g.used_fallback:
				fallbacks += 1
			var problems: PackedStringArray = gen.validate(g)
			assert_array(Array(problems)).override_failure_message("seed %d act %d: %s" % [s, act, problems]).is_empty()
			if not problems.is_empty():
				return
	assert_float(float(fallbacks) / float(SEEDS_PER_ACT * 3)).is_less(0.01)


func test_no_edges_cross_and_fan_is_capped() -> void:
	var gen := _gen()
	for s: int in 200:
		var g: MapGraph = gen.generate(s, 1)
		for r: int in range(1, 7):
			var pairs: Array = []
			for e: Array in g.edges():
				if int(e[0]) == r:
					pairs.append(e)
			for a: Array in pairs:
				for b: Array in pairs:
					if int(a[1]) < int(b[1]):
						assert_int(int(a[2])).is_less_equal(int(b[2]))
		for n: MapNode in g.all_nodes():
			if n.row <= 7:
				assert_int(n.children.size()).is_between(1, 3)


func test_fixed_rows_and_single_boss() -> void:
	var g: MapGraph = _gen().generate(5, 2)
	for n: MapNode in g.row_nodes(1):
		assert_str(String(n.type)).is_equal("fight")
	for n: MapNode in g.row_nodes(7):
		assert_str(String(n.type)).is_equal("hearth")
	var treasure: bool = false
	for n: MapNode in g.row_nodes(4):
		treasure = treasure or n.type == MapNode.TREASURE
	assert_bool(treasure).is_true()
	assert_int(g.row_nodes(8).size()).is_equal(1)
	assert_str(str(g.boss().content["boss_id"])).is_equal("drowned_choirmaster")


func test_mean_combat_nodes_per_random_path_in_act_one() -> void:
	var gen := _gen()
	var walker := RngStreams.new()
	walker.begin_run(77)
	var total: float = 0.0
	var walks: int = 0
	for s: int in 300:
		var g: MapGraph = gen.generate(s + 1000, 1)
		for k: int in 5:
			var nodes: Array = g.row_nodes(1)
			var n: MapNode = nodes[walker.range_int(&"map", 0, nodes.size() - 1)]
			var combat: int = 0
			while n.row <= 6:
				if n.type == MapNode.FIGHT or n.type == MapNode.ELITE:
					combat += 1
				var kids: Array[MapNode] = g.children_of(n)
				n = kids[walker.range_int(&"map", 0, kids.size() - 1)]
			total += combat
			walks += 1
	assert_float(total / walks).is_between(3.4, 4.0)


func test_tale_pin_is_present_on_every_seed() -> void:
	var gen := _gen()
	var tale: Dictionary = {"id": "missing_brewer", "run_effects": [
		{"type": "map_pin", "event_id": "brewer_barrels", "act": 1, "row_min": 2, "row_max": 2}]}
	for s: int in 200:
		var g: MapGraph = gen.generate(s, 1, tale)
		var found: bool = false
		for n: MapNode in g.row_nodes(2):
			if n.type == MapNode.EVENT and str(n.content.get("event_id", "")) == "brewer_barrels":
				found = true
		assert_bool(found).override_failure_message("seed %d lost the pin" % s).is_true()
		assert_array(Array(gen.validate(g))).is_empty()


func test_tale_boss_override_and_final_hand() -> void:
	var gen := _gen()
	var g: MapGraph = gen.generate(9, 1, {"id": "rat_court", "boss_overrides": {"1": "rat_king"}})
	assert_str(str(g.boss().content["boss_id"])).is_equal("rat_king")
	var g3: MapGraph = gen.generate(9, 3, {}, {"final_hand": true})
	assert_int(g3.row_count()).is_equal(9)
	assert_str(String(g3.row_nodes(9)[0].type)).is_equal("final")
	assert_array(Array(gen.validate(g3))).is_empty()


func test_fallback_template_is_valid() -> void:
	var gen := MapGenerator.new(RunFixture.db({"map": _map_with_attempts(0)}))
	var g: MapGraph = gen.generate(1, 1)
	assert_bool(g.used_fallback).is_true()
	assert_array(Array(gen.validate(g))).is_empty()


func test_content_assigned_and_events_unique_per_act() -> void:
	var g: MapGraph = _gen().generate(31337, 1)
	var seen: Dictionary = {}
	for n: MapNode in g.all_nodes():
		if n.type == MapNode.FIGHT:
			assert_str(str(n.content.get("room_id", ""))).is_not_empty()
		if n.type == MapNode.EVENT:
			var id: String = str(n.content.get("event_id", ""))
			if id != "":
				assert_bool(seen.has(id)).is_false()
				seen[id] = true


func _map_with_attempts(n: int) -> Dictionary:
	var bal: Dictionary = JSON.parse_string(RunFixture.PROGRESSION_JSON)
	var m: Dictionary = bal["progression"]["map"]
	m["max_attempts"] = n
	return m
