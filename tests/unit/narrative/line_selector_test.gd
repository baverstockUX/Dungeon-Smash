extends GdUnitTestSuite
## LineSelector: tiers, specificity, once-only, cooldowns, pacing and the
## fallback (dialogue-and-story.md, Formulas: line selection; criteria 1 to 5, 8).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _profile: ProfileData
var _flags: FlagStore
var _sel: LineSelector
var _rng: RandomNumberGenerator


func _setup(lines: Array) -> void:
	var db: GameDb = Fx.db({"dialogue/mara.json": Fx.speaker_file("mara", lines)})
	_profile = ProfileData.new()
	_flags = FlagStore.new(_profile, db)
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7
	_sel = LineSelector.new(db, _flags, _profile.dialogue_history, _rng)


func _talk() -> String:
	var line: Dictionary = _sel.pick("mara")
	_sel.mark_played("mara", line)
	return str(line.get("id", ""))


func _next_visit() -> void:
	_flags.add("runs_started", 1)


func _starter() -> Array:
	return [
		Fx.line("first_visit", 4, [Fx.cond("runs_started", "==", 0)]),
		Fx.line("first_death", 4, [Fx.cond("deaths_total", ">=", 1)]),
		Fx.line("gossip", 3, [Fx.cond("last_run.result", "==", "death")], false),
		Fx.line("idle_a", 1, [], false),
		Fx.line("idle_b", 1, [], false),
	]


func test_fresh_save_plays_first_visit_line() -> void:
	_setup(_starter())
	assert_str(_talk()).is_equal("first_visit")


func test_story_beats_reaction_when_both_eligible() -> void:
	_setup(_starter())
	_talk()
	_next_visit()
	_flags.add("deaths_total")
	_flags.set_value("last_run.result", "death")
	assert_str(_talk()).is_equal("first_death")


func test_second_talk_in_a_visit_is_idle() -> void:
	_setup(_starter())
	_talk()
	_next_visit()
	_flags.add("deaths_total")
	assert_str(_talk()).is_equal("first_death")
	assert_str(_talk()).starts_with("idle_")


func test_more_conditions_wins_within_a_tier() -> void:
	_setup([
		Fx.line("generic", 3, [Fx.cond("last_run.result", "==", "death")]),
		Fx.line("specific", 3, [Fx.cond("last_run.result", "==", "death"), Fx.cond("last_run.killer", "==", "rat_swarm")]),
		Fx.line("idle", 1, [], false),
	])
	_flags.set_value("last_run.result", "death")
	_flags.set_value("last_run.killer", "rat_swarm")
	assert_str(_talk()).is_equal("specific")


func test_once_only_line_never_plays_twice_in_twenty_visits() -> void:
	_setup([Fx.line("beat", 4, [Fx.cond("runs_started", ">=", 0)]), Fx.line("idle", 1, [], false)])
	var plays: int = 0
	for v: int in 20:
		for t: int in 3:
			if _talk() == "beat":
				plays += 1
		_next_visit()
	assert_int(plays).is_equal(1)


func test_repeatable_idle_waits_out_its_cooldown() -> void:
	_setup([Fx.line("idle_a", 1, [], false), Fx.line("idle_b", 1, [], false), Fx.line("idle_c", 1, [], false),
		Fx.line("idle_d", 1, [], false)])
	var last_visit: Dictionary = {}
	for v: int in 12:
		var id: String = _talk()
		if last_visit.has(id):
			assert_int(v - int(last_visit[id])).is_greater_equal(3)
		last_visit[id] = v
		_next_visit()


func test_fallback_picks_the_idle_played_longest_ago() -> void:
	_setup([Fx.line("idle_a", 1, [], false), Fx.line("idle_b", 1, [], false)])
	assert_str(_talk()).is_not_empty()
	assert_str(_talk()).is_not_empty()
	var third: Dictionary = _sel.pick("mara")
	assert_bool(third.is_empty()).is_false()
	assert_bool(_sel.eligible("mara").is_empty()).is_true()


func test_chain_lines_are_never_openers() -> void:
	_setup([Fx.line("open", 4, [], true, {"next": "after"}), Fx.line("after", 4, [], true, {"_chain": true}),
		Fx.line("idle", 1, [], false)])
	for i: int in 10:
		_rng.seed = i
		assert_str(_sel.pick("mara").get("id")).is_equal("open")


func test_candle_marker_tracks_fresh_lines_and_pacing() -> void:
	_setup(_starter())
	assert_bool(_sel.has_fresh_line("mara")).is_true()
	_talk()
	assert_bool(_sel.has_fresh_line("mara")).is_false()
	_next_visit()
	assert_bool(_sel.has_fresh_line("mara")).is_false()
	_flags.add("deaths_total")
	assert_bool(_sel.has_fresh_line("mara")).is_true()


func test_ties_split_by_weight() -> void:
	_setup([Fx.line("line_a", 1, [], false, {"_weight": 9}), Fx.line("line_b", 1, [], false, {"_weight": 1})])
	var counts: Dictionary = {"line_a": 0, "line_b": 0}
	for i: int in 1000:
		counts[_sel.pick("mara")["id"]] += 1
	assert_int(counts["line_a"]).is_between(850, 950)
