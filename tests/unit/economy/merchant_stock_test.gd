extends GdUnitTestSuite
## Merchant prices, discounts, haggle and rerolls (run-economy.md Formulas and
## acceptance criteria 2 to 7, 12, 15) plus EconomyRules.

const Fx := preload("res://tests/unit/economy/economy_fixtures.gd")


class ScriptedStreams extends RngStreams:
	var faces: Array[int] = []

	func range_int(stream_name: StringName, lo: int, hi: int) -> int:
		if stream_name == &"checks" and not faces.is_empty():
			return faces.pop_front()
		return super.range_int(stream_name, lo, hi)


var _dice: D20 = null


func _shop(run: RunData, stats: Dictionary = {}, faces: Array[int] = [], profile: ProfileData = null) -> MerchantStock:
	var s := ScriptedStreams.new()
	_dice = D20.new(s)
	s.begin_run(31)
	s.faces = faces
	var shop := MerchantStock.new(Fx.db(), s, run, profile if profile != null else ProfileData.new(), Fx.stats(stats))
	shop.generate()
	return shop


func _slot_of(shop: MerchantStock, kind: String) -> int:
	for i: int in shop.items().size():
		if str(shop.items()[i]["kind"]) == kind:
			return i
	return -1


func _uncommon_slot(shop: MerchantStock) -> int:
	shop.items().append({"kind": "relic", "id": "ledger_page", "base": 140, "sold": false, "haggle": ""})
	return shop.items().size() - 1


func test_price_example_act2_uncommon_is_105() -> void:
	var run := Fx.run(2)
	run.relics.append({"id": "ledger_page", "state": {}})
	var shop := _shop(run, {"charm": 2})
	var slot: int = _uncommon_slot(shop)
	shop.items()[slot]["haggle"] = "success"
	assert_int(shop.price_of(slot)).is_equal(105)


func test_act_price_table_matches_gdd() -> void:
	var db := Fx.db()
	assert_int(EconomyRules.price(db, 140, 2, 0.0, 0.0)).is_equal(161)
	assert_int(EconomyRules.price(db, 220, 3, 0.0, 0.0)).is_equal(286)
	assert_int(EconomyRules.price(db, 40, 3, 0.0, 0.0)).is_equal(52)


func test_discount_never_exceeds_cap() -> void:
	var db := Fx.db()
	for charm: int in range(-1, 6):
		for relic: float in [0.0, 0.1, 0.2]:
			for haggle: float in [0.0, 0.15, 0.30]:
				assert_float(EconomyRules.discount_total(db, charm, relic, haggle)).is_less_equal(0.40)


func test_negative_charm_raises_prices_five_percent() -> void:
	var shop := _shop(Fx.run(1), {"charm": -1})
	var slot: int = _uncommon_slot(shop)
	assert_int(shop.price_of(slot)).is_equal(147)


func test_golden_chain_surcharge_applies() -> void:
	var run := Fx.run(1)
	run.relics.append({"id": "golden_chain", "state": {}})
	var shop := _shop(run)
	assert_int(shop.price_of(_uncommon_slot(shop))).is_equal(175)


func test_reroll_costs_rise_25_40_55() -> void:
	var run := Fx.run(1)
	run.gold = 500
	var shop := _shop(run)
	var costs: Array = []
	for n: int in 3:
		costs.append(shop.reroll_cost())
		shop.reroll()
	assert_array(costs).is_equal([25, 40, 55])
	assert_int(run.gold).is_equal(380)


func test_haggle_tiers_apply_discount_or_surcharge() -> void:
	for case: Array in [[14, "success", 119], [20, "great", 98], [5, "failure", 140], [1, "fumble", 154]]:
		var run := Fx.run(1)
		run.luck = 0
		var s := ScriptedStreams.new()
		s.begin_run(5)
		s.faces = [case[0]]
		var shop := MerchantStock.new(Fx.db(), s, run, ProfileData.new(), Fx.stats())
		shop.generate()
		var slot: int = _uncommon_slot(shop)
		shop.haggle(slot, D20.new(s))
		assert_str(String(shop.finish_haggle())).is_equal(case[1])
		assert_int(shop.price_of(slot)).is_equal(case[2])


func test_haggle_once_per_visit_even_after_reroll() -> void:
	var run := Fx.run(1)
	run.gold = 500
	var shop := _shop(run, {}, [14])
	var slot: int = _uncommon_slot(shop)
	var d := _dice
	shop.haggle(slot, d)
	shop.finish_haggle()
	shop.reroll()
	assert_bool(shop.can_haggle()).is_false()
	assert_object(shop.haggle(0, d)).is_null()


func test_haggle_luck_reroll_consumes_token() -> void:
	var run := Fx.run(1)
	var s := ScriptedStreams.new()
	s.begin_run(5)
	s.faces = [3, 15]
	var shop := MerchantStock.new(Fx.db(), s, run, ProfileData.new(), Fx.stats())
	shop.generate()
	var slot: int = _uncommon_slot(shop)
	shop.haggle(slot, D20.new(s))
	assert_bool(shop.can_reroll_haggle()).is_true()
	assert_bool(shop.reroll_haggle().success).is_true()
	assert_int(run.luck).is_equal(0)


func test_haggle_bonus_relic_listed_in_roll() -> void:
	var run := Fx.run(1)
	run.relics.append({"id": "ledger_page", "state": {}})
	var shop := _shop(run, {"charm": 1}, [10])
	var r: RollResult = shop.haggle(0, _dice)
	assert_int(r.modifier).is_equal(3)
	assert_float(shop.haggle_chance()).is_equal_approx(0.60, 0.0001)


func test_cannot_buy_without_gold_and_gold_never_negative() -> void:
	var run := Fx.run(1)
	run.gold = 10
	var shop := _shop(run)
	var r: Dictionary = shop.buy(0)
	assert_bool(r["ok"]).is_false()
	assert_str(r["reason"]).is_equal("Not enough gold")
	assert_int(run.gold).is_equal(10)


func test_buying_relic_grants_it_and_marks_sold() -> void:
	var run := Fx.run(1)
	run.gold = 300
	var shop := _shop(run)
	var id: String = str(shop.items()[0]["id"])
	assert_bool(shop.buy(0)["ok"]).is_true()
	assert_bool(EconomyRules.owns_relic(run, id)).is_true()
	assert_str(shop.unavailable_reason(0)).is_equal("Sold")


func test_stock_never_offers_tale_or_boss_relics() -> void:
	for seed_value: int in 20:
		var s := RngStreams.new()
		s.begin_run(seed_value)
		var shop := MerchantStock.new(Fx.db(), s, Fx.run(1), ProfileData.new(), Fx.stats())
		shop.generate()
		for it: Dictionary in shop.items():
			if it["kind"] == "relic":
				assert_array(["receipt_in_full", "hals_lantern", "golden_chain"]).not_contains([it["id"]])


func test_luck_slot_absent_when_luck_full() -> void:
	var run := Fx.run(1)
	run.luck = 3
	assert_int(_slot_of(_shop(run), "luck_token")).is_equal(-1)


func test_debt_costs_150_whatever_charm_and_100_after_haggle() -> void:
	var run := Fx.run(3)
	run.tale_id = "debt_called_in"
	run.relics.append({"id": "ledger_page", "state": {}})
	var shop := _shop(run, {"charm": 5}, [15])
	var slot: int = _slot_of(shop, "debt")
	assert_int(shop.price_of(slot)).is_equal(150)
	shop.haggle(slot, _dice)
	shop.finish_haggle()
	assert_int(shop.price_of(slot)).is_equal(100)
	assert_bool(shop.can_haggle()).is_true()


func test_ember_conversion_372_gold_gives_18() -> void:
	assert_int(EconomyRules.embers_from_gold(Fx.db(), 372)).is_equal(18)


func test_open_resumes_saved_stock_for_same_node() -> void:
	var run := Fx.run(1)
	var first := _shop(run)
	var saved: Dictionary = first.state.duplicate(true)
	var again := MerchantStock.new(Fx.db(), Fx.streams(777), run, ProfileData.new(), Fx.stats())
	again.open(saved)
	assert_dict(again.state).is_equal(saved)
