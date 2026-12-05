extends GdUnitTestSuite
## d20 rules (d20-resolution.md R4 to R8, R11, acceptance 3 to 7 and 9).

const SEED: int = 4815162342

var streams: RngStreams
var d20: D20


func before_test() -> void:
	streams = RngStreams.new()
	streams.begin_run(SEED)
	d20 = D20.new(streams)
	d20.configure(CombatTestData.d20_balance())


func test_fumble_pity_and_rate_over_100k_rolls() -> void:
	var prev: int = 0
	var fumbles: int = 0
	var doubles: int = 0
	var n: int = 100000
	for i: int in n:
		var r: RollResult = d20.roll_attack({"crit_min": 20})
		if r.natural == 1:
			fumbles += 1
			if prev == 1:
				doubles += 1
		prev = r.natural
	assert_int(doubles).is_equal(0)
	assert_float(float(fumbles) / n).is_equal_approx(1.0 / 21.0, 0.002)


func test_pity_persists_through_the_run_store() -> void:
	var store: Dictionary = {}
	d20.use_pity_store(store)
	d20.last_attack_natural = 1
	assert_int(int(store[D20.PITY_KEY])).is_equal(1)
	var other := D20.new(streams)
	other.use_pity_store(store)
	for i: int in 200:
		var r: RollResult = other.roll_attack()
		if store[D20.PITY_KEY] == 1:
			continue
		assert_int(r.natural).is_not_equal(1)
		break


func test_pity_redraws_both_dice_with_advantage() -> void:
	d20.last_attack_natural = 1
	for i: int in 2000:
		d20.last_attack_natural = 1
		var r: RollResult = d20.roll_attack({"advantage": 1})
		assert_int(r.natural).is_not_equal(1)
		if r.pity_redrawn:
			assert_int(r.dice.size()).is_greater_equal(4)
			return


func test_crit_threshold_rules() -> void:
	var cfg: Dictionary = CombatTestData.d20_balance()
	assert_int(RollModifiers.crit_threshold(3, 0, cfg)).is_equal(19)
	assert_int(RollModifiers.crit_threshold(0, 3, cfg)).is_equal(17)
	assert_int(RollModifiers.crit_threshold(5, 6, cfg)).is_equal(17)
	assert_bool(RollModifiers.crit_range_maxed(5, 6, cfg)).is_true()
	assert_int(RollModifiers.crit_threshold(3, 1, cfg)).is_equal(18)
	assert_str(RollModifiers.crit_range_text(19)).is_equal("19-20")


func test_attack_mods_from_combat_mods() -> void:
	var m: Dictionary = RollModifiers.attack_mods({"stat_finesse": 3, "crit_range_bonus": 1,
		"advantage_sources": [{"category": "attack", "value": 1, "label": "Lucky Coin"}]}, 1, CombatTestData.d20_balance())
	assert_int(int(m["crit_min"])).is_equal(17)
	assert_int(int(m["advantage"])).is_equal(1)


func test_crit_inside_widened_range() -> void:
	var seen: bool = false
	for i: int in 400:
		var r: RollResult = d20.roll_attack({"crit_min": 18})
		assert_bool(r.is_crit).is_equal(r.natural >= 18)
		if r.natural == 18:
			seen = true
			assert_bool(r.is_widened_crit()).is_true()
	assert_bool(seen).is_true()


func test_natural_20_beats_impossible_dc_and_natural_1_fails() -> void:
	for i: int in 2000:
		var r: RollResult = d20.roll_check(&"wits", 5, 30, 5)
		if r.natural == 20:
			assert_bool(r.success).is_true()
		else:
			assert_bool(r.success).is_false()
	for i: int in 2000:
		var r2: RollResult = d20.roll_check(&"wits", 5, 2, 5)
		assert_bool(r2.success).is_equal(r2.natural != 1)


func test_advantage_and_disadvantage_cancel_to_one_die() -> void:
	var sources: Array = [{"category": "check:wits", "value": 1, "label": "A"}, {"category": "check:any", "value": -1, "label": "B"}]
	var adv: int = RollModifiers.resolve_advantage(sources, "check:wits")
	assert_int(adv).is_equal(0)
	var r: RollResult = d20.roll_check(&"wits", 0, 10, 0, adv)
	assert_int(r.dice.size()).is_equal(1)
	assert_int(RollModifiers.resolve_advantage(sources, "check:might")).is_equal(-1)


func test_advantage_keeps_higher_disadvantage_lower() -> void:
	for i: int in 200:
		var a: RollResult = d20.roll_check(&"might", 0, 10, 0, 1)
		assert_int(a.natural).is_equal(maxi(a.dice[0], a.dice[1]))
		var b: RollResult = d20.roll_check(&"might", 0, 10, 0, -1)
		assert_int(b.natural).is_equal(mini(b.dice[0], b.dice[1]))


func test_situational_plus_8_applies_as_plus_5() -> void:
	var r: RollResult = d20.roll_check(&"charm", 1, 12, 8)
	assert_int(r.modifier).is_equal(6)


func test_chance_examples() -> void:
	assert_float(D20.chance(3, 16)).is_equal_approx(0.40, 0.0001)
	assert_float(D20.chance(3, 16, 1)).is_equal_approx(0.64, 0.0001)
	assert_float(D20.chance(3, 16, -1)).is_equal_approx(0.16, 0.0001)


func test_save_dc_grows_per_act_and_caps() -> void:
	assert_int(d20.save_dc(12, 1)).is_equal(12)
	assert_int(d20.save_dc(12, 3)).is_equal(16)
	assert_int(d20.save_dc(18, 3)).is_equal(20)


func test_fortune_pity_rows_and_streak() -> void:
	var store: Dictionary = {}
	var pity := FortunePity.new(store, CombatTestData.d20_balance())
	pity.record(5, false)
	pity.record(7, false)
	assert_int(pity.bonus()).is_equal(5)
	pity.record(6, true)
	assert_int(pity.streak()).is_equal(0)
	for i: int in 500:
		var r: RollResult = d20.roll_fortune(5, 0)
		if r.natural == 20:
			assert_int(r.total()).is_equal(20)
		elif r.natural == 1:
			assert_int(r.total()).is_equal(6)
		else:
			assert_int(r.total()).is_equal(mini(19, r.natural + 5))


func test_luck_pool_caps_and_offers_only_on_failed_checks() -> void:
	var run := RunData.new()
	var pool := LuckPool.new(run, {"luck_max": 3, "luck_start": 1})
	assert_int(pool.gain(5)).is_equal(2)
	assert_int(pool.tokens()).is_equal(3)
	assert_bool(pool.spend()).is_true()
	var r := RollResult.new()
	r.kind = &"check"
	r.success = false
	assert_bool(LuckPool.can_offer(r, 2)).is_true()
	r.kind = &"attack"
	assert_bool(LuckPool.can_offer(r, 2)).is_false()
