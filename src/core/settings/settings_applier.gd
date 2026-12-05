class_name SettingsApplier
extends RefCounted
## Applies profile settings to the engine: window mode, pixel scaling, audio
## volumes and input rebinds (save-and-settings.md Settings, ADR-0001 scaling).
##
## Targets are injected so this stays testable; boot and the settings screen
## pass the real window, the AudioDirector autoload and the InputService.
## Accessibility multipliers (shake, hit-stop, text size) are read on use by
## their owners through [method ProfileData.get_setting], not applied here.
##
## Usage:
## [codeblock]
## var applier := SettingsApplier.new(get_window(), AudioDirector, SceneRouter.input_service)
## applier.apply_all(Profile.data.effective_settings())
## [/codeblock]

var _window: Window
var _audio: Node
var _input: InputService


## Any target may be null and is then skipped.
func _init(window: Window, audio: Node, input: InputService) -> void:
	_window = window
	_audio = audio
	_input = input


## Applies every known key in [param settings].
func apply_all(settings: Dictionary) -> void:
	apply_display(settings)
	if _audio != null and _audio.has_method("apply_settings"):
		_audio.call("apply_settings", settings)
	if _input != null and settings.has("bindings"):
		_input.apply_overrides(settings["bindings"])


## Display mode (desktop only) and scaling. "pixel_perfect" true forces
## integer scaling, false forces fractional, absent keeps the project default
## (integer on desktop, fractional on web, ADR-0001).
func apply_display(settings: Dictionary) -> void:
	if _window == null:
		return
	if settings.get("pixel_perfect") is bool:
		_window.content_scale_stretch = (Window.CONTENT_SCALE_STRETCH_INTEGER if settings["pixel_perfect"]
			else Window.CONTENT_SCALE_STRETCH_FRACTIONAL)
	if OS.has_feature("web") or OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
		return
	var mode: String = str(settings.get("display_mode", "windowed"))
	var want: Window.Mode = Window.MODE_FULLSCREEN if mode == "fullscreen" else Window.MODE_WINDOWED
	if _window.mode != want and not (want == Window.MODE_WINDOWED and _window.mode == Window.MODE_MAXIMIZED):
		_window.mode = want
