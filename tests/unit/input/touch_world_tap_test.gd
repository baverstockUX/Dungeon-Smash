extends GdUnitTestSuite
## Tap the thing to use it, outside the tavern (owner playtest 2026-12-06):
## the open exit door walks the player out, the chest, the hearth's fire and
## the merchant answer a tap on themselves, and every one of their targets
## meets the 44 CSS px finger minimum.

## The smallest supported phone's finger minimum, in viewport px.
var _min_px: float = TapTargeting.min_target_px(44.0, TapTargeting.css_scale(TapTargeting.SMALLEST_SCREEN_CSS))


## A stand-in player with the PlayerBody scripted-input contract.
func _player_with_script_input() -> Node2D:
	var script := GDScript.new()
	script.source_code = "extends Node2D\nvar scripted_input: PlayerInputFrame = null\n"
	script.reload()
	var p: Node2D = Node2D.new()
	p.set_script(script)
	return p


func _exit_door() -> RoomDoor:
	var door: RoomDoor = auto_free(RoomDoor.new())
	var cells: Array[Vector2i] = [Vector2i(39, 17), Vector2i(39, 18), Vector2i(39, 19)]
	add_child(door)
	door.setup(cells, true, 1)
	door.set_open(true, false)
	return door


func _tap_event(at: Vector2) -> InputEventScreenTouch:
	var t := InputEventScreenTouch.new()
	t.position = at
	t.pressed = true
	return t


func test_an_open_exit_is_a_finger_sized_target() -> void:
	var door: RoomDoor = _exit_door()
	var r: Rect2 = door.tap_rect()
	assert_bool(r.encloses(Rect2(door.centre() - Vector2(8, 24), Vector2(16, 48)))).is_true()
	assert_float(r.size.x).is_greater_equal(minf(_min_px, TapTargeting.min_target_px(44.0, TapTargeting.live_css_scale())))


func test_tapping_the_open_exit_walks_the_player_out() -> void:
	var door: RoomDoor = _exit_door()
	var player: Node2D = auto_free(_player_with_script_input())
	player.position = Vector2(200, 300)
	player.add_to_group(&"player")
	add_child(player)
	door.use_tapped()
	assert_bool(door.is_walking_out()).is_true()
	assert_object(player.get(&"scripted_input")).is_not_null()


func test_a_closed_exit_ignores_taps() -> void:
	var door: RoomDoor = _exit_door()
	door.set_open(false, false)
	var player: Node2D = auto_free(_player_with_script_input())
	player.add_to_group(&"player")
	add_child(player)
	door.use_tapped()
	assert_bool(door.is_walking_out()).is_false()
	assert_object(player.get(&"scripted_input")).is_null()


func test_a_player_without_scripted_input_leaves_at_once() -> void:
	var door: RoomDoor = _exit_door()
	var player: Node2D = auto_free(Node2D.new())
	player.add_to_group(&"player")
	add_child(player)
	var left: Array[bool] = []
	door.player_exited.connect(func() -> void: left.append(true))
	door.use_tapped()
	assert_array(left).has_size(1)


func test_walking_through_the_trigger_hands_control_back() -> void:
	var door: RoomDoor = _exit_door()
	var player: Node2D = auto_free(_player_with_script_input())
	player.add_to_group(&"player")
	add_child(player)
	door.use_tapped()
	door._on_body_entered(player)
	assert_bool(door.is_walking_out()).is_false()
	assert_object(player.get(&"scripted_input")).is_null()


func test_tapping_the_chest_emits_and_hops() -> void:
	var chest: ChestView = auto_free(ChestView.new())
	chest.size = Vector2(610, 170)
	add_child(chest)
	var taps: Array[bool] = []
	chest.tapped.connect(func() -> void: taps.append(true))
	chest._gui_input(_tap_event(chest.chest_rect().get_center()))
	assert_array(taps).has_size(1)
	assert_float(chest._pop).is_equal(1.0)


func test_the_chest_takes_taps_only_on_itself() -> void:
	var chest: ChestView = auto_free(ChestView.new())
	chest.size = Vector2(610, 170)
	add_child(chest)
	assert_bool(chest._has_point(Vector2(305, 110))).is_true()
	assert_bool(chest._has_point(Vector2(20, 20))).is_false()
	assert_float(chest.chest_rect().size.x).is_greater_equal(_min_px)


func test_an_emulated_click_does_not_tap_the_chest_twice() -> void:
	var chest: ChestView = auto_free(ChestView.new())
	chest.size = Vector2(610, 170)
	add_child(chest)
	var taps: Array[bool] = []
	chest.tapped.connect(func() -> void: taps.append(true))
	var at: Vector2 = chest.chest_rect().get_center()
	chest._gui_input(_tap_event(at))
	var m := InputEventMouseButton.new()
	m.device = InputEvent.DEVICE_ID_EMULATION
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	m.position = at
	chest._gui_input(m)
	assert_array(taps).has_size(1)


func test_tapping_the_fire_flares_it() -> void:
	var fire: CampfireView = auto_free(CampfireView.new())
	fire.size = Vector2(610, 176)
	add_child(fire)
	var taps: Array[bool] = []
	fire.tapped.connect(func() -> void: taps.append(true))
	fire._gui_input(_tap_event(fire.fire_rect().get_center()))
	assert_array(taps).has_size(1)
	assert_float(fire._flare).is_equal(1.0)
	assert_bool(fire._has_point(Vector2(10, 10))).is_false()


func test_tapping_the_shopkeeper_nods() -> void:
	var counter: ShopCounterView = auto_free(ShopCounterView.new())
	counter.size = Vector2(610, 100)
	add_child(counter)
	var taps: Array[bool] = []
	counter.tapped.connect(func() -> void: taps.append(true))
	counter._gui_input(_tap_event(counter.keeper_rect().get_center()))
	assert_array(taps).has_size(1)
	assert_float(counter.nod).is_equal(1.0)
	assert_bool(counter._has_point(Vector2(20, 50))).is_false()
