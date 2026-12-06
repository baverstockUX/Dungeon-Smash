extends GdUnitTestSuite
## Tap to use in the real tavern scene (owner playtest 2026-12-06): a screen
## touch on Mara walks the Newcomer over and opens her dialogue; a touch in
## reach opens it at once; a touch on bare floor walks there; the player's own
## movement cancels a tap-walk; keyboard interact still works; the touch Use
## button stays hidden; in dialogue a tap anywhere advances and every choice
## row meets the finger minimum.
##
## Runs on the tavern's in-memory demo profile (nothing is saved). Touches are
## pushed into the viewport as a touch plus its emulated mouse press, the
## pair a real finger produces.

const TAVERN: String = "res://src/meta/tavern/tavern.tscn"
## The smallest supported phone's CSS scale (568 x 320 CSS px).
const SMALL_PHONE_S: float = 0.8875

var _view: TavernView


## Boots the real data and input actions once, as the game's boot does.
func before() -> void:
	if not GameData.db.balance_sections().has("meta"):
		Composition.register_effects(GameData.effects)
		GameData.load_all()
	SceneRouter.input_service.apply_controls(GameData.db.controls())


func before_test() -> void:
	_view = load(TAVERN).instantiate() as TavernView
	# Demo keys make the scene use an in-memory profile and never save.
	_view._demo = {"quiet": "1", "runs": "1"}
	_view.tap_css_scale = SMALL_PHONE_S
	get_tree().root.add_child(_view)
	await _frames(6)


func after_test() -> void:
	Input.action_release(&"move_right")
	Input.action_release(&"interact")
	if is_instance_valid(_view):
		_view.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## A finger touching down and lifting at a world point, sent at the window
## position that point is drawn at.
func _touch_world(world: Vector2) -> void:
	var vp: Viewport = _view.get_viewport()
	await _finger(vp.get_canvas_transform() * world)


## A finger at a point of the 640 x 360 screen (for the dialogue box).
func _touch_screen(at: Vector2) -> void:
	await _finger(at)


## One finger press and release at [param at] (viewport px), delivered the
## way the engine delivers a touch: the touch event, then the mouse button
## it emulates from it (device DEVICE_ID_EMULATION). Pushed straight into
## the viewport, because headless runs do not route parsed input events.
func _finger(at: Vector2) -> void:
	var vp: Viewport = _view.get_viewport()
	var window_pos: Vector2 = vp.get_final_transform() * at
	for pressed: bool in [true, false]:
		var t := InputEventScreenTouch.new()
		t.position = window_pos
		t.pressed = pressed
		vp.push_input(t)
		var m := InputEventMouseButton.new()
		m.device = InputEvent.DEVICE_ID_EMULATION
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = window_pos
		m.global_position = window_pos
		m.pressed = pressed
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		vp.push_input(m)
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame


func _mara_chest() -> Vector2:
	return Vector2(_view._station_x("mara"), _view._floor_y - 30.0)


func _place(x: float) -> void:
	_view._player.position.x = x
	await _frames(4)


func test_touching_mara_from_across_the_room_walks_over_and_opens_her_dialogue() -> void:
	await _place(_view._station_x("mara") - 180.0)
	await _touch_world(_mara_chest())
	assert_bool(_view.is_tap_walking()).is_true()
	assert_str(_view.tap_walk_target()).is_equal("mara")
	for i: int in 240:
		if _view._mode == TavernView.Mode.TALK:
			break
		await get_tree().physics_frame
	assert_int(_view._mode).is_equal(TavernView.Mode.TALK)
	assert_str(_view._talking).is_equal("mara")
	assert_bool(_view._view.is_open()).is_true()
	assert_float(absf(_view._player.position.x - _view._station_x("mara"))).is_less_equal(_view._num("interact_range_px", 48.0))
	# The Newcomer stands still while they talk (no walk left running).
	var x0: float = _view._player.position.x
	await _frames(60)
	assert_float(absf(_view._player.position.x - x0)).is_less_equal(1.0)


func test_touching_mara_in_reach_opens_her_dialogue_at_once() -> void:
	await _place(_view._station_x("mara") - 30.0)
	await _touch_world(_mara_chest())
	assert_int(_view._mode).is_equal(TavernView.Mode.TALK)
	assert_str(_view._talking).is_equal("mara")


func test_touching_her_name_prompt_counts_as_touching_her() -> void:
	await _place(_view._station_x("mara") - 20.0)
	var prompt: InteractionPrompt = _view._prompts["mara"]
	assert_bool(prompt.is_shown()).is_true()
	var r: Rect2 = prompt.rect()
	await _touch_world(Vector2(r.end.x - 3.0, r.get_center().y))
	assert_str(_view._talking).is_equal("mara")


func test_every_station_target_is_at_least_44_css_px() -> void:
	for t: Dictionary in _view.tap_targets():
		var r: Rect2 = t["rect"]
		assert_float(r.size.x * SMALL_PHONE_S).override_failure_message("%s too narrow" % t["id"]).is_greater_equal(44.0)
		assert_float(r.size.y * SMALL_PHONE_S).override_failure_message("%s too short" % t["id"]).is_greater_equal(44.0)


func test_every_station_can_be_hit_at_its_own_feet() -> void:
	for t: Dictionary in _view.tap_targets():
		var feet: Vector2 = t["anchor"]
		assert_str(_view.station_at(feet + Vector2(0, -20))).is_equal(str(t["id"]))


func test_touching_bare_floor_walks_there_without_using_anything() -> void:
	await _place(120.0)
	await _touch_world(Vector2(176.0, _view._floor_y - 10.0))
	assert_bool(_view.is_tap_walking()).is_true()
	assert_str(_view.tap_walk_target()).is_empty()
	for i: int in 120:
		if not _view.is_tap_walking():
			break
		await get_tree().physics_frame
	assert_float(absf(_view._player.position.x - 176.0)).is_less_equal(12.0)
	assert_int(_view._mode).is_equal(TavernView.Mode.WALK)


func test_the_players_own_movement_cancels_a_tap_walk() -> void:
	await _place(_view._station_x("mara") - 180.0)
	await _touch_world(_mara_chest())
	assert_bool(_view.is_tap_walking()).is_true()
	Input.action_press(&"move_right")
	await _frames(2)
	Input.action_release(&"move_right")
	assert_bool(_view.is_tap_walking()).is_false()
	await _frames(90)
	assert_int(_view._mode).is_equal(TavernView.Mode.WALK)


func test_keyboard_interact_still_talks_to_the_patron_in_reach() -> void:
	await _place(_view._station_x("tobin") - 20.0)
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	_view.get_viewport().push_input(ev)
	await _frames(2)
	assert_str(_view._talking).is_equal("tobin")


func test_the_touch_use_button_stays_hidden_in_the_tavern() -> void:
	await _place(_view._station_x("mara") - 20.0)
	var tc: TouchControls = _view._touch.get_node("TouchControls") as TouchControls
	assert_bool(_view._near == "mara").is_true()
	assert_bool(tc._shown.get("interact", false)).is_false()


func test_the_hub_pad_keeps_only_walk_jump_and_pause() -> void:
	var tc: TouchControls = _view._touch.get_node("TouchControls") as TouchControls
	var shown: Array[String] = []
	for b: Dictionary in tc._buttons:
		if tc._is_shown(b):
			shown.append(str(b["action"]))
	shown.sort()
	assert_array(shown).contains_exactly(["jump", "move_down", "move_left", "move_right", "pause"])


func test_in_dialogue_a_tap_anywhere_advances_and_the_pad_is_hidden() -> void:
	await _place(_view._station_x("mara") - 20.0)
	await _touch_world(_mara_chest())
	var tc: TouchControls = _view._touch.get_node("TouchControls") as TouchControls
	assert_bool(tc.is_suppressed()).is_true()
	assert_bool(_view._view.is_typing()).is_true()
	# Top left, far from the box: the whole screen is the advance button.
	await _touch_screen(Vector2(60, 60))
	assert_bool(_view._view.is_typing()).is_false()
	assert_bool(_view._view.is_open()).is_true()


func _box() -> DialogueView:
	var box: DialogueView = load("res://src/narrative/dialogue/dialogue_box.tscn").instantiate() as DialogueView
	box.choice_min_height_px = TapTargeting.min_target_px(44.0, SMALL_PHONE_S)
	get_tree().root.add_child(box)
	auto_free(box)
	return box


func test_choice_rows_meet_the_finger_minimum_on_touch() -> void:
	var box: DialogueView = _box()
	box.show_choices(["Hear Tonight's Tales", "What's under the counter?", "Goodbye"])
	await _frames(2)
	assert_int(box.choice_buttons().size()).is_equal(3)
	for b: Button in box.choice_buttons():
		assert_float(b.size.y * SMALL_PHONE_S).is_greater_equal(44.0)
		assert_float(b.get_global_rect().position.y).is_greater_equal(DialogueView.BAR_PX)


func test_touching_a_choice_picks_it() -> void:
	var box: DialogueView = _box()
	var picked: Array[int] = []
	box.choice_made.connect(func(i: int) -> void: picked.append(i))
	box.show_choices(["First", "Second"])
	await _frames(2)
	var second: Button = box.choice_buttons()[1]
	await _touch_screen(second.get_global_rect().get_center())
	assert_array(picked).contains_exactly([1])
