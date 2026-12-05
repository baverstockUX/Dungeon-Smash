extends GdUnitTestSuite
## RelicHooks and ModifierStack: per-room, per-act and per-run limits, caps,
## counters, inert relics, and the combat mods clamps (weapons-and-relics.md
## acceptance criteria 2, 6, 9, 14; progression.md Last Stand).


func _run(relics: Array = [], perks: Array = []) -> RunData:
	var r := RunData.new()
	r.run_id = 1
	r.status = RunData.STATUS_ACTIVE
	r.level = 4
	r.max_hp = 140
	r.hp = 100
	r.stat_mods = {"might": 0, "finesse": 0, "wits": 0, "charm": 0}
	for id: Variant in relics:
		r.relics.append({"id": id, "state": {}})
	r.perk_ids.assign(perks)
	return r


func test_weighted_die_rerolls_first_natural_one_per_room_only() -> void:
	var r := _run(["weighted_die"])
	var hooks := RelicHooks.new(r, RunFixture.db())
	assert_bool(hooks.dispatch(&"on_attack_roll", {"natural": 1}).get("reroll", false)).is_true()
	assert_bool(hooks.dispatch(&"on_attack_roll", {"natural": 1}).get("reroll", false)).is_false()
	assert_bool(hooks.dispatch(&"on_attack_roll", {"natural": 7}).get("reroll", false)).is_false()
	hooks.reset_room()
	assert_bool(hooks.dispatch(&"on_attack_roll", {"natural": 1}).get("reroll", false)).is_true()


func test_kerchief_heals_three_per_crit_up_to_fifteen_per_room() -> void:
	var r := _run(["wine_stained_kerchief"])
	var hooks := RelicHooks.new(r, RunFixture.db())
	var total: int = 0
	for i: int in 7:
		total += int(hooks.dispatch(&"on_crit").get("heal", 0))
	assert_int(total).is_equal(15)
	hooks.reset_room()
	assert_int(int(hooks.dispatch(&"on_crit").get("heal", 0))).is_equal(3)


func test_rattling_cup_grants_luck_every_six_crits_and_waits_when_full() -> void:
	var r := _run(["rattling_cup"])
	var hooks := RelicHooks.new(r, RunFixture.db())
	for i: int in 5:
		hooks.dispatch(&"on_crit")
	assert_int(r.luck).is_equal(0)
	assert_int(int(hooks.dispatch(&"on_crit").get("luck", 0))).is_equal(1)
	r.luck = 3
	for i: int in 10:
		hooks.dispatch(&"on_crit")
	assert_int(r.luck).is_equal(3)
	r.luck = 2
	assert_int(int(hooks.dispatch(&"on_crit").get("luck", 0))).is_equal(1)


func test_heart_of_the_hearth_saves_once_per_run_then_goes_inert() -> void:
	var r := _run(["heart_of_the_hearth"])
	var db := RunFixture.db()
	var hooks := RelicHooks.new(r, db)
	var first: Dictionary = hooks.dispatch(&"on_damaged", {"lethal": true})
	assert_bool(first.get("survive", false)).is_true()
	assert_int(int(first["set_hp"])).is_equal(1)
	assert_int(int(first["heal"])).is_equal(42)
	assert_bool(RelicSet.new(r, db).is_inert("heart_of_the_hearth")).is_true()
	hooks.reset_act()
	assert_bool(hooks.dispatch(&"on_damaged", {"lethal": true}).get("survive", false)).is_false()
	assert_bool(hooks.dispatch(&"on_damaged", {"lethal": false}).is_empty()).is_true()


func test_last_stand_once_per_act_before_heart() -> void:
	var r := _run(["heart_of_the_hearth"], ["last_stand"])
	var db := RunFixture.db()
	var hooks := RelicHooks.new(r, db)
	var first: Dictionary = hooks.dispatch(&"on_lethal")
	assert_bool(first["survive"]).is_true()
	assert_float(float(first["invuln_s"])).is_equal(1.0)
	assert_array(first["triggered"]).has_size(1)
	assert_bool(RelicSet.new(r, db).is_inert("heart_of_the_hearth")).is_false()
	var second: Dictionary = hooks.dispatch(&"on_lethal")
	assert_bool(second["survive"]).is_true()
	assert_bool(RelicSet.new(r, db).is_inert("heart_of_the_hearth")).is_true()
	hooks.reset_act()
	assert_array(hooks.dispatch(&"on_lethal")["triggered"]).contains(["perk:last_stand"])


func test_shaved_die_shares_one_use_per_act_across_checks_and_saves() -> void:
	var r := _run(["ysoldes_shaved_die"])
	var hooks := RelicHooks.new(r, RunFixture.db())
	assert_int(int(hooks.dispatch(&"on_check_roll", {"natural": 1}).get("natural", 0))).is_equal(10)
	assert_bool(hooks.dispatch(&"on_save_roll", {"natural": 1}).has("natural")).is_false()
	hooks.reset_act()
	assert_int(int(hooks.dispatch(&"on_save_roll", {"natural": 1}).get("natural", 0))).is_equal(10)


func test_bent_penny_act_start_only_at_zero_luck() -> void:
	var r := _run(["bent_copper_penny"])
	var hooks := RelicHooks.new(r, RunFixture.db())
	hooks.dispatch(&"on_pickup", {"only": "relic:bent_copper_penny"})
	assert_int(r.luck).is_equal(1)
	hooks.dispatch(&"on_act_started")
	assert_int(r.luck).is_equal(1)
	r.luck = 0
	hooks.dispatch(&"on_act_started")
	assert_int(r.luck).is_equal(1)


func test_snake_eyes_burst_scales_with_level_and_tankard_heals_on_hearth() -> void:
	var r := _run(["snake_eyes_charm", "tavern_tankard"])
	var hooks := RelicHooks.new(r, RunFixture.db())
	var b: Dictionary = hooks.dispatch(&"on_fumble")
	assert_int(int(b["burst_damage"])).is_equal(28)
	assert_float(float(b["burst_radius"])).is_equal(96.0)
	assert_int(int(hooks.dispatch(&"on_node_entered", {"node_type": "hearth"}).get("heal", 0))).is_equal(10)
	assert_bool(hooks.dispatch(&"on_node_entered", {"node_type": "fight"}).has("heal")).is_false()


func test_hearty_meal_heals_percent_per_stack_on_fight_and_elite() -> void:
	var r := _run([], ["hearty_meal", "hearty_meal"])
	var hooks := RelicHooks.new(r, RunFixture.db())
	assert_int(int(hooks.dispatch(&"on_room_cleared", {"node_type": "elite"})["heal"])).is_equal(22)
	assert_bool(hooks.dispatch(&"on_room_cleared", {"node_type": "boss"}).has("heal")).is_false()


func test_crit_range_clamps_at_seventeen() -> void:
	var r := _run(["gamblers_thumb_ring", "the_loaded_die", "croupiers_marked_card"], ["eagle_eye"])
	r.stat_mods["finesse"] = 3
	var mods: Dictionary = ModifierStack.combat_mods(r, RunFixture.db())
	assert_int(int(mods["crit_min"])).is_equal(17)
	assert_int(int(mods["fumble_max"])).is_equal(2)
	assert_bool(mods["natural_19_success"]).is_true()


func test_combat_mods_caps_and_qualified_bonuses() -> void:
	var r := _run(["bottomless_flask", "edrics_signet", "silver_tongue_lozenge", "gnawed_crown"],
		["shrug_it_off", "shrug_it_off", "arcane_echo", "arcane_echo", "keen_edge"])
	var mods: Dictionary = ModifierStack.combat_mods(r, RunFixture.db())
	assert_float(float(mods["spell_cost_mult"])).is_equal(0.5)
	assert_float(float(mods["damage_reduction"])).is_equal_approx(0.2, 0.0001)
	assert_int(int(mods["check_bonus"]["charm"])).is_equal(4)
	assert_int(int(mods["save_bonus"]["charm"])).is_equal(2)
	assert_float(float(mods["damage_taken_mult"]["rat"])).is_equal_approx(0.75, 0.0001)
	assert_float(float(mods["damage_mult"])).is_equal_approx(1.08, 0.0001)
	assert_int(int(mods["crit_min"])).is_equal(20)


func test_inert_relic_stops_contributing() -> void:
	var r := _run(["chipped_whetstone"])
	var db := RunFixture.db()
	assert_float(float(ModifierStack.combat_mods(r, db)["damage_mult"])).is_equal_approx(1.1, 0.0001)
	RelicSet.new(r, db).set_inert("chipped_whetstone")
	assert_float(float(ModifierStack.combat_mods(r, db)["damage_mult"])).is_equal_approx(1.0, 0.0001)
