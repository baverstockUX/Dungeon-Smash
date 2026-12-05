extends GdUnitTestSuite
## Old Tobin's arrival caption (dialogue-and-story.md, Tobin's tales).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _db: GameDb
var _flags: FlagStore


func before_test() -> void:
	_db = Fx.db(Fx.dialogue_files())
	_flags = FlagStore.new(ProfileData.new(), _db)


func test_no_caption_before_the_first_run_ends() -> void:
	assert_str(TaleCaption.compose(_db, _flags)).is_empty()


func test_death_caption_uses_the_most_specific_fragments() -> void:
	_flags.set_value("background", "brawler")
	_flags.set_value("last_run.result", "death")
	_flags.set_value("last_run.killer", "cellar_grunt")
	_flags.set_value("last_run.act", 1)
	_flags.set_value("last_run.tale", "missing_brewer")
	_flags.set_value("last_run.weapon", "shortsword")
	var lines: Array = _db.speaker(TaleCaption.SPEAKER).get("lines", [])
	assert_str(str(TaleCaption.best_fragment(lines, "open_", _flags)["id"])).is_equal("open_brewer")
	assert_str(str(TaleCaption.best_fragment(lines, "close_", _flags)["id"])).is_equal("close_death_act1")
	var text: String = TaleCaption.compose(_db, _flags)
	assert_str(text).contains("brawler")
	assert_str(text).not_contains("{")


func test_victory_caption_closes_with_the_hand_won() -> void:
	_flags.set_value("last_run.result", "victory")
	var lines: Array = _db.speaker(TaleCaption.SPEAKER).get("lines", [])
	assert_str(str(TaleCaption.best_fragment(lines, "close_", _flags)["id"])).is_equal("close_victory")
	assert_str(str(TaleCaption.best_fragment(lines, "open_", _flags)["id"])).is_equal("open_default")
