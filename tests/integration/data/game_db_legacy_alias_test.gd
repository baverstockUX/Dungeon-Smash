extends GdUnitTestSuite
## Transitional underscore aliases (GameDb.LEGACY_UNDERSCORE_KEYS): fields
## promoted into a schema load under their plain names and are mirrored under
## the old "_name" until every reader is migrated.


func _forge_db(entry_extra: Dictionary) -> GameDb:
	var entry: Dictionary = {"id": "belt_pouch", "name": "Belt Pouch", "max_level": 1,
		"cost_embers": [10], "effects_per_level": []}
	entry.merge(entry_extra, true)
	var db := GameDb.new(SchemaTable.new(), null)
	db.check_paths = false
	db.load_from_dicts({"forge.json": {"schema_version": 1, "forge": [entry]}})
	return db


func test_promoted_field_loads_without_warning_and_is_aliased() -> void:
	var db := _forge_db({"category": "forge", "desc": "Consumable slots 2 to 3."})
	assert_array(Array(db.error_lines())).is_empty()
	var e: Dictionary = db.forge_upgrade("belt_pouch")
	assert_str(str(e["category"])).is_equal("forge")
	assert_str(str(e["_category"])).is_equal("forge")
	assert_str(str(e["_desc"])).is_equal("Consumable slots 2 to 3.")


func test_alias_never_overwrites_an_existing_underscore_key() -> void:
	var db := _forge_db({"category": "forge", "_category": "legacy"})
	assert_str(str(db.forge_upgrade("belt_pouch")["_category"])).is_equal("legacy")


func test_promoted_field_is_type_checked() -> void:
	var db := _forge_db({"category": 3})
	assert_int(db.error_count()).is_equal(1)
