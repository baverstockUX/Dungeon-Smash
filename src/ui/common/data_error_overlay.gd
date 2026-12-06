class_name DataErrorOverlay
extends CanvasLayer
## Debug overlay listing data validation errors (game-data.md UI requirements).
##
## An oak panel over a dimmed screen: a red "DATA ERRORS (N)" header with a
## cross icon, a one-line summary, then one monospace line per record (errors
## in Candle, warnings in Honey), scrollable with keys, pad or wheel, capped at
## balance.debug.max_errors_shown. F9 toggles it. Boot adds it to the
## SceneRouter shell so it survives scene changes. Debug builds only.
##
## Usage:
## [codeblock]
## var overlay: DataErrorOverlay = preload("res://src/ui/common/data_error_overlay.tscn").instantiate()
## SceneRouter.add_overlay(overlay)
## overlay.show_errors(GameData.db.error_lines(), GameData.error_count(), 50)
## [/codeblock]

## Layer above HUD (10) and overlays (20), below the fader (100).
const LAYER: int = 90

var _header: Label
var _summary: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _panel: PanelContainer
var _mono: SystemFont


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = preload("res://assets/ui/theme.tres")
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(UiPalette.INK, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"PanelOak"
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 8
	_panel.offset_top = 8
	_panel.offset_right = -8
	_panel.offset_bottom = -8
	root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 3)
	_panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 4)
	box.add_child(head)
	var icon := PixelIcon.new()
	icon.icon = &"cross"
	head.add_child(icon)
	_header = Label.new()
	_header.theme_type_variation = &"LabelHeading"
	_header.add_theme_color_override(&"font_color", UiPalette.readable_on(UiPalette.EMBER_RED, UiPalette.SOOT))
	head.add_child(_header)
	_summary = Label.new()
	_summary.theme_type_variation = &"LabelMicro"
	box.add_child(_summary)
	var rule := ColorRect.new()
	rule.color = UiPalette.DARK_OAK
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 2)
	_scroll.add_child(_list)
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["monospace"])
	var hint := Label.new()
	hint.theme_type_variation = &"LabelMicro"
	hint.text = "F9 hides this list. Fix the files and press F5 to reload."
	box.add_child(hint)


## Fills the list. [param lines] are formatted DataError lines (errors first).
func show_errors(lines: PackedStringArray, error_count: int, max_shown: int = 50) -> void:
	_header.text = "DATA ERRORS (%d)" % error_count
	var warnings: int = maxi(lines.size() - error_count, 0)
	_summary.text = "%d error%s, %d warning%s. A night cannot start until the errors are fixed." % [
		error_count, "" if error_count == 1 else "s", warnings, "" if warnings == 1 else "s"]
	for c: Node in _list.get_children():
		c.queue_free()
	var shown: PackedStringArray = lines.slice(0, max_shown)
	for line: String in shown:
		_add_line(line, UiPalette.HONEY if line.begins_with("DATA WARNING") else UiPalette.CANDLE)
	if lines.size() > max_shown:
		_add_line("... and %d more (see the log)" % (lines.size() - max_shown), UiPalette.PEWTER)
	visible = true


func _add_line(text: String, colour: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override(&"font", _mono)
	l.add_theme_font_size_override(&"font_size", UiThemeBuilder.role_size(&"micro"))
	l.add_theme_color_override(&"font_color", colour)
	_list.add_child(l)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_F9:
		visible = not visible
		get_viewport().set_input_as_handled()
