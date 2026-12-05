extends GdUnitTestSuite
## Progression: XP curve (F1), kill XP (F2), level-ups (R4), Training (R5,
## R8), the cap and max HP (F5) (progression.md acceptance criteria 1 to 3, 5, 9, 11).


func _run() -> RunData:
	var r := RunData.new()
	r.run_id = 1
	r.status = RunData.STATUS_ACTIVE
	r.level = 1
	r.max_hp = 100
	r.hp = 100
	r.stat_mods = {"might": 0, "finesse": 0, "wits": 0, "charm": 0}
	return r


func test_xp_to_next_matches_table() -> void:
	var prog := Progression.new(RunFixture.db())
	var expected: Array[int] = [20, 57, 104, 160, 224, 294, 370, 453, 540]
	for l: int in expected.size():
		assert_int(prog.xp_to_next(l + 1)).is_equal(expected[l])


func test_surplus_xp_carries_over_and_hp_rises() -> void:
	var prog := Progression.new(RunFixture.db())
	var r := _run()
	r.xp = 15
	r.hp = 60
	assert_int(prog.add_xp(r, 10)).is_equal(1)
	assert_int(r.level).is_equal(2)
	assert_int(r.xp).is_equal(5)
	assert_int(r.max_hp).is_equal(110)
	assert_int(r.hp).is_equal(70)
	assert_int(prog.next_pending_level(r)).is_equal(2)


func test_big_gain_queues_one_choice_per_level() -> void:
	var prog := Progression.new(RunFixture.db())
	var r := _run()
	assert_int(prog.add_xp(r, 181)).is_equal(3)
	assert_int(r.level).is_equal(4)
	assert_array(r.run_flags["pending_levels"]).is_equal([2, 3, 4])


func test_kill_xp_formula() -> void:
	var prog := Progression.new(RunFixture.db())
	assert_int(prog.kill_xp(6, 2, 0.15)).is_equal(12)
	assert_int(prog.kill_xp(6, 1)).is_equal(6)
	assert_int(prog.kill_xp(120, 3)).is_equal(300)
	assert_int(prog.source_xp("elite_clear_xp", 2)).is_equal(35)


func test_level_cap_discards_xp() -> void:
	var prog := Progression.new(RunFixture.db())
	var r := _run()
	prog.add_xp(r, 100000)
	assert_int(r.level).is_equal(10)
	assert_int(r.xp).is_equal(0)
	assert_int(prog.add_xp(r, 50)).is_equal(0)
	assert_int(r.level).is_equal(10)
	assert_int(r.xp).is_equal(0)


func test_training_only_at_three_six_nine_and_respects_cap() -> void:
	var prog := Progression.new(RunFixture.db())
	var r := _run()
	prog.add_xp(r, 20)
	assert_bool(prog.needs_training(r)).is_false()
	prog.pop_pending(r)
	prog.add_xp(r, 57)
	assert_int(prog.next_pending_level(r)).is_equal(3)
	assert_bool(prog.needs_training(r)).is_true()
	r.stat_mods["might"] = 5
	assert_bool(prog.apply_training(r, "might")).is_false()
	assert_bool(prog.apply_training(r, "wits")).is_true()
	assert_int(int(r.stat_mods["wits"])).is_equal(1)
	assert_bool(prog.needs_training(r)).is_false()


func test_training_skipped_when_every_stat_capped() -> void:
	var prog := Progression.new(RunFixture.db())
	var r := _run()
	r.stat_mods = {"might": 5, "finesse": 5, "wits": 5, "charm": 5}
	prog.add_xp(r, 77)
	prog.pop_pending(r)
	assert_int(prog.next_pending_level(r)).is_equal(3)
	assert_bool(prog.needs_training(r)).is_false()


func test_max_hp_formula() -> void:
	var prog := Progression.new(RunFixture.db())
	assert_int(prog.max_hp_for(7, 30)).is_equal(190)
	assert_int(prog.max_hp_for(1, 0)).is_equal(100)
	assert_int(prog.max_hp_for(1, 0, -0.2)).is_equal(80)


func test_refresh_max_hp_raises_and_clamps_current() -> void:
	var db := RunFixture.db()
	var prog := Progression.new(db)
	var r := _run()
	r.hp = 50
	r.perk_ids.assign(["iron_constitution", "iron_constitution"])
	prog.refresh_max_hp(r, ModifierStack.from_run(r, db))
	assert_int(r.max_hp).is_equal(130)
	assert_int(r.hp).is_equal(80)
	r.relics.append({"id": "choir_tuning_fork", "state": {}})
	prog.refresh_max_hp(r, ModifierStack.from_run(r, db))
	assert_int(r.max_hp).is_equal(104)
	assert_int(r.hp).is_equal(80)
