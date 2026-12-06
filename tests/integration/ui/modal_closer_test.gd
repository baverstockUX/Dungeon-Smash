extends GdUnitTestSuite
## ModalCloser on real nodes: the close button, cancel, taps outside the
## frame, the busy lock, required choices, and only the topmost panel acting.
## Also the Fortune panel: no closing while the die tumbles (owner bug
## 2026-12-06: Ysolde's panel could not be closed on a phone).

const Fx = preload("res://tests/unit/narrative/narrative_fixtures.gd")

var _hosts: Array[Node] = []
var _closes: int = 0


func after_test() -> void:
	for h: Node in _hosts:
		if is_instance_valid(h):
			h.free()
	_hosts.clear()


## A full-screen host with a 200x100 frame at (220, 130).
func _panel(rules: CloseRules = null) -> ModalCloser:
	var host := Control.new()
	host.size = Vector2(640, 360)
	add_child(host)
	_hosts.append(host)
	var frame := PanelContainer.new()
	frame.position = Vector2(220, 130)
	frame.size = Vector2(200, 100)
	host.add_child(frame)
	var b := Button.new()
	b.text = "Pick me"
	frame.add_child(b)
	_closes = 0
	return ModalCloser.attach(host, frame, func() -> void: _closes += 1, rules)


func _tap(c: ModalCloser, at: Vector2) -> void:
	await get_tree().process_frame
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.pressed = down
		c._input(e)


func _cancel(c: ModalCloser) -> void:
	var e := InputEventAction.new()
	e.action = &"ui_cancel"
	e.pressed = true
	c._unhandled_input(e)


func test_close_button_closes_and_is_finger_sized() -> void:
	var c: ModalCloser = _panel()
	await get_tree().process_frame
	assert_bool(c.button.visible).is_true()
	assert_float(c.button.size.x).is_greater_equal(50.0)
	assert_float(c.button.size.y).is_greater_equal(50.0)
	c.button.pressed.emit()
	assert_int(_closes).is_equal(1)


func test_close_button_sits_on_the_frames_top_right_corner() -> void:
	var c: ModalCloser = _panel()
	await get_tree().process_frame
	var centre: Vector2 = c.button.get_global_rect().get_center()
	assert_float(absf(centre.x - 420.0)).is_less_equal(12.0)
	assert_float(absf(centre.y - 130.0)).is_less_equal(12.0)


func test_cancel_closes() -> void:
	var c: ModalCloser = _panel()
	await get_tree().process_frame
	_cancel(c)
	assert_int(_closes).is_equal(1)


func test_tap_outside_closes_and_tap_inside_does_not() -> void:
	var c: ModalCloser = _panel()
	await _tap(c, Vector2(300, 170))
	assert_int(_closes).is_equal(0)
	await _tap(c, Vector2(40, 40))
	assert_int(_closes).is_equal(1)


func test_a_finger_counts_once() -> void:
	# The touch and the mouse press emulated from it arrive in one frame.
	var c: ModalCloser = _panel()
	await get_tree().process_frame
	for down: bool in [true, false]:
		var t := InputEventScreenTouch.new()
		t.position = Vector2(40, 40)
		t.pressed = down
		c._input(t)
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = Vector2(40, 40)
		m.pressed = down
		c._input(m)
	assert_int(_closes).is_equal(1)


func test_busy_greys_the_button_and_blocks_every_close() -> void:
	var c: ModalCloser = _panel()
	c.rules.busy = true
	await get_tree().process_frame
	assert_bool(c.button.visible).is_true()
	assert_bool(c.button.disabled).is_true()
	_cancel(c)
	assert_bool(c.request_close(CloseRules.Source.BUTTON)).is_false()
	await _tap(c, Vector2(40, 40))
	assert_int(_closes).is_equal(0)
	c.rules.busy = false
	assert_bool(c.button.disabled).is_false()
	assert_bool(c.request_close(CloseRules.Source.BUTTON)).is_true()
	assert_int(_closes).is_equal(1)


func test_required_choice_hides_the_button_and_nudges() -> void:
	var c: ModalCloser = _panel(CloseRules.new(false, CloseRules.Outside.NUDGE))
	var nudges: Array[int] = [0]
	c.nudged.connect(func() -> void: nudges[0] += 1)
	await get_tree().process_frame
	assert_bool(c.button.visible).is_false()
	_cancel(c)
	await _tap(c, Vector2(40, 40))
	assert_int(_closes).is_equal(0)
	assert_int(nudges[0]).is_equal(2)


func test_only_the_topmost_panel_acts() -> void:
	var under: ModalCloser = _panel()
	var under_closes: Array[int] = [0]
	under.on_close = func() -> void: under_closes[0] += 1
	var over: ModalCloser = _panel()
	await get_tree().process_frame
	assert_object(ModalCloser.top()).is_same(over)
	assert_bool(under.button.visible).is_false()
	_cancel(under)
	_cancel(over)
	assert_int(under_closes[0]).is_equal(0)
	assert_int(_closes).is_equal(1)


func test_a_hidden_panel_is_not_open() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hosts.append(layer)
	var host := Control.new()
	layer.add_child(host)
	var frame := Panel.new()
	frame.size = Vector2(100, 50)
	host.add_child(frame)
	var c: ModalCloser = ModalCloser.attach(host, frame, func() -> void: pass)
	assert_bool(c.is_active()).is_true()
	layer.visible = false
	assert_bool(c.is_active()).is_false()


func test_back_router_presses_an_emulated_escape() -> void:
	var down: InputEventKey = BackRouter.escape_event(true)
	assert_bool(down.is_action_pressed(&"ui_cancel")).is_true()
	assert_int(down.device).is_equal(InputEvent.DEVICE_ID_KEYBOARD)
	assert_bool(BackRouter.escape_event(false).pressed).is_false()


# ------------------------------------------------------------- Fortune panel

func _fortune_panel() -> FortunePanel:
	var db: GameDb = Fx.db()
	var profile := ProfileData.new()
	var flags := FlagStore.new(profile, db)
	var streams := RngStreams.new()
	streams.begin_run(1234)
	var session := FortuneSession.new(db, profile.fortune, D20.new(streams), 0, 1, flags)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var p := FortunePanel.new(session, FortuneTable.new(db), rng)
	p.tumble_s = 5.0
	add_child(p)
	_hosts.append(p)
	p.popup()
	return p


func test_fortune_panel_closes_before_the_throw() -> void:
	var p: FortunePanel = _fortune_panel()
	var closed: Array[int] = [0]
	p.closed.connect(func() -> void: closed[0] += 1)
	await get_tree().process_frame
	assert_bool(p.request_close()).is_true()
	assert_int(closed[0]).is_equal(1)


func test_fortune_panel_cannot_close_while_the_die_tumbles() -> void:
	var p: FortunePanel = _fortune_panel()
	var closed: Array[int] = [0]
	p.closed.connect(func() -> void: closed[0] += 1)
	await get_tree().process_frame
	p.throw_now()
	assert_bool(p.close_rules.busy).is_true()
	assert_bool(p.request_close()).is_false()
	assert_int(closed[0]).is_equal(0)
	p.skip_tumble()
	await get_tree().process_frame
	assert_bool(p.close_rules.busy).is_false()
	assert_bool(p.request_close()).is_true()
	assert_int(closed[0]).is_equal(1)
