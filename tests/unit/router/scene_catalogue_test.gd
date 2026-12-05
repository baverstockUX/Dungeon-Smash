extends GdUnitTestSuite
## SceneCatalogue: every scene id from architecture section 6.1 is routable.

const IDS: Array[StringName] = [&"boot", &"title", &"tavern", &"run_map", &"combat_room", &"boss_room",
	&"event", &"merchant", &"hearth", &"treasure", &"run_results", &"ending"]


func test_every_architecture_id_has_a_path() -> void:
	var cat := SceneCatalogue.new()
	for id: StringName in IDS:
		assert_str(cat.path(id)).starts_with("res://src/")
	assert_int(cat.ids().size()).is_equal(IDS.size())


func test_boss_room_reuses_the_combat_room() -> void:
	var cat := SceneCatalogue.new()
	assert_str(cat.path(&"boss_room")).is_equal(cat.path(&"combat_room"))


func test_built_scenes_exist() -> void:
	var cat := SceneCatalogue.new()
	assert_bool(cat.is_built(&"boot")).is_true()
	assert_bool(cat.is_built(&"title")).is_true()


func test_unknown_id_has_no_path() -> void:
	assert_str(SceneCatalogue.new().path(&"nowhere")).is_empty()
