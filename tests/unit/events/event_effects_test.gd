extends GdUnitTestSuite
## EventEffects handlers (events.md Effects Vocabulary) and EventLint rules (R1, R4).

const Fx := preload("res://tests/unit/economy/economy_fixtures.gd")


func _ctx(run: RunData, profile: ProfileData = null) -> EffectContext:
	return EventEffects.make_context(Fx.db(), Fx.streams(), run, profile if profile != null else ProfileData.new(), &"test")


func test_damage_pct_capped_at_max_damage_pct() -> void:
	var run := Fx.run()
	run.hp = 120
	Fx.registry().apply({"type": "damage_pct", "pct": 40}, _ctx(run))
	assert_int(run.hp).is_equal(102)


func test_damage_at_five_hp_leaves_one() -> void:
	var run := Fx.run()
	run.hp = 5
	Fx.registry().apply({"type": "damage_pct", "pct": 15}, _ctx(run))
	assert_int(run.hp).is_equal(1)


func test_heal_pct_capped_at_max() -> void:
	var run := Fx.run()
	run.hp = 110
	Fx.registry().apply({"type": "heal_pct", "pct": 30}, _ctx(run))
	assert_int(run.hp).is_equal(120)


func test_luck_capped_and_reports_full() -> void:
	var run := Fx.run()
	run.luck = 3
	var ctx := _ctx(run)
	Fx.registry().apply({"type": "luck", "amount": 1}, ctx)
	assert_int(run.luck).is_equal(3)
	assert_array(ctx.extra["log"]).contains(["Luck full"])


func test_lose_gold_falls_back_to_damage_when_short() -> void:
	var run := Fx.run()
	run.gold = 20
	run.hp = 120
	Fx.registry().apply({"type": "lose_gold", "amount": 40, "or_damage_pct": 15}, _ctx(run))
	assert_int(run.gold).is_equal(20)
	assert_int(run.hp).is_equal(102)


func test_gold_act_scaled_multiplies_by_act() -> void:
	var run := Fx.run(3)
	run.gold = 0
	Fx.registry().apply({"type": "gold", "amount": 15, "act_scaled": true}, _ctx(run))
	assert_int(run.gold).is_equal(30)


func test_max_hp_loss_respects_floor() -> void:
	var run := Fx.run()
	run.max_hp = 60
	run.hp = 60
	Fx.registry().apply({"type": "max_hp", "amount": -20}, _ctx(run))
	assert_int(run.max_hp).is_equal(50)
	assert_int(run.hp).is_equal(50)


func test_set_flag_run_key_goes_to_tale_progress() -> void:
	var run := Fx.run()
	Fx.registry().apply({"type": "set_flag", "flag": "run.tale_progress.wendel_rescued", "value": true}, _ctx(run))
	assert_bool(run.tale_progress.get("wendel_rescued", false)).is_true()


func test_set_flag_inc_adds_to_profile_flag() -> void:
	var profile := ProfileData.new()
	profile.set_flag("tobin_verses", 2)
	Fx.registry().apply({"type": "set_flag", "flag": "tobin_verses", "inc": 1}, _ctx(Fx.run(), profile))
	assert_int(int(profile.get_flag("tobin_verses"))).is_equal(3)


func test_relic_by_rarity_never_grants_tale_relic() -> void:
	var run := Fx.run()
	for i: int in 3:
		Fx.registry().apply({"type": "relic", "rarity": "common"}, _ctx(run))
	var ids: Array = []
	for r: Dictionary in run.relics:
		ids.append(r["id"])
	assert_array(ids).not_contains(["receipt_in_full"])
	assert_int(ids.size()).is_equal(3)


func test_relic_pool_exhausted_pays_gold() -> void:
	var run := Fx.run(2)
	for id: String in ["penny", "lozenge", "ledger_page", "twin_coin"]:
		run.relics.append({"id": id, "state": {}})
	run.gold = 0
	Fx.registry().apply({"type": "relic", "rarity": "common"}, _ctx(run))
	assert_int(run.gold).is_equal(38)


func test_consumable_overflow_is_reported() -> void:
	var run := Fx.run()
	var ctx := _ctx(run)
	Fx.registry().apply({"type": "consumable", "id": "healing_draught", "count": 3}, ctx)
	assert_array(Array(run.consumables)).is_equal(["healing_draught", "healing_draught"])
	assert_array(ctx.extra["log"]).contains(["Belt full: Healing Draught left behind"])


func test_stat_choice_creates_pending_then_resolves() -> void:
	var run := Fx.run()
	var ctx := _ctx(run)
	Fx.registry().apply({"type": "stat_run", "stat": "choice", "amount": 1}, ctx)
	var pending: Dictionary = ctx.extra["pending"][0]
	assert_bool(EventEffects.resolve_pending(pending, "wits", ctx)).is_true()
	assert_int(int(run.stat_mods["wits"])).is_equal(1)


func test_lint_flags_missing_zero_risk_and_big_damage() -> void:
	var bad: Dictionary = Fx.event("bad", [1], [
		Fx.opt("a", "A", [{"type": "nothing"}], [{"type": "damage_pct", "pct": 20}], {"stat": "might", "dc": 8}),
		Fx.opt("b", "B", [{"type": "gold", "amount": 1}], null, null, {"gold": 5})])
	var lines: PackedStringArray = EventLint.new(Fx.db()).check_event(bad)
	assert_bool(Array(lines).any(func(l: String) -> bool: return l.contains("R1"))).is_true()
	assert_bool(Array(lines).any(func(l: String) -> bool: return l.contains("R4"))).is_true()


func test_lint_passes_fixture_events() -> void:
	assert_array(Array(EventLint.new(Fx.db()).check_all())).is_empty()
