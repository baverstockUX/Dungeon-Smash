extends GdUnitTestSuite
## RollPanelFlow: roll panel states, skipping and the Luck offer
## (d20 R8 and R10, hud-and-menus.md AC 8 and 9).


func _result(success: bool, kind: StringName = &"check", parts: int = 2) -> RollResult:
	var r := RollResult.new()
	r.kind = kind
	r.natural = 10
	r.success = success
	r.dc = 12
	for i: int in parts:
		r.modifier_parts.append({"label": "M%d" % i, "value": 1})
	r.modifier = parts
	return r


func test_tumble_then_reveal_lines_then_resolve() -> void:
	var f := RollPanelFlow.new(0.8, 0.15, 0.3)
	f.start(_result(true), 0, false)
	assert_int(f.state).is_equal(RollPanelFlow.State.TUMBLING)
	f.advance(0.8)
	assert_int(f.state).is_equal(RollPanelFlow.State.REVEALING)
	assert_int(f.lines_shown).is_equal(0)
	f.advance(0.15)
	assert_int(f.lines_shown).is_equal(1)
	f.advance(0.15)
	assert_int(f.lines_shown).is_equal(2)
	assert_int(f.state).is_equal(RollPanelFlow.State.REVEALING)
	f.advance(0.15)
	assert_int(f.state).is_equal(RollPanelFlow.State.RESOLVED)


func test_accept_before_guard_is_ignored() -> void:
	var f := RollPanelFlow.new(0.8, 0.15, 0.3)
	f.start(_result(true), 0, false)
	f.advance(0.1)
	assert_bool(f.accept()).is_false()
	assert_int(f.state).is_equal(RollPanelFlow.State.TUMBLING)


func test_accept_during_tumble_skips_to_result_in_one_step() -> void:
	var f := RollPanelFlow.new(0.8, 0.15, 0.3)
	f.start(_result(true), 0, false)
	f.advance(0.35)
	assert_bool(f.accept()).is_true()
	assert_int(f.state).is_equal(RollPanelFlow.State.RESOLVED)
	assert_int(f.lines_shown).is_equal(2)


func test_accept_in_resolved_closes() -> void:
	var f := RollPanelFlow.new(0.0, 0.0, 0.0)
	f.start(_result(true), 0, false)
	assert_int(f.state).is_equal(RollPanelFlow.State.RESOLVED)
	f.accept()
	assert_int(f.state).is_equal(RollPanelFlow.State.CLOSED)


func test_failed_check_with_luck_offers_and_keep_closes() -> void:
	var f := RollPanelFlow.new(0.0, 0.0, 0.0)
	f.start(_result(false), 2, true)
	assert_bool(f.offer_visible()).is_true()
	f.keep()
	assert_int(f.state).is_equal(RollPanelFlow.State.CLOSED)


func test_no_offer_with_zero_luck() -> void:
	var f := RollPanelFlow.new(0.0, 0.0, 0.0)
	f.start(_result(false), 0, true)
	assert_bool(f.offer_visible()).is_false()


func test_spend_replays_with_one_token_fewer() -> void:
	var f := RollPanelFlow.new(0.8, 0.15, 0.3)
	f.start(_result(false), 2, true)
	f.advance(5.0)
	assert_bool(f.offer_visible()).is_true()
	var second: RollResult = _result(false)
	second.rerolled = true
	f.spend(second)
	assert_int(f.luck).is_equal(1)
	assert_int(f.state).is_equal(RollPanelFlow.State.TUMBLING)
	f.advance(5.0)
	assert_bool(f.offer_visible()).is_true()


func test_can_offer_rules() -> void:
	assert_bool(RollPanelFlow.can_offer(_result(true), 3, true)).is_false()
	assert_bool(RollPanelFlow.can_offer(_result(false), 3, false)).is_false()
	assert_bool(RollPanelFlow.can_offer(_result(false, &"attack"), 3, true)).is_false()
	assert_bool(RollPanelFlow.can_offer(_result(false, &"save"), 1, true)).is_true()
	var fortune: RollResult = _result(true, &"fortune")
	assert_bool(RollPanelFlow.can_offer(fortune, 1, true)).is_true()
	fortune.rerolled = true
	assert_bool(RollPanelFlow.can_offer(fortune, 1, true)).is_false()


func test_no_modifiers_resolves_right_after_tumble() -> void:
	var f := RollPanelFlow.new(0.5, 0.15, 0.3)
	f.start(_result(true, &"check", 0), 0, false)
	f.advance(0.5)
	assert_int(f.state).is_equal(RollPanelFlow.State.RESOLVED)
