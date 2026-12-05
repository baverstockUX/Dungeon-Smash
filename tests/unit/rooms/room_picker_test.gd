extends GdUnitTestSuite
## RoomPicker: seeded, weighted room selection (rooms-and-floors.md Room Selection,
## F5, Acceptance Criterion 4).

const SEED: int = 20261205


func _grid(width: int) -> Array:
	return ["#".repeat(width), "#P" + ".".repeat(width - 3) + "#", "#".repeat(width)]


func _db() -> GameDb:
	var rooms: Array = []
	for i: int in 6:
		rooms.append(DataFactory.make_room({"id": "a1_fight_%d" % i, "grid": _grid(40 + 20 * (i % 3)), "tags": ["cellar"]}))
	rooms.append(DataFactory.make_room({"id": "a1_fight_rats", "grid": _grid(40), "tags": ["rats"]}))
	rooms.append(DataFactory.make_room({"id": "a1_elite_0", "kind": "elite", "grid": _grid(60)}))
	rooms.append(DataFactory.make_room({"id": "a2_fight_0", "act": 2, "grid": _grid(40)}))
	rooms.append(DataFactory.make_room({"id": "a1_fight_wedding", "grid": _grid(40), "tale_id": "ember_wedding"}))
	return DataFactory.db({
		"enemies.json": DataFactory.envelope("enemies", [DataFactory.make_enemy()]),
		"tales.json": DataFactory.envelope("tales", [
			{"id": "rat_court", "name": "Rat Court", "ledger_text": "", "unlock": [], "run_effects": [], "boss_overrides": {},
			 "extra_event_ids": [], "room_tags": ["rats"], "completion": [], "completion_flag": "hands_won"},
			{"id": "ember_wedding", "name": "Ember Wedding", "ledger_text": "", "unlock": [], "run_effects": [], "boss_overrides": {},
			 "extra_event_ids": [], "room_tags": [], "completion": [], "completion_flag": "hands_won"}]),
		"flags.json": DataFactory.envelope("flags", [DataFactory.make_flag()]),
		"rooms.json": DataFactory.envelope("rooms", rooms),
		"balance/rooms.json": DataFactory.balance_file("rooms", {
			"size_widths": {"S": 40, "M": 60, "L": 80}, "tale_room_tag_mult": 2.0,
			"size_weights_by_row": [{"max_row": 2, "S": 50, "M": 40, "L": 10}, {"max_row": 99, "S": 10, "M": 40, "L": 50}]}),
	})


func _streams() -> RngStreams:
	var s := RngStreams.new()
	s.begin_run(SEED)
	return s


func _sequence(db: GameDb, streams: RngStreams) -> Array[String]:
	var picker := RoomPicker.new(db, streams)
	var used: Array = []
	var out: Array[String] = []
	for row: int in range(1, 7):
		var id: String = picker.pick(1, "fight", row, used)
		used.append(id)
		out.append(id)
	return out


func test_same_seed_assigns_same_rooms() -> void:
	var db: GameDb = _db()
	assert_int(db.error_count()).is_equal(0)
	assert_array(_sequence(db, _streams())).is_equal(_sequence(db, _streams()))


func test_picks_match_act_and_kind() -> void:
	var picker := RoomPicker.new(_db(), _streams())
	assert_str(picker.pick(2, "fight", 1)).is_equal("a2_fight_0")
	assert_str(picker.pick(1, "elite", 4)).is_equal("a1_elite_0")
	assert_str(picker.pick(3, "fight", 1)).is_equal("")


func test_no_repeats_until_pool_exhausted() -> void:
	var seq: Array[String] = _sequence(_db(), _streams())
	var unique: Dictionary = {}
	for id: String in seq:
		unique[id] = true
	assert_int(unique.size()).is_equal(seq.size())


func test_exhausted_pool_reuses_least_recently_used() -> void:
	var picker := RoomPicker.new(_db(), _streams())
	var used: Array = ["a1_fight_3", "a1_fight_0", "a1_fight_1", "a1_fight_2", "a1_fight_4", "a1_fight_5", "a1_fight_rats"]
	assert_str(picker.pick(1, "fight", 2, used)).is_equal("a1_fight_3")


func test_tale_only_room_needs_its_tale() -> void:
	var picker := RoomPicker.new(_db(), _streams())
	var plain: Array = []
	for r: Dictionary in picker.eligible(1, "fight"):
		plain.append(r["id"])
	assert_array(plain).not_contains(["a1_fight_wedding"])
	var wed: Array = []
	for r: Dictionary in picker.eligible(1, "fight", "ember_wedding"):
		wed.append(r["id"])
	assert_array(wed).contains(["a1_fight_wedding"])


func test_size_weight_follows_row_bands() -> void:
	var picker := RoomPicker.new(_db(), _streams())
	assert_float(picker.size_weight("S", 1)).is_equal(50.0)
	assert_float(picker.size_weight("L", 6)).is_equal(50.0)


func test_tale_room_tags_double_weight() -> void:
	var db: GameDb = _db()
	var picker := RoomPicker.new(db, _streams())
	var rats: Dictionary = db.room("a1_fight_rats")
	assert_float(picker.weight_for(rats, "fight", 1, "rat_court")).is_equal(picker.weight_for(rats, "fight", 1) * 2.0)
