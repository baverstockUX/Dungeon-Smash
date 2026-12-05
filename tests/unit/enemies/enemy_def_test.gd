extends GdUnitTestSuite
## EnemyDef: F1 act scaling, rewards, ambush scaling and Tale variants.


func test_archer_spawned_in_act_3_has_55_hp_and_17_damage() -> void:
	var d: EnemyDef = EnemyFixtures.def_of(EnemyFixtures.archer(), 3)
	assert_int(d.max_hp).is_equal(55)
	assert_int(d.attacks[0].damage).is_equal(17)
	assert_int(d.xp_value).is_equal(15)


func test_home_act_values_are_unchanged() -> void:
	var d: EnemyDef = EnemyFixtures.def_of(EnemyFixtures.grunt(), 1)
	assert_int(d.max_hp).is_equal(40)
	assert_int(d.attacks[0].damage).is_equal(15)
	assert_int(d.xp_value).is_equal(6)
	assert_int(d.gold_value).is_equal(3)


func test_debt_collector_act_1_ambush_has_665_hp_slam_19_poise_55() -> void:
	var e: Dictionary = EnemyFixtures.grunt({"id": "debt_collector", "ai": "debt_collector", "tier": "elite", "act": 3,
		"hp": 1330, "poise": 110, "base_xp": 40, "gold_tier": 20})
	e["attacks"][0]["damage"] = 37
	var d: EnemyDef = EnemyFixtures.def_of(e, 1, {"scale": 0.5})
	assert_int(d.max_hp).is_equal(665)
	assert_int(d.attacks[0].damage).is_equal(19)
	assert_float(d.poise).is_equal(55.0)
	assert_int(d.xp_value).is_equal(40)
	assert_int(d.gold_value).is_equal(20)


func test_debt_collector_act_2_ambush_has_998_hp_and_poise_83() -> void:
	var e: Dictionary = EnemyFixtures.grunt({"id": "debt_collector", "tier": "elite", "act": 3, "hp": 1330, "poise": 110,
		"base_xp": 40, "gold_tier": 20})
	var d: EnemyDef = EnemyFixtures.def_of(e, 2, {"scale": 0.75})
	assert_int(d.max_hp).is_equal(998)
	assert_float(d.poise).is_equal(83.0)
	assert_int(d.xp_value).is_equal(70)
	assert_int(d.gold_value).is_equal(30)


func test_summons_give_no_xp_and_no_gold() -> void:
	var d: EnemyDef = EnemyFixtures.def_of(EnemyFixtures.grunt(), 1, {"no_xp": true})
	assert_int(d.xp_value).is_equal(0)
	assert_int(d.gold_value).is_equal(0)


func test_save_attack_fields_scale_with_act() -> void:
	var e: Dictionary = EnemyFixtures.boss("cellar_warden", 1230, [0.5])
	var d: EnemyDef = EnemyFixtures.def_of(e, 1)
	var a: EnemyAttack = d.attack("lockdown")
	assert_bool(a.is_save()).is_true()
	assert_str(String(a.save_stat)).is_equal("wits")
	assert_int(a.save_success_damage).is_equal(15)
	assert_float(d.tell_floor(a, EnemyFixtures.tune())).is_equal(1.0)
	assert_float(d.tell_floor(d.attack("sweep"), EnemyFixtures.tune())).is_equal(0.6)


func test_tale_variant_overrides_params() -> void:
	var e: Dictionary = EnemyFixtures.boss("croupiers_champion", 3900, [0.6, 0.25], 3)
	e["variants"] = {"debt_called_in": {"extra_red": 1}}
	assert_int(int(EnemyFixtures.def_of(e, 3, {"tale": "debt_called_in"}).param("extra_red", 0))).is_equal(1)
	assert_int(int(EnemyFixtures.def_of(e, 3, {"tale": "missing_brewer"}).param("extra_red", 0))).is_equal(0)


func test_boss_rewards_scale_by_act() -> void:
	var d: EnemyDef = EnemyFixtures.def_of(EnemyFixtures.boss("drowned_choirmaster", 2300, [0.6, 0.25], 2), 2)
	assert_int(d.xp_value).is_equal(210)
	assert_int(d.gold_value).is_equal(75)


func test_attack_tokens_cap_and_release() -> void:
	var t := AttackTokens.new(3)
	assert_bool(t.try_take(1)).is_true()
	assert_bool(t.try_take(2)).is_true()
	assert_bool(t.try_take(3)).is_true()
	assert_bool(t.try_take(4)).is_false()
	assert_bool(t.try_take(1)).is_true()
	t.release(2)
	assert_bool(t.try_take(4)).is_true()


func test_marked_extension_fields_read_without_the_underscore() -> void:
	var raw: Dictionary = {"id": "marked", "hp": 40, "act": 1, "_poise": 30, "poise_note": 1,
		"attacks": [{"id": "hit", "damage": 5, "telegraph_s": 0.5, "_kind": "melee",
			"save": {"stat": "wits", "dc": 12, "_on_save": "negate"}}]}
	var e: Dictionary = EnemyDef.unmark(raw)
	assert_int(int(e["poise"])).is_equal(30)
	assert_bool(e.has("_poise")).is_false()
	assert_str(String(e["attacks"][0]["kind"])).is_equal("melee")
	assert_str(String(e["attacks"][0]["save"]["on_save"])).is_equal("negate")
	assert_bool(raw.has("_poise")).override_failure_message("unmark must not change its input").is_true()


func test_an_unmarked_key_wins_over_its_marked_twin() -> void:
	var e: Dictionary = EnemyDef.unmark({"id": "twin", "poise": 10, "_poise": 99, "attacks": []})
	assert_int(int(e["poise"])).is_equal(10)
