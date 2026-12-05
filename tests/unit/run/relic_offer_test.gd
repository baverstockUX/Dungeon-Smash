extends GdUnitTestSuite
## RelicOffer: no Tale or boss relics in random pools, no repeats, Rare pity
## step (weapons-and-relics.md acceptance criteria 5 and 7).


func test_draws_never_give_tale_boss_or_owned_relics() -> void:
	var db := RunFixture.db()
	var streams := RngStreams.new()
	streams.begin_run(11)
	var offer := RelicOffer.new(db, streams)
	var r := RunData.new()
	for i: int in 30:
		var id: String = offer.draw(r, "elite", 3)
		if id == "":
			break
		var e: Dictionary = db.relic(id)
		assert_bool((e["tags"] as Array).has("tale_only")).is_false()
		assert_str(str(e["rarity"])).is_not_equal("boss")
		assert_bool(RelicSet.new(r, db).has(id)).is_false()
		r.relics.append({"id": id, "state": {}})
	assert_int(r.relics.size()).is_equal(21)
	assert_str(offer.draw(r, "treasure", 1)).is_equal("")
	assert_int(offer.exhausted_gold(2)).is_equal(38)


func test_rare_pity_adds_four_per_non_rare_roll() -> void:
	var db := RunFixture.db()
	var offer := RelicOffer.new(db, RngStreams.new())
	var r := RunData.new()
	r.pity[RelicOffer.PITY_KEY] = 40
	assert_array(offer.weights(r, "elite", 1)).is_equal([20, 33, 47])
	assert_array(offer.weights(r, "merchant_c", 1)).is_equal([0, 75, 25])


func test_pity_counter_moves_with_results() -> void:
	var db := RunFixture.db()
	var streams := RngStreams.new()
	streams.begin_run(3)
	var offer := RelicOffer.new(db, streams)
	var r := RunData.new()
	for i: int in 50:
		var prev: int = int(r.pity.get(RelicOffer.PITY_KEY, 0))
		var id: String = offer.draw(r, "treasure", 1)
		r.relics.clear()
		var now_bonus: int = int(r.pity.get(RelicOffer.PITY_KEY, 0))
		if str(db.relic(id)["rarity"]) == "rare":
			assert_int(now_bonus).is_equal(0)
		else:
			assert_int(now_bonus).is_equal(prev + 4)


func test_boss_offer_sizes() -> void:
	var db := RunFixture.db()
	var streams := RngStreams.new()
	streams.begin_run(8)
	var offer := RelicOffer.new(db, streams)
	var r := RunData.new()
	assert_int(offer.boss_offer(r, 1).size()).is_equal(3)
	r.relics.append({"id": "the_loaded_die", "state": {}})
	var two: Array[String] = offer.boss_offer(r, 2)
	assert_int(two.size()).is_equal(2)
	assert_bool(two.has("the_loaded_die")).is_false()
	assert_int(offer.boss_offer(r, 3).size()).is_equal(0)
