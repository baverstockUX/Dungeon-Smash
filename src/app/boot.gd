extends Node
## Composition root of the boot scene (architecture section 6.2): loads data,
## loads the save, applies settings and input, then routes to the title.
##
## Order:
## 1. Register effect handlers (Composition), then load and validate res://data.
##    Debug builds show the DataErrorOverlay when there are errors.
## 2. Push balance-driven values into the shell (fade time, ember cap, input
##    thresholds, setting defaults).
## 3. Build the InputMap from controls.json.
## 4. Load profile.json and run.json, install the UI shell (toasts, fader),
##    then show any recovery notice as a toast.
## 5. Apply settings (display, audio, rebinds), then go to "title" (or, in
##    debug builds, the scene named by [code]-- --route=<id>[/code]).

const OVERLAY_SCENE: PackedScene = preload("res://src/ui/common/data_error_overlay.tscn")

## Messages from the save load, kept for the title screen to show.
var notices: PackedStringArray = PackedStringArray()


func _ready() -> void:
	Composition.register_effects(GameData.effects)
	var errors: int = GameData.load_all()
	var db: GameDb = GameData.db
	if errors > 0 and OS.is_debug_build():
		var overlay: DataErrorOverlay = OVERLAY_SCENE.instantiate()
		SceneRouter.add_overlay(overlay)
		overlay.show_errors(db.error_lines(), errors, db.balance_int("debug", "max_errors_shown", 50))

	SceneRouter.fade_s = db.balance_float("ui", "scene_fade_s", SceneRouter.fade_s)
	Profile.data.ember_cap = db.balance_int("meta", "ember_cap", Profile.data.ember_cap)
	var defaults: Variant = db.balance_value("settings", "defaults", {})
	Profile.data.setting_defaults = defaults if defaults is Dictionary else {}
	AudioDirector.use_data(db)

	var input: InputService = SceneRouter.input_service
	input.default_deadzone = db.balance_float("input", "stick_deadzone", input.default_deadzone)
	input.switch_axis_threshold = db.balance_float("input", "switch_axis_threshold", input.switch_axis_threshold)
	input.mouse_switch_px = db.balance_float("input", "mouse_switch_px", input.mouse_switch_px)
	input.apply_controls(db.controls())

	var report: Dictionary = SaveService.load_all()
	# Toasts, fader and the debug screenshot hook live on the SceneRouter shell.
	# Installed after the save loads (the Text size setting sizes the theme)
	# and before any boot toast is raised, so recovery notices are kept.
	UiShell.install(SceneRouter)
	notices = report["messages"]
	for message: String in notices:
		Bus.toast_requested.emit(message)
		print("Boot notice: ", message)

	SettingsApplier.new(get_window(), AudioDirector, input).apply_all(Profile.data.effective_settings())
	print("Boot: data errors=%d, profile=%s, run=%s, has_run=%s" % [
		errors, SaveStore.Status.keys()[report["profile"]], SaveStore.Status.keys()[report["run"]], RunState.has_run()])
	SceneRouter.go.call_deferred(start_scene(OS.get_cmdline_user_args(), OS.is_debug_build()))


## The first scene: "title", or in debug builds the id given as
## [code]-- --route=<scene_id>[/code] on the command line (for working on one scene).
## [codeblock]
## godot --path . -- --route=tavern
## [/codeblock]
static func start_scene(user_args: PackedStringArray, debug: bool) -> StringName:
	if debug:
		for arg: String in user_args:
			if arg.begins_with("--route="):
				return StringName(arg.trim_prefix("--route="))
	return &"title"
