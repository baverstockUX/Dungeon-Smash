extends GdUnitTestSuite
## Hearth options, Treasure chest rules and the consumable belt
## (run-economy.md acceptance criteria 8, 9 and Consumables).

const Fx := preload("res://tests/unit/economy/economy_fixtures.gd")


class ScriptedStreams extends RngStreams:
	var faces: Array[int] = []

	func range_int(stream_name: StringName, lo: int, hi: int) -> int:
		if stream_name == &"checks" and not faces.is_empty():
			return faces.pop_front()
		return super.range_int(stream_name, lo, hi)


func _hearth(run: RunData) -> HearthOptions:
	var h := HearthOptions.new(Fx.db(), Fx.streams(), run, ProfileData.new())
	h.open({})
	return h


func _by_id(h: HearthOptions) -> Dictionary:
	var out: Dictionary = {}
	for o: Dictionary in h.options():
		out[o["id"]] = o
	return out


func test_rest_at_140_max_hp_heals_42() -> void:
	var run := Fx.run()
	run.max_hp = 140
	run.hp = 50
	var h := _hearth(run)
	h.choose(HearthOptions.REST)
	assert_int(run.hp).is_equal(92)


func test_upgrade_and_luck_greyed_at_caps() -> void:
	var run := Fx.run()
	run.weapon_tier = 3
	run.luck = 3
	var opts: Dictionary = _by_id(_hearth(run))
	assert_bool(opts[HearthOptions.UPGRADE]["available"]).is_false()
	assert_str(opts[HearthOptions.LUCK]["reason"]).is_equal("Luck full")


func test_hearth_allows_one_choice_per_node() -> void:
	var run := Fx.run()
	var h := _hearth(run)
	h.choose(HearthOptions.LUCK)
	assert_array(h.choose(HearthOptions.LUCK)).is_empty()
	assert_int(run.luck).is_equal(2)


func test_hals_lantern_rest_heals_45_percent_and_gives_luck() -> void:
	var run := Fx.run()
	run.max_hp = 100
	run.hp = 10
	run.relics.append({"id": "hals_lantern", "state": {}})
	_hearth(run).choose(HearthOptions.REST)
	assert_int(run.hp).is_equal(55)
	assert_int(run.luck).is_equal(2)


func test_brew_hidden_without_kettle() -> void:
	assert_bool(_by_id(_hearth(Fx.run())).has(HearthOptions.BREW)).is_false()


func _chest(run: RunData, faces: Array[int], seed_value: int = 3) -> Array:
	var s := ScriptedStreams.new()
	s.begin_run(seed_value)
	s.faces = faces
	var t := TreasureRoll.new(Fx.db(), s, run, ProfileData.new(), Fx.stats())
	t.generate()
	return [t, D20.new(s)]


func test_chest_base_gold_scales_with_act() -> void:
	var pair: Array = _chest(Fx.run(2), [])
	assert_int(int((pair[0] as TreasureRoll).state["gold"])).is_equal(45)


func test_locked_chest_success_adds_bonus_gold() -> void:
	var run := Fx.run(1)
	run.gold = 0
	var pair: Array = _chest(run, [15])
	var t: TreasureRoll = pair[0]
	t.state["locked"] = true
	t.lock_check(&"finesse", pair[1])
	assert_str(String(t.finish_lock())).is_equal("success")
	assert_int(t.open_chest()).is_equal(50)


func test_locked_chest_natural_twenty_adds_double_bonus() -> void:
	var pair: Array = _chest(Fx.run(1), [20])
	var t: TreasureRoll = pair[0]
	t.state["locked"] = true
	t.lock_check(&"might", pair[1])
	assert_str(String(t.finish_lock())).is_equal("great")
	assert_int(int(t.state["bonus_gold"])).is_equal(40)


func test_failed_lock_still_yields_relic_and_gold_with_trap() -> void:
	var run := Fx.run(1)
	run.gold = 0
	run.luck = 0
	run.hp = 50
	var pair: Array = _chest(run, [3, 4])
	var t: TreasureRoll = pair[0]
	t.state["locked"] = true
	t.lock_check(&"finesse", pair[1])
	assert_str(String(t.finish_lock())).is_equal("failure")
	t.trap_save(pair[1])
	assert_int(t.finish_trap()).is_equal(8)
	assert_int(t.open_chest()).is_equal(30)
	assert_bool(t.take(&"relic")).is_true()
	assert_int(run.relics.size()).is_equal(1)


func test_saved_trap_takes_half_and_never_below_one_hp() -> void:
	var run := Fx.run(3)
	run.hp = 3
	var pair: Array = _chest(run, [15])
	var t: TreasureRoll = pair[0]
	t.trap_save(pair[1])
	assert_int(t.finish_trap()).is_equal(2)
	assert_int(run.hp).is_equal(1)


func test_belt_holds_two_slots_and_three_with_pouch() -> void:
	var db := Fx.db()
	var run := Fx.run()
	assert_int(Belt.new(db, run).capacity()).is_equal(2)
	assert_int(Belt.new(db, Fx.run(), 1).capacity()).is_equal(3)


func test_belt_full_refuses_add() -> void:
	var belt := Belt.new(Fx.db(), Fx.run())
	belt.add("healing_draught")
	belt.add("firepot")
	assert_bool(belt.add("healing_draught")).is_false()


func test_belt_use_heals_and_empties_slot() -> void:
	var run := Fx.run()
	run.hp = 40
	var db := Fx.db()
	var belt := Belt.new(db, run)
	belt.add("healing_draught")
	belt.use(0, Fx.registry(), EventEffects.make_context(db, Fx.streams(), run, null, &""))
	assert_int(run.hp).is_equal(82)
	assert_str(belt.item(0)).is_equal("")


func test_cask_keeps_charges_between_uses() -> void:
	var run := Fx.run()
	run.hp = 10
	var db := Fx.db()
	var belt := Belt.new(db, run)
	belt.add("cask_of_healing_ale")
	assert_int(belt.charges(0)).is_equal(3)
	belt.use(0, Fx.registry(), EventEffects.make_context(db, Fx.streams(), run, null, &""))
	assert_int(belt.charges(0)).is_equal(2)
	assert_int(run.hp).is_equal(30)


func test_firepot_use_leaves_realtime_intent() -> void:
	var db := Fx.db()
	var run := Fx.run()
	var belt := Belt.new(db, run)
	belt.add("firepot")
	var ctx := EventEffects.make_context(db, Fx.streams(), run, null, &"")
	belt.use(0, Fx.registry(), ctx)
	assert_str(str(ctx.extra["realtime"][0]["id"])).is_equal("firepot")


func test_lock_view_shows_dc_need_and_odds() -> void:
	var s := RngStreams.new()
	s.begin_run(3)
	var t := TreasureRoll.new(Fx.db(), s, Fx.run(1), ProfileData.new(), Fx.stats({"finesse": 1}))
	var v: Dictionary = t.lock_view(&"finesse")
	assert_int(v["dc"]).is_equal(12)
	assert_int(v["need"]).is_equal(11)
	assert_str(str(v["label"])).is_equal("Finesse 12: need 11+, 50%")


func test_need_is_clamped_to_natural_two_and_twenty() -> void:
	assert_int(EconomyRules.need(15, 8)).is_equal(2)
	assert_int(EconomyRules.need(-3, 20)).is_equal(20)
