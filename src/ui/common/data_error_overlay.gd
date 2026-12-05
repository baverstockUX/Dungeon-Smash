class_name DataErrorOverlay
extends CanvasLayer
## Debug overlay listing data validation errors (game-data.md UI requirements).
##
## Red header "DATA ERRORS (N)", one monospace line per record, scrollable,
## capped at balance.debug.max_errors_shown. F9 toggles it. Boot adds it to
## the SceneRouter shell so it survives scene changes. Debug builds only.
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
var _body: Label
var _panel: PanelContainer


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 8
	_panel.offset_top = 8
	_panel.offset_right = -8
	_panel.offset_bottom = -8
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.85)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_header = Label.new()
	_header.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
	box.add_child(_header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["monospace"])
	_body.add_theme_font_override("font", mono)
	_body.add_theme_font_size_override("font_size", 10)
	scroll.add_child(_body)
	var hint := Label.new()
	hint.text = "F9 hides this list"
	hint.add_theme_font_size_override("font_size", 10)
	box.add_child(hint)


## Fills the list. [param lines] are formatted DataError lines (errors first).
func show_errors(lines: PackedStringArray, error_count: int, max_shown: int = 50) -> void:
	_header.text = "DATA ERRORS (%d)" % error_count
	var shown: PackedStringArray = lines.slice(0, max_shown)
	var text: String = "\n".join(shown)
	if lines.size() > max_shown:
		text += "\n... and %d more (see the log)" % (lines.size() - max_shown)
	_body.text = text
	visible = true


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_F9:
		visible = not visible
		get_viewport().set_input_as_handled()
