extends GdUnitTestSuite
## BarChip: the HP bar's damage trail (hud-and-menus.md rule 3).


func test_damage_leaves_chip_until_delay() -> void:
	var c := BarChip.new(0.4, 1.0)
	c.reset(100, 100)
	c.set_value(70, 100)
	assert_float(c.chip).is_equal(100.0)
	c.tick(0.3)
	assert_float(c.chip).is_equal(100.0)
	assert_bool(c.has_chip()).is_true()


func test_chip_drains_after_delay_and_stops_at_value() -> void:
	var c := BarChip.new(0.4, 1.0)
	c.reset(100, 100)
	c.set_value(70, 100)
	c.tick(0.5)  # 0.1 s of draining at 100 per s
	assert_float(c.chip).is_equal_approx(90.0, 0.001)
	c.tick(1.0)
	assert_float(c.chip).is_equal(70.0)
	assert_bool(c.has_chip()).is_false()


func test_second_hit_restarts_delay_and_keeps_top() -> void:
	var c := BarChip.new(0.4, 1.0)
	c.reset(100, 100)
	c.set_value(80, 100)
	c.tick(0.3)
	c.set_value(60, 100)
	assert_float(c.chip).is_equal(100.0)
	c.tick(0.3)
	assert_float(c.chip).is_equal(100.0)


func test_heal_snaps_chip() -> void:
	var c := BarChip.new(0.4, 1.0)
	c.reset(50, 100)
	c.set_value(40, 100)
	c.set_value(90, 100)
	assert_float(c.chip).is_equal(90.0)
	assert_bool(c.has_chip()).is_false()


func test_value_clamps_to_max() -> void:
	var c := BarChip.new()
	c.reset(150, 100)
	assert_float(c.value).is_equal(100.0)
