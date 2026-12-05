extends GdUnitTestSuite
## EnemyScaling: enemies.md F1, F3, F5, F7, Roulette and combat.md F5 (AC 6, 7).


func test_f1_archer_in_act_3_returns_55_hp_and_17_damage() -> void:
	assert_int(EnemyScaling.scale_stat(25, 1, 3, 0.6)).is_equal(55)
	assert_int(EnemyScaling.scale_stat(10, 1, 3, 0.35)).is_equal(17)


func test_f1_wisp_holdover_in_act_3_returns_44_hp_and_15_damage() -> void:
	assert_int(EnemyScaling.scale_stat(32, 2, 3, 0.6)).is_equal(44)
	assert_int(EnemyScaling.scale_stat(12, 2, 3, 0.35)).is_equal(15)


func test_f1_home_act_is_unchanged() -> void:
	assert_int(EnemyScaling.scale_stat(132, 3, 3, 0.6)).is_equal(132)


func test_f3_card_knight_in_act_3_gives_20_xp() -> void:
	assert_int(EnemyScaling.kill_xp(8, 3, [1.0, 1.75, 2.5])).is_equal(20)


func test_gold_uses_m_act() -> void:
	assert_int(EnemyScaling.kill_gold(20, 2, 0.5)).is_equal(30)
	assert_int(EnemyScaling.kill_gold(50, 3, 0.5)).is_equal(100)


func test_f5_tokens_per_act_are_3_3_4() -> void:
	assert_array([EnemyScaling.tokens(1, 3), EnemyScaling.tokens(2, 3), EnemyScaling.tokens(3, 3)]).is_equal([3, 3, 4])


func test_save_dc_rises_two_per_act_and_caps_at_20() -> void:
	assert_int(EnemyScaling.save_dc(12, 1, 2, 20)).is_equal(12)
	assert_int(EnemyScaling.save_dc(12, 3, 2, 20)).is_equal(16)
	assert_int(EnemyScaling.save_dc(16, 3, 2, 20)).is_equal(20)


func test_f7_roulette_floor_chance_is_35_percent_with_finesse_2() -> void:
	assert_float(EnemyScaling.save_chance(16, 2)).is_equal_approx(0.35, 0.0001)


func test_save_damage_half_negate_and_authored() -> void:
	assert_int(EnemyScaling.save_damage(30, true, &"half", 15)).is_equal(15)
	assert_int(EnemyScaling.save_damage(13, true, &"half")).is_equal(6)
	assert_int(EnemyScaling.save_damage(1, true, &"half")).is_equal(1)
	assert_int(EnemyScaling.save_damage(30, true, &"negate")).is_equal(0)
	assert_int(EnemyScaling.save_damage(30, false, &"half", 15)).is_equal(30)


func test_failed_save_damage_capped_at_30_percent_of_hp_exp() -> void:
	assert_int(EnemyScaling.cap_save_damage(60, 130, 0.3)).is_equal(39)
	assert_int(EnemyScaling.cap_save_damage(30, 130, 0.3)).is_equal(30)


func test_tell_floors_by_tier_and_save() -> void:
	assert_float(EnemyScaling.tell_floor(&"normal", false, 0.4, 0.6, 1.0)).is_equal(0.4)
	assert_float(EnemyScaling.tell_floor(&"boss", false, 0.4, 0.6, 1.0)).is_equal(0.6)
	assert_float(EnemyScaling.tell_floor(&"elite", true, 0.4, 0.6, 1.0)).is_equal(1.0)


func test_all_in_tell_multiplier_never_goes_below_floor() -> void:
	assert_float(EnemyScaling.tell_time(0.6, 0.85, 0.6)).is_equal(0.6)
	assert_float(EnemyScaling.tell_time(0.8, 0.85, 0.6)).is_equal_approx(0.68, 0.0001)


func test_combat_f5_stagger_for_shortsword_l3_is_042() -> void:
	assert_float(EnemyScaling.stagger_time(Vector2(480, -300), 0.22, 2800.0)).is_equal_approx(0.422, 0.001)


func test_poise_points_heavy_crit_fumble() -> void:
	assert_float(EnemyScaling.poise_points(60.0, true, false, false)).is_equal(90.0)
	assert_float(EnemyScaling.poise_points(10.0, false, true, false)).is_equal(20.0)
	assert_float(EnemyScaling.poise_points(60.0, true, true, true)).is_equal(0.0)


func test_damage_taken_rounds_and_floors_at_one() -> void:
	assert_int(EnemyScaling.damage_taken(10, 1.0, 1.5)).is_equal(15)
	assert_int(EnemyScaling.damage_taken(1, 0.4)).is_equal(1)
	assert_int(EnemyScaling.damage_taken(0, 1.0)).is_equal(0)


func test_roulette_lights_2_to_6_of_8_for_every_roll() -> void:
	for roll: int in range(1, 21):
		var red: int = EnemyScaling.roulette_red(roll, 8, 2)
		assert_int(red).is_between(2, 6)
	assert_int(EnemyScaling.roulette_red(1, 8, 2)).is_equal(2)
	assert_int(EnemyScaling.roulette_red(20, 8, 2)).is_equal(6)


func test_roulette_extra_red_keeps_two_safe() -> void:
	assert_int(EnemyScaling.roulette_red(20, 8, 2, 1)).is_equal(6)
	assert_int(EnemyScaling.roulette_red(10, 8, 2, 1)).is_equal(5)


func test_roulette_pattern_draws_distinct_segments() -> void:
	var rng := EnemyFixtures.rng(99)
	for k: int in 200:
		var r: Dictionary = AreaShapes.roulette(8, 2, 0, rng)
		var red: Array[int] = r["red"]
		assert_int(red.size()).is_equal(EnemyScaling.roulette_red(int(r["roll"]), 8, 2))
		var seen: Dictionary = {}
		for i: int in red:
			seen[i] = true
		assert_int(seen.size()).is_equal(red.size())


func test_dice_imp_face_damage_and_radius() -> void:
	assert_int(EnemyScaling.die_damage(12, 2, 1)).is_equal(14)
	assert_int(EnemyScaling.die_damage(12, 2, 6)).is_equal(24)
	assert_float(EnemyScaling.die_radius(48.0, 16.0, 6)).is_equal(144.0)


func test_lanes_hit_only_lit_lanes_on_the_floor() -> void:
	var arena := Rect2(0, -400, 1000, 400)
	var lit: Array[int] = [0, 2, 4]
	assert_bool(AreaShapes.in_lit_slice(Vector2(100, 0), arena, 5, lit, 40.0)).is_true()
	assert_bool(AreaShapes.in_lit_slice(Vector2(300, 0), arena, 5, lit, 40.0)).is_false()
	assert_bool(AreaShapes.in_lit_slice(Vector2(100, -64), arena, 5, lit, 40.0)).is_false()


func test_cone_covers_front_only() -> void:
	assert_bool(AreaShapes.in_cone(Vector2(200, 0), Vector2.ZERO, 1, 320.0, 28.0)).is_true()
	assert_bool(AreaShapes.in_cone(Vector2(-200, 0), Vector2.ZERO, 1, 320.0, 28.0)).is_false()
	assert_bool(AreaShapes.in_cone(Vector2(400, 0), Vector2.ZERO, 1, 320.0, 28.0)).is_false()


func test_poise_breaks_at_threshold_and_resets_after_two_seconds() -> void:
	var p := PoiseMeter.new(60.0, 2.0)
	assert_bool(p.add(40.0, 0.0)).is_false()
	assert_bool(p.add(40.0, 1.0)).is_true()
	assert_bool(p.add(40.0, 1.5)).is_false()
	assert_bool(p.add(40.0, 4.0)).is_false()
	assert_float(p.points).is_equal(40.0)


func test_poise_zero_breaks_on_every_hit_but_not_on_zero_points() -> void:
	var p := PoiseMeter.new(0.0, 2.0)
	assert_bool(p.add(10.0, 0.0)).is_true()
	assert_bool(p.add(0.0, 0.1)).is_false()


func test_elite_warhammer_heavy_staggers_shortsword_combo_does_not() -> void:
	var p := PoiseMeter.new(60.0, 2.0)
	assert_bool(p.add(EnemyScaling.poise_points(60.0, true, false, false), 0.0)).is_true()
	var q := PoiseMeter.new(60.0, 2.0)
	assert_bool(q.add(10.0, 0.0)).is_false()
	assert_bool(q.add(10.0, 0.2)).is_false()
	assert_bool(q.add(20.0, 0.5)).is_false()
