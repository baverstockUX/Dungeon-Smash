class_name ToastLayer
extends CanvasLayer
## Short notices from [code]Bus.toast_requested[/code] ("Saved", "Luck full",
## save recovery messages), stacked at the bottom centre on small oak tags.
## Each slides up, stays balance.ui.toast_s, then fades. A persistent overlay:
## [UiShell] adds it to the SceneRouter shell so it survives scene changes.
## Layer 95: above menus (20) and the data overlay (90), below the fader (100).

const LAYER: int = 95

var queue: ToastQueue
var _box: VBoxContainer
var _views: Dictionary = {}   # toast id -> PanelContainer


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ui: Dictionary = GameData.db.balance("ui") if GameData.db != null else {}
	queue = ToastQueue.new(float(ui.get("toast_s", 2.5)), int(ui.get("toast_max_visible", 3)))
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = preload("res://assets/ui/theme.tres")
	add_child(root)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_END
	_box.add_theme_constant_override(&"separation", 3)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_top = -120
	_box.offset_bottom = -56
	_box.offset_left = -200
	_box.offset_right = 200
	root.add_child(_box)
	Bus.toast_requested.connect(show_toast)


## Shows [param text] as a toast (a repeat refreshes the one showing).
func show_toast(text: String) -> void:
	var before: int = queue.items.size()
	var id: int = queue.push(text)
	if id == 0 or _views.has(id):
		return
	if queue.items.size() <= before:
		_drop_missing()
	var tag := PanelContainer.new()
	tag.theme_type_variation = &"PanelTag"
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"LabelBody"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# One line when it fits, wrapped at 380 px otherwise (measured, so it
	# follows the Text size setting).
	var font: Font = _box.get_theme_font(&"font", &"LabelBody")
	var fs: int = _box.get_theme_font_size(&"font_size", &"LabelBody")
	label.custom_minimum_size.x = minf(ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 4.0, 380.0)
	tag.add_child(label)
	_box.add_child(tag)
	_views[id] = tag
	tag.modulate.a = 0.0
	var t: Tween = tag.create_tween()
	t.tween_property(tag, "modulate:a", 1.0, 0.15)
	_drop_missing()


func _process(delta: float) -> void:
	for id: int in queue.tick(delta):
		_fade_out(id)


func _drop_missing() -> void:
	for id: int in _views.keys():
		if not queue.has(id):
			_fade_out(id)


func _fade_out(id: int) -> void:
	var tag: Control = _views.get(id)
	_views.erase(id)
	if tag == null or not is_instance_valid(tag):
		return
	var t: Tween = tag.create_tween()
	t.tween_property(tag, "modulate:a", 0.0, 0.2)
	t.tween_callback(tag.queue_free)
