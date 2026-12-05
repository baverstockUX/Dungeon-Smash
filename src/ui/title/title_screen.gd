extends Control
## Composition root of the title screen (placeholder; hud-and-menus.md owns
## the final design). Reads Profile, RunState and GameData only.
##
## New night routes to "tavern" (refused in debug builds while data has
## errors, game-data.md rule 5). Continue the night appears only when a run is
## saved and routes to "run_map". Settings is not built yet. Quit is hidden on
## the web build. Bus toasts show in the status line until a ToastLayer exists.

@onready var _new_night: Button = %NewNight
@onready var _continue: Button = %Continue
@onready var _settings: Button = %Settings
@onready var _quit: Button = %Quit
@onready var _status: Label = %Status
@onready var _data_errors: Label = %DataErrors


func _ready() -> void:
	_new_night.pressed.connect(_on_new_night)
	_continue.pressed.connect(_on_continue)
	_settings.pressed.connect(_on_settings)
	_quit.pressed.connect(_on_quit)
	Bus.toast_requested.connect(_show_status)
	_continue.visible = RunState.has_run()
	_quit.visible = not OS.has_feature("web")
	var errors: int = GameData.error_count()
	_data_errors.visible = OS.is_debug_build() and errors > 0
	_data_errors.text = "Data errors: %d" % errors
	_wire_focus()
	(_continue if _continue.visible else _new_night).grab_focus()


func _wire_focus() -> void:
	var buttons: Array[Button] = []
	for b: Button in [_new_night, _continue, _settings, _quit]:
		if b.visible:
			buttons.append(b)
	for i: int in buttons.size():
		var prev: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		var next: Button = buttons[(i + 1) % buttons.size()]
		buttons[i].focus_neighbor_top = buttons[i].get_path_to(prev)
		buttons[i].focus_neighbor_bottom = buttons[i].get_path_to(next)
		buttons[i].focus_previous = buttons[i].get_path_to(prev)
		buttons[i].focus_next = buttons[i].get_path_to(next)


func _on_new_night() -> void:
	if OS.is_debug_build() and GameData.error_count() > 0:
		_show_status("Fix the data errors before starting a night (F9 shows them).")
		return
	SceneRouter.go(&"tavern")


func _on_continue() -> void:
	SceneRouter.go(&"run_map")


func _on_settings() -> void:
	_show_status("Settings are not built yet.")


func _on_quit() -> void:
	get_tree().quit()


func _show_status(text: String) -> void:
	_status.text = text
