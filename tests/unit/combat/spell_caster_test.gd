extends GdUnitTestSuite
## SpellCaster mana and spells (combat.md R7, F2, F3, acceptance 11).

var caster: SpellCaster


func before_test() -> void:
	var db: GameDb = CombatTestData.db()
	caster = SpellCaster.new(db, DamageCalc.new(db))
	caster.configure("firebolt", {"stat_wits": 2, "deep_reserves": 1}, {"spell_power_mult": 1.0})
	caster.mana = caster.max_mana


func test_mana_max_from_wits_and_perks() -> void:
	assert_int(caster.max_mana).is_equal(140)


func test_cannot_cast_with_too_little_mana_and_fizzles() -> void:
	caster.mana = 10
	assert_bool(caster.can_cast()).is_false()
	var fizzles: Array[String] = []
	caster.fizzled.connect(func(id: String) -> void: fizzles.append(id))
	assert_bool(caster.spend()).is_false()
	assert_int(caster.mana).is_equal(10)
	assert_int(fizzles.size()).is_equal(1)


func test_spend_costs_and_regen_5_per_second_never_over_max() -> void:
	assert_bool(caster.spend()).is_true()
	assert_int(caster.mana).is_equal(115)
	for i: int in 60:
		caster.regen(1.0 / 60.0)
	assert_int(caster.mana).is_between(119, 120)
	for i: int in 600:
		caster.regen(0.1)
	assert_int(caster.mana).is_equal(140)


func test_cast_time_kind_and_damage_hit() -> void:
	assert_float(caster.cast_time()).is_equal_approx(0.2, 0.0001)
	assert_str(String(caster.kind())).is_equal("spell_projectile")
	var r := RollResult.new()
	r.kind = &"attack"
	r.natural = 12
	var hit: HitInfo = caster.build_hit(r, -1, null)
	assert_int(hit.damage).is_equal(26)
	assert_float(hit.knockback.x).is_less(0.0)
	assert_str(String(hit.element)).is_equal("fire")
	assert_bool(hit.has_tag(&"projectile")).is_true()


func test_ward_absorb_scales_with_spell_power() -> void:
	caster.configure("ward", {"stat_wits": 3}, {"spell_power_mult": 1.5})
	assert_int(caster.ward_absorb()).is_equal(39)


func test_no_spell_cannot_cast() -> void:
	caster.configure("", {}, {})
	assert_bool(caster.has_spell()).is_false()
	assert_bool(caster.can_cast()).is_false()
