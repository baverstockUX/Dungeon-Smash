extends GdUnitTestSuite
## ConsumableBuffs: timed belt buffs (run-economy.md Consumables: Mana Tonic
## +50% regen for 10 s, Flagon Ale tipsy -10% speed for 20 s, refresh not stack).

const STATS: Dictionary = {"mana_regen": "mana_regen_pct", "tipsy": "run_speed_pct"}


func _buffs() -> ConsumableBuffs:
	return ConsumableBuffs.new(STATS)


func test_buff_adds_its_value_to_its_stat_only() -> void:
	var b := _buffs()
	b.add_intent({"type": "buff", "id": "tipsy", "value": -10, "seconds": 20})
	assert_float(b.pct(ConsumableBuffs.RUN_SPEED)).is_equal(-10.0)
	assert_float(b.mult(ConsumableBuffs.RUN_SPEED)).is_equal_approx(0.9, 0.0001)
	assert_float(b.pct(ConsumableBuffs.MANA_REGEN)).is_equal(0.0)
	assert_float(b.mult(ConsumableBuffs.MANA_REGEN)).is_equal(1.0)


func test_buff_expires_after_its_duration_and_signals() -> void:
	var b := _buffs()
	var ended: Array[String] = []
	b.expired.connect(func(id: String) -> void: ended.append(id))
	b.add("mana_regen", 50, 10)
	assert_bool(b.tick(9.5)).is_false()
	assert_bool(b.is_active("mana_regen")).is_true()
	assert_float(b.pct(ConsumableBuffs.MANA_REGEN)).is_equal(50.0)
	assert_bool(b.tick(0.6)).is_true()
	assert_bool(b.is_active("mana_regen")).is_false()
	assert_float(b.pct(ConsumableBuffs.MANA_REGEN)).is_equal(0.0)
	assert_array(ended).contains_exactly(["mana_regen"])


func test_second_drink_refreshes_and_does_not_stack() -> void:
	var b := _buffs()
	b.add("tipsy", -10, 20)
	b.tick(15.0)
	b.add("tipsy", -10, 20)
	assert_float(b.pct(ConsumableBuffs.RUN_SPEED)).is_equal(-10.0)
	assert_float(b.seconds_left("tipsy")).is_equal_approx(20.0, 0.0001)


func test_zero_duration_and_unknown_ids_change_nothing() -> void:
	var b := _buffs()
	b.add("tipsy", -10, 0)
	b.add("no_such_buff", 40, 5)
	assert_bool(b.is_active("tipsy")).is_false()
	assert_float(b.pct(ConsumableBuffs.RUN_SPEED)).is_equal(0.0)
	assert_float(b.pct(ConsumableBuffs.MANA_REGEN)).is_equal(0.0)


func test_shipped_consumables_buffs_map_to_a_stat() -> void:
	var db: GameDb = GameData.db
	var stats: Dictionary = db.balance_value("economy", "belt.buff_stats", {})
	for c: Dictionary in db.pool(&"consumables"):
		for e: Variant in c.get("effects", []):
			if e is Dictionary and str((e as Dictionary).get("type", "")) == "buff":
				assert_bool(stats.has(str((e as Dictionary)["id"]))).override_failure_message("buff %s has no stat" % (e as Dictionary)["id"]).is_true()
