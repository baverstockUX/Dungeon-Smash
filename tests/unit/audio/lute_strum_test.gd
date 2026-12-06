extends GdUnitTestSuite
## LutePlayer: the placeholder strum follows the tune's beat, and every frame
## paints a readable figure.


func test_two_strokes_per_beat_cycle_every_two_beats() -> void:
	var beat: float = 0.5
	assert_int(LutePlayer.strum_frame(0.0, beat)).is_equal(0)
	assert_int(LutePlayer.strum_frame(0.26, beat)).is_equal(1)
	assert_int(LutePlayer.strum_frame(0.51, beat)).is_equal(2)
	assert_int(LutePlayer.strum_frame(0.76, beat)).is_equal(3)
	assert_int(LutePlayer.strum_frame(1.01, beat)).is_equal(0)


func test_bad_inputs_hold_the_first_frame() -> void:
	assert_int(LutePlayer.strum_frame(3.0, 0.0)).is_equal(0)
	assert_int(LutePlayer.strum_frame(-1.0, 0.4)).is_equal(0)


func test_frames_are_outlined_figures_with_feet_on_the_bottom_row() -> void:
	for i: int in LutePlayer.STRUM_FRAMES:
		var img: Image = LutePlayer.paint_frame(i)
		assert_int(img.get_width()).is_equal(LutePlayer.FIG_W)
		var used: Rect2i = img.get_used_rect()
		assert_int(used.end.y).is_equal(LutePlayer.FIG_H)
		assert_int(used.size.y).is_greater(48)


func test_strum_hand_moves_between_frames() -> void:
	var a: Image = LutePlayer.paint_frame(0)
	var c: Image = LutePlayer.paint_frame(2)
	assert_bool(a.get_data() == c.get_data()).is_false()
