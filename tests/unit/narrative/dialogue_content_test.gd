extends GdUnitTestSuite
## Content coverage of the shipped script (snapshot in the fixtures): every
## patron has a first-visit line, says something new after each of the first
## five runs, and reacts to deaths, bosses and Tales (dialogue-and-story.md
## criteria 1, 9; P5 brief).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")
const PATRONS: Array[String] = ["mara", "tobin", "brenna", "ysolde", "pip"]
const TALES: Array[String] = ["missing_brewer", "rat_court", "drowned_choir", "debt_called_in", "ember_wedding"]

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _runner: DialogueRunner
var _sel: LineSelector


func before_test() -> void:
	_db = Fx.db(Fx.dialogue_files())
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, _db)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	_sel = LineSelector.new(_db, _flags, _profile.dialogue_history, rng)
	_runner = DialogueRunner.new(_db, _flags, _sel, Fx.effects())


func _talk(speaker: String) -> Array[String]:
	var ids: Array[String] = []
	var shown: Dictionary = _runner.start(speaker)
	while not shown.is_empty():
		ids.append(str(shown["line_id"]))
		shown = _runner.advance()
	return ids


func _end_run(n: int, outcome: String, killer: String, act: int, tale: String, completed: bool) -> void:
	var run := RunData.new()
	run.run_id = n
	run.act = act
	run.tale_id = tale
	run.weapon_id = "shortsword"
	if completed:
		run.tale_progress = {"completed": 1}
	StoryRecorder.new(_db, _flags, _profile, Fx.effects()).record_run_start(tale)
	StoryRecorder.new(_db, _flags, _profile, Fx.effects()).record_run_end(run, outcome, killer)


func test_shipped_dialogue_has_no_data_errors() -> void:
	assert_int(_db.error_count()).is_equal(0)
	for p: String in PATRONS:
		assert_bool(_db.speaker(p).is_empty()).is_false()


func test_every_patron_opens_with_their_first_visit_line() -> void:
	for p: String in PATRONS:
		assert_str(_talk(p)[0]).is_equal(p + "_first_visit")


func test_every_patron_says_something_new_after_each_of_five_runs() -> void:
	for p: String in PATRONS:
		_talk(p)
	var killers: Array[String] = ["cellar_grunt", "rat_swarm", "mould_caster", "cellar_archer", "barrel_brute"]
	for n: int in 5:
		_end_run(n + 1, "death", killers[n], 1, "missing_brewer", false)
		for p: String in PATRONS:
			var opener: String = _talk(p)[0]
			var line: Dictionary = _sel.find(p, opener)
			assert_bool(_sel.is_idle(line)).override_failure_message(
				"%s had nothing new after run %d (said %s)" % [p, n + 1, opener]).is_false()
			assert_int(int(_profile.dialogue_history["count"][p + "/" + opener])).is_equal(1)


func test_tale_completion_makes_every_patron_tale_line_eligible() -> void:
	for t: String in TALES:
		before_test()
		_end_run(1, "death", "rat_swarm", 1, t, true)
		for p: String in PATRONS:
			var found: bool = false
			for l: Dictionary in _sel.eligible(p):
				found = found or str(l["id"]).contains("_tale_")
			assert_bool(found).override_failure_message("%s has no line for %s" % [p, t]).is_true()


func test_patrons_react_to_a_first_act_one_boss() -> void:
	var run := RunData.new()
	run.run_id = 1
	run.act = 2
	StoryRecorder.new(_db, _flags, _profile, Fx.effects()).record_run_end(run, "death", "drowned_thrall", {"bosses": ["cellar_warden"]})
	for p: String in PATRONS:
		var ids: Array = []
		for l: Dictionary in _sel.eligible(p):
			ids.append(l["id"])
		assert_array(ids).contains([p + "_act1_boss"])


func test_mara_wager_beat_sets_the_founders_stake_flag() -> void:
	_flags.set_value("runs_started", 12)
	_flags.set_value("hands_won", 1)
	_flags.set_value("deaths_total", 3)
	var played: Array[String] = []
	for v: int in 12:
		played.append_array(_talk("mara"))
		_flags.add("runs_started")
	assert_array(played).contains(["mara_wager", "mara_wager_b"])
	assert_bool(_flags.get_bool("mara_wager_told")).is_true()


func test_tobin_tale_fragments_fill_every_variable() -> void:
	_flags.set_value("background", "brawler")
	_end_run(1, "death", "cellar_grunt", 2, "rat_court", false)
	for l: Dictionary in _sel.pool("tobin_tales"):
		var text: String = DialogueRunner.fill_text(str(l["text"]), _db, _flags)
		assert_str(text).not_contains("{")
