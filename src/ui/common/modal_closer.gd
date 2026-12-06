class_name ModalCloser
extends Control
## One place for how every modal panel closes (owner bug, 2026-12-06: on a
## phone Ysolde's Fortune panel could not be closed, because it only closed
## on Esc). Attach one to a panel and it gives the panel:
##
## - a corner close button ([ModalCloseButton]) at least 44 CSS px square on
##   the smallest supported screen, disabled while [member CloseRules.busy];
## - a tap outside the panel's frame that closes it, where that is safe, or
##   nudges the required action, where a choice must be made;
## - cancel (Esc, gamepad B) and the phone's back gesture, which
##   [BackRouter] turns into Esc.
##
## Only the topmost open closer acts, so a confirm dialog over the pause menu
## closes first. The panel keeps its own close function; the closer calls it.
## [codeblock]
## _closer = ModalCloser.attach(self, _frame, dismiss)
## _closer.rules.busy = true    # the die is tumbling: the button greys out
## [/codeblock]

## Emitted when a close attempt was refused and the required action pulsed.
signal nudged

## Every closer in the tree, oldest first.
static var _open: Array = []

## The rules this closer follows (shared with the panel that owns it).
var rules: CloseRules
## The panel's visible frame: taps inside it are the panel's own.
var frame: Control
## Called to close the panel (the panel's own close function).
var on_close: Callable
## False when the panel handles ui_cancel itself and calls
## [method request_close] from there.
var handle_cancel: bool = true
## Controls pulsed by a nudge. Empty: every enabled button in the frame.
var nudge_targets: Array[Control] = []
## Where a tap counts as inside the panel when the frame is the whole screen
## (a row of choice cards). Empty: the frame itself.
var hit_controls: Array[Control] = []
## The corner button.
var button: ModalCloseButton

var _ui: Dictionary = {}
var _hit: int = 50
var _inset: float = 6.0
var _gesture: CloseRules.Action = CloseRules.Action.PASS
var _gesture_frame: int = -1
var _closed_in_gesture: bool = false


## Adds a closer to [param host] for the panel drawn in [param frame].
## [param on_close] closes the panel; [param p_rules] defaults to a panel
## the player may leave by tapping outside it. Attach it last, to a host that
## is not a container, so the button draws over the frame.
static func attach(host: Node, p_frame: Control, p_on_close: Callable, p_rules: CloseRules = null) -> ModalCloser:
	if host is Container:
		push_error("ModalCloser: attach to a non-container host, not %s" % host.name)
	var c := ModalCloser.new()
	c.frame = p_frame
	c.on_close = p_on_close
	c.rules = p_rules if p_rules != null else CloseRules.new()
	host.add_child(c)
	return c


## The topmost closer that can act now, or null when no modal is open.
static func top() -> ModalCloser:
	var best: ModalCloser = null
	var best_layer: int = -2147483648
	for i: int in _open.size():
		var c: ModalCloser = _open[i] as ModalCloser
		if c == null or not is_instance_valid(c) or not c.is_active():
			continue
		var layer: int = c._layer()
		if layer >= best_layer:
			best_layer = layer
			best = c
	return best


func _init() -> void:
	name = &"ModalCloser"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if rules == null:
		rules = CloseRules.new()


func _ready() -> void:
	_ui = _read_ui()
	var cfg: Dictionary = _ui.get("close_button", {}) if _ui.get("close_button", {}) is Dictionary else {}
	var screen: Variant = cfg.get("min_screen_css", [568, 320])
	var min_screen := Vector2(568, 320)
	if screen is Array and (screen as Array).size() == 2:
		min_screen = Vector2(float(screen[0]), float(screen[1]))
	_hit = CloseRules.hit_px(float(_ui.get("touch_min_target_css", 44)), min_screen, Vector2(640, 360))
	_inset = float(cfg.get("corner_inset_px", 6))
	button = ModalCloseButton.new()
	button.disc_px = int(cfg.get("disc_px", 24))
	button.set_hit(_hit)
	button.pressed.connect(func() -> void: request_close(CloseRules.Source.BUTTON))
	add_child(button)
	rules.changed.connect(_sync)
	_sync()
	_place()


func _enter_tree() -> void:
	if not _open.has(self):
		_open.append(self)


func _exit_tree() -> void:
	_open.erase(self)


## True when this closer's panel is on screen and running.
func is_active() -> bool:
	if not is_inside_tree() or not can_process():
		return false
	if frame == null or not is_instance_valid(frame) or not frame.is_visible_in_tree():
		return false
	return is_visible_in_tree()


## True when this is the closer that acts on input now.
func is_top() -> bool:
	return ModalCloser.top() == self


## Tries to close the panel as [param source] would; returns true when it
## closed. Refused attempts nudge the required action.
func request_close(source: CloseRules.Source = CloseRules.Source.BUTTON) -> bool:
	var action: CloseRules.Action = rules.decide(source, false)
	match action:
		CloseRules.Action.CLOSE:
			if on_close.is_valid():
				on_close.call()
			return true
		CloseRules.Action.NUDGE:
			nudge()
		CloseRules.Action.BLOCK:
			var only: Array[Control] = [button]
			_pulse(only, false)
	return false


## Draws the eye to what the panel needs: pulses [member nudge_targets] (or
## the frame's enabled buttons) and plays the refusal cue.
func nudge() -> void:
	var targets: Array[Control] = []
	for c: Control in nudge_targets:
		if is_instance_valid(c) and c.is_visible_in_tree():
			targets.append(c)
	if targets.is_empty() and frame != null and is_instance_valid(frame):
		_buttons_in(frame, targets)
	_pulse(targets, true)
	AudioDirector.play_sfx(&"ui_denied")
	nudged.emit()


func _process(_delta: float) -> void:
	_place()


func _place() -> void:
	if frame == null or not is_instance_valid(frame) or button == null:
		return
	# Only the topmost panel shows its button, so a confirm dialog over the
	# pause menu has one close button on screen, not two.
	var show_it: bool = rules.shows_button() and frame.is_visible_in_tree() and is_top()
	button.visible = show_it
	if not show_it:
		return
	# The disc straddles the frame's top-right corner, like a tag on a sign;
	# the hit area stays fully on screen. Worked in canvas px, then made local.
	var view: Rect2 = get_viewport_rect()
	var corner: Vector2 = frame.get_global_transform() * Vector2(frame.size.x, 0.0)
	var r: float = floorf(button.disc_px / 2.0)
	var centre: Vector2 = corner + Vector2(-r + _inset, r - _inset)
	var half: float = _hit / 2.0
	centre.x = clampf(centre.x, half, view.size.x - half)
	centre.y = clampf(centre.y, half, view.size.y - half)
	button.position = (get_global_transform().affine_inverse() * (centre - Vector2(half, half))).round()


func _sync() -> void:
	if button == null:
		return
	button.disabled = not rules.button_enabled()
	button.tooltip_text = tr("Close") if rules.button_enabled() else tr("Not yet")
	button.queue_redraw()
	_place()


func _unhandled_input(event: InputEvent) -> void:
	if not handle_cancel or not event.is_action_pressed(&"ui_cancel") or event.is_echo():
		return
	if not is_top():
		return
	# A panel that must be answered never swallows the pause key: the player
	# can still pause (and save and quit) with a choice on screen.
	if not rules.closable and InputMap.has_action(&"pause") and event.is_action_pressed(&"pause"):
		return
	get_viewport().set_input_as_handled()
	request_close(CloseRules.Source.CANCEL)


# Taps are read before the GUI so a tap on the dimmed backdrop (which stops
# the mouse) still counts as outside the frame. A finger arrives twice, as a
# touch and as the emulated mouse press, in the same frame: one gesture.
func _input(event: InputEvent) -> void:
	var pointer: bool = event is InputEventScreenTouch and (event as InputEventScreenTouch).index == 0
	pointer = pointer or (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if not pointer:
		return
	var pressed: bool = event.is_pressed()
	var frame_no: int = Engine.get_process_frames()
	if pressed:
		if frame_no != _gesture_frame:
			_gesture_frame = frame_no
			_closed_in_gesture = false
			_gesture = CloseRules.Action.PASS
			if is_top():
				var at: Vector2 = (event as InputEventMouseButton).position if event is InputEventMouseButton else (event as InputEventScreenTouch).position
				_gesture = rules.decide(CloseRules.Source.TAP, _is_inside(at))
				if _gesture == CloseRules.Action.NUDGE:
					nudge()
		if _gesture != CloseRules.Action.PASS:
			get_viewport().set_input_as_handled()
		return
	if _gesture == CloseRules.Action.PASS:
		return
	get_viewport().set_input_as_handled()
	if _gesture == CloseRules.Action.CLOSE and not _closed_in_gesture:
		_closed_in_gesture = true
		request_close(CloseRules.Source.TAP)


## True when [param at] (viewport px) lands on the frame or the close button.
func _is_inside(at: Vector2) -> bool:
	if not hit_controls.is_empty():
		for c: Control in hit_controls:
			if is_instance_valid(c) and c.is_visible_in_tree() and _hits(c, at):
				return true
	elif frame != null and is_instance_valid(frame) and _hits(frame, at):
		return true
	return button != null and button.visible and _hits(button, at)


static func _hits(c: Control, at: Vector2) -> bool:
	var local: Vector2 = c.get_global_transform_with_canvas().affine_inverse() * at
	return Rect2(Vector2.ZERO, c.size).has_point(local)


func _layer() -> int:
	var n: Node = get_parent()
	while n != null:
		if n is CanvasLayer:
			return (n as CanvasLayer).layer
		n = n.get_parent()
	return 0


func _pulse(targets: Array[Control], flash: bool) -> void:
	var cfg: Dictionary = _ui.get("close_button", {}) if _ui.get("close_button", {}) is Dictionary else {}
	var k: float = float(cfg.get("nudge_scale", 1.06))
	var secs: float = float(cfg.get("nudge_s", 0.2))
	for c: Control in targets:
		if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		c.pivot_offset = (c.size / 2.0).round()
		var t: Tween = c.create_tween()
		t.tween_property(c, "scale", Vector2(k, k), secs * 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(c, "scale", Vector2.ONE, secs * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		if flash and not _reduce_flashing():
			var m: Color = c.modulate
			var f: Tween = c.create_tween()
			f.tween_property(c, "modulate", Color(m.r * 1.35, m.g * 1.35, m.b * 1.35, m.a), secs * 0.4)
			f.tween_property(c, "modulate", m, secs * 0.6)


static func _buttons_in(n: Node, out: Array[Control], cap: int = 6) -> Array[Control]:
	for c: Node in n.get_children():
		if out.size() >= cap:
			break
		if c is BaseButton and not (c as BaseButton).disabled and (c as Control).is_visible_in_tree():
			out.append(c as Control)
		else:
			_buttons_in(c, out, cap)
	return out


func _reduce_flashing() -> bool:
	var settings: Dictionary = Profile.data.effective_settings() if Profile != null and Profile.data != null else {}
	return AccessibilityApplier.reduce_flashing(settings)


func _read_ui() -> Dictionary:
	if GameData == null or GameData.db == null or not GameData.db.balance_sections().has("ui"):
		return {}
	return GameData.db.balance("ui")
