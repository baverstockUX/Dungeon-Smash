class_name SettingsScreen
extends Control
## The settings screen (hud-and-menus.md rule 10, save-and-settings.md
## Settings). Tabs Gameplay, Display, Audio and Controls; Q and E (or the
## bumpers) change tab. Every change previews at once: it is written to
## [code]Profile.data[/code], applied (display, audio and bindings through
## [SettingsApplier], text size through [AccessibilityApplier]) and announced
## with [code]Bus.settings_changed[/code]. Cancel reverts the tab; Back (or
## cancel, the corner close button, a tap outside the panel or the phone's
## back gesture) keeps everything, saves and closes. Controls opens the
## [RebindScreen]. Works at 640x360, at 150% text, with touch.
## [codeblock]
## var s: SettingsScreen = preload("res://src/ui/menus/settings_screen.tscn").instantiate()
## add_child(s)
## await s.closed
## [/codeblock]

## The player left the screen.
signal closed

const REBIND_SCENE: String = "res://src/ui/menus/rebind_screen.tscn"
const THEME: Theme = preload("res://assets/ui/theme.tres")
## Width of every value control, so the column lines up.
const VALUE_W: int = 170

var model: SettingsModel

var _ui: Dictionary = {}
var _tab: int = 0
var _applier: SettingsApplier
var _access: AccessibilityApplier
var _tabs: TabBar
var _list: VBoxContainer
var _scroll: ScrollContainer
var _cancel: Button
var _back: Button
var _rebind: Button
var _rows: Dictionary = {}   # key -> Control (the value control)
var _sub: Control
var _touch: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = THEME
	_ui = GameData.db.balance("ui") if GameData.db != null else {}
	var ui_defaults: Variant = _ui.get("settings_defaults", {})
	model = SettingsModel.new(Profile.data.effective_settings(), ui_defaults if ui_defaults is Dictionary else {})
	_applier = SettingsApplier.new(get_window(), AudioDirector, SceneRouter.input_service)
	_access = AccessibilityApplier.new(THEME)
	_touch = SceneRouter.input_service.scheme == InputService.SCHEME_TOUCH or DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--touch")
	SceneRouter.input_service.mouse_motion_switches = true
	_build()
	_show_tab(0)


func _unhandled_input(event: InputEvent) -> void:
	if _sub != null:
		return
	if event.is_action_pressed(&"ui_tab_next"):
		_show_tab((_tab + 1) % SettingsModel.TABS.size())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_tab_prev"):
		_show_tab((_tab - 1 + SettingsModel.TABS.size()) % SettingsModel.TABS.size())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_on_back()


# --------------------------------------------------------------- changes

func _change(key: String, v: Variant) -> void:
	if not model.set_value(key, v):
		_refresh_row(key)
		return
	_commit(key)


func _commit(key: String) -> void:
	var v: Variant = model.value(key)
	Profile.data.set_setting(key, v)
	var all: Dictionary = Profile.data.effective_settings()
	match key:
		"display_mode":
			_applier.apply_display(all)
		"pixel_perfect":
			get_window().content_scale_stretch = AccessibilityApplier.content_stretch(v, AccessibilityApplier.project_stretch_mode())
		"volume_master", "volume_music", "volume_sfx", "volume_ambience":
			AudioDirector.set_volume_pct(_bus_for(key), int(v))
			if key != "volume_master":
				AudioDirector.play_sfx(&"ui_tick")
		"text_scale_pct":
			_access.apply(all)
			# Rows size from the text: rebuild the tab after this input event.
			_rebuild_tab.call_deferred(key)
	_refresh_row(key)
	Bus.settings_changed.emit(StringName(key))


# Rebuilds the current tab and puts focus back on [param key]'s control.
func _rebuild_tab(key: String) -> void:
	if not is_inside_tree():
		return
	_show_tab(_tab)
	var ctl: Control = _rows.get(key)
	if ctl != null:
		ctl.grab_focus()


func _bus_for(key: String) -> StringName:
	for bus: StringName in AudioDirector.VOLUME_KEYS:
		if AudioDirector.VOLUME_KEYS[bus] == key:
			return bus
	return &"Master"


func _on_cancel() -> void:
	for key: String in model.revert(SettingsModel.TABS[_tab]):
		_commit(key)
	AudioDirector.play_sfx(&"ui_back")


func _on_back() -> void:
	model.mark_clean()
	SaveService.request_save(&"settings")
	AudioDirector.play_sfx(&"ui_back")
	closed.emit()
	queue_free()


func _on_rebind() -> void:
	var packed: PackedScene = load(REBIND_SCENE)
	var screen: Control = packed.instantiate()
	_sub = screen
	add_child(screen)
	screen.connect(&"closed", func() -> void:
		_sub = null
		_rebind.grab_focus())


# ------------------------------------------------------------------ build

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(UiPalette.INK, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"PanelOak"
	margin.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.theme_type_variation = &"LabelHeading"
	title.text = tr("Settings")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var hint := Label.new()
	hint.theme_type_variation = &"LabelMicro"
	hint.text = tr("Q / E change tab")
	hint.visible = not _touch
	head.add_child(hint)
	_tabs = TabBar.new()
	for tab: StringName in SettingsModel.TABS:
		_tabs.add_tab(tr(SettingsModel.TAB_NAMES[tab]))
	_tabs.focus_mode = Control.FOCUS_NONE
	_tabs.tab_clicked.connect(_show_tab)
	box.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 2)
	_scroll.add_child(_list)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override(&"separation", 6)
	box.add_child(foot)
	_cancel = _footer_button(tr("Cancel"), _on_cancel)
	foot.add_child(_cancel)
	_back = _footer_button(tr("Back"), _on_back)
	foot.add_child(_back)
	# Corner close button and a tap outside the panel do what Back does
	# (keep everything, save, close). Cancel and pause stay handled above.
	var closer: ModalCloser = ModalCloser.attach(self, panel, _on_back)
	closer.handle_cancel = false


func _footer_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.accessibility_name = text
	b.custom_minimum_size = Vector2(80, _row_h())
	b.pressed.connect(cb)
	b.focus_entered.connect(func() -> void: AudioDirector.play_sfx(&"ui_move"))
	return b


func _show_tab(i: int) -> void:
	_tab = i
	_tabs.current_tab = i
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	var desktop: bool = not (OS.has_feature("web") or OS.has_feature("mobile"))
	var focusables: Array = []
	for key: String in SettingsModel.keys_in_tab(SettingsModel.TABS[i], desktop, _touch):
		focusables.append(_add_row(key))
	_rebind = null
	if SettingsModel.TABS[i] == &"controls":
		_rebind = Button.new()
		_rebind.text = tr("Rebind keys and buttons")
		_rebind.accessibility_name = _rebind.text
		_rebind.custom_minimum_size = Vector2(0, _row_h())
		_rebind.pressed.connect(_on_rebind)
		_list.add_child(_rebind)
		focusables.push_front(_rebind)
	focusables.append(_cancel)
	focusables.append(_back)
	var chain: Array[Control] = UiFocus.chain(focusables)
	if not chain.is_empty():
		chain[0].grab_focus()


func _add_row(key: String) -> Control:
	var spec: Dictionary = SettingsModel.spec(key)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, _row_h())
	row.add_theme_constant_override(&"separation", 8)
	_list.add_child(row)
	var label := Label.new()
	label.theme_type_variation = &"LabelBody"
	label.text = tr(spec["label"])
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var ctl: Control
	match spec["kind"]:
		&"slider":
			var holder := HBoxContainer.new()
			holder.add_theme_constant_override(&"separation", 6)
			var slider := HSlider.new()
			slider.min_value = spec["min"]
			slider.max_value = spec["max"]
			slider.step = spec["step"]
			slider.tick_count = int((int(spec["max"]) - int(spec["min"])) / int(spec["step"])) + 1 if int(spec["step"]) >= 25 else 0
			slider.ticks_on_borders = true
			slider.custom_minimum_size = Vector2(128, _row_h())
			slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slider.value = float(model.value(key))
			slider.accessibility_name = label.text
			slider.value_changed.connect(func(v: float) -> void: _change(key, int(v)))
			var value := Label.new()
			value.theme_type_variation = &"LabelBody"
			value.custom_minimum_size = Vector2(36, 0)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			value.text = model.display(key)
			holder.add_child(slider)
			holder.add_child(value)
			row.add_child(holder)
			ctl = slider
		&"toggle":
			var check := CheckButton.new()
			check.button_pressed = bool(model.value(key))
			check.text = model.display(key)
			check.accessibility_name = label.text
			check.custom_minimum_size = Vector2(VALUE_W, _row_h())
			check.toggled.connect(func(on: bool) -> void: _change(key, on))
			row.add_child(check)
			ctl = check
		_:
			var stepper := Button.new()
			stepper.text = "< %s >" % model.display(key)
			stepper.accessibility_name = label.text
			stepper.custom_minimum_size = Vector2(VALUE_W, _row_h())
			stepper.pressed.connect(func() -> void:
				model.step(key, 1)
				_commit(key))
			stepper.gui_input.connect(func(e: InputEvent) -> void: _stepper_input(key, stepper, e))
			row.add_child(stepper)
			ctl = stepper
	ctl.focus_entered.connect(func() -> void: AudioDirector.play_sfx(&"ui_move"))
	_rows[key] = ctl
	return ctl


func _stepper_input(key: String, stepper: Button, e: InputEvent) -> void:
	var dir: int = 0
	if e.is_action_pressed(&"ui_left", true):
		dir = -1
	elif e.is_action_pressed(&"ui_right", true):
		dir = 1
	if dir != 0:
		stepper.accept_event()
		if model.step(key, dir):
			_commit(key)


func _refresh_row(key: String) -> void:
	var ctl: Control = _rows.get(key)
	if ctl == null:
		return
	if ctl is HSlider:
		(ctl as HSlider).set_value_no_signal(float(model.value(key)))
		var value: Label = ctl.get_parent().get_child(1)
		value.text = model.display(key)
	elif ctl is CheckButton:
		(ctl as CheckButton).set_pressed_no_signal(bool(model.value(key)))
		(ctl as CheckButton).text = model.display(key)
	elif ctl is Button:
		(ctl as Button).text = "< %s >" % model.display(key)


# Row height: the body line plus button padding (grows with Text size),
# and on touch at least the 44 CSS px target.
func _row_h() -> int:
	var font: Font = THEME.default_font if THEME.default_font != null else ThemeDB.fallback_font
	var h: int = maxi(20, ceili(font.get_height(THEME.get_font_size(&"font_size", &"Button"))) + 7)
	if not _touch:
		return h
	return maxi(h, UiFormat.touch_target(float(get_window().size.y) / 360.0, float(_ui.get("touch_min_target_css", 44))))
