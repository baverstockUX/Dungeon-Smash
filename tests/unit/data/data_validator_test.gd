extends GdUnitTestSuite
## DataValidator: the five passes and the exact error lines from game-data.md.


func _lines(v: DataValidator) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for e: DataError in v.errors:
		out.append(e.format())
	return out


func test_valid_relics_load_with_no_errors() -> void:
	var v: DataValidator = DataFactory.validator()
	var result: Dictionary = v.validate({"relics.json": DataFactory.envelope("relics", [DataFactory.make_relic()])})
	assert_int(v.error_count()).is_equal(0)
	assert_bool(result["entries"][&"relics"].has("lucky_coin")).is_true()


func test_bad_enum_gives_the_gdd_error_line() -> void:
	# Acceptance criterion 2: "legendary" planted in the fifth relic.
	var relics: Array = []
	for i: int in 4:
		relics.append(DataFactory.make_relic({"id": "relic_%d" % i}))
	relics.append(DataFactory.make_relic({"id": "lucky_coin", "rarity": "legendary"}))
	var v: DataValidator = DataFactory.validator()
	var result: Dictionary = v.validate({"relics.json": DataFactory.envelope("relics", relics)})
	assert_array(_lines(v)).contains_exactly([
		"DATA ERROR [relics.json] relics[4] id=lucky_coin: rarity must be one of common, uncommon, rare, boss (got \"legendary\")"])
	assert_bool(result["entries"][&"relics"].has("lucky_coin")).is_false()
	assert_int(result["entries"][&"relics"].size()).is_equal(4)


func test_parse_error_reports_file_and_line() -> void:
	var v: DataValidator = DataFactory.validator()
	var root: Variant = v.parse_json("events.json", "{\n\"schema_version\": 1,\n\"events\" []\n}")
	assert_object(root).is_null()
	assert_int(v.errors.size()).is_equal(1)
	assert_str(v.errors[0].format()).starts_with("DATA ERROR [events.json] line 3: parse failed: ")


func test_missing_enemy_reference_names_path_and_id() -> void:
	# Acceptance criterion 4.
	var room: Dictionary = DataFactory.make_room()
	room["waves"][0]["spawns"][0]["enemy_id"] = "cellar_grunnt"
	var v: DataValidator = DataFactory.validator()
	v.validate({
		"enemies.json": DataFactory.envelope("enemies", [DataFactory.make_enemy()]),
		"rooms.json": DataFactory.envelope("rooms", [room]),
	})
	assert_array(_lines(v)).contains_exactly([
		"DATA ERROR [rooms.json] rooms[0] id=cellar_03 waves[0].spawns[0]: enemy_id \"cellar_grunnt\" not found in enemies.json"])


func test_duplicate_ids_are_all_reported_and_none_loaded() -> void:
	# Acceptance criterion 6.
	var v: DataValidator = DataFactory.validator()
	var result: Dictionary = v.validate({"relics.json": DataFactory.envelope("relics",
		[DataFactory.make_relic(), DataFactory.make_relic()])})
	assert_int(v.error_count()).is_equal(2)
	assert_int(result["entries"][&"relics"].size()).is_equal(0)


func test_fractional_integer_field_is_an_error() -> void:
	var v: DataValidator = DataFactory.validator()
	v.validate({"enemies.json": DataFactory.envelope("enemies", [DataFactory.make_enemy({"hp": 12.5})])})
	assert_array(_lines(v)).contains_exactly([
		"DATA ERROR [enemies.json] enemies[0] id=cellar_grunt: hp must be a whole number (got 12.5)"])


func test_whole_float_becomes_int() -> void:
	var v: DataValidator = DataFactory.validator()
	var result: Dictionary = v.validate({"enemies.json": DataFactory.envelope("enemies", [DataFactory.make_enemy({"hp": 30.0})])})
	var hp: Variant = result["entries"][&"enemies"]["cellar_grunt"]["hp"]
	assert_int(typeof(hp)).is_equal(TYPE_INT)
	assert_int(hp).is_equal(30)


func test_missing_required_field_is_an_error() -> void:
	var relic: Dictionary = DataFactory.make_relic()
	relic.erase("pool_weight")
	var v: DataValidator = DataFactory.validator()
	v.validate({"relics.json": DataFactory.envelope("relics", [relic])})
	assert_array(_lines(v)).contains_exactly(["DATA ERROR [relics.json] relics[0] id=lucky_coin: pool_weight is required"])


func test_unknown_field_is_a_warning_only() -> void:
	var v: DataValidator = DataFactory.validator()
	var result: Dictionary = v.validate({"relics.json": DataFactory.envelope("relics", [DataFactory.make_relic({"wieght": 3})])})
	assert_int(v.error_count()).is_equal(0)
	assert_array(_lines(v)).contains_exactly(["DATA WARNING [relics.json] relics[0] id=lucky_coin: unknown field \"wieght\""])
	assert_bool(result["entries"][&"relics"].has("lucky_coin")).is_true()


func test_unsupported_schema_version_rejects_the_file() -> void:
	var v: DataValidator = DataFactory.validator()
	v.validate({"relics.json": {"schema_version": 2, "relics": []}})
	assert_array(_lines(v)).contains_exactly(["DATA ERROR [relics.json]: schema_version 2 is not supported (expected 1)"])


func test_missing_list_key_is_an_envelope_error() -> void:
	var v: DataValidator = DataFactory.validator()
	v.validate({"relics.json": {"schema_version": 1}})
	assert_array(_lines(v)).contains_exactly(["DATA ERROR [relics.json]: missing \"relics\" list"])


func test_bad_id_pattern_is_an_error() -> void:
	var v: DataValidator = DataFactory.validator()
	v.validate({"relics.json": DataFactory.envelope("relics", [DataFactory.make_relic({"id": "Lucky Coin"})])})
	assert_int(v.error_count()).is_equal(1)
	assert_str(v.errors[0].message).contains("is not a valid id")


func test_condition_on_unregistered_flag_is_an_error() -> void:
	var perk: Dictionary = DataFactory.make_perk({"requires": [{"flag": "hands_lost", "op": ">=", "value": 1}]})
	var v: DataValidator = DataFactory.validator()
	v.validate({
		"flags.json": DataFactory.envelope("flags", [DataFactory.make_flag()]),
		"perks.json": DataFactory.envelope("perks", [perk]),
	})
	assert_array(_lines(v)).contains_exactly([
		"DATA ERROR [perks.json] perks[0] id=thick_skin: requires[0].flag \"hands_lost\" is not registered in flags.json"])


func test_flag_family_key_must_be_a_real_id() -> void:
	var family: Dictionary = DataFactory.make_flag({"id": "deaths_by_enemy.*", "key_type": "enemy"})
	var ok_perk: Dictionary = DataFactory.make_perk({"id": "grudge",
		"requires": [{"flag": "deaths_by_enemy.cellar_grunt", "op": ">", "value": 0}]})
	var bad_perk: Dictionary = DataFactory.make_perk({"id": "phantom",
		"requires": [{"flag": "deaths_by_enemy.ghost", "op": ">", "value": 0}]})
	var v: DataValidator = DataFactory.validator()
	var result: Dictionary = v.validate({
		"enemies.json": DataFactory.envelope("enemies", [DataFactory.make_enemy()]),
		"flags.json": DataFactory.envelope("flags", [family]),
		"perks.json": DataFactory.envelope("perks", [ok_perk, bad_perk]),
	})
	assert_int(v.error_count()).is_equal(1)
	assert_bool(result["entries"][&"perks"].has("grudge")).is_true()
	assert_bool(result["entries"][&"perks"].has("phantom")).is_false()


func test_bad_condition_operator_is_an_error() -> void:
	var perk: Dictionary = DataFactory.make_perk({"requires": [{"flag": "hands_won", "op": "=>", "value": 1}]})
	var v: DataValidator = DataFactory.validator()
	v.validate({
		"flags.json": DataFactory.envelope("flags", [DataFactory.make_flag()]),
		"perks.json": DataFactory.envelope("perks", [perk]),
	})
	assert_int(v.error_count()).is_equal(1)
	assert_str(v.errors[0].message).starts_with("requires[0].op must be one of")


func test_unknown_effect_type_is_an_error_when_a_registry_is_given() -> void:
	var registry := EffectRegistry.new()
	registry.register(&"heal", func(_e: Dictionary, _c: EffectContext) -> void: pass, {"pct": {"type": "int", "min": 1, "max": 100}})
	var relic: Dictionary = DataFactory.make_relic({"effects": [{"type": "heal", "pct": 30}, {"type": "teleport"}]})
	var v: DataValidator = DataFactory.validator(registry)
	v.validate({"relics.json": DataFactory.envelope("relics", [relic])})
	assert_array(_lines(v)).contains_exactly([
		"DATA ERROR [relics.json] relics[0] id=lucky_coin: effects[1]: unknown effect type \"teleport\""])


func test_effect_parameters_are_checked_against_the_registry() -> void:
	var registry := EffectRegistry.new()
	registry.register(&"heal", func(_e: Dictionary, _c: EffectContext) -> void: pass, {"pct": {"type": "int", "min": 1, "max": 100}})
	var relic: Dictionary = DataFactory.make_relic({"effects": [{"type": "heal", "pct": 300}]})
	var v: DataValidator = DataFactory.validator(registry)
	v.validate({"relics.json": DataFactory.envelope("relics", [relic])})
	assert_array(_lines(v)).contains_exactly([
		"DATA ERROR [relics.json] relics[0] id=lucky_coin effects[0]: pct must be at most 100 (got 300)"])


func test_schema_check_rule_runs() -> void:
	var v: DataValidator = DataFactory.validator()
	v.validate({"weapons.json": DataFactory.envelope("weapons", [
		DataFactory.make_weapon(), DataFactory.make_weapon({"id": "rapier"})])})
	assert_array(_lines(v)).contains_exactly([
		"DATA ERROR [weapons.json]: exactly one weapon must have starting true (found 2)"])


func test_balance_section_loads_raw() -> void:
	var v: DataValidator = DataFactory.validator()
	var result: Dictionary = v.validate({"balance/player.json": DataFactory.balance_file("player", {"run_speed": 140})})
	assert_int(v.error_count()).is_equal(0)
	assert_float(float(result["balance"]["player"]["run_speed"])).is_equal(140.0)


func test_balance_file_without_its_section_is_an_error() -> void:
	var v: DataValidator = DataFactory.validator()
	v.validate({"balance/player.json": {"schema_version": 1, "combat": {}}})
	assert_int(v.error_count()).is_equal(1)


func test_unknown_file_is_a_warning() -> void:
	var v: DataValidator = DataFactory.validator()
	v.validate({"mystery.json": {"schema_version": 1}})
	assert_int(v.error_count()).is_equal(0)
	assert_array(_lines(v)).contains_exactly(["DATA WARNING [mystery.json]: unknown data file; ignored"])


func test_id_suffix_convention_checks_references() -> void:
	var room: Dictionary = DataFactory.make_room({"tale_id": "missing_tale"})
	var v: DataValidator = DataFactory.validator()
	v.validate({
		"enemies.json": DataFactory.envelope("enemies", [DataFactory.make_enemy()]),
		"tales.json": DataFactory.envelope("tales", []),
		"rooms.json": DataFactory.envelope("rooms", [room]),
	})
	assert_array(_lines(v)).contains_exactly([
		"DATA ERROR [rooms.json] rooms[0] id=cellar_03: tale_id \"missing_tale\" not found in tales.json"])


func test_custom_schema_table_supports_new_types() -> void:
	var table := SchemaTable.new(false)
	table.set_schema({"type": "widgets", "kind": "list", "file": "widgets.json", "list_key": "widgets",
		"fields": {"id": {"type": "id"}, "size": {"type": "int", "min": 1}}})
	var v := DataValidator.new(table)
	var result: Dictionary = v.validate({"widgets.json": {"schema_version": 1, "widgets": [{"id": "cog", "size": 2}]}})
	assert_int(v.error_count()).is_equal(0)
	assert_int(result["entries"][&"widgets"]["cog"]["size"]).is_equal(2)
