extends GdUnitTestSuite
## Content gate (game-data.md rule 7, architecture section 12): the real
## res://data loads with zero errors, every balance section is present, and
## controls.json builds actions. The one test allowed to read res://data.

const SECTIONS: PackedStringArray = ["player", "combat", "d20", "luck", "progression", "economy",
	"meta", "ui", "input", "enemies", "debug", "settings", "rooms"]


func test_shipped_data_has_no_errors() -> void:
	var registry := EffectRegistry.new()
	Composition.register_effects(registry)
	var db := GameDb.new(SchemaTable.new(), registry)
	var n: int = db.load_from_dir("res://data")
	assert_array(Array(db.error_lines())).is_empty()
	assert_int(n).is_equal(0)


func test_every_balance_section_is_present() -> void:
	var db := GameDb.new()
	db.load_from_dir("res://data")
	for section: String in SECTIONS:
		assert_bool(db.balance_sections().has(section)).override_failure_message("missing balance/%s.json" % section).is_true()


func test_controls_define_every_gameplay_action() -> void:
	var db := GameDb.new()
	db.load_from_dir("res://data")
	var ids: Array = []
	for b: Dictionary in db.controls().get("actions", []):
		ids.append(b["id"])
	for action: String in ["move_left", "move_right", "move_down", "jump", "attack", "heavy", "dash",
			"cast", "use_item", "interact", "drop", "map", "pause"]:
		assert_bool(ids.has(action)).override_failure_message("controls.json lacks %s" % action).is_true()
