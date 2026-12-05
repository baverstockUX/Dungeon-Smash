extends GdUnitTestSuite
## EventRunner: availability, costs, check odds, outcome tiers, Luck reroll,
## non-lethal damage (events.md rules 3 to 6, F1, acceptance criteria 3, 4, 6).

const Fx := preload("res://tests/unit/economy/economy_fixtures.gd")


## Streams whose "checks" draws come from a script (other streams stay seeded).
class ScriptedStreams extends RngStreams:
	var faces: Array[int] = []

	func range_int(stream_name: StringName, lo: int, hi: int) -> int:
		if stream_name == &"checks" and not faces.is_empty():
			return faces.pop_front()
		return super.range_int(stream_name, lo, hi)


func _runner(run: RunData, faces: Array[int], stats: Dictionary = {}, db: GameDb = null) -> EventRunner:
	var s := ScriptedStreams.new()
	s.begin_run(7)
	s.faces = faces
	var d: GameDb = db if db != null else Fx.db()
	return EventRunner.new(d, s, run, ProfileData.new(), Fx.registry(), D20.new(s), Fx.stats(stats))


func test_option_views_show_stat_dc_and_odds() -> void:
	var r := _runner(Fx.run(), [], {"finesse": 1})
	r.open("strongbox")
	var pick: Dictionary = r.option_views()[1]
	assert_bool(pick["has_check"]).is_true()
	assert_int(pick["dc"]).is_equal(12)
	assert_str(pick["dc_name"]).is_equal("Medium")
	assert_float(pick["chance"]).is_equal_approx(0.50, 0.0001)
	assert_float(pick["chance_great"]).is_equal_approx(0.25, 0.0001)
	assert_str(pick["label"]).is_equal("Finesse 12: need 11+, 50%")


func test_chance_mod_zero_vs_dc8_is_65_percent() -> void:
	var r := _runner(Fx.run(), [])
	r.open("strongbox")
	assert_float(r.option_views()[0]["chance"]).is_equal_approx(0.65, 0.0001)


func test_option_needing_gold_is_greyed_with_reason() -> void:
	var run := Fx.run()
	run.gold = 10
	var r := _runner(run, [])
	r.open("wager")
	var bet: Dictionary = r.option_views()[0]
	assert_bool(bet["available"]).is_false()
	assert_str(bet["reason"]).is_equal("Needs 15 gold")
	assert_object(r.choose(&"bet")).is_null()
	assert_int(run.gold).is_equal(10)


func test_lose_relic_option_greyed_without_matching_relic() -> void:
	var r := _runner(Fx.run(), [])
	r.open("wager")
	assert_str(r.option_views()[1]["reason"]).is_equal("Needs a common relic")


func test_max_hp_loss_greyed_at_floor() -> void:
	var run := Fx.run()
	run.max_hp = 60
	var r := _runner(run, [])
	r.open("wager")
	assert_bool(r.option_views()[2]["available"]).is_false()


func test_cost_paid_on_choose() -> void:
	var run := Fx.run()
	var r := _runner(run, [3])
	r.open("wager")
	r.choose(&"bet")
	assert_int(run.gold).is_equal(85)


func test_success_tier_applies_success_effects() -> void:
	var run := Fx.run()
	var r := _runner(run, [12])
	r.open("strongbox")
	r.choose(&"pick")
	var out: Dictionary = r.resolve()
	assert_str(String(out["tier"])).is_equal("success")
	assert_int(run.gold).is_equal(135)
	assert_int(run.relics.size()).is_equal(0)


func test_great_tier_adds_great_effects() -> void:
	var run := Fx.run()
	var r := _runner(run, [17])
	r.open("strongbox")
	r.choose(&"pick")
	var out: Dictionary = r.resolve()
	assert_str(String(out["tier"])).is_equal("great")
	assert_int(run.gold).is_equal(135)
	assert_int(run.relics.size()).is_equal(1)


func test_natural_twenty_is_great_even_below_threshold() -> void:
	var r := _runner(Fx.run(), [20], {"finesse": -1})
	r.open("strongbox")
	r.choose(&"pick")
	assert_str(String(r.tier())).is_equal("great")


func test_failure_tier_applies_failure_effects() -> void:
	var run := Fx.run()
	var r := _runner(run, [5])
	r.open("strongbox")
	r.choose(&"pick")
	var out: Dictionary = r.resolve()
	assert_str(String(out["tier"])).is_equal("failure")
	assert_int(run.hp).is_equal(68)
	assert_int(run.luck).is_equal(1)


func test_natural_one_is_fumble_with_fumble_effects() -> void:
	var run := Fx.run()
	run.luck = 0
	var r := _runner(run, [1], {"finesse": 5})
	r.open("strongbox")
	r.choose(&"pick")
	var out: Dictionary = r.resolve()
	assert_str(String(out["tier"])).is_equal("fumble")
	assert_int(run.hp).is_equal(68)


func test_event_damage_never_below_one_hp() -> void:
	var run := Fx.run()
	run.hp = 5
	run.max_hp = 120
	var r := _runner(run, [2])
	r.open("strongbox")
	r.choose(&"force")
	r.resolve()
	assert_int(run.hp).is_equal(1)


func test_failed_check_with_luck_offers_reroll_and_consumes_token() -> void:
	var run := Fx.run()
	var r := _runner(run, [3, 15])
	r.open("strongbox")
	r.choose(&"pick")
	assert_bool(r.can_reroll()).is_true()
	var second: RollResult = r.reroll()
	assert_int(run.luck).is_equal(0)
	assert_bool(second.rerolled).is_true()
	assert_bool(second.success).is_true()


func test_failed_check_without_luck_offers_no_reroll() -> void:
	var run := Fx.run()
	run.luck = 0
	var r := _runner(run, [3])
	r.open("strongbox")
	r.choose(&"pick")
	assert_bool(r.can_reroll()).is_false()


func test_success_never_offers_reroll() -> void:
	var r := _runner(Fx.run(), [18])
	r.open("strongbox")
	r.choose(&"force")
	assert_bool(r.can_reroll()).is_false()


func test_relic_check_bonus_listed_and_summed() -> void:
	var run := Fx.run()
	run.relics.append({"id": "lozenge", "state": {}})
	var r := _runner(run, [10], {"charm": 1})
	r.open("wager")
	var roll: RollResult = r.choose(&"bet")
	assert_int(roll.modifier).is_equal(3)
	var sum: int = 0
	for p: Dictionary in roll.modifier_parts:
		sum += int(p["value"])
	assert_int(sum).is_equal(roll.modifier)
	assert_str(str(roll.modifier_parts[1]["label"])).is_equal("Silver Tongue Lozenge")


func test_advantage_relic_rolls_two_dice() -> void:
	var run := Fx.run()
	run.relics.append({"id": "twin_coin", "state": {}})
	var r := _runner(run, [4, 16])
	r.open("strongbox")
	var roll: RollResult = r.choose(&"pick")
	assert_int(roll.dice.size()).is_equal(2)
	assert_int(roll.natural).is_equal(16)


func test_inspired_adds_two_and_is_consumed() -> void:
	var run := Fx.run()
	run.run_flags["conditions"] = {"inspired": 1}
	var r := _runner(run, [10])
	r.open("strongbox")
	var roll: RollResult = r.choose(&"pick")
	assert_int(roll.modifier).is_equal(2)
	r.resolve()
	assert_bool(EventEffects.conditions(run).has("inspired")).is_false()


func test_resolve_marks_event_seen_in_profile() -> void:
	var s := Fx.streams()
	var profile := ProfileData.new()
	var r := EventRunner.new(Fx.db(), s, Fx.run(), profile, Fx.registry(), D20.new(s), Fx.stats())
	r.open("strongbox")
	r.choose(&"leave")
	r.resolve()
	assert_int(int(profile.get_flag("event_seen.strongbox", 0))).is_equal(1)


func test_song_transform_rolls_wits_with_dc_floor() -> void:
	var r := _runner(Fx.run(2), [], {"wits": 2})
	r.open("song_a", "drowned_choir")
	var v: Dictionary = r.option_views()[0]
	assert_str(String(v["stat"])).is_equal("wits")
	assert_int(v["dc"]).is_equal(12)


func test_start_fight_outcome_reaches_completion_result() -> void:
	var db := Fx.db({"events.json": DataFactory.envelope("events", [Fx.event("riot", [1], [
		Fx.opt("cheat", "Cheat", [{"type": "gold", "amount": 45}], [{"type": "start_fight", "tag": "rats", "budget": 6}], {"stat": "finesse", "dc": 16}),
		Fx.leave()])])})
	var run := Fx.run()
	run.luck = 0
	var r := _runner(run, [2], {}, db)
	r.open("riot")
	r.choose(&"cheat")
	r.resolve()
	assert_dict(r.completion_result()["start_fight"]).is_equal({"tag": "rats", "budget": 6})


func test_won_check_and_event_xp_reach_completion_result_not_run() -> void:
	var db := Fx.db({"events.json": DataFactory.envelope("events", [Fx.event("lesson", [1], [
		Fx.opt("study", "Study", [{"type": "xp", "amount": 10}], [], {"stat": "wits", "dc": 8}),
		Fx.leave()])])})
	var run := Fx.run()
	var r := _runner(run, [12], {}, db)
	r.open("lesson")
	r.choose(&"study")
	r.resolve()
	var result: Dictionary = r.completion_result()
	assert_int(result["checks_passed"]).is_equal(1)
	assert_int(result["xp"]).is_equal(10)
	assert_int(run.xp).is_equal(0)


func test_lost_check_counts_no_check_passed() -> void:
	var run := Fx.run()
	run.luck = 0
	var r := _runner(run, [2])
	r.open("strongbox")
	r.choose(&"pick")
	r.resolve()
	assert_int(r.completion_result()["checks_passed"]).is_equal(0)
