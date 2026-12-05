extends GdUnitTestSuite
## TavernDirector: visit state, the cellar door and the run options
## (tavern-hub.md pre-run flow; criteria 1 and 5).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _dir: TavernDirector
var _seed_rng: RandomNumberGenerator


func before_test() -> void:
	_db = Fx.db()
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, _db)
	_dir = TavernDirector.new(_db, _profile, _flags)
	_seed_rng = RandomNumberGenerator.new()
	_seed_rng.seed = 77


func _fortune() -> FortuneSession:
	return FortuneSession.new(_db, _profile.fortune, D20.new(_dir.streams()), 0, 1, _flags)


func test_fresh_save_visit_offers_only_the_brewer() -> void:
	assert_bool(_dir.ensure_visit(_seed_rng)).is_true()
	assert_array(_dir.offer()).contains_exactly(["missing_brewer"])
	assert_int(_dir.run_seed()).is_not_equal(0)


func test_visit_is_stable_until_the_next_run() -> void:
	_dir.ensure_visit(_seed_rng)
	var seed_value: int = _dir.run_seed()
	var pip: String = _dir.pip_item()
	assert_bool(_dir.ensure_visit(_seed_rng)).is_false()
	assert_int(_dir.run_seed()).is_equal(seed_value)
	assert_str(_dir.pip_item()).is_equal(pip)


func test_door_needs_background_tale_and_fortune_in_order() -> void:
	_dir.ensure_visit(_seed_rng)
	var f := _fortune()
	assert_array(_dir.missing(f)).contains_exactly(["mara", "tobin", "ysolde"])
	assert_bool(_dir.choose_background("brawler")).is_true()
	assert_bool(_dir.choose_tale("missing_brewer")).is_true()
	assert_array(_dir.missing(f)).contains_exactly(["ysolde"])
	f.roll()
	assert_bool(_dir.door_open(f)).is_true()


func test_locked_background_and_unoffered_tale_are_refused() -> void:
	_dir.ensure_visit(_seed_rng)
	assert_bool(_dir.choose_background("debtor")).is_false()
	assert_bool(_dir.choose_tale("rat_court")).is_false()


func test_descend_records_the_run_start_and_returns_options() -> void:
	_dir.ensure_visit(_seed_rng)
	_dir.choose_background("hedge_scholar")
	_dir.choose_tale("missing_brewer")
	var f := _fortune()
	var rolled: Dictionary = f.roll()
	var options: Dictionary = _dir.descend(f)
	assert_str(options["tale_id"]).is_equal("missing_brewer")
	assert_str(options["background_id"]).is_equal("hedge_scholar")
	assert_int(options["fortune_value"]).is_equal(int(rolled["row"]))
	assert_str(options["fortune_result_id"]).is_equal(str(rolled["result_id"]))
	assert_int(options["seed"]).is_equal(_dir.run_seed())
	assert_int(_flags.get_int("runs_started")).is_equal(0)
	assert_bool(_profile.unlocked(StoryRecorder.DRAWN).has("missing_brewer")).is_true()
	assert_bool(f.has_result()).is_false()
	assert_bool(_dir.ensure_visit(_seed_rng)).is_true()


func test_descend_refused_while_something_is_missing() -> void:
	_dir.ensure_visit(_seed_rng)
	assert_bool(_dir.descend(_fortune()).is_empty()).is_true()
	assert_int(_flags.get_int("runs_started")).is_equal(0)


func test_pip_item_bought_once_with_embers() -> void:
	_dir.ensure_visit(_seed_rng)
	_profile.add_embers(20)
	var price: int = int(Unlocks.new(_db, _flags).pip_row(_dir.pip_item())["embers"])
	assert_bool(_dir.buy_pip_item()).is_true()
	assert_int(_profile.embers).is_equal(20 - price)
	assert_bool(_dir.buy_pip_item()).is_false()


func test_same_seed_gives_the_same_fortune() -> void:
	_dir.ensure_visit(_seed_rng)
	var a: int = D20.new(_dir.streams()).roll_fortune(0, 0).natural
	var again := TavernDirector.new(_db, _profile, _flags)
	again.ensure_visit(_seed_rng)
	assert_int(D20.new(again.streams()).roll_fortune(0, 0).natural).is_equal(a)
