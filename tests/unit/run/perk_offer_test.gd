extends GdUnitTestSuite
## PerkOffer: rarity weights (F3), no duplicates or maxed perks, Rare pity,
## eligibility gates (progression.md R6, R7; acceptance criteria 6 to 8).


func _setup(seed_value: int) -> Array:
	var db := RunFixture.db()
	var streams := RngStreams.new()
	streams.begin_run(seed_value)
	var r := RunData.new()
	r.level = 5
	r.spell_id = "firebolt"
	return [PerkOffer.new(db, streams), r]


func test_rarity_weights_follow_f3() -> void:
	var offer: PerkOffer = _setup(1)[0]
	assert_array(offer.rarity_weights(2)).is_equal([58, 30, 12])
	assert_array(offer.rarity_weights(5)).is_equal([52, 30, 18])
	assert_array(offer.rarity_weights(10)).is_equal([42, 30, 28])


func test_rare_slot_frequency_at_level_five() -> void:
	var setup: Array = _setup(2024)
	var offer: PerkOffer = setup[0]
	var r: RunData = setup[1]
	var rare: int = 0
	var slots: int = 0
	for i: int in 4000:
		var ids: Array[String] = offer.shortlist(r, 5)
		for id: String in ids:
			slots += 1
			if offer.rarity_of(id) == "rare":
				rare += 1
	assert_float(float(rare) / slots).is_between(0.17, 0.19)


func test_no_duplicates_and_no_maxed_perks() -> void:
	var setup: Array = _setup(99)
	var offer: PerkOffer = setup[0]
	var r: RunData = setup[1]
	r.perk_ids.assign(["keen_edge", "keen_edge", "keen_edge", "quick_study"])
	for i: int in 500:
		var ids: Array[String] = offer.shortlist(r, 5)
		assert_int(ids.size()).is_equal(3)
		var seen: Dictionary = {}
		for id: String in ids:
			assert_bool(seen.has(id)).is_false()
			seen[id] = true
			assert_str(id).is_not_equal("keen_edge")
			assert_str(id).is_not_equal("quick_study")


func test_pity_forces_a_rare_after_three_without() -> void:
	var setup: Array = _setup(5)
	var offer: PerkOffer = setup[0]
	var r: RunData = setup[1]
	for i: int in 200:
		r.pity[PerkOffer.PITY_KEY] = 3
		var ids: Array[String] = offer.shortlist(r, 2)
		var has_rare: bool = false
		for id: String in ids:
			has_rare = has_rare or offer.rarity_of(id) == "rare"
		assert_bool(has_rare).is_true()
	offer.record(r, ["keen_edge", "light_feet", "old_hand"] as Array[String])
	assert_int(int(r.pity[PerkOffer.PITY_KEY])).is_equal(4)
	offer.record(r, ["eagle_eye"] as Array[String])
	assert_int(int(r.pity[PerkOffer.PITY_KEY])).is_equal(0)


func test_gates_quick_study_spell_and_crit_floor() -> void:
	var setup: Array = _setup(3)
	var offer: PerkOffer = setup[0]
	var r: RunData = setup[1]
	r.spell_id = ""
	var ids: Array = offer.eligible(r, 6, 17).map(func(p: Dictionary) -> String: return str(p["id"]))
	assert_bool(ids.has("quick_study")).is_false()
	assert_bool(ids.has("arcane_echo")).is_false()
	assert_bool(ids.has("eagle_eye")).is_false()
	var ids5: Array = offer.eligible(r, 5, 20).map(func(p: Dictionary) -> String: return str(p["id"]))
	assert_bool(ids5.has("quick_study")).is_true()
	assert_bool(ids5.has("eagle_eye")).is_true()


func test_empty_pool_gives_seasoned() -> void:
	var setup: Array = _setup(3)
	var offer: PerkOffer = setup[0]
	var r: RunData = setup[1]
	var all: Array[String] = []
	for p: Dictionary in RunFixture.db().pool(&"perks"):
		for k: int in int(p["max_stacks"]):
			all.append(str(p["id"]))
	r.perk_ids.assign(all)
	assert_array(offer.shortlist(r, 10)).is_empty()
