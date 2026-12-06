extends GdUnitTestSuite
## TapTargeting: the CSS scale and finger minimum (input-and-controls.md
## Formulas), growing targets to the minimum, picking the target under a tap
## when neighbours overlap, and which events count as a tap.

## The smallest supported phone and the owner's test phone, in CSS px.
const SMALL_PHONE := Vector2(568, 320)
const TEST_PHONE := Vector2(844, 390)


func test_css_scale_matches_the_gdd_example() -> void:
	assert_float(TapTargeting.css_scale(SMALL_PHONE)).is_equal_approx(0.8875, 0.0001)


func test_css_scale_divides_out_the_device_pixel_ratio() -> void:
	# A 3x phone reports 2532 x 1170 device px for 844 x 390 CSS px.
	var dpr3: float = TapTargeting.css_scale(TEST_PHONE * 3.0, TapTargeting.BASE_VIEWPORT, 3.0)
	assert_float(dpr3).is_equal_approx(TapTargeting.css_scale(TEST_PHONE), 0.0001)


func test_min_target_is_44_css_px_on_the_smallest_phone() -> void:
	var px: float = TapTargeting.min_target_px(44.0, TapTargeting.css_scale(SMALL_PHONE))
	assert_float(px).is_equal_approx(49.577, 0.01)
	assert_float(px * TapTargeting.css_scale(SMALL_PHONE)).is_equal_approx(44.0, 0.001)


func test_unknown_scale_assumes_the_smallest_phone() -> void:
	assert_float(TapTargeting.min_target_px(44.0, 0.0)).is_equal_approx(TapTargeting.min_target_px(44.0, 0.8875), 0.001)


func test_ensure_min_grows_about_the_centre() -> void:
	var r: Rect2 = TapTargeting.ensure_min(Rect2(100, 100, 20, 80), 50.0)
	assert_vector(r.size).is_equal(Vector2(50, 80))
	assert_vector(r.get_center()).is_equal(Vector2(110, 140))


func test_ensure_min_never_shrinks() -> void:
	var big := Rect2(0, 0, 120, 90)
	assert_that(TapTargeting.ensure_min(big, 50.0)).is_equal(big)


func test_target_merges_body_and_prompt_then_pads() -> void:
	var body := Rect2(236, 246, 32, 58)
	var prompt := Rect2(200, 205, 100, 15)
	var t: Dictionary = TapTargeting.target("mara", body, Vector2(250, 304), 10.0, prompt, 4.0)
	var r: Rect2 = t["rect"]
	assert_bool(r.encloses(body)).is_true()
	assert_bool(r.encloses(prompt)).is_true()
	assert_float(r.position.y).is_equal(201.0)
	assert_float(r.end.y).is_equal(308.0)


func test_target_without_a_prompt_is_the_body() -> void:
	var t: Dictionary = TapTargeting.target("pip", Rect2(0, 0, 60, 60), Vector2(30, 60), 10.0)
	assert_that(t["rect"]).is_equal(Rect2(0, 0, 60, 60))


func test_a_narrow_figure_meets_the_finger_minimum() -> void:
	var min_px: float = TapTargeting.min_target_px(44.0, TapTargeting.css_scale(SMALL_PHONE))
	var t: Dictionary = TapTargeting.target("mara", Rect2(236, 246, 32, 58), Vector2(250, 304), min_px)
	var r: Rect2 = t["rect"]
	assert_float(r.size.x * 0.8875).is_greater_equal(44.0)
	assert_float(r.size.y * 0.8875).is_greater_equal(44.0)


func test_pick_hits_inside_and_misses_outside() -> void:
	var targets: Array[Dictionary] = [_t("mara", 250.0)]
	assert_str(TapTargeting.pick(Vector2(250, 280), targets)).is_equal("mara")
	assert_str(TapTargeting.pick(Vector2(320, 280), targets)).is_empty()
	assert_str(TapTargeting.pick(Vector2(250, 120), targets)).is_empty()


func test_pick_settles_an_overlap_by_the_nearest_feet() -> void:
	# Hal and Brenna stand 50 px apart; grown to 60 px their targets overlap.
	var targets: Array[Dictionary] = [_t("hal", 462.0), _t("brenna", 512.0)]
	assert_str(TapTargeting.pick(Vector2(480, 280), targets)).is_equal("hal")
	assert_str(TapTargeting.pick(Vector2(494, 280), targets)).is_equal("brenna")
	assert_str(TapTargeting.pick(Vector2(530, 280), targets)).is_equal("brenna")


func test_pick_with_no_targets_is_empty() -> void:
	var none: Array[Dictionary] = []
	assert_str(TapTargeting.pick(Vector2(10, 10), none)).is_empty()


func test_a_finger_down_is_a_tap_and_lifting_it_is_not() -> void:
	var down := InputEventScreenTouch.new()
	down.pressed = true
	var up := InputEventScreenTouch.new()
	up.pressed = false
	assert_bool(TapTargeting.is_tap_press(down)).is_true()
	assert_bool(TapTargeting.is_tap_press(up)).is_false()


func test_a_real_left_click_is_a_tap() -> void:
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	assert_bool(TapTargeting.is_tap_press(click)).is_true()
	click.button_index = MOUSE_BUTTON_RIGHT
	assert_bool(TapTargeting.is_tap_press(click)).is_false()


func test_a_click_emulated_from_touch_is_not_counted_twice() -> void:
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	click.device = InputEvent.DEVICE_ID_EMULATION
	assert_bool(TapTargeting.is_tap_press(click)).is_false()


func test_hover_is_real_mouse_motion_only() -> void:
	var m := InputEventMouseMotion.new()
	assert_bool(TapTargeting.is_hover(m)).is_true()
	m.device = InputEvent.DEVICE_ID_EMULATION
	assert_bool(TapTargeting.is_hover(m)).is_false()
	assert_bool(TapTargeting.is_hover(InputEventKey.new())).is_false()


## A 60 px square target standing on y 304 at [param x].
static func _t(id: String, x: float) -> Dictionary:
	return {"id": id, "rect": Rect2(x - 30.0, 244.0, 60.0, 60.0), "anchor": Vector2(x, 304.0)}
