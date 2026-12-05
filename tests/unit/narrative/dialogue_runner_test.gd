extends GdUnitTestSuite
## DialogueRunner: chains, effects on seen, variables and data choices.

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _runner: DialogueRunner


func _setup(lines: Array) -> void:
	_db = Fx.db({"dialogue/mara.json": Fx.speaker_file("mara", lines)})
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, _db)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	_runner = DialogueRunner.new(_db, _flags, LineSelector.new(_db, _flags, _profile.dialogue_history, rng), Fx.effects())


func test_chain_follows_next_then_finishes() -> void:
	_setup([Fx.line("line_a", 4, [], true, {"next": "line_b"}), Fx.line("line_b", 4, [], true, {"_chain": true}), Fx.line("idle", 1, [], false)])
	var finished: Array = []
	_runner.finished.connect(func() -> void: finished.append(true))
	assert_str(_runner.start("mara")["line_id"]).is_equal("line_a")
	assert_str(_runner.advance()["line_id"]).is_equal("line_b")
	assert_bool(_runner.advance().is_empty()).is_true()
	assert_int(finished.size()).is_equal(1)


func test_effects_apply_once_when_line_is_seen() -> void:
	_setup([Fx.line("wager", 4, [], true, {"effects": [{"type": "set_story_flag", "flag": "mara_wager_told", "value": true}]}),
		Fx.line("idle", 1, [], false)])
	_runner.start("mara")
	assert_bool(_flags.get_bool("mara_wager_told")).is_false()
	_runner.complete_current()
	_runner.complete_current()
	assert_bool(_flags.get_bool("mara_wager_told")).is_true()


func test_add_story_flag_effect_counts() -> void:
	_setup([Fx.line("clue", 4, [], true, {"effects": [{"type": "add_story_flag", "flag": "brenna_clues", "amount": 1}]}),
		Fx.line("idle", 1, [], false)])
	_runner.start("mara")
	_runner.advance()
	assert_int(_flags.get_int("brenna_clues")).is_equal(1)


func test_variables_fill_from_flags() -> void:
	_setup([Fx.line("gossip", 3, [], false, {"text": "{killer_name} got you; fell to {killer_a} with {gold_lost} gold. Hands {hands_won}."}),
		Fx.line("idle", 1, [], false)])
	_flags.set_value("last_run.killer", "cellar_grunt")
	_flags.set_value("last_run.gold_lost", 42)
	_flags.set_value("hands_won", 1)
	assert_str(_runner.start("mara")["text"]).is_equal("Cellar Grunt got you; fell to a Cellar Grunt with 42 gold. Hands 1.")


func test_article_rules() -> void:
	assert_str(DialogueRunner.with_article("Eel Lurker")).is_equal("an Eel Lurker")
	assert_str(DialogueRunner.with_article("The Rat King")).is_equal("The Rat King")


func test_choices_filter_by_conditions_and_branch() -> void:
	_setup([
		Fx.line("ask", 4, [], true, {"choices": [
			{"text": "Yes", "next": "yes"},
			{"text": "Secret", "next": "no", "conditions": [Fx.cond("hands_won", ">=", 1)]}]}),
		Fx.line("yes", 4, [], true, {"_chain": true}),
		Fx.line("no", 4, [], true, {"_chain": true}),
		Fx.line("idle", 1, [], false)])
	var shown: Dictionary = _runner.start("mara")
	assert_int((shown["choices"] as Array).size()).is_equal(1)
	assert_str(_runner.choose(0)["line_id"]).is_equal("yes")
