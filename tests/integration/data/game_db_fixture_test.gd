extends GdUnitTestSuite
## GameDb.load_from_dir against tests/fixtures/data (file I/O path).


func test_fixture_set_loads_from_disk() -> void:
	var db := GameDb.new()
	assert_int(db.load_from_dir("res://tests/fixtures/data")).is_equal(0)
	assert_str(db.relic("lucky_coin")["rarity"]).is_equal("common")
	assert_float(db.balance_float("ui", "scene_fade_s")).is_equal_approx(0.25, 0.0001)
	assert_str(db.source_dir()).is_equal("res://tests/fixtures/data")
