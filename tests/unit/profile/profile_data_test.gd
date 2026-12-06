extends GdUnitTestSuite
## ProfileData: Embers clamp, unlocks, settings defaults and round trip.


func test_round_trip_keeps_every_field() -> void:
	var p := ProfileData.new()
	p.add_embers(233)
	p.set_forge_level("belt_pouch", 1)
	p.unlock(&"tales", "missing_brewer")
	p.add_stat("deaths_total", 2)
	p.set_flag("hands_won", 1)
	p.set_setting("volume_music", 60)
	p.tavern = {"pip_offer_id": "flagon_ale"}
	p.last_concluded_run_id = 11
	var copy := ProfileData.new()
	copy.from_dict(SaveCodec.decode(SaveCodec.encode(p.to_dict())))
	assert_dict(copy.to_dict()).is_equal(p.to_dict())


func test_embers_clamp_and_lifetime() -> void:
	var p := ProfileData.new()
	p.ember_cap = 100
	p.add_embers(150)
	assert_int(p.embers).is_equal(100)
	assert_int(p.embers_lifetime).is_equal(150)
	assert_bool(p.spend_embers(101)).is_false()
	assert_bool(p.spend_embers(40)).is_true()
	assert_int(p.embers).is_equal(60)


func test_unlock_is_idempotent() -> void:
	var p := ProfileData.new()
	assert_bool(p.unlock(&"weapons", "warhammer")).is_true()
	assert_bool(p.unlock(&"weapons", "warhammer")).is_false()
	assert_bool(p.is_unlocked(&"weapons", "warhammer")).is_true()


func test_settings_fall_back_to_defaults() -> void:
	var p := ProfileData.new()
	p.setting_defaults = {"volume_music": 70, "hit_stop": "full"}
	p.set_setting("volume_music", 50)
	assert_int(p.get_setting("volume_music")).is_equal(50)
	assert_str(p.get_setting("hit_stop")).is_equal("full")
	assert_dict(p.effective_settings()).is_equal({"volume_music": 50, "hit_stop": "full"})


func test_from_dict_clamps_and_ignores_garbage() -> void:
	var p := ProfileData.new()
	p.from_dict({"meta": {"embers": -5, "forge": "bad"}, "flags": 3})
	assert_int(p.embers).is_equal(0)
	assert_dict(p.forge).is_empty()
	assert_dict(p.flags).is_empty()


func test_reduce_motion_defaults_off_and_survives_a_save_and_load() -> void:
	var p := ProfileData.new()
	p.setting_defaults = {"reduce_flashing": false, "reduce_motion": false}
	assert_bool(p.get_setting("reduce_motion")).is_false()
	p.set_setting("reduce_motion", true)
	var copy := ProfileData.new()
	copy.setting_defaults = p.setting_defaults
	copy.from_dict(SaveCodec.decode(SaveCodec.encode(p.to_dict())))
	assert_bool(copy.get_setting("reduce_motion")).is_true()
	assert_bool(copy.effective_settings()["reduce_motion"]).is_true()
	assert_bool(copy.get_setting("reduce_flashing")).is_false()


func test_reduce_motion_change_is_announced() -> void:
	var p := ProfileData.new()
	var seen: Array = []
	p.setting_changed.connect(func(key: String, value: Variant) -> void: seen.append([key, value]))
	p.set_setting("reduce_motion", true)
	assert_array(seen).is_equal([["reduce_motion", true]])
