extends GdUnitTestSuite
## EnemyBrain state machine (enemies.md States and Transitions; AC 4, 5).

const DT: float = 1.0 / 60.0


func _grunt(tokens: AttackTokens = null, holder: int = 1) -> EnemyBrain:
	var d: EnemyDef = EnemyFixtures.def_of(EnemyFixtures.grunt())
	return BrainRegistry.create(d, EnemyFixtures.tune(), EnemyFixtures.rng(), tokens, holder)


func test_spawning_lasts_spawn_time_then_moves() -> void:
	var b: EnemyBrain = _grunt()
	var s: EnemySenses = EnemyFixtures.senses(0.0, 400.0)
	EnemyFixtures.run(b, s, 0.5)
	assert_int(b.state).is_equal(EnemyBrain.State.SPAWNING)
	assert_bool(b.is_vulnerable()).is_false()
	EnemyFixtures.run(b, s, 0.15)
	assert_int(b.state).is_equal(EnemyBrain.State.MOVE)


func test_grunt_walks_towards_the_target_out_of_range() -> void:
	var b: EnemyBrain = _grunt()
	var s: EnemySenses = EnemyFixtures.senses(0.0, 400.0)
	EnemyFixtures.run(b, s, 0.7)
	var i: EnemyIntent = b.tick(s, DT)
	assert_float(i.move_x).is_equal(124.0)
	assert_int(i.facing).is_equal(1)


func test_grunt_cycle_windup_attack_recover_move() -> void:
	var b: EnemyBrain = _grunt()
	var s: EnemySenses = EnemyFixtures.senses(0.0, 40.0)
	var seen: Array[int] = []
	b.state_changed.connect(func(_from: int, to: int) -> void: seen.append(to))
	EnemyFixtures.run(b, s, 0.6 + 0.45 + 0.14 + 0.7 + 0.1)
	assert_array(seen).contains_exactly([EnemyBrain.State.MOVE, EnemyBrain.State.WINDUP,
		EnemyBrain.State.ATTACK, EnemyBrain.State.RECOVER, EnemyBrain.State.MOVE])


func test_windup_uses_authored_tell() -> void:
	var b: EnemyBrain = _grunt()
	var tells: Array[float] = []
	b.attack_started.connect(func(_a: EnemyAttack, t: float) -> void: tells.append(t))
	EnemyFixtures.run(b, EnemyFixtures.senses(0.0, 40.0), 0.7)
	assert_float(tells[0]).is_equal_approx(0.45, 0.0001)


func test_non_fumble_hit_in_windup_staggers_and_cancels_the_attack() -> void:
	var b: EnemyBrain = _grunt()
	var s: EnemySenses = EnemyFixtures.senses(0.0, 40.0)
	var released: Array[String] = []
	var cancelled: Array[String] = []
	b.attack_released.connect(func(a: EnemyAttack) -> void: released.append(a.id))
	b.attack_cancelled.connect(func(a: EnemyAttack) -> void: cancelled.append(a.id))
	EnemyFixtures.run(b, s, 0.7)
	assert_int(b.state).is_equal(EnemyBrain.State.WINDUP)
	b.notify_hit(true, 0.3)
	assert_int(b.state).is_equal(EnemyBrain.State.STAGGER)
	EnemyFixtures.run(b, s, 0.25)
	assert_array(released).is_empty()
	assert_array(cancelled).contains_exactly(["club_lunge"])


func test_fumble_hit_in_windup_does_not_interrupt() -> void:
	var b: EnemyBrain = _grunt()
	var s: EnemySenses = EnemyFixtures.senses(0.0, 40.0)
	var released: Array[String] = []
	b.attack_released.connect(func(a: EnemyAttack) -> void: released.append(a.id))
	EnemyFixtures.run(b, s, 0.7)
	b.notify_hit(false, 0.0)
	assert_int(b.state).is_equal(EnemyBrain.State.WINDUP)
	EnemyFixtures.run(b, s, 0.45)
	assert_array(released).contains_exactly(["club_lunge"])


func test_stagger_sets_a_minimum_cooldown_of_035() -> void:
	var b: EnemyBrain = _grunt()
	var s: EnemySenses = EnemyFixtures.senses(0.0, 40.0)
	EnemyFixtures.run(b, s, 0.7)
	b.notify_hit(true, 0.22)
	assert_float(b.cooldown_left("club_lunge")).is_greater_equal(0.35)


func test_stagger_waits_for_the_floor() -> void:
	var b: EnemyBrain = _grunt()
	var s: EnemySenses = EnemyFixtures.senses(0.0, 400.0)
	EnemyFixtures.run(b, s, 0.7)
	b.notify_hit(true, 0.2)
	s.on_floor = false
	EnemyFixtures.run(b, s, 0.5)
	assert_int(b.state).is_equal(EnemyBrain.State.STAGGER)
	s.on_floor = true
	EnemyFixtures.run(b, s, 0.05)
	assert_int(b.state).is_equal(EnemyBrain.State.MOVE)


func test_six_grunts_never_exceed_three_attacking_in_act_1() -> void:
	var tokens := AttackTokens.new(EnemyScaling.tokens(1, 3))
	var brains: Array[EnemyBrain] = []
	var senses: Array[EnemySenses] = []
	for k: int in 6:
		brains.append(_grunt(tokens, k + 1))
		senses.append(EnemyFixtures.senses(float(k) * 4.0, 20.0))
	var peak: int = 0
	for step: int in 60 * 10:
		var attacking: int = 0
		for k: int in 6:
			brains[k].tick(senses[k], DT)
			if brains[k].is_attacking():
				attacking += 1
		peak = maxi(peak, attacking)
		assert_int(attacking).is_less_equal(3)
		assert_int(tokens.in_use()).is_equal(attacking)
	assert_int(peak).is_equal(3)


func test_frozen_lasts_its_time_then_moves() -> void:
	var b: EnemyBrain = _grunt()
	var s: EnemySenses = EnemyFixtures.senses(0.0, 400.0)
	EnemyFixtures.run(b, s, 0.7)
	b.freeze(1.2)
	EnemyFixtures.run(b, s, 1.1)
	assert_int(b.state).is_equal(EnemyBrain.State.FROZEN)
	EnemyFixtures.run(b, s, 0.15)
	assert_int(b.state).is_equal(EnemyBrain.State.MOVE)


func test_archer_backs_off_when_target_too_close() -> void:
	var d: EnemyDef = EnemyFixtures.def_of(EnemyFixtures.archer())
	var b: EnemyBrain = BrainRegistry.create(d, EnemyFixtures.tune(), EnemyFixtures.rng())
	var s: EnemySenses = EnemyFixtures.senses(0.0, 100.0)
	b.set_cooldown("arrow", 5.0)
	EnemyFixtures.run(b, s, 0.7)
	var i: EnemyIntent = b.tick(s, DT)
	assert_float(i.move_x).is_less(0.0)
	assert_int(i.facing).is_equal(1)


func test_archer_stands_when_cornered_against_a_wall() -> void:
	var d: EnemyDef = EnemyFixtures.def_of(EnemyFixtures.archer())
	var b: EnemyBrain = BrainRegistry.create(d, EnemyFixtures.tune(), EnemyFixtures.rng())
	var s: EnemySenses = EnemyFixtures.senses(-600.0, -500.0)
	b.set_cooldown("arrow", 5.0)
	EnemyFixtures.run(b, s, 0.7)
	assert_float(b.tick(s, DT).move_x).is_equal(0.0)


func test_elite_never_uses_one_attack_three_times_in_a_row() -> void:
	var d: EnemyDef = EnemyFixtures.def_of(EnemyFixtures.elite())
	var b: EnemyBrain = BrainRegistry.create(d, EnemyFixtures.tune(), EnemyFixtures.rng(3))
	var used: Array[String] = []
	b.attack_started.connect(func(a: EnemyAttack, _t: float) -> void: used.append(a.id))
	EnemyFixtures.run(b, EnemyFixtures.senses(0.0, 20.0), 30.0)
	assert_int(used.size()).is_greater(10)
	for k: int in range(2, used.size()):
		assert_bool(used[k] == used[k - 1] and used[k] == used[k - 2]).is_false()


func test_thrall_collapses_once_unless_finished() -> void:
	var e: Dictionary = EnemyFixtures.grunt({"id": "drowned_thrall", "ai": "drowned_thrall", "act": 2, "hp": 88})
	var b: StandardBrain = BrainRegistry.create(EnemyFixtures.def_of(e, 2), EnemyFixtures.tune(), EnemyFixtures.rng())
	assert_bool(b.intercept_lethal(true)).is_false()
	assert_bool(b.intercept_lethal(false)).is_true()
	assert_bool(b.intercept_lethal(false)).is_false()


func test_downed_rises_after_its_time() -> void:
	var e: Dictionary = EnemyFixtures.grunt({"id": "drowned_thrall", "ai": "drowned_thrall", "act": 2, "hp": 88})
	var b: StandardBrain = BrainRegistry.create(EnemyFixtures.def_of(e, 2), EnemyFixtures.tune(), EnemyFixtures.rng())
	var s: EnemySenses = EnemyFixtures.senses(0.0, 400.0)
	var actions: Array[StringName] = []
	b.action_requested.connect(func(a: StringName, _args: Dictionary) -> void: actions.append(a))
	EnemyFixtures.run(b, s, 0.7)
	b.go_down(2.0)
	assert_bool(b.is_vulnerable()).is_true()
	EnemyFixtures.run(b, s, 2.05)
	assert_array(actions).contains([&"rise"])
	assert_int(b.state).is_equal(EnemyBrain.State.MOVE)


func test_card_knight_blocks_front_and_breaks_on_heavy() -> void:
	var e: Dictionary = EnemyFixtures.grunt({"id": "card_knight", "ai": "card_knight", "act": 3,
		"params": {"move": "walker", "guard": true, "turn_up_s": 1.0}})
	var b: StandardBrain = BrainRegistry.create(EnemyFixtures.def_of(e, 3), EnemyFixtures.tune(), EnemyFixtures.rng())
	var s: EnemySenses = EnemyFixtures.senses(0.0, 300.0)
	b.set_cooldown("club_lunge", 9.0)
	EnemyFixtures.run(b, s, 0.7)
	assert_str(String(b.guard_check(Vector2(40, -20), Vector2.ZERO, false))).is_equal("block")
	assert_str(String(b.guard_check(Vector2(40, -20), Vector2.ZERO, true))).is_equal("break")
	assert_str(String(b.guard_check(Vector2(-40, -20), Vector2.ZERO, false))).is_equal("none")
	assert_str(String(b.guard_check(Vector2(0, -80), Vector2.ZERO, false))).is_equal("none")


func test_card_knight_turns_guard_up_after_one_second() -> void:
	var e: Dictionary = EnemyFixtures.grunt({"id": "card_knight", "ai": "card_knight", "act": 3,
		"params": {"move": "walker", "guard": true, "turn_up_s": 1.0}})
	var b: StandardBrain = BrainRegistry.create(EnemyFixtures.def_of(e, 3), EnemyFixtures.tune(), EnemyFixtures.rng())
	var s: EnemySenses = EnemyFixtures.senses(0.0, 4.0, -80.0)
	b.set_cooldown("club_lunge", 9.0)
	EnemyFixtures.run(b, s, 1.2)
	assert_str(String(b.guard_check(Vector2(4, -80), Vector2.ZERO, false))).is_equal("block")


func test_every_data_ai_id_has_a_brain() -> void:
	for id: String in ["cellar_grunt", "rat_swarm", "cellar_archer", "mould_caster", "cinder_guest", "drowned_thrall",
			"eel_lurker", "choir_wisp", "card_knight", "dice_imp", "barrel_brute", "siren_matron", "hollow_cantor",
			"debt_collector", "cellar_warden", "rat_king", "drowned_choirmaster", "lantern_keeper",
			"croupiers_champion", "croupier"]:
		assert_bool(BrainRegistry.has(StringName(id))).override_failure_message("no brain for " + id).is_true()
