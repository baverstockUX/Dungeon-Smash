extends GdUnitTestSuite
## combat.md F1 to F7 (acceptance 4, 5, 6) and weapon DPS (F4).

var calc: DamageCalc


func before_test() -> void:
	calc = DamageCalc.new(CombatTestData.db())


func _roll(natural: int, crit: bool, fumble: bool) -> RollResult:
	var r := RollResult.new()
	r.kind = &"attack"
	r.natural = natural
	r.is_crit = crit
	r.is_fumble = fumble
	return r


func test_f1_worked_example_shortsword_l3_crit_is_50() -> void:
	var s: float = calc.stat_scale({"might": 0.5, "finesse": 0.5}, 2, 1, 0, false)
	assert_float(s).is_equal_approx(1.15, 0.0001)
	var d: int = calc.outgoing(20, s, 0.08, 0, calc.roll_factor(_roll(20, true, false)), 1.0)
	assert_int(d).is_equal(50)


func test_f1_worked_example_warhammer_heavy_is_100_and_crit_200() -> void:
	var s: float = calc.stat_scale({"might": 1.0}, 3, 0, 0, true)
	assert_float(s).is_equal_approx(1.45, 0.0001)
	assert_int(calc.outgoing(60, s, 0.0, 1, 1.0)).is_equal(100)
	assert_int(calc.outgoing(60, s, 0.0, 1, calc.roll_factor(_roll(20, true, false)))).is_equal(200)


func test_f1_minimum_case_is_1() -> void:
	var s: float = calc.stat_scale({"finesse": 1.0}, 0, -1, 0, false)
	var p: float = calc.bonus_pct({"damage_pct": -0.9})
	assert_float(p).is_equal_approx(-0.25, 0.0001)
	assert_int(calc.outgoing(6, s, p, 0, calc.roll_factor(_roll(1, false, true)), 0.5)).is_equal(1)


func test_f1_bonus_above_cap_is_clamped() -> void:
	assert_float(calc.bonus_pct({"damage_pct": 1.6})).is_equal_approx(1.0, 0.0001)
	assert_float(calc.bonus_pct({"damage_mult": 1.2})).is_equal_approx(0.2, 0.0001)


func test_f1_tier_3_is_exactly_1_45() -> void:
	assert_float(calc.tier_factor(3)).is_equal_approx(1.45, 0.000001)
	assert_float(calc.tier_factor(7)).is_equal_approx(1.45, 0.000001)


func test_f1_clamped_to_999() -> void:
	assert_int(calc.outgoing(60, 1.75, 1.0, 3, 2.5, 1.5)).is_equal(999)


func test_crit_doubles_and_fumble_halves() -> void:
	var normal: float = calc.outgoing_raw(10, 1.0, 0.0, 0, 1.0)
	assert_float(calc.outgoing_raw(10, 1.0, 0.0, 0, calc.roll_factor(_roll(20, true, false)))).is_equal_approx(normal * 2.0, 0.0001)
	assert_float(calc.outgoing_raw(10, 1.0, 0.0, 0, calc.roll_factor(_roll(1, false, true)))).is_equal_approx(normal * 0.5, 0.0001)


func test_perk_overrides_for_crit_and_fumble_factors() -> void:
	assert_float(calc.roll_factor(_roll(20, true, false), {"crit_damage_mult": 2.5})).is_equal(2.5)
	assert_float(calc.roll_factor(_roll(1, false, true), {"fumble_damage_mult": 1.0})).is_equal(1.0)


func test_knockback_crit_1_5x_fumble_zero_and_mirrored() -> void:
	var k := Vector2(480, -300)
	assert_vector(calc.knockback(k, _roll(20, true, false), -1)).is_equal(Vector2(-720, -450))
	assert_vector(calc.knockback(k, _roll(1, false, true), 1)).is_equal(Vector2.ZERO)


func test_f5_stagger_example_is_0_42() -> void:
	assert_float(calc.stagger_time(Vector2(480, -300))).is_equal_approx(0.422, 0.001)


func test_f6_poise_points() -> void:
	assert_float(calc.poise_points(60, true, _roll(10, false, false))).is_equal_approx(90.0, 0.0001)
	assert_float(calc.poise_points(20, false, _roll(20, true, false))).is_equal_approx(40.0, 0.0001)
	assert_float(calc.poise_points(20, false, _roll(1, false, true))).is_equal(0.0)


func test_f2_spell_example_43_and_ward_39() -> void:
	var sp: float = calc.spell_power(3, 1.5)
	assert_float(sp).is_equal_approx(1.95, 0.0001)
	assert_int(calc.spell_damage(22, sp, 1.0)).is_equal(43)
	assert_int(roundi(20 * sp)).is_equal(39)


func test_f3_mana_and_cost_examples() -> void:
	assert_int(calc.mana_max(2, 1, 0)).is_equal(140)
	assert_int(calc.spell_cost(25, 1, 0.0)).is_equal(20)
	assert_int(calc.spell_cost(40, 2, 0.25)).is_equal(20)


func test_f7_damage_taken_example_14_and_floor_1() -> void:
	assert_int(calc.incoming(15, 0.10)).is_equal(14)
	assert_int(calc.incoming(15, 0.9)).is_equal(8)
	assert_int(calc.incoming(1, 0.5, true)).is_equal(1)


func test_hitinfo_applies_target_t_before_rounding() -> void:
	var h := HitInfo.new()
	h.raw_damage = 49.68
	h.damage = 50
	assert_int(h.damage_for(1.0)).is_equal(50)
	assert_int(h.damage_for(0.5)).is_equal(25)
	assert_float(h.stagger_time_for(1.0)).is_equal_approx(0.22, 0.0001)


func test_f4_light_dps_shortsword_57_1() -> void:
	assert_float(DamageCalc.light_dps(CombatTestData.shortsword())).is_equal_approx(57.1, 0.1)
	assert_float(DamageCalc.light_dps(CombatTestData.twin_daggers())).is_equal_approx(51.3, 0.1)
