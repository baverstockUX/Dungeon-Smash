extends Node
## Autoload `SceneRouter` (7 of 8): changes scenes by id with a fade, and hosts
## the persistent presentation shell (architecture section 6.2).
##
## [method go] fades to black over [member fade_s], frees the old scene,
## instantiates the new one, waits one frame and fades back in. Scene changes
## carry no parameters: state passes only through RunState and Profile. While
## fading, the tree is paused and the fader swallows mouse and touch, and every
## gameplay action is released, so input cannot leak across scenes.
##
## An id whose scene file does not exist yet (or an unknown id) shows a
## [PlaceholderScene] with a "Back to title" button instead of crashing.
##
## The shell also owns things that must outlive scenes:
## [member input_service] (device class tracking for prompts and touch) and
## persistent overlays added with [method add_overlay] (the debug data error
## overlay). It owns no game state.
##
## Usage:
## [codeblock]
## SceneRouter.go(&"run_map")
## await SceneRouter.scene_changed
## var scheme: StringName = SceneRouter.input_service.scheme
## [/codeblock]

## A transition began towards [param id].
signal transition_started(id: StringName)
## The new scene for [param id] is in the tree and the fade-in has started.
signal scene_changed(id: StringName)

## Fade duration in seconds for each half of the transition. Boot sets it from
## balance.ui.scene_fade_s.
var fade_s: float = 0.25
## The scene table.
var catalogue: SceneCatalogue = SceneCatalogue.new()
## Bindings and active device class. Boot applies controls.json to it.
var input_service: InputService = InputService.new()

var _current_id: StringName = &"boot"
var _transitioning: bool = false
var _shell: CanvasLayer
var _fader: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shell = CanvasLayer.new()
	_shell.name = "FaderLayer"
	_shell.layer = 100
	add_child(_shell)
	_fader = ColorRect.new()
	_fader.name = "Fader"
	_fader.color = Color(0, 0, 0, 0)
	_fader.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shell.add_child(_fader)
	input_service.scheme_changed.connect(func(s: StringName) -> void: Bus.input_scheme_changed.emit(s))
	# Debug builds only: `-- --autoplay` attaches the QA bot that plays whole
	# nights (src/debug/autoplay_bot.gd). Loaded by path so release exports
	# never compile it into the shell.
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--autoplay"):
		var bot_script: Script = load("res://src/debug/autoplay_bot.gd") as Script
		if bot_script != null:
			var bot: Node = bot_script.new() as Node
			bot.name = "AutoplayBot"
			add_child(bot)


func _input(event: InputEvent) -> void:
	input_service.observe(event)


## The id of the scene on screen (&"boot" at start).
func current_id() -> StringName:
	return _current_id


## True while a transition is running.
func is_transitioning() -> bool:
	return _transitioning


## Routes to scene [param id]. Returns false (and does nothing) while another
## transition runs. Await [signal scene_changed] to know when it is on screen.
## [codeblock]
## SceneRouter.go(&"tavern")
## [/codeblock]
func go(id: StringName) -> bool:
	if _transitioning:
		push_warning("SceneRouter: ignoring go(%s) during a transition" % id)
		return false
	_transitioning = true
	_run_transition(id)
	return true


## Adds [param node] to the persistent shell (it survives scene changes).
## Use a CanvasLayer for overlays. Returns the node.
func add_overlay(node: Node) -> Node:
	add_child(node)
	return node


func _run_transition(id: StringName) -> void:
	transition_started.emit(id)
	get_tree().paused = true
	input_service.release_all()
	_fader.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0)
	_swap_scene(id)
	await get_tree().process_frame
	# Every scene starts unpaused; pause menus are children of their scene.
	get_tree().paused = false
	scene_changed.emit(id)
	await _fade_to(0.0)
	_fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transitioning = false


func _fade_to(alpha: float) -> void:
	if fade_s <= 0.0:
		_fader.color.a = alpha
		return
	var tween: Tween = create_tween()
	tween.tween_property(_fader, "color:a", alpha, fade_s)
	await tween.finished


func _swap_scene(id: StringName) -> void:
	var tree: SceneTree = get_tree()
	var old: Node = tree.current_scene
	if old != null:
		tree.root.remove_child(old)
		old.queue_free()
	var next: Node = _instantiate(id)
	tree.root.add_child(next)
	tree.current_scene = next
	_current_id = id


func _instantiate(id: StringName) -> Node:
	var path: String = catalogue.path(id)
	if path.is_empty():
		push_error("SceneRouter: unknown scene id '%s'" % id)
		return PlaceholderScene.create(id, "")
	if not ResourceLoader.exists(path):
		push_warning("SceneRouter: scene '%s' not built yet (%s); showing a placeholder" % [id, path])
		return PlaceholderScene.create(id, path)
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		push_error("SceneRouter: %s is not a PackedScene" % path)
		return PlaceholderScene.create(id, path)
	return packed.instantiate()
