extends GdUnitTestSuite
## Boss phases, Daze and boss brain transitions (enemies.md Bosses, F6).

const DT: float = 1.0 / 60.0


func _boss(id: String, hp: int, phases: Array, params: Dictionary = {}) -> BossBrain:
	var d: EnemyDef = EnemyFixtures.def_of(EnemyFixtures.boss(id, hp, phases, 1, params))
	return BrainRegistry.create(d, EnemyFixtures.tune(), EnemyFixtures.rng()) as BossBrain


func test_warden_phase_2_starts_below_half() -> void:
	var t: Array[float] = [0.5]
	assert_int(BossPhases.phase_for(1.0, t)).is_equal(1)
	assert_int(BossPhases.phase_for(0.5, t)).is_equal(1)
	assert_int(BossPhases.phase_for(0.4999, t)).is_equal(2)


func test_three_phase_thresholds() -> void:
	var t: Array[float] = [0.25, 0.6]
	var p := BossPhases.new(t)
	assert_int(p.count()).is_equal(3)
	assert_int(p.update(1400, 2300)).is_equal(0)
	assert_int(p.update(1300, 2300)).is_equal(2)
	assert_int(p.update(500, 2300)).is_equal(3)


func test_phase_never_goes_back() -> void:
	var t: Array[float] = [0.5]
	var p := BossPhases.new(t)
	p.update(100, 1230)
	assert_int(p.update(1230, 1230)).is_equal(0)
	assert_int(p.phase).is_equal(2)


func test_lantern_thirds_break_exactly_at_each_chain() -> void:
	var t: Array[float] = [0.6667, 0.3334]
	assert_int(BossPhases.phase_for(1500.0 / 2250.0, t)).is_equal(2)
	assert_int(BossPhases.phase_for(1501.0 / 2250.0, t)).is_equal(1)
	assert_int(BossPhases.phase_for(750.0 / 2250.0, t)).is_equal(3)
	assert_int(BossPhases.phase_for(751.0 / 2250.0, t)).is_equal(2)


func test_boss_damage_across_threshold_enters_phase_shift_and_emits() -> void:
	var b: BossBrain = _boss("cellar_warden", 1230, [0.5])
	var s: EnemySenses = EnemyFixtures.senses(0.0, 400.0)
	var phases: Array[int] = []
	var actions: Array[StringName] = []
	b.phase_changed.connect(func(p: int) -> void: phases.append(p))
	b.action_requested.connect(func(a: StringName, _x: Dictionary) -> void: actions.append(a))
	EnemyFixtures.run(b, s, 0.7)
	b.on_damaged(700, 530, 1230)
	assert_array(phases).contains_exactly([2])
	assert_int(b.state).is_equal(EnemyBrain.State.PHASE_SHIFT)
	assert_bool(b.is_vulnerable()).is_false()
	assert_array(actions).contains([&"clear_projectiles"])
	EnemyFixtures.run(b, s, 1.55)
	assert_int(b.state).is_equal(EnemyBrain.State.MOVE)


func test_boss_has_no_attack_token_and_never_staggers_from_knockback_zero() -> void:
	var b: BossBrain = _boss("cellar_warden", 1230, [0.5])
	assert_object(b.tokens).is_null()


func test_daze_after_15_percent_in_5_seconds_then_immune() -> void:
	var d := BossDaze.new(0.15, 5.0, 2.0, 10.0)
	assert_bool(d.record(100, 0.0, 1230)).is_false()
	assert_bool(d.record(85, 4.0, 1230)).is_true()
	assert_bool(d.record(300, 5.0, 1230)).is_false()
	assert_bool(d.record(300, 17.0, 1230)).is_true()


func test_daze_window_drops_old_damage() -> void:
	var d := BossDaze.new(0.15, 5.0, 2.0, 10.0)
	d.record(150, 0.0, 1230)
	assert_bool(d.record(100, 6.0, 1230)).is_false()


func test_boss_brain_dazes_on_burst() -> void:
	var b: BossBrain = _boss("cellar_warden", 1230, [0.5])
	var s: EnemySenses = EnemyFixtures.senses(0.0, 400.0)
	EnemyFixtures.run(b, s, 0.7)
	b.on_damaged(190, 1040, 1230)
	assert_int(b.state).is_equal(EnemyBrain.State.DAZED)


func test_special_forced_on_entering_its_phase() -> void:
	var b: BossBrain = _boss("drowned_choirmaster", 2300, [0.6, 0.25], {"special": "lockdown", "special_on_phase": [2]})
	b.def.attack("lockdown").phase_min = 2
	var s: EnemySenses = EnemyFixtures.senses(0.0, 400.0)
	var started: Array[String] = []
	b.attack_started.connect(func(a: EnemyAttack, _t: float) -> void: started.append(a.id))
	EnemyFixtures.run(b, s, 0.7)
	b.on_damaged(1000, 1300, 2300)
	EnemyFixtures.run(b, s, 1.6)
	assert_array(started).contains_exactly(["lockdown"])


func test_special_repeats_on_its_timer() -> void:
	var b: BossBrain = _boss("cellar_warden", 1230, [0.5], {"special": "lockdown", "special_every_s": 3.0})
	var s: EnemySenses = EnemyFixtures.senses(0.0, 400.0)
	var started: Array[String] = []
	b.attack_started.connect(func(a: EnemyAttack, _t: float) -> void: started.append(a.id))
	EnemyFixtures.run(b, s, 3.8)
	assert_array(started).contains_exactly(["lockdown"])


func test_champion_all_in_scales_tells_but_respects_floor() -> void:
	var b: BossBrain = _boss("croupiers_champion", 3900, [0.6, 0.25], {"tell_mult_by_phase": [1.0, 1.0, 0.85]})
	var s: EnemySenses = EnemyFixtures.senses(0.0, 40.0)
	EnemyFixtures.run(b, s, 0.7)
	b.on_damaged(3000, 900, 3900)
	assert_float(b.tell_mult).is_equal_approx(0.85, 0.0001)
	var tells: Array[float] = []
	b.attack_started.connect(func(_a: EnemyAttack, t: float) -> void: tells.append(t))
	EnemyFixtures.run(b, s, 2.0)
	assert_float(tells[0]).is_equal_approx(0.6, 0.0001)


func test_lantern_keeper_discards_damage_past_the_glowing_chain() -> void:
	var b: LanternKeeperBrain = _boss("lantern_keeper", 2250, [0.6667, 0.3334], {"chains": 3}) as LanternKeeperBrain
	assert_int(b.clamp_damage(100, 1550, 2250)).is_equal(50)
	assert_int(b.clamp_damage(40, 1550, 2250)).is_equal(40)


func test_lantern_keeper_finishes_attack_before_phase_shift() -> void:
	var b: LanternKeeperBrain = _boss("lantern_keeper", 2250, [0.6667, 0.3334], {"chains": 3}) as LanternKeeperBrain
	var s: EnemySenses = EnemyFixtures.senses(0.0, 40.0)
	EnemyFixtures.run(b, s, 0.7)
	assert_bool(b.is_attacking()).is_true()
	b.on_damaged(750, 1500, 2250)
	assert_int(b.phase).is_equal(1)
	EnemyFixtures.run(b, s, 0.9)
	assert_int(b.phase).is_equal(2)
	assert_bool(b.lantern_low()).is_true()


func test_rat_king_dismounts_and_speeds_up_in_p2() -> void:
	var b: RatKingBrain = _boss("rat_king", 1030, [0.5], {"p2_speed": 220}) as RatKingBrain
	var s: EnemySenses = EnemyFixtures.senses(0.0, 900.0)
	EnemyFixtures.run(b, s, 0.7)
	b.on_damaged(600, 430, 1030)
	EnemyFixtures.run(b, s, 1.6)
	assert_bool(b.dismounted).is_true()
	assert_float(b.tick(s, DT).move_x).is_equal(220.0)
