extends GdUnitTestSuite
## MusicCrossfade: the two-deck crossfade rules AudioDirector follows (smooth
## scene changes, no restart when the same track continues, never two copies
## of one track).

const TITLE: String = "res://music/title.ogg"
const CELLAR: String = "res://music/cellar.ogg"
const OTHER: String = "res://music/other.ogg"

var _xf: MusicCrossfade


func before_test() -> void:
	_xf = MusicCrossfade.new()


func _run(seconds: float, step: float = 0.1) -> Array[int]:
	var silent: Array[int] = []
	var t: float = 0.0
	while t < seconds - 0.0001:
		silent.append_array(_xf.step(step))
		t += step
	return silent


func test_first_request_starts_on_a_deck_at_silence() -> void:
	var a: Dictionary = _xf.request(TITLE, 1.0, 1.0)
	assert_str(String(a["action"])).is_equal(String(MusicCrossfade.START))
	assert_int(a["cut"]).is_equal(-1)
	assert_float(_xf.amplitude(a["deck"])).is_equal(0.0)
	assert_str(_xf.current_key()).is_equal(TITLE)


func test_fade_in_reaches_full_level_after_its_time() -> void:
	var d: int = _xf.request(TITLE, 1.0, 1.0)["deck"]
	_run(0.5)
	assert_float(_xf.level(d)).is_equal_approx(0.5, 0.001)
	assert_float(_xf.amplitude(d)).is_equal_approx(sin(0.25 * PI), 0.001)
	_run(0.6)
	assert_float(_xf.amplitude(d)).is_equal(1.0)


func test_same_track_keeps_playing_without_restart() -> void:
	var d: int = _xf.request(CELLAR, 1.0, 1.0)["deck"]
	_run(2.0)
	var again: Dictionary = _xf.request(CELLAR, 1.0, 1.0)
	assert_str(String(again["action"])).is_equal(String(MusicCrossfade.KEEP))
	assert_int(again["deck"]).is_equal(d)
	assert_float(_xf.amplitude(d)).is_equal(1.0)
	assert_int(_xf.busy_count()).is_equal(1)


func test_same_track_mid_fade_in_keeps_its_progress() -> void:
	var d: int = _xf.request(CELLAR, 1.0, 1.0)["deck"]
	_run(0.3)
	assert_str(String(_xf.request(CELLAR, 1.0, 1.0)["action"])).is_equal(String(MusicCrossfade.KEEP))
	assert_float(_xf.level(d)).is_equal_approx(0.3, 0.001)


func test_new_track_crossfades_on_the_other_deck() -> void:
	var a: int = _xf.request(TITLE, 1.0, 1.0)["deck"]
	_run(1.0)
	var b: Dictionary = _xf.request(CELLAR, 2.0, 1.0)
	assert_str(String(b["action"])).is_equal(String(MusicCrossfade.START))
	assert_int(b["deck"]).is_not_equal(a)
	assert_bool(_xf.is_fading_out(a)).is_true()
	_run(0.5)
	assert_float(_xf.level(a)).is_equal_approx(0.5, 0.001)
	assert_float(_xf.level(b["deck"])).is_equal_approx(0.25, 0.001)


func test_crossfade_keeps_equal_power_at_the_midpoint() -> void:
	_xf.request(TITLE, 1.0, 1.0)
	_run(1.0)
	_xf.request(CELLAR, 1.0, 1.0)
	_run(0.5)
	var power: float = pow(_xf.amplitude(0), 2) + pow(_xf.amplitude(1), 2)
	assert_float(power).is_equal_approx(1.0, 0.001)


func test_outgoing_deck_is_reported_silent_once_and_freed() -> void:
	var a: int = _xf.request(TITLE, 1.0, 1.0)["deck"]
	_run(1.0)
	_xf.request(CELLAR, 1.0, 1.0)
	var silent: Array[int] = _run(1.2)
	assert_array(silent).contains_exactly([a])
	assert_str(_xf.deck_key(a)).is_empty()
	assert_int(_xf.busy_count()).is_equal(1)


func test_returning_to_a_fading_track_resumes_it_without_a_second_copy() -> void:
	var a: int = _xf.request(TITLE, 1.0, 1.0)["deck"]
	_run(1.0)
	var b: int = _xf.request(CELLAR, 1.0, 1.0)["deck"]
	_run(0.4)
	var back: Dictionary = _xf.request(TITLE, 1.0, 1.0)
	assert_str(String(back["action"])).is_equal(String(MusicCrossfade.RESUME))
	assert_int(back["deck"]).is_equal(a)
	assert_float(_xf.level(a)).is_equal_approx(0.6, 0.001)
	assert_bool(_xf.is_fading_out(b)).is_true()
	_run(0.5)
	assert_float(_xf.level(a)).is_equal(1.0)
	assert_int([_xf.deck_key(0), _xf.deck_key(1)].count(TITLE)).is_equal(1)


func test_third_track_during_a_crossfade_cuts_the_quieter_deck() -> void:
	var a: int = _xf.request(TITLE, 1.0, 1.0)["deck"]
	_run(1.0)
	var b: int = _xf.request(CELLAR, 1.0, 1.0)["deck"]
	_run(0.2)
	var c: Dictionary = _xf.request(OTHER, 1.0, 1.0)
	assert_int(c["deck"]).is_equal(b)
	assert_int(c["cut"]).is_equal(b)
	assert_str(_xf.deck_key(b)).is_equal(OTHER)
	assert_bool(_xf.is_fading_out(a)).is_true()


func test_silence_fades_everything_out() -> void:
	_xf.request(TITLE, 1.0, 1.0)
	_run(1.0)
	var s: Dictionary = _xf.request("", 1.0, 0.5)
	assert_str(String(s["action"])).is_equal(String(MusicCrossfade.SILENCE))
	assert_str(_xf.current_key()).is_empty()
	_run(0.6)
	assert_int(_xf.busy_count()).is_equal(0)


func test_zero_fade_cuts_instantly() -> void:
	var d: int = _xf.request(TITLE, 0.0, 0.0)["deck"]
	assert_float(_xf.amplitude(d)).is_equal(1.0)
	_xf.request("", 0.0, 0.0)
	assert_array(_xf.step(0.016)).contains_exactly([d])
