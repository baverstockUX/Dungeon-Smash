class_name RebindScreen
extends Control
## Key and button rebinding (input-and-controls.md rule 6). Lists every
## gameplay action with two keyboard slots and one gamepad slot. Choosing a
## slot shows "Press a key for Jump. Esc to cancel." for up to
## balance.ui.rebind_timeout_s; a key already used by another action in a
## shared context asks "K is Heavy. Swap them?" with No focused. Delete (or
## the pad's North button) clears a slot unless it is the last one. Reset per
## device. Every change is applied to the InputMap at once, stored in the
## "bindings" setting and saved when the screen closes. Rules live in
## [RebindModel].

## The player left the screen.
signal closed

const THEME: Theme = preload("res://assets/ui/theme.tres")

var model: RebindModel

var _ui: Dictionary = {}
var _svc: InputService
var _list: VBoxContainer
var _message: Label
var _capture: PanelContainer
var _capture_label: Label
var _capture_action: String = ""
var _capture_device: StringName = &""
var _capture_slot: int = 0
var _capture_left: float = 0.0
var _capture_button: Button
var _reset_kb: Button
var _reset_pad: Button
var _back: Button
var _dialog: ConfirmDialog
var _closer: ModalCloser
var _touch: bool = false
var _head_cells: Array[Label] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = THEME
	_ui = GameData.db.balance("ui") if GameData.db != null else {}
	_svc = SceneRouter.input_service
	_touch = _svc.scheme == InputService.SCHEME_TOUCH
	var defaults: Array = []
	for action: String in _svc.actions():
		defaults.append(_svc.default_binding(action))
	model = RebindModel.new(defaults, Profile.data.get_setting("bindings", {}))
	_build()
	_fill()


func _process(delta: float) -> void:
	if _capture_action.is_empty():
		return
	_capture_left -= delta
	_capture_label.text = _capture_prompt()
	if _capture_left <= 0.0:
		_end_capture(tr("No input. Binding unchanged."))


func _input(event: InputEvent) -> void:
	if _capture_action.is_empty():
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.physical_keycode == KEY_ESCAPE:
			_end_capture(tr("Cancelled."))
			return
		if _capture_device == RebindModel.KEYBOARD:
			_try_assign(OS.get_keycode_string(k.physical_keycode))
	elif _capture_device == RebindModel.GAMEPAD:
		var token: String = _pad_token(event)
		if not token.is_empty():
			_try_assign(token)


func _unhandled_input(event: InputEvent) -> void:
	if _dialog != null or not _capture_action.is_empty():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()
		return
	var clear: bool = event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).physical_keycode == KEY_DELETE
	clear = clear or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y)
	if clear:
		var focus: Control = get_viewport().gui_get_focus_owner()
		if focus != null and focus.has_meta(&"slot"):
			get_viewport().set_input_as_handled()
			var slot: Array = focus.get_meta(&"slot")
			var r: Dictionary = model.clear(slot[0], slot[1], slot[2])
			_message.text = r["message"] if not r["ok"] else tr("Cleared.")
			if r["ok"]:
				_apply()
				_refresh_slots()


# ----------------------------------------------------------------- capture

func _begin_capture(action: String, device: StringName, slot: int, button: Button) -> void:
	_capture_action = action
	_capture_device = device
	_capture_slot = slot
	_capture_button = button
	_capture_left = float(_ui.get("rebind_timeout_s", 5.0))
	_capture_label.text = _capture_prompt()
	_capture.visible = true
	if _closer != null:
		_closer.rules.busy = true
	_svc.release_all()


func _capture_prompt() -> String:
	var what: String = tr("a key") if _capture_device == RebindModel.KEYBOARD else tr("a button")
	return tr("Press %s for %s. Esc to cancel. (%d)") % [what, RebindModel.action_name(_capture_action), ceili(maxf(_capture_left, 0.0))]


func _end_capture(message: String) -> void:
	_capture.visible = false
	_capture_action = ""
	if _closer != null:
		_closer.rules.busy = false
	_message.text = message
	if _capture_button != null and is_instance_valid(_capture_button):
		_capture_button.grab_focus()


func _try_assign(input: String) -> void:
	var action: String = _capture_action
	var device: StringName = _capture_device
	var slot: int = _capture_slot
	var r: Dictionary = model.assign(action, device, slot, input)
	_end_capture(r["message"])
	if r["ok"]:
		_apply()
		_refresh_slots()
		return
	if str(r["conflict"]).is_empty():
		return
	_dialog = ConfirmDialog.new()
	add_child(_dialog)
	_dialog.ask(r["message"], tr("Yes, swap"), tr("No"), _row_h())
	var yes: bool = await _dialog.answered
	_dialog = null
	if yes:
		var r2: Dictionary = model.assign(action, device, slot, input, true)
		_message.text = r2["message"]
		_apply()
		_refresh_slots()
	else:
		_message.text = tr("Binding unchanged.")


static func _pad_token(event: InputEvent) -> String:
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		var idx: int = (event as InputEventJoypadButton).button_index
		for name: String in InputService.PAD_BUTTONS:
			if int(InputService.PAD_BUTTONS[name]) == idx:
				return name
		return "button_%d" % idx
	if event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if absf(m.axis_value) < 0.6:
			return ""
		for name: String in InputService.PAD_AXES:
			if int(InputService.PAD_AXES[name]) == m.axis:
				if name.begins_with("trigger"):
					return name + "+"
				return name + ("-" if m.axis_value < 0.0 else "+")
	return ""


# ----------------------------------------------------------------- apply

func _apply() -> void:
	_svc.reset_to_defaults()
	var overrides: Dictionary = model.to_overrides()
	_svc.apply_overrides(overrides)
	Profile.data.set_setting("bindings", overrides)
	Bus.settings_changed.emit(&"bindings")


func _on_reset(device: StringName) -> void:
	model.reset(device)
	_apply()
	_refresh_slots()
	_message.text = tr("Keyboard reset to defaults.") if device == RebindModel.KEYBOARD else tr("Gamepad reset to defaults.")


func _on_back() -> void:
	SaveService.request_save(&"settings")
	AudioDirector.play_sfx(&"ui_back")
	closed.emit()
	queue_free()


# ------------------------------------------------------------------- build

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(UiPalette.INK, 0.85)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"PanelOak"
	margin.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 3)
	panel.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"LabelHeading"
	title.text = tr("Controls")
	box.add_child(title)
	var head := _row_box()
	head.add_child(_cell(tr("Action"), true))
	for text: String in [tr("Key"), tr("Key"), tr("Gamepad")]:
		var c: Label = _cell(text)
		_head_cells.append(c)
		head.add_child(c)
	box.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 1)
	scroll.add_child(_list)
	_message = Label.new()
	_message.theme_type_variation = &"LabelMicro"
	_message.text = tr("Delete or Y clears a slot. Esc always pauses.")
	box.add_child(_message)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override(&"separation", 6)
	box.add_child(foot)
	_reset_kb = _footer(tr("Reset keyboard"), func() -> void: _on_reset(RebindModel.KEYBOARD))
	_reset_pad = _footer(tr("Reset gamepad"), func() -> void: _on_reset(RebindModel.GAMEPAD))
	_back = _footer(tr("Back"), _on_back)
	for b: Button in [_reset_kb, _reset_pad, _back]:
		foot.add_child(b)
	# Corner close button and a tap outside do what Back does; while a key
	# is being captured the button greys out (Esc still cancels the capture).
	_closer = ModalCloser.attach(self, panel, _on_back)
	_closer.handle_cancel = false
	# Capture prompt.
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	_capture = PanelContainer.new()
	_capture.theme_type_variation = &"PanelParchment"
	_capture.visible = false
	centre.add_child(_capture)
	_capture_label = Label.new()
	_capture_label.theme_type_variation = &"LabelInk"
	_capture_label.custom_minimum_size = Vector2(260, 30)
	_capture_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_capture_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_capture_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_capture.add_child(_capture_label)


func _fill() -> void:
	var rows: Array = []
	for action: String in model.actions:
		var row := _row_box()
		row.add_child(_cell(RebindModel.action_name(action), true))
		var slots: Array[Button] = []
		for s: int in RebindModel.KEY_SLOTS:
			slots.append(_slot_button(action, RebindModel.KEYBOARD, s))
		slots.append(_slot_button(action, RebindModel.GAMEPAD, 0))
		for b: Button in slots:
			row.add_child(b)
		_list.add_child(row)
		rows.append(slots)
	# Grid focus: up and down within a column, left and right within a row.
	for r: int in rows.size():
		var slots: Array = rows[r]
		UiFocus.chain(slots, false, false)
		for c: int in slots.size():
			var b: Button = slots[c]
			if r > 0:
				b.focus_neighbor_top = b.get_path_to(rows[r - 1][c])
			if r < rows.size() - 1:
				b.focus_neighbor_bottom = b.get_path_to(rows[r + 1][c])
			else:
				b.focus_neighbor_bottom = b.get_path_to(_back)
	for b: Button in [_reset_kb, _reset_pad, _back]:
		if not rows.is_empty():
			b.focus_neighbor_top = b.get_path_to(rows[rows.size() - 1][0])
	UiFocus.chain([_reset_kb, _reset_pad, _back], false)
	if not rows.is_empty():
		(rows[0][0] as Button).grab_focus()
	else:
		_back.grab_focus()
	_refresh_slots()


func _refresh_slots() -> void:
	var widest: float = 0.0
	var font: Font = THEME.default_font if THEME.default_font != null else ThemeDB.fallback_font
	var fs: int = THEME.get_font_size(&"font_size", &"ButtonSmall")
	for row: Node in _list.get_children():
		for c: Node in row.get_children():
			if c.has_meta(&"slot"):
				var slot: Array = c.get_meta(&"slot")
				var text: String = model.slot_text(slot[0], slot[1], slot[2])
				(c as Button).text = text if not text.is_empty() else "-"
				widest = maxf(widest, font.get_string_size((c as Button).text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	# Columns grow with the longest binding (Text size 150%: "D-pad right").
	var col_w: float = slot_width(widest)
	for row: Node in _list.get_children():
		for c: Node in row.get_children():
			if c.has_meta(&"slot"):
				(c as Control).custom_minimum_size.x = col_w
	for c: Label in _head_cells:
		c.custom_minimum_size.x = col_w


## Width of a binding column for a widest label of [param text_w] px:
## at least 96, text plus 16 px of button padding, at most 150.
static func slot_width(text_w: float) -> float:
	return clampf(ceilf(text_w) + 16.0, 96.0, 150.0)


func _slot_button(action: String, device: StringName, slot: int) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"ButtonSmall"
	b.custom_minimum_size = Vector2(96, _row_h())
	b.clip_text = true
	b.set_meta(&"slot", [action, device, slot])
	b.accessibility_name = "%s %s %d" % [RebindModel.action_name(action), String(device), slot + 1]
	b.pressed.connect(func() -> void: _begin_capture(action, device, slot, b))
	b.focus_entered.connect(func() -> void: AudioDirector.play_sfx(&"ui_move"))
	return b


func _row_box() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	return row


func _cell(text: String, expand: bool = false) -> Label:
	var l := Label.new()
	l.theme_type_variation = &"LabelBody" if expand else &"LabelMicro"
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.custom_minimum_size = Vector2(96, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _footer(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.accessibility_name = text
	b.custom_minimum_size = Vector2(0, _row_h())
	b.pressed.connect(cb)
	return b


func _row_h() -> int:
	if not _touch:
		return 16
	return maxi(20, UiFormat.touch_target(float(get_window().size.y) / 360.0, float(_ui.get("touch_min_target_css", 44))))
