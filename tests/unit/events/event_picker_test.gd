extends GdUnitTestSuite
## EventPicker: eligibility, weights, Tale pools and pins, fallback, seeded
## reproducibility (events.md "Event Selection", acceptance criteria 5, 7, 8).

const Fx := preload("res://tests/unit/economy/economy_fixtures.gd")


func _picker(db: GameDb, flags: Dictionary = {}, seed_value: int = 99) -> EventPicker:
	return EventPicker.new(db, Fx.streams(seed_value), func(f: String) -> Variant: return flags.get(f, db.flag_def(f).get("default")))


func _ids(cands: Array[Dictionary]) -> Array:
	var out: Array = []
	for c: Dictionary in cands:
		out.append(c["id"])
	return out


func test_candidates_exclude_other_acts_tale_events_and_fallback() -> void:
	var ids: Array = _ids(_picker(Fx.db()).candidates(1, ""))
	assert_array(ids).contains_exactly(["strongbox", "wager", "story_event"])


func test_tale_event_eligible_only_under_its_tale() -> void:
	var ids: Array = _ids(_picker(Fx.db()).candidates(1, "missing_brewer"))
	assert_array(ids).contains(["tale_ev"])


func test_requires_flag_removes_event() -> void:
	var ids: Array = _ids(_picker(Fx.db(), {"brother_found": true}).candidates(1, ""))
	assert_array(ids).not_contains(["story_event"])


func test_unseen_event_weight_doubles() -> void:
	var p := _picker(Fx.db(), {"event_seen.wager": 1, "brother_seen": true})
	var by_id: Dictionary = {}
	for c: Dictionary in p.candidates(1, ""):
		by_id[c["id"]] = c["weight"]
	assert_float(by_id["strongbox"]).is_equal(20.0)
	assert_float(by_id["wager"]).is_equal(10.0)


func test_weight_rule_multiplies_while_condition_holds() -> void:
	var p := _picker(Fx.db(), {"event_seen.story_event": 1})
	var by_id: Dictionary = {}
	for c: Dictionary in p.candidates(1, ""):
		by_id[c["id"]] = c["weight"]
	assert_float(by_id["story_event"]).is_equal(30.0)


func test_song_pool_restricts_act_two_to_tagged_events() -> void:
	var ids: Array = _ids(_picker(Fx.db()).candidates(2, "drowned_choir"))
	assert_array(ids).contains_exactly(["song_a"])


func test_empty_pool_returns_fallback() -> void:
	var p := _picker(Fx.db())
	assert_str(p.pick(3, "")).is_equal("quiet_corner")


func test_assign_never_repeats_within_a_run() -> void:
	var p := _picker(Fx.db())
	var got: PackedStringArray = p.assign(1, 3, "")
	assert_int(got.size()).is_equal(3)
	assert_bool(got[0] != got[1] and got[1] != got[2] and got[0] != got[2]).is_true()


func test_same_seed_gives_same_events() -> void:
	var a: PackedStringArray = _picker(Fx.db(), {}, 4242).assign(1, 3, "")
	var b: PackedStringArray = _picker(Fx.db(), {}, 4242).assign(1, 3, "")
	assert_array(Array(a)).is_equal(Array(b))


func test_pins_list_tale_placements() -> void:
	var pins: Array[Dictionary] = _picker(Fx.db()).pins("missing_brewer")
	assert_int(pins.size()).is_equal(1)
	assert_str(pins[0]["event_id"]).is_equal("tale_ev")
	assert_int(pins[0]["act"]).is_equal(1)
