extends GdUnitTestSuite
## HazardRules: damage, DMG_mult and save DCs (rooms-and-floors.md Hazards, F6;
## Acceptance Criterion 6 at unit level).

const SECTION: Dictionary = {
	"dmg_mult_per_act": 0.35, "dc_per_act": 2, "elite_d_bonus": 4,
	"spikes": {"damage": 12, "save_stat": "wits", "save_d": 8, "on_save": "half"},
	"mould": {"tick_damage": 4, "save_stat": "wits", "save_d": 8, "on_save": "negate"},
	"barrel_rack": {"damage": 18, "enemy_damage": 30, "save_stat": "finesse", "save_d": 8, "on_save": "half"},
}


func test_spikes_act1_deal_12_failed_6_saved_0_rolling() -> void:
	var r := HazardRules.new(SECTION, "spikes", 1, false)
	assert_int(r.player_damage(false)).is_equal(12)
	assert_int(r.player_damage(true)).is_equal(6)
	assert_int(r.rolling_damage()).is_equal(0)


func test_dc_scales_by_act_and_elite() -> void:
	assert_int(HazardRules.new(SECTION, "spikes", 1, false).save_dc()).is_equal(8)
	assert_int(HazardRules.new(SECTION, "spikes", 3, false).save_dc()).is_equal(12)
	assert_int(HazardRules.new(SECTION, "spikes", 3, true).save_dc()).is_equal(16)


func test_damage_scales_by_dmg_mult() -> void:
	var r := HazardRules.new(SECTION, "spikes", 3, false)
	assert_float(r.dmg_mult()).is_equal_approx(1.7, 0.0001)
	assert_int(r.player_damage(false)).is_equal(20)


func test_negate_save_removes_damage() -> void:
	var r := HazardRules.new(SECTION, "mould", 1, false)
	assert_int(r.player_damage(true, "tick_damage")).is_equal(0)
	assert_int(r.player_damage(false, "tick_damage")).is_equal(4)


func test_barrel_uses_enemy_damage_for_enemies() -> void:
	var r := HazardRules.new(SECTION, "barrel_rack", 1, false)
	assert_int(r.enemy_damage()).is_equal(30)
	assert_str(String(r.save_stat())).is_equal("finesse")


func test_save_chance_matches_f6_example() -> void:
	assert_float(D20.chance(0, HazardRules.new(SECTION, "spikes", 1, false).save_dc())).is_equal_approx(0.65, 0.0001)
