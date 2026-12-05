extends GdUnitTestSuite
## GameDb: lookups, pools, balance helpers and loading from text (no file I/O).


func _db() -> GameDb:
	return DataFactory.db({
		"relics.json": DataFactory.envelope("relics", [
			DataFactory.make_relic(), DataFactory.make_relic({"id": "old_horn", "deprecated": true})]),
		"balance/input.json": DataFactory.balance_file("input", {"stick_deadzone": 0.4, "buffer_s": {"jump": 0.12}, "lives": 3}),
	})


func test_entry_lookup_by_id() -> void:
	var db: GameDb = _db()
	assert_str(db.relic("lucky_coin")["name"]).is_equal("Lucky Coin")
	assert_bool(db.relic("nope").is_empty()).is_true()


func test_pool_excludes_deprecated_entries() -> void:
	var db: GameDb = _db()
	assert_int(db.entries(&"relics").size()).is_equal(2)
	assert_int(db.pool(&"relics").size()).is_equal(1)


func test_ids_keep_file_order() -> void:
	assert_array(Array(_db().ids(&"relics"))).is_equal(["lucky_coin", "old_horn"])


func test_balance_helpers_read_dotted_paths() -> void:
	var db: GameDb = _db()
	assert_float(db.balance_float("input", "buffer_s.jump")).is_equal_approx(0.12, 0.0001)
	assert_int(db.balance_int("input", "lives")).is_equal(3)
	assert_float(db.balance_float("input", "missing", 9.0)).is_equal(9.0)


func test_load_from_texts_reports_parse_errors() -> void:
	var db := GameDb.new()
	var n: int = db.load_from_texts({"relics.json": "{\"schema_version\": 1,\n\"relics\": [}"})
	assert_int(n).is_equal(1)
	assert_str(db.error_lines()[0]).starts_with("DATA ERROR [relics.json] line 2: parse failed")


func test_fingerprint_changes_with_content() -> void:
	var a: GameDb = DataFactory.db({"relics.json": DataFactory.envelope("relics", [DataFactory.make_relic()])})
	var b: GameDb = DataFactory.db({"relics.json": DataFactory.envelope("relics", [DataFactory.make_relic({"pool_weight": 11})])})
	assert_str(a.fingerprint()).is_not_equal(b.fingerprint())
	assert_int(a.fingerprint().length()).is_equal(16)


func test_load_from_dicts_does_not_change_the_input() -> void:
	var files: Dictionary = {"enemies.json": DataFactory.envelope("enemies", [DataFactory.make_enemy({"hp": 30.0})])}
	DataFactory.db(files)
	assert_int(typeof(files["enemies.json"]["enemies"][0]["hp"])).is_equal(TYPE_FLOAT)
