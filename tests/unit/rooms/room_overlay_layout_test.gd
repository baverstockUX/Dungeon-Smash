extends GdUnitTestSuite
## RoomOverlay text placement and style (rooms-and-floors.md UI Requirements,
## hud-and-menus.md rule 1): the status line sits at the screen centre and
## the wave banner at top centre whatever size the overlay had in _ready,
## and both use outlined world text at the UI role sizes.


func _overlay(start_size: Vector2) -> RoomOverlay:
	var host: Control = auto_free(Control.new())
	host.size = start_size
	add_child(host)
	var o := RoomOverlay.new()
	host.add_child(o)
	host.size = Vector2(640, 360)
	o.size = Vector2(640, 360)
	return o


func test_status_and_banner_are_centred_whatever_size_they_were_built_at() -> void:
	# The room builds its overlay before the layer has a size, or at another
	# size: both must end up centred on the final 640 x 360 screen.
	for start: Vector2 in [Vector2.ZERO, Vector2(320, 180)]:
		var o: RoomOverlay = _overlay(start)
		await get_tree().process_frame
		var status: Label = o._status
		var banner: Label = o._banner
		assert_float(status.get_rect().get_center().x).is_equal_approx(320.0, 0.5)
		assert_float(status.get_rect().get_center().y).is_equal_approx(180.0, 0.5)
		assert_float(banner.get_rect().get_center().x).is_equal_approx(320.0, 0.5)
		assert_float(banner.get_rect().get_center().y).is_equal_approx(38.0, 1.5)


func test_overlay_text_is_outlined_world_text_at_role_sizes() -> void:
	var o: RoomOverlay = _overlay(Vector2.ZERO)
	await get_tree().process_frame
	var status: Label = o._status
	var banner: Label = o._banner
	assert_int(banner.get_theme_font_size(&"font_size")).is_equal(UiThemeBuilder.live_role_size(&"heading"))
	assert_int(status.get_theme_font_size(&"font_size")).is_equal(UiThemeBuilder.live_role_size(&"body"))
	assert_int(status.get_theme_constant(&"outline_size")).is_equal(UiThemeBuilder.WORLD_OUTLINE)
