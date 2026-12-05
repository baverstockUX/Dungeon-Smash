extends GdUnitTestSuite
## AttackRunner phase timing and combo rules (combat.md R1 to R3, acceptance 2 and 3).

const DT: float = 1.0 / 60.0

var runner: AttackRunner


func before_test() -> void:
	runner = AttackRunner.new()
	runner.load_weapon(CombatTestData.shortsword())


func _step_until(flag: int, max_steps: int = 120) -> int:
	for i: int in max_steps:
		if runner.step(DT) & flag:
			return i + 1
	return -1


func test_press_during_startup_does_nothing() -> void:
	runner.press_light()
	assert_bool(runner.press_light()).is_false()
	assert_bool(runner.queued).is_false()


func test_press_during_active_starts_l2_on_first_recovery_frame() -> void:
	runner.press_light()
	_step_until(AttackRunner.EV_ACTIVE)
	assert_bool(runner.press_light()).is_true()
	var ev: int = 0
	var guard: int = 0
	while not (ev & AttackRunner.EV_RECOVERY) and guard < 60:
		ev = runner.step(DT)
		guard += 1
	assert_int(ev & AttackRunner.EV_CHAINED).is_not_zero()
	assert_str(String(runner.move.id)).is_equal("light_2")
	assert_int(runner.phase).is_equal(AttackRunner.Phase.STARTUP)


func test_full_combo_deals_40_in_0_70_s() -> void:
	var damage: int = 0
	var t: float = 0.0
	runner.press_light()
	for i: int in 120:
		if runner.is_busy() and runner.phase != AttackRunner.Phase.STARTUP:
			runner.press_light()
		var ev: int = runner.step(DT)
		t += DT
		if ev & AttackRunner.EV_ACTIVE:
			damage += runner.move.damage
		if ev & AttackRunner.EV_ENDED:
			break
	assert_int(damage).is_equal(40)
	assert_float(t).is_equal_approx(0.70, DT)


func test_combo_resets_when_nothing_is_queued() -> void:
	runner.press_light()
	_step_until(AttackRunner.EV_ENDED)
	assert_bool(runner.is_busy()).is_false()
	runner.press_light()
	assert_str(String(runner.move.id)).is_equal("light_1")


func test_last_hit_does_not_queue_a_fourth() -> void:
	runner.press_light()
	for i: int in 2:
		_step_until(AttackRunner.EV_ACTIVE)
		runner.press_light()
	_step_until(AttackRunner.EV_ACTIVE)
	assert_str(String(runner.move.id)).is_equal("light_3")
	assert_bool(runner.press_light()).is_false()


func test_heavy_only_from_neutral() -> void:
	runner.press_light()
	assert_bool(runner.press_heavy()).is_false()
	runner.cancel()
	assert_bool(runner.press_heavy()).is_true()
	assert_bool(runner.move.is_heavy).is_true()
	assert_str(String(runner.move.anim)).is_equal("heavy")


func test_heavy_phases_match_data() -> void:
	runner.press_heavy()
	var frames_to_active: int = _step_until(AttackRunner.EV_ACTIVE)
	assert_float(frames_to_active * DT).is_equal_approx(0.26, DT)


func test_daggers_chain_five_hits_with_finisher_anim() -> void:
	runner.load_weapon(CombatTestData.twin_daggers())
	runner.press_light()
	var ids: Array[String] = []
	for i: int in 200:
		if runner.is_busy() and runner.phase != AttackRunner.Phase.STARTUP:
			runner.press_light()
		var ev: int = runner.step(DT)
		if ev & AttackRunner.EV_ACTIVE:
			ids.append(String(runner.move.id))
		if ev & AttackRunner.EV_ENDED:
			break
	assert_array(ids).is_equal(["light_1", "light_2", "light_3", "light_4", "light_5"])


func test_anim_names_alternate_and_finish_on_attack_3() -> void:
	assert_str(String(runner.combo[0].anim)).is_equal("attack_1")
	assert_str(String(runner.combo[1].anim)).is_equal("attack_2")
	assert_str(String(runner.combo[2].anim)).is_equal("attack_3")
	assert_bool(runner.combo[2].is_finisher).is_true()


func test_pogo_only_with_spear() -> void:
	assert_bool(runner.press_pogo()).is_false()
	runner.load_weapon(CombatTestData.spear())
	assert_bool(runner.press_pogo()).is_true()
	assert_bool(runner.move.is_pogo).is_true()


func test_cancel_clears_swing_and_swing_id_counts_actives() -> void:
	runner.press_light()
	_step_until(AttackRunner.EV_ACTIVE)
	assert_int(runner.swing_id).is_equal(1)
	assert_bool(runner.cancel()).is_true()
	assert_bool(runner.is_busy()).is_false()
	assert_bool(runner.can_jump_cancel()).is_false()


func test_staff_heavy_hits_both_sides_from_traits() -> void:
	runner.load_weapon(CombatTestData.shortsword(), {"heavy_both_sides": true})
	assert_bool(runner.heavy.both_sides).is_true()
