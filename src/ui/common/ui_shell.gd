class_name UiShell
extends RefCounted
## Installs the UI's persistent overlays on the SceneRouter shell, once:
## [ToastLayer], [Fader], [BackRouter] (the phone's back gesture as Esc) and, in debug builds, [UiShot] when
## [code]--shot=[/code] is on the command line. Safe to call from every
## screen's composition root (title, HUD, menus); only the first call adds
## anything. The first call also applies the Text size setting to the shared
## theme. Boot should call it right after loading the save so boot toasts show.
## [codeblock]
## UiShell.install(SceneRouter)
## [/codeblock]

const TOAST_NAME: StringName = &"UiToastLayer"
const FADER_NAME: StringName = &"UiFader"
const SHOT_NAME: StringName = &"UiShot"
const BACK_NAME: StringName = &"UiBackRouter"
const THEME_PATH: String = "res://assets/ui/theme.tres"


## Adds the overlays to [param router] (the SceneRouter autoload) if missing.
static func install(router: Node) -> void:
	if router == null:
		return
	if not router.has_node(NodePath(TOAST_NAME)):
		# First install: size the shared theme's text to the Text size setting.
		AccessibilityApplier.new(load(THEME_PATH) as Theme).apply(Profile.data.effective_settings())
		var toasts := ToastLayer.new()
		toasts.name = TOAST_NAME
		router.add_child(toasts)
	if not router.has_node(NodePath(FADER_NAME)):
		var fader := Fader.new()
		fader.name = FADER_NAME
		router.add_child(fader)
	if not router.has_node(NodePath(BACK_NAME)):
		var back := BackRouter.new()
		back.name = BACK_NAME
		router.add_child(back)
	if OS.is_debug_build() and not router.has_node(NodePath(SHOT_NAME)):
		var shot := UiShot.new()
		shot.name = SHOT_NAME
		if shot.configure(OS.get_cmdline_user_args()):
			router.add_child(shot)
		else:
			shot.free()
