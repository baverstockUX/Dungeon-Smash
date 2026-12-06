extends GdUnitTestSuite
## WalkToTarget: the walk-then-use state machine behind tapping a tavern
## station or the exit door. Range checks, arrival, overshoot, cancelling on
## the player's own input, hopping when blocked and giving up.

const DT: float = 1.0 / 60.0
const REACH: float = 48.0
## Px per tick at the tavern walker's 150 px/s.
const STEP_PX: float = 2.5


func _walker() -> WalkToTarget:
	var w := WalkToTarget.new()
	w.configure({"arrive_px": 20, "slow_px": 16, "min_stick": 0.35, "stall_s": 0.35, "progress_px": 2, "give_up_s": 2.5, "hop_hold_s": 0.25})
	return w


func test_a_target_in_reach_arrives_at_once() -> void:
	var w: WalkToTarget = _walker()
	assert_int(w.start("mara", 250.0, 250.0 - REACH, REACH)).is_equal(WalkToTarget.State.ARRIVED)
	assert_bool(w.is_walking()).is_false()


func test_a_target_out_of_reach_walks() -> void:
	var w: WalkToTarget = _walker()
	assert_int(w.start("mara", 250.0, 250.0 - REACH - 1.0, REACH)).is_equal(WalkToTarget.State.WALKING)
	assert_str(w.target_id).is_equal("mara")


func test_the_stick_points_at_the_target() -> void:
	var w: WalkToTarget = _walker()
	w.start("cellar", 1233.0, 64.0, REACH)
	assert_float(float(w.step(64.0, DT, false)["move_x"])).is_equal(1.0)
	w.start("front_door", 53.0, 600.0, REACH)
	assert_float(float(w.step(600.0, DT, false)["move_x"])).is_equal(-1.0)


func test_walking_arrives_within_arrive_px() -> void:
	var w: WalkToTarget = _walker()
	w.start("mara", 250.0, 64.0, REACH)
	var x: float = 64.0
	var ticks: int = 0
	while w.is_walking() and ticks < 600:
		var intent: Dictionary = w.step(x, DT, false)
		x += float(intent["move_x"]) * STEP_PX
		ticks += 1
	assert_int(w.state).is_equal(WalkToTarget.State.ARRIVED)
	assert_float(absf(250.0 - x)).is_less_equal(20.0)


func test_the_stick_eases_off_near_the_target() -> void:
	assert_float(WalkToTarget.stick_for(100.0, 16.0, 0.35)).is_equal(1.0)
	assert_float(WalkToTarget.stick_for(8.0, 16.0, 0.35)).is_equal_approx(0.5, 0.0001)
	assert_float(WalkToTarget.stick_for(1.0, 16.0, 0.35)).is_equal(0.35)


func test_walking_past_the_target_counts_as_arriving() -> void:
	var w: WalkToTarget = _walker()
	w.start("pip", 820.0, 700.0, REACH)
	w.step(790.0, DT, false)
	# One long tick carries the hero to the far side of the target.
	w.step(830.0, DT, false)
	assert_int(w.state).is_equal(WalkToTarget.State.ARRIVED)


func test_a_moving_target_is_followed() -> void:
	var w: WalkToTarget = _walker()
	w.start("pip", 900.0, 700.0, REACH)
	w.retarget_x(600.0)
	assert_float(float(w.step(700.0, DT, false)["move_x"])).is_equal(-1.0)


func test_any_movement_input_cancels() -> void:
	var w: WalkToTarget = _walker()
	w.start("ysolde", 1026.0, 64.0, REACH)
	var intent: Dictionary = w.step(64.0, DT, true)
	assert_int(w.state).is_equal(WalkToTarget.State.CANCELLED)
	assert_float(float(intent["move_x"])).is_equal(0.0)


func test_cancel_only_stops_a_walk() -> void:
	var w: WalkToTarget = _walker()
	w.cancel()
	assert_int(w.state).is_equal(WalkToTarget.State.IDLE)
	w.start("mara", 250.0, 64.0, REACH)
	w.cancel()
	assert_int(w.state).is_equal(WalkToTarget.State.CANCELLED)


func test_a_new_tap_retargets_a_walk() -> void:
	var w: WalkToTarget = _walker()
	w.start("mara", 250.0, 64.0, REACH)
	assert_int(w.start("tobin", 336.0, 100.0, REACH)).is_equal(WalkToTarget.State.WALKING)
	assert_str(w.target_id).is_equal("tobin")


func test_blocked_hops_once_then_gives_up() -> void:
	var w: WalkToTarget = _walker()
	w.start("door", 600.0, 100.0, 8.0)
	var hops: int = 0
	var held_ticks: int = 0
	var ticks: int = 0
	while w.is_walking() and ticks < 1000:
		var intent: Dictionary = w.step(100.0, DT, false)
		if bool(intent["jump"]):
			hops += 1
		if bool(intent["jump_held"]):
			held_ticks += 1
		ticks += 1
	assert_int(hops).is_equal(1)
	assert_int(held_ticks).is_between(14, 16)
	assert_int(w.state).is_equal(WalkToTarget.State.FAILED)
	assert_float(ticks * DT).is_equal_approx(2.5, 0.05)


func test_progress_after_a_hop_allows_another() -> void:
	var w: WalkToTarget = _walker()
	w.start("door", 600.0, 100.0, 8.0)
	var hops: int = 0
	for i: int in 30:
		hops += 1 if bool(w.step(100.0, DT, false)["jump"]) else 0
	# The hop cleared the step: progress resets the stall.
	w.step(140.0, DT, false)
	for i: int in 30:
		hops += 1 if bool(w.step(140.0, DT, false)["jump"]) else 0
	assert_int(hops).is_equal(2)
	assert_bool(w.is_walking()).is_true()


func test_end_states_give_a_neutral_intent() -> void:
	var w: WalkToTarget = _walker()
	w.start("mara", 250.0, 250.0, REACH)
	assert_that(w.step(0.0, DT, false)).is_equal({"move_x": 0.0, "jump": false, "jump_held": false})


func test_reset_returns_to_idle() -> void:
	var w: WalkToTarget = _walker()
	w.start("mara", 250.0, 64.0, REACH)
	w.step(64.0, DT, true)
	w.reset()
	assert_int(w.state).is_equal(WalkToTarget.State.IDLE)
	assert_str(w.target_id).is_empty()


func test_the_transition_table_has_no_way_out_of_idle_but_starting() -> void:
	assert_bool(WalkToTarget.can_transition(WalkToTarget.State.IDLE, WalkToTarget.State.CANCELLED)).is_false()
	assert_bool(WalkToTarget.can_transition(WalkToTarget.State.IDLE, WalkToTarget.State.FAILED)).is_false()
	assert_bool(WalkToTarget.can_transition(WalkToTarget.State.WALKING, WalkToTarget.State.FAILED)).is_true()
	assert_bool(WalkToTarget.can_transition(WalkToTarget.State.ARRIVED, WalkToTarget.State.CANCELLED)).is_false()


func test_configure_keeps_defaults_for_missing_keys() -> void:
	var w := WalkToTarget.new()
	w.configure({"arrive_px": 12})
	assert_float(w.arrive_px).is_equal(12.0)
	assert_float(w.give_up_s).is_equal(2.5)
