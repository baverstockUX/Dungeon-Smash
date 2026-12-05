extends GdUnitTestSuite
## The ending's running order and title (dialogue-and-story.md, Endings;
## acceptance criterion 10).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")
const THREADS: Array[String] = ["mara_truth", "brenna_brother_found", "ysolde_truth", "pip_ally"]

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _end: EndingScript


func before_test() -> void:
	_db = Fx.db(Fx.dialogue_files())
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, _db)
	_end = EndingScript.new(_db, _flags)


func _ids() -> Array[String]:
	var out: Array[String] = []
	for b: Dictionary in _end.beats():
		out.append(str(b["id"]))
	return out


func test_base_ending_plays_the_unresolved_vignettes() -> void:
	assert_array(_ids()).contains_exactly(["base_call", "base_bell", "base_dawn", "tobin_sings", "mara_glass", "brenna_alone", "ysolde_gone", "pip_sweeps"])
	assert_bool(_end.is_full_house()).is_false()
	assert_str(_end.title()).is_equal("Last Orders")


func test_each_thread_flag_swaps_its_own_vignette() -> void:
	_flags.set_value("brenna_brother_found", true)
	var ids: Array[String] = _ids()
	assert_array(ids).contains(["brenna_banked", "mara_glass"])
	assert_array(ids).not_contains(["brenna_alone"])
	assert_str(_end.title()).is_equal("Last Orders")


func test_all_four_threads_make_a_full_house() -> void:
	for f: String in THREADS:
		_flags.set_value(f, true)
	assert_array(_ids()).contains_exactly(["base_call", "base_bell", "base_dawn", "tobin_sings", "mara_closed", "brenna_banked", "ysolde_daylight", "pip_grown"])
	assert_bool(_end.is_full_house()).is_true()
	assert_str(_end.title()).is_equal("Full House")
	assert_str(_end.subtitle()).contains("Breakfast")


func test_mark_seen_sets_the_ending_flags() -> void:
	_end.mark_seen()
	assert_bool(_flags.get_bool("ending_seen")).is_true()
	assert_bool(_flags.get_bool("ending_full_house")).is_false()
	for f: String in THREADS:
		_flags.set_value(f, true)
	_end.mark_seen()
	assert_bool(_flags.get_bool("ending_full_house")).is_true()
