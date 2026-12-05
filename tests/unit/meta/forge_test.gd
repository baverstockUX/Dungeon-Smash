extends GdUnitTestSuite
## Forge, Unlocks and MetaRunStart (meta-progression.md criteria 4, 6, 8, 11, 13, 14).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _forge: Forge


func before_test() -> void:
	_db = Fx.db()
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, _db)
	_forge = Forge.new(_db, _profile, _flags, Fx.effects())


func _total(category: String) -> int:
	var sum: int = 0
	for e: Dictionary in _forge.items():
		if str(e.get("_category", "")) == category:
			for c: Variant in e["cost_embers"]:
				sum += int(c)
	return sum


func test_core_set_costs_1620_and_blessing_300() -> void:
	assert_int(_total("forge") + _total("weapon")).is_equal(1620)
	assert_int(_total("blessing")).is_equal(300)
	assert_int(_total("renovation")).is_equal(1200)


func test_buying_spends_embers_and_levels_up() -> void:
	_profile.add_embers(20)
	assert_bool(_forge.buy("belt_pouch")).is_true()
	assert_int(_profile.embers).is_equal(5)
	assert_int(_forge.level("belt_pouch")).is_equal(1)
	assert_str(_forge.state("belt_pouch")).is_equal(String(Forge.PURCHASED))
	assert_bool(_forge.buy("belt_pouch")).is_false()


func test_unaffordable_item_cannot_be_bought() -> void:
	_profile.add_embers(14)
	assert_bool(_forge.can_buy("belt_pouch")).is_false()
	assert_bool(_forge.buy("belt_pouch")).is_false()
	assert_int(_profile.embers).is_equal(14)


func test_locked_item_shows_its_condition() -> void:
	_profile.add_embers(500)
	assert_str(_forge.state("hearth_kettle")).is_equal(String(Forge.LOCKED))
	assert_str(_forge.locked_reason("hearth_kettle")).is_equal("Reach Act 2")
	assert_bool(_forge.buy("hearth_kettle")).is_false()
	_flags.set_value("act_reached_max", 2)
	assert_bool(_forge.buy("hearth_kettle")).is_true()


func test_weapon_rack_needs_a_forged_weapon() -> void:
	_profile.add_embers(500)
	assert_bool(_forge.can_buy("weapon_rack")).is_false()
	assert_bool(_forge.buy("warhammer")).is_true()
	assert_bool(_profile.is_unlocked(&"weapons", "warhammer")).is_true()
	assert_bool(_forge.can_buy("weapon_rack")).is_true()


func test_masterwork_needs_the_honing_kit() -> void:
	_profile.add_embers(1000)
	assert_str(_forge.locked_reason("brennas_masterwork")).is_equal("Needs Honing Kit")
	_forge.buy("honing_kit")
	assert_bool(_forge.can_buy("brennas_masterwork")).is_true()


func test_blessing_rank_two_needs_a_hand() -> void:
	_profile.add_embers(1000)
	_flags.set_value("runs_started", 5)
	assert_bool(_forge.buy("ysoldes_blessing")).is_true()
	assert_int(_forge.fortune_bonus()).is_equal(1)
	assert_bool(_forge.can_buy("ysoldes_blessing")).is_false()
	_flags.set_value("hands_won", 1)
	assert_bool(_forge.buy("ysoldes_blessing")).is_true()
	assert_int(_forge.fortune_bonus()).is_equal(2)


func test_renovations_hidden_until_half_the_forge_is_bought() -> void:
	assert_str(_forge.state("rehung_sign")).is_equal(String(Forge.HIDDEN))
	_profile.add_embers(2000)
	for id: String in ["belt_pouch", "spare_scroll_case", "map_readers_lens", "letter_of_credit", "honing_kit", "tinkers_tongs", "brennas_masterwork"]:
		_forge.buy(id)
	assert_str(_forge.state("rehung_sign")).is_equal(String(Forge.AVAILABLE))


func test_mail_shirt_rank_three_gives_130_max_hp() -> void:
	_profile.add_embers(150)
	for i: int in 3:
		assert_bool(_forge.buy("mail_shirt")).is_true()
	var run := RunData.new()
	run.max_hp = 100
	run.hp = 100
	MetaRunStart.new(_db, _profile, _flags, Fx.effects()).apply(run, {"background_id": "brawler"})
	assert_int(run.max_hp).is_equal(130)
	assert_int(run.hp).is_equal(130)


func test_every_background_grants_exactly_one_stat_point() -> void:
	var unlocks := Unlocks.new(_db, _flags)
	assert_int(unlocks.backgrounds().size()).is_equal(8)
	for b: Dictionary in unlocks.backgrounds():
		var run := RunData.new()
		MetaRunStart.new(_db, _profile, _flags, Fx.effects()).apply(run, {"background_id": b["id"]})
		var total: int = 0
		for s: String in run.stat_mods:
			total += int(run.stat_mods[s])
		assert_int(total).is_equal(1)
		assert_int(int(run.stat_mods[str(b["stat"])])).is_equal(1)


func test_start_backgrounds_unlocked_and_others_locked() -> void:
	var unlocks := Unlocks.new(_db, _flags)
	assert_int(unlocks.unlocked_backgrounds().size()).is_equal(4)
	_flags.set_value("tale_completed.debt_called_in", 1)
	assert_bool(unlocks.is_background_unlocked("debtor")).is_true()


func test_pip_offer_frequencies_match_stock_weights() -> void:
	var unlocks := Unlocks.new(_db, _flags)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var counts: Dictionary = {}
	var n: int = 10000
	for i: int in n:
		var id: String = unlocks.draw_pip_item(rng)
		counts[id] = int(counts.get(id, 0)) + 1
	assert_float(float(counts["healing_draught"]) / n).is_between(0.29, 0.31)
	assert_float(float(counts["firepot"]) / n).is_between(0.24, 0.26)
	assert_float(float(counts["mana_tonic"]) / n).is_between(0.19, 0.21)
	assert_float(float(counts["flagon_ale"]) / n).is_between(0.24, 0.26)


func test_run_start_applies_tale_fortune_and_pip_in_order() -> void:
	var run := RunData.new()
	run.max_hp = 100
	run.hp = 100
	run.luck = 1
	run.gold = 0
	var options: Dictionary = {"background_id": "cutpurse", "tale_id": "debt_called_in", "fortune_value": 17,
		"fortune_result_id": "coin_and_charm", "fortune_luck_spent": true, "pip_item": "firepot"}
	MetaRunStart.new(_db, _profile, _flags, Fx.effects()).apply(run, options)
	assert_int(run.gold).is_equal(130)
	assert_int(run.luck).is_equal(1)
	assert_array(run.consumables).contains_exactly(["firepot"])
	assert_str(run.tale_id).is_equal("debt_called_in")


func test_run_modifiers_accumulate_per_level() -> void:
	var run := RunData.new()
	var ctx := EffectContext.new(_db)
	ctx.run = run
	var reg := Fx.effects()
	reg.apply({"type": "run_modifier", "key": "check_bonus", "value": 1, "uses": 3}, ctx)
	reg.apply({"type": "run_modifier", "key": "check_bonus", "value": 1, "uses": 3}, ctx)
	assert_int(int(NarrativeEffects.run_modifier(run, "check_bonus")["value"])).is_equal(2)
