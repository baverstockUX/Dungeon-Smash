extends GdUnitTestSuite
## TaleCatalogue: unlocks, pinned slots and offer weights (tales.md criteria 1 to 5, 10).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _db: GameDb
var _flags: FlagStore
var _cat: TaleCatalogue
var _rng: RandomNumberGenerator


func before_test() -> void:
	_db = Fx.db()
	_flags = FlagStore.new(ProfileData.new(), _db)
	_cat = TaleCatalogue.new(_db)
	_rng = RandomNumberGenerator.new()
	_rng.seed = 12345


func _worked_example_flags() -> void:
	# Five Tales unlocked, none pinned; last run Brewer (completed); Rat Court completed once.
	_flags.set_value("runs_started", 6)
	_flags.set_value("act_reached_max", 2)
	_flags.set_value("tale_completed.missing_brewer", 1)
	_flags.set_value("tale_completed.rat_court", 1)
	_flags.set_value("tales_completed_total", 2)


func test_fresh_save_offers_only_the_missing_brewer() -> void:
	assert_array(_cat.offer(_flags, "", [], _rng)).contains_exactly(["missing_brewer"])


func test_second_run_offers_brewer_rat_court_and_debt() -> void:
	_flags.set_value("runs_started", 1)
	var offer: Array[String] = _cat.offer(_flags, "missing_brewer", [], _rng)
	assert_array(offer).contains_exactly_in_any_order(["missing_brewer", "rat_court", "debt_called_in"])


func test_worked_example_weights_match_the_gdd() -> void:
	_worked_example_flags()
	assert_float(_cat.weight(_db.tale("missing_brewer"), _flags, "missing_brewer")).is_equal_approx(2.5, 0.0001)
	assert_float(_cat.weight(_db.tale("rat_court"), _flags, "missing_brewer")).is_equal_approx(10.0, 0.0001)
	assert_float(_cat.weight(_db.tale("debt_called_in"), _flags, "missing_brewer")).is_equal_approx(20.0, 0.0001)
	assert_int(_cat.unlocked(_flags).size()).is_equal(5)


func test_first_pick_frequencies_over_ten_thousand_offers() -> void:
	_worked_example_flags()
	var firsts: Dictionary = {}
	var n: int = 10000
	for i: int in n:
		var id: String = _cat.offer(_flags, "missing_brewer", [], _rng)[0]
		firsts[id] = int(firsts.get(id, 0)) + 1
	assert_float(float(firsts.get("debt_called_in", 0)) / n).is_between(0.266, 0.286)
	assert_float(float(firsts.get("missing_brewer", 0)) / n).is_between(0.024, 0.044)


func test_offer_draws_without_replacement() -> void:
	_worked_example_flags()
	for i: int in 200:
		var offer: Array[String] = _cat.offer(_flags, "missing_brewer", [], _rng)
		assert_int(offer.size()).is_equal(3)
		var unique: Dictionary = {}
		for id: String in offer:
			unique[id] = true
		assert_int(unique.size()).is_equal(3)


func test_pinned_tale_holds_a_slot_until_drawn() -> void:
	_worked_example_flags()
	_flags.set_value("hands_won", 2)
	_flags.set_value("brenna_clues", 2)
	for i: int in 50:
		assert_array(_cat.offer(_flags, "", [], _rng)).contains(["coalhand_lantern"])
	var later: Array[String] = _cat.offer(_flags, "", ["coalhand_lantern"], _rng)
	assert_array(later).contains(["dealers_shadow"])


func test_only_one_pinned_tale_per_offer() -> void:
	_worked_example_flags()
	_flags.set_value("hands_won", 2)
	_flags.set_value("brenna_clues", 2)
	_flags.set_value("mara_wager_told", true)
	for i: int in 50:
		var pinned: int = 0
		for id: String in _cat.offer(_flags, "", [], _rng):
			if bool(_db.tale(id).get("_pinned", false)):
				pinned += 1
		assert_int(pinned).is_equal(1)


func test_one_act_build_never_unlocks_the_drowned_choir() -> void:
	var db: GameDb = Fx.db({}, {"tales.acts_available": 1})
	var flags := FlagStore.new(ProfileData.new(), db)
	flags.set_value("act_reached_max", 3)
	var ids: Array = []
	for t: Dictionary in TaleCatalogue.new(db).unlocked(flags):
		ids.append(t["id"])
	assert_array(ids).not_contains(["drowned_choir"])


func test_ember_wedding_unlocks_after_two_completions() -> void:
	_flags.set_value("runs_started", 3)
	assert_bool(_cat.is_unlocked(_db.tale("ember_wedding"), _flags)).is_false()
	_flags.set_value("tales_completed_total", 2)
	assert_bool(_cat.is_unlocked(_db.tale("ember_wedding"), _flags)).is_true()
