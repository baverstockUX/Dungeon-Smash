class_name PauseMenu
extends CanvasLayer
## The pause menu (hud-and-menus.md rule 9; Tobin's Ledger look, art bible 7).
## Instance it once in any gameplay scene; it listens for the [code]pause[/code]
## action itself, and also opens on window focus loss (when "Pause on focus
## loss" is on) and on a gamepad disconnect.
##
## Closes (resumes) on cancel, the corner close button, a tap outside the
## ledger page and the phone's back gesture ([ModalCloser]).
## Items: Resume (default focus), Settings, Abandon night (only during a run;
## confirmed with "Keep playing" focused, then [code]RunState.flow.abandon()[/code]),
## Save and quit (back to the title; the night resumes at the start of this
## room because runs save per node).
## [codeblock]
## add_child(preload("res://src/ui/menus/pause_menu.tscn").instantiate())
## [/codeblock]

## Emitted when the menu opens and closes.
signal opened
signal closed

const LAYER: int = 20
const SETTINGS_SCENE: String = "res://src/ui/menus/settings_screen.tscn"

## True while the menu (or a screen it opened) is showing.
var is_open: bool = false
## Set false to stop focus loss and pad disconnects opening the menu.
var auto_open: bool = true

var _ui: Dictionary = {}
var _was_paused: bool = false
var _root: Control
var _dim: ColorRect
var _panel: PanelContainer
var _menu: VBoxContainer
var _where: Label
var _resume: Button
var _settings: Button
var _abandon: Button
var _quit: Button
var _sub: Control
var _toggled_frame: int = -1
var _event_frame: int = -1


## Adds a pause menu to [param host] (a gameplay scene's root) and returns
## it. One line in each scene's composition root:
## [codeblock]
## PauseMenu.attach(self)
## [/codeblock]
static func attach(host: Node) -> PauseMenu:
	var menu: PauseMenu = (load("res://src/ui/menus/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	host.add_child(menu)
	return menu


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ui = GameData.db.balance("ui") if GameData.db != null else {}
	UiShell.install(SceneRouter)
	_build()
	visible = false
	Input.joy_connection_changed.connect(_on_joy_changed)


## Opens the menu and pauses the game. Does nothing during a scene change.
func open() -> void:
	if is_open or SceneRouter.is_transitioning():
		return
	is_open = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	SceneRouter.input_service.release_all()
	SceneRouter.input_service.mouse_motion_switches = true
	_abandon.visible = RunState.has_run()
	_quit.text = tr("Save and quit") if RunState.has_run() else tr("Quit to title")
	_where.text = _where_text()
	UiFocus.chain([_resume, _settings, _abandon, _quit])
	visible = true
	_panel.pivot_offset = Vector2(roundf(_panel.size.x / 2.0), 0)
	_panel.scale = Vector2(1, 0)
	_dim.modulate.a = 0.0
	var t: Tween = create_tween()
	t.tween_property(_panel, "scale:y", 1.0, float(_ui.get("panel_swing_s", 0.14))).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_dim, "modulate:a", 1.0, 0.12)
	_resume.grab_focus()
	AudioDirector.play_sfx(&"ui_open")
	opened.emit()


## Closes the menu and restores the pause state it found.
func close() -> void:
	if not is_open:
		return
	if _sub != null and is_instance_valid(_sub):
		_sub.queue_free()
		_sub = null
	is_open = false
	visible = false
	get_tree().paused = _was_paused
	AudioDirector.play_sfx(&"ui_back")
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_toggle()
	elif is_open and _sub == null and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


# The touch pause button presses the action without an input event
# (TouchControls uses Input.action_press), so it is polled here. A key or pad
# press arrives as an event as well, and another panel may have used it
# (Esc closing a dialog): presses seen as events are never polled.
func _input(event: InputEvent) -> void:
	if InputMap.has_action(&"pause") and event.is_action_pressed(&"pause"):
		_event_frame = Engine.get_process_frames()


func _process(_delta: float) -> void:
	if not InputMap.has_action(&"pause") or not Input.is_action_just_pressed(&"pause"):
		return
	if _event_frame != Engine.get_process_frames():
		_toggle()


func _toggle() -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _toggled_frame:
		return
	_toggled_frame = frame
	if not is_open:
		if not get_tree().paused:
			open()
	elif _sub == null:
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and auto_open and not is_open and not get_tree().paused:
		if bool(Profile.data.get_setting("pause_on_focus_loss", true)):
			open()


func _on_joy_changed(_device: int, connected: bool) -> void:
	if not connected and auto_open and not is_open and not get_tree().paused:
		open()


func _on_settings() -> void:
	var packed: PackedScene = load(SETTINGS_SCENE)
	var screen: Control = packed.instantiate()
	_sub = screen
	_root.add_child(screen)
	_panel.visible = false
	screen.connect(&"closed", func() -> void:
		_sub = null
		_panel.visible = true
		_settings.grab_focus())


func _on_abandon() -> void:
	var d := ConfirmDialog.new()
	_root.add_child(d)
	_sub = d
	d.ask(tr("Abandon this night? It ends as if you fell. You keep your Embers."), tr("Abandon night"), tr("Keep playing"), _touch_h())
	var yes: bool = await d.answered
	_sub = null
	if not yes:
		_abandon.grab_focus()
		return
	close()
	RunState.flow.abandon()


func _on_quit() -> void:
	if RunState.has_run():
		Bus.toast_requested.emit(tr("Your night resumes at the start of this room."))
	is_open = false
	SceneRouter.go(&"title")


func _where_text() -> String:
	if not RunState.has_run():
		return ""
	var run: RunData = RunState.data
	return UiFormat.act_row(run.act, run.row)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = preload("res://assets/ui/theme.tres")
	add_child(_root)
	_dim = ColorRect.new()
	_dim.color = Color(UiPalette.INK, float(_ui.get("pause_dim_alpha", 0.6)))
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(centre)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"PanelParchment"
	_panel.custom_minimum_size = Vector2(200, 0)
	centre.add_child(_panel)
	UiFit.keep_on_screen(_panel)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override(&"separation", 5)
	_panel.add_child(_menu)
	var title := Label.new()
	title.theme_type_variation = &"LabelHeading"
	title.text = tr("Paused")
	title.add_theme_color_override(&"font_color", UiPalette.CHAR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(title)
	_where = Label.new()
	_where.theme_type_variation = &"LabelMicro"
	_where.add_theme_color_override(&"font_color", UiPalette.DARK_OAK)
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(_where)
	var rule := ColorRect.new()
	rule.color = UiPalette.TAN
	rule.custom_minimum_size = Vector2(0, 1)
	_menu.add_child(rule)
	_resume = _item(tr("Resume"), close)
	_settings = _item(tr("Settings"), _on_settings)
	_abandon = _item(tr("Abandon night"), _on_abandon)
	_abandon.theme_type_variation = &"ButtonDanger"
	_quit = _item(tr("Save and quit"), _on_quit)
	# Corner close button, a tap outside the ledger and the back gesture all
	# resume (Resume is always safe).
	ModalCloser.attach(_root, _panel, close)


func _item(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.accessibility_name = text
	b.custom_minimum_size = Vector2(180, _touch_h())
	b.pressed.connect(cb)
	b.focus_entered.connect(func() -> void: AudioDirector.play_sfx(&"ui_move"))
	_menu.add_child(b)
	return b


func _touch_h() -> int:
	if SceneRouter.input_service.scheme != InputService.SCHEME_TOUCH:
		return 20
	return maxi(20, UiFormat.touch_target(float(get_window().size.y) / 360.0, float(_ui.get("touch_min_target_css", 44))))
