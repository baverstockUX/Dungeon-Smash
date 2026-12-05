class_name Fader
extends CanvasLayer
## Scene-transition dressing over the SceneRouter's black fade: while a
## transition runs, a small Bone d20 tumbles by a candle in the bottom right
## corner so a slow load reads as "pouring", not as a freeze. Layer 101, just
## above the router's fader (100). Added once by [UiShell].

const LAYER: int = 101

var _die: D20Glyph
var _t: float = 0.0
var _active: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_die = D20Glyph.new()
	_die.die_size = 24
	_die.face = 20
	_die.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_die.position = Vector2(640 - 34, 360 - 34)
	_die.modulate.a = 0.0
	root.add_child(_die)
	SceneRouter.transition_started.connect(func(_id: StringName) -> void: _begin())
	SceneRouter.scene_changed.connect(func(_id: StringName) -> void: _end())


func _begin() -> void:
	_active = true
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_die.position = (vp - Vector2(34, 34)).floor()
	var tw: Tween = create_tween()
	tw.tween_property(_die, "modulate:a", 1.0, SceneRouter.fade_s)


func _end() -> void:
	_active = false
	var tw: Tween = create_tween()
	tw.tween_property(_die, "modulate:a", 0.0, SceneRouter.fade_s)


func _process(delta: float) -> void:
	if not _active and _die.modulate.a <= 0.0:
		return
	_t += delta
	# Eight tumble frames at 50 ms (art bible 7), faces from a fixed cycle.
	var frame: int = int(_t / 0.05)
	_die.face = (frame * 7) % 20 + 1
	_die.squash_px = 1 if frame % 8 == 7 else 0
