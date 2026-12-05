extends GdUnitTestSuite
## Data tests named by combat.md acceptance 1 and 7: the shipped move tables
## in res://data/weapons.json. These are content checks of the real file (like
## tests/integration/data/game_data_valid_test.gd), read through GameDb.

const PROTO_SCALE: float = 2.0

var db: GameDb


func before() -> void:
	var registry := EffectRegistry.new()
	CombatEffects.register(registry)
	db = GameDb.new(SchemaTable.new(), registry)
	db.load_from_dir("res://data")


func test_shortsword_matches_prototype_times_and_doubled_distances() -> void:
	# prototypes/feel-room-concept/player.gd ATTACKS, distances x2 (player-controller.md R15).
	var proto: Dictionary = {
		"light_1": [0.05, 0.08, 0.16, 10, Vector2(110, -60), Vector2(32, 22), Vector2(16, -14), 0.045, 60.0],
		"light_3": [0.08, 0.10, 0.26, 20, Vector2(240, -150), Vector2(36, 26), Vector2(18, -15), 0.08, 110.0],
		"heavy": [0.26, 0.12, 0.34, 35, Vector2(320, -190), Vector2(44, 30), Vector2(20, -16), 0.11, 150.0],
	}
	var attacks: Dictionary = db.weapon("shortsword").get("attacks", {})
	for id: String in proto:
		var m: AttackMove = AttackMove.from_dict(StringName(id), attacks[id])
		var p: Array = proto[id]
		assert_float(m.startup).is_equal(p[0])
		assert_float(m.active).is_equal(p[1])
		assert_float(m.recovery).is_equal(p[2])
		assert_int(m.damage).is_equal(p[3])
		assert_vector(m.knock).is_equal(p[4] * PROTO_SCALE)
		assert_vector(m.size).is_equal(p[5] * PROTO_SCALE)
		assert_vector(m.offset).is_equal(p[6] * PROTO_SCALE)
		assert_float(m.hit_stop).is_equal(p[7])
		assert_float(m.lunge).is_equal(p[8] * PROTO_SCALE)


func test_light_dps_matches_f4_table_within_1() -> void:
	var table: Dictionary = {"shortsword": 57.1, "warhammer": 51.1, "twin_daggers": 51.3, "spear": 52.5, "oak_staff": 37.3}
	for id: String in table:
		assert_float(DamageCalc.light_dps(db.weapon(id))).override_failure_message(id).is_equal_approx(table[id], 1.0)


func test_every_weapon_and_spell_loads_with_a_runner_and_caster() -> void:
	for id: String in ["shortsword", "warhammer", "twin_daggers", "spear", "oak_staff"]:
		var r := AttackRunner.new()
		r.load_weapon(db.weapon(id))
		assert_bool(r.combo.size() >= 2 and r.heavy != null).override_failure_message(id).is_true()
	var caster := SpellCaster.new(db, DamageCalc.new(db))
	for id: String in ["firebolt", "frost_nova", "ward", "blink"]:
		caster.configure(id, {}, {})
		assert_bool(caster.has_spell()).override_failure_message(id).is_true()
	assert_bool(PlayerParams.from_db(db).check().is_empty()).is_true()
