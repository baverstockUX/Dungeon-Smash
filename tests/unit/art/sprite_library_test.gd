extends GdUnitTestSuite
## SpriteLibrary per-frame timing (sprite.json frame_ms, manifest-characters.md
## notes for code): held frames last their authored time.

const TELL: Dictionary = {"frames": 4, "fps": 7.14, "loop": false, "frame_ms": [60, 100, 100, 300]}


func _strip(cells: int) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_empty(16 * cells, 8, false, Image.FORMAT_RGBA8))


func _seconds(sf: SpriteFrames, anim: String, i: int) -> float:
	return sf.get_frame_duration(anim, i) / sf.get_animation_speed(anim)


func test_frame_ms_sets_each_frame_to_its_authored_time() -> void:
	var t: Dictionary = SpriteLibrary.frame_timing(TELL, 4)
	var d: PackedFloat32Array = t["durations"]
	var fps: float = float(t["fps"])
	assert_float(d[0] / fps).is_equal_approx(0.06, 0.0001)
	assert_float(d[1] / fps).is_equal_approx(0.10, 0.0001)
	assert_float(d[3] / fps).is_equal_approx(0.30, 0.0001)


func test_durations_sum_to_frame_count_so_length_is_count_over_fps() -> void:
	var t: Dictionary = SpriteLibrary.frame_timing(TELL, 4)
	var sum: float = 0.0
	for v: float in t["durations"]:
		sum += v
	assert_float(sum).is_equal_approx(4.0, 0.0001)
	assert_float(4.0 / float(t["fps"])).is_equal_approx(0.56, 0.0001)


func test_without_frame_ms_every_frame_is_even_at_fps() -> void:
	var t: Dictionary = SpriteLibrary.frame_timing({"frames": 3, "fps": 12}, 3)
	assert_float(float(t["fps"])).is_equal(12.0)
	assert_array(Array(t["durations"])).contains_exactly([1.0, 1.0, 1.0])


func test_mismatched_or_bad_frame_ms_falls_back_to_fps() -> void:
	var short: Dictionary = SpriteLibrary.frame_timing({"fps": 8, "frame_ms": [100, 200]}, 3)
	assert_float(float(short["fps"])).is_equal(8.0)
	assert_array(Array(short["durations"])).contains_exactly([1.0, 1.0, 1.0])
	var zero: Dictionary = SpriteLibrary.frame_timing({"fps": 8, "frame_ms": [100, 0]}, 2)
	assert_array(Array(zero["durations"])).contains_exactly([1.0, 1.0])


func test_add_strip_writes_per_frame_durations_into_sprite_frames() -> void:
	var sf := SpriteFrames.new()
	SpriteLibrary.add_strip(sf, "windup", TELL, _strip(4), 16, 8)
	assert_int(sf.get_frame_count("windup")).is_equal(4)
	assert_bool(sf.get_animation_loop("windup")).is_false()
	assert_float(_seconds(sf, "windup", 0)).is_equal_approx(0.06, 0.0001)
	assert_float(_seconds(sf, "windup", 3)).is_equal_approx(0.30, 0.0001)
	var region: Rect2 = (sf.get_frame_texture("windup", 2) as AtlasTexture).region
	assert_that(region).is_equal(Rect2(32, 0, 16, 8))
