extends GdUnitTestSuite
## CloseRules: when a modal may close, what a tap outside does, and the
## finger-sized hit area (owner bug 2026-12-06: Ysolde's panel could not be
## closed on a phone).

const S = CloseRules.Source
const A = CloseRules.Action
const O = CloseRules.Outside


func test_a_leavable_panel_closes_from_every_source() -> void:
	var r := CloseRules.new()
	assert_int(r.decide(S.CANCEL)).is_equal(A.CLOSE)
	assert_int(r.decide(S.BUTTON)).is_equal(A.CLOSE)
	assert_int(r.decide(S.TAP, false)).is_equal(A.CLOSE)
	assert_bool(r.shows_button()).is_true()
	assert_bool(r.button_enabled()).is_true()


func test_a_tap_inside_the_frame_is_the_panels_own() -> void:
	var r := CloseRules.new()
	assert_int(r.decide(S.TAP, true)).is_equal(A.PASS)


func test_busy_blocks_closing_and_greys_the_button() -> void:
	var r := CloseRules.new()
	r.busy = true
	assert_bool(r.can_close()).is_false()
	assert_bool(r.shows_button()).is_true()
	assert_bool(r.button_enabled()).is_false()
	assert_int(r.decide(S.BUTTON)).is_equal(A.BLOCK)
	assert_int(r.decide(S.CANCEL)).is_equal(A.BLOCK)


func test_busy_lets_a_tap_through_to_the_action() -> void:
	# A tap on a tumbling die skips it; the closer must not eat it.
	var r := CloseRules.new()
	r.busy = true
	assert_int(r.decide(S.TAP, false)).is_equal(A.PASS)


func test_safe_again_after_the_action() -> void:
	var r := CloseRules.new()
	r.busy = true
	r.busy = false
	assert_int(r.decide(S.BUTTON)).is_equal(A.CLOSE)


func test_a_required_choice_never_closes_and_nudges() -> void:
	var r := CloseRules.new(false, O.NUDGE)
	assert_bool(r.shows_button()).is_false()
	assert_int(r.decide(S.CANCEL)).is_equal(A.NUDGE)
	assert_int(r.decide(S.BUTTON)).is_equal(A.NUDGE)
	assert_int(r.decide(S.TAP, false)).is_equal(A.NUDGE)


func test_outside_close_on_a_required_choice_still_nudges() -> void:
	var r := CloseRules.new(false, O.CLOSE)
	assert_int(r.decide(S.TAP, false)).is_equal(A.NUDGE)


func test_outside_nudge_keeps_explicit_close() -> void:
	# A roll's Luck offer: a stray tap nudges, the close button keeps the result.
	var r := CloseRules.new(true, O.NUDGE)
	assert_int(r.decide(S.TAP, false)).is_equal(A.NUDGE)
	assert_int(r.decide(S.BUTTON)).is_equal(A.CLOSE)


func test_outside_pass_leaves_taps_alone() -> void:
	var r := CloseRules.new(true, O.PASS)
	assert_int(r.decide(S.TAP, false)).is_equal(A.PASS)
	assert_int(r.decide(S.CANCEL)).is_equal(A.CLOSE)


func test_changed_fires_only_on_a_real_change() -> void:
	var r := CloseRules.new()
	var count: Array[int] = [0]
	r.changed.connect(func() -> void: count[0] += 1)
	r.busy = true
	r.busy = true
	r.closable = true
	r.closable = false
	assert_int(count[0]).is_equal(2)


func test_hit_area_is_44_css_px_on_the_smallest_phone() -> void:
	# 640x360 letterboxed into 568x320 CSS px: scale 0.8875, 44 / 0.8875 = 49.6.
	assert_int(CloseRules.hit_px(44.0, Vector2(568, 320), Vector2(640, 360))).is_equal(50)
	assert_float(50.0 * minf(568.0 / 640.0, 320.0 / 360.0)).is_greater_equal(44.0)


func test_hit_area_with_no_base_falls_back_to_the_minimum() -> void:
	assert_int(CloseRules.hit_px(44.0, Vector2(568, 320), Vector2.ZERO)).is_equal(44)
