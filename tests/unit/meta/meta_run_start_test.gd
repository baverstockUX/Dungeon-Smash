extends GdUnitTestSuite
## MetaRunStart's split with RunFlow (tavern-hub.md pre-run flow): RunFlow
## applies the Tale and Fortune; the tavern adds background, forge and Pip.

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _meta: MetaRunStart


func before_test() -> void:
	_db = Fx.db()
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, _db)
	_meta = MetaRunStart.new(_db, _profile, _flags, Fx.effects())


func test_flow_options_give_the_starting_luck_token() -> void:
	var opts: Dictionary = _meta.flow_options({"tale_id": "rat_court", "fortune_luck_spent": false})
	assert_int(opts["luck"]).is_equal(_db.balance_int("meta", "fortune.luck_start", 1))
	assert_str(opts["tale_id"]).is_equal("rat_court")
	assert_bool(opts["route"]).is_false()
	assert_str(opts["stat"]).is_empty()


func test_flow_options_spend_the_token_on_the_fortune_reroll() -> void:
	var opts: Dictionary = _meta.flow_options({"fortune_luck_spent": true})
	assert_int(opts["luck"]).is_equal(_db.balance_int("meta", "fortune.luck_start", 1) - 1)


func test_apply_extras_adds_background_forge_and_pip_but_not_tale_or_fortune() -> void:
	_profile.add_embers(50)
	assert_bool(Forge.new(_db, _profile, _flags).buy("mail_shirt")).is_true()
	var run := RunData.new()
	run.max_hp = 100
	run.hp = 100
	var options: Dictionary = {"background_id": "brawler", "tale_id": "debt_called_in", "fortune_value": 17,
		"fortune_result_id": "coin_and_charm", "pip_item": "firepot"}
	_meta.apply_extras(run, options)
	assert_int(int(run.stat_mods.get("might", 0))).is_equal(1)
	assert_int(run.max_hp).is_equal(110)
	assert_array(run.consumables).contains_exactly(["firepot"])
	assert_int(run.gold).is_equal(0)
	assert_str(run.background_id).is_equal("brawler")
