extends GdUnitTestSuite
## AmbienceBed: the rain bed fades between the levels scenes ask for, walks
## indoors (muffle) with the fade, eases with the tavern's own rain, and
## reads its scene table and file path safely.

const FADE_S: float = 2.0
const STEP_S: float = 0.1


func _run(bed: AmbienceBed, seconds: float) -> void:
	var t: float = 0.0
	while t < seconds - 0.0001:
		bed.step(STEP_S)
		t += STEP_S


func test_a_new_bed_is_silent() -> void:
	var bed := AmbienceBed.new()
	assert_bool(bed.is_active()).is_false()
	assert_float(bed.volume_db()).is_equal(AmbienceBed.SILENT_DB)


func test_fade_in_reaches_the_level_in_the_fade_time() -> void:
	var bed := AmbienceBed.new()
	bed.request(-8.0, 0.0, FADE_S)
	assert_bool(bed.is_active()).is_true()
	_run(bed, FADE_S * 0.5)
	# Linear in amplitude: half way there at half the time.
	assert_float(bed.gain).is_equal_approx(db_to_linear(-8.0) * 0.5, 0.001)
	_run(bed, FADE_S * 0.5)
	assert_float(bed.volume_db()).is_equal_approx(-8.0, 0.01)


func test_the_level_only_ever_moves_towards_the_target() -> void:
	var bed := AmbienceBed.new()
	bed.request(-8.0, 0.0, FADE_S)
	var last: float = 0.0
	for i: int in 40:
		bed.step(STEP_S)
		assert_float(bed.gain).is_greater_equal(last)
		last = bed.gain
	assert_float(bed.gain).is_equal_approx(db_to_linear(-8.0), 0.0001)


func test_a_silent_bed_takes_the_new_muffle_at_once() -> void:
	var bed := AmbienceBed.new()
	bed.request(-11.0, 1.0, FADE_S)
	assert_float(bed.muffle).is_equal(1.0)


func test_an_audible_bed_walks_indoors_with_the_fade() -> void:
	var bed := AmbienceBed.new()
	bed.request(-8.0, 0.0, 0.0)
	bed.request(-11.0, 1.0, FADE_S)
	assert_float(bed.muffle).is_equal(0.0)
	_run(bed, FADE_S * 0.5)
	assert_float(bed.muffle).is_equal_approx(0.5, 0.001)
	_run(bed, FADE_S * 0.5)
	assert_float(bed.muffle).is_equal_approx(1.0, 0.001)
	assert_float(bed.volume_db()).is_equal_approx(-11.0, 0.01)


func test_silence_fades_out_and_ends_inactive() -> void:
	var bed := AmbienceBed.new()
	bed.request(-8.0, 0.0, 0.0)
	bed.silence(1.5)
	assert_bool(bed.is_active()).is_true()
	_run(bed, 1.5)
	assert_bool(bed.is_active()).is_false()
	assert_float(bed.volume_db()).is_equal(AmbienceBed.SILENT_DB)


func test_a_zero_fade_jumps() -> void:
	var bed := AmbienceBed.new()
	bed.request(-6.0, 0.5, 0.0)
	assert_float(bed.volume_db()).is_equal_approx(-6.0, 0.001)
	assert_float(bed.muffle).is_equal(0.5)


func test_the_duck_adds_to_the_level() -> void:
	var bed := AmbienceBed.new()
	bed.request(-8.0, 0.0, 0.0)
	assert_float(bed.volume_db(-3.0)).is_equal_approx(-11.0, 0.001)


func test_scale_snaps_when_the_bed_starts_from_silence() -> void:
	# The tavern at dawn: its own weather must not swell in.
	var bed := AmbienceBed.new()
	bed.reset_scale()
	bed.request(-11.0, 1.0, FADE_S)
	bed.set_scale(0.0)
	assert_float(bed.scale).is_equal(0.0)
	_run(bed, FADE_S)
	assert_float(bed.volume_db()).is_equal(AmbienceBed.SILENT_DB)


func test_scale_eases_when_the_bed_is_already_audible() -> void:
	var bed := AmbienceBed.new()
	bed.scale_smoothing_s = 1.0
	bed.request(-8.0, 0.0, 0.0)
	bed.request(-11.0, 1.0, FADE_S)
	bed.set_scale(0.5)
	assert_float(bed.scale).is_equal(1.0)
	bed.step(1.0)
	# One time constant covers about 63% of the change.
	assert_float(bed.scale).is_equal_approx(1.0 - 0.5 * (1.0 - exp(-1.0)), 0.001)
	_run(bed, 10.0)
	assert_float(bed.scale).is_equal_approx(0.5, 0.001)


func test_reset_scale_is_instant_only_when_silent() -> void:
	var bed := AmbienceBed.new()
	bed.set_scale(0.2)
	bed.reset_scale()
	assert_float(bed.scale).is_equal(1.0)
	bed.request(-8.0, 0.0, 0.0)
	bed.set_scale(0.2)
	bed.step(5.0)
	bed.reset_scale()
	assert_float(bed.scale).is_less(0.5)
	assert_float(bed.scale_target).is_equal(1.0)


func test_cutoff_is_open_at_zero_muffled_at_one_and_geometric_between() -> void:
	assert_float(AmbienceBed.muffled_cutoff(0.0, 20000.0, 700.0)).is_equal_approx(20000.0, 0.01)
	assert_float(AmbienceBed.muffled_cutoff(1.0, 20000.0, 700.0)).is_equal_approx(700.0, 0.01)
	assert_float(AmbienceBed.muffled_cutoff(0.5, 20000.0, 700.0)).is_equal_approx(sqrt(20000.0 * 700.0), 0.5)
	assert_float(AmbienceBed.muffled_cutoff(2.0, 20000.0, 700.0)).is_equal_approx(700.0, 0.01)


func test_scene_entry_reads_listed_scenes_and_silences_the_rest() -> void:
	var scenes: Dictionary = {"title": {"db": -8, "muffle": 0}, "tavern": {"db": -11.0, "muffle": 1.0}, "odd": "x"}
	assert_dict(AmbienceBed.scene_entry(scenes, &"title")).is_equal({"db": -8.0, "muffle": 0.0})
	assert_dict(AmbienceBed.scene_entry(scenes, &"tavern")).is_equal({"db": -11.0, "muffle": 1.0})
	assert_dict(AmbienceBed.scene_entry(scenes, &"combat_room")).is_empty()
	assert_dict(AmbienceBed.scene_entry(scenes, &"odd")).is_empty()
	assert_float(float(AmbienceBed.scene_entry({"x": {"muffle": 3}}, &"x")["muffle"])).is_equal(1.0)


func test_intensity_scale_keeps_light_rain_audible() -> void:
	assert_float(AmbienceBed.intensity_scale(1.0, 0.5)).is_equal(1.0)
	assert_float(AmbienceBed.intensity_scale(0.25, 0.5)).is_equal_approx(0.5, 0.0001)
	assert_float(AmbienceBed.intensity_scale(0.0, 0.5)).is_equal(0.0)
	assert_float(AmbienceBed.intensity_scale(-1.0, 0.5)).is_equal(0.0)
	assert_float(AmbienceBed.intensity_scale(2.0, 0.5)).is_equal(1.0)


func test_loop_path_prefers_the_ogg_then_the_mp3_then_nothing() -> void:
	var files: Array[String] = []
	var exists := func(p: String) -> bool: return files.has(p)
	var ogg: String = "res://assets/audio/sfx/rain_loop.ogg"
	assert_str(AmbienceBed.loop_path(ogg, exists)).is_empty()
	files.append("res://assets/audio/sfx/rain_loop.mp3")
	assert_str(AmbienceBed.loop_path(ogg, exists)).is_equal("res://assets/audio/sfx/rain_loop.mp3")
	files.append(ogg)
	assert_str(AmbienceBed.loop_path(ogg, exists)).is_equal(ogg)
	assert_str(AmbienceBed.loop_path("", exists)).is_empty()


func test_load_loop_with_no_file_is_null_and_quiet() -> void:
	assert_object(AmbienceBed.load_loop("res://assets/audio/sfx/no_such_loop.ogg")).is_null()
