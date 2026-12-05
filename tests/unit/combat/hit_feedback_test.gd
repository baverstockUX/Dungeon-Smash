extends GdUnitTestSuite
## HitFeedback stop and shake rules (combat.md R5, R9, R12) and roll text (d20 R10).

var bus: FakeBus
var setting: Dictionary


func before_test() -> void:
	bus = FakeBus.new()
	setting = {}


func _fb() -> HitFeedback:
	return HitFeedback.new(CombatTestData.db(), bus, func(key: String, fallback: Variant) -> Variant: return setting.get(key, fallback))


func _hit(stop: float, shake: float, crit: bool, fumble: bool) -> HitInfo:
	var h := HitInfo.new()
	h.hit_stop_s = stop
	h.shake = shake
	h.is_crit = crit
	h.is_fumble = fumble
	return h


func test_crit_multiplies_stop_and_adds_shake() -> void:
	var fb: HitFeedback = _fb()
	assert_float(fb.stop_for(_hit(0.08, 3.0, true, false))).is_equal_approx(0.2, 0.0001)
	assert_float(fb.shake_for(_hit(0.08, 3.0, true, false))).is_equal_approx(7.0, 0.0001)


func test_crit_stop_and_shake_are_capped() -> void:
	var fb: HitFeedback = _fb()
	assert_float(fb.stop_for(_hit(0.14, 7.0, true, false))).is_equal_approx(0.30, 0.0001)
	assert_float(fb.shake_for(_hit(0.14, 7.0, true, false))).is_equal_approx(8.0, 0.0001)


func test_fumble_has_no_stop_or_shake() -> void:
	var fb: HitFeedback = _fb()
	fb.on_outgoing(_hit(0.08, 3.0, false, true))
	assert_int(bus.stops.size()).is_equal(0)
	assert_int(bus.shakes.size()).is_equal(0)


func test_outgoing_emits_on_bus() -> void:
	_fb().on_outgoing(_hit(0.045, 1.5, false, false))
	assert_float(bus.stops[0]).is_equal_approx(0.045, 0.0001)
	assert_float(bus.shakes[0]).is_equal_approx(1.5, 0.0001)


func test_hurt_is_0_09_s_and_5_px() -> void:
	_fb().on_player_hurt()
	assert_float(bus.stops[0]).is_equal_approx(0.09, 0.0001)
	assert_float(bus.shakes[0]).is_equal_approx(5.0, 0.0001)


func test_accessibility_settings_scale_feedback() -> void:
	setting = {"hit_stop": "reduced", "screen_shake_pct": 50}
	var fb: HitFeedback = _fb()
	assert_float(fb.scaled_stop(0.1)).is_equal_approx(0.05, 0.0001)
	assert_float(fb.scaled_shake(4.0)).is_equal_approx(2.0, 0.0001)
	setting = {"hit_stop": "off", "screen_shake_pct": 0}
	fb.on_outgoing(_hit(0.1, 3.0, false, false))
	assert_int(bus.stops.size()).is_equal(0)
	assert_int(bus.shakes.size()).is_equal(0)


func test_roll_text_and_spark_style() -> void:
	var r := RollResult.new()
	r.kind = &"attack"
	r.natural = 20
	r.is_crit = true
	assert_str(HitFeedback.roll_text(r)).is_equal("NAT 20! CRIT")
	r.natural = 18
	assert_str(HitFeedback.roll_text(r)).is_equal("CRIT (18)")
	r.is_crit = false
	r.natural = 1
	r.is_fumble = true
	assert_str(HitFeedback.roll_text(r)).is_equal("Fumble...")
	assert_str(String(HitFeedback.spark_style(_hit(0, 0, true, false)))).is_equal("crit")
	assert_str(String(HitFeedback.spark_style(_hit(0, 0, false, false), true))).is_equal("buffed")


class FakeBus:
	extends RefCounted
	signal hit_stop_requested(duration_s: float)
	signal camera_shake_requested(amplitude: float, duration_s: float)
	var stops: Array[float] = []
	var shakes: Array[float] = []

	func _init() -> void:
		hit_stop_requested.connect(func(d: float) -> void: stops.append(d))
		camera_shake_requested.connect(func(a: float, _d: float) -> void: shakes.append(a))
