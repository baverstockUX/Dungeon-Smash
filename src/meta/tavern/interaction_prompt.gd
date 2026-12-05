class_name InteractionPrompt
extends Node2D
## The floating "[E] Talk to Mara" prompt above a tavern station
## (tavern-hub.md, Interaction). Shows the device's glyph for the interact
## action, fades in when the Newcomer is in range and can be tapped or
## clicked (touch and mouse players).

## The prompt was tapped or clicked.
signal tapped

const P = preload("res://src/meta/tavern/tavern_palette.gd")

var _button: Button
var _glyph: String = "E"
var _verb: String = ""
var _shown: bool = false
var _tween: Tween


func _ready() -> void:
	_button = Button.new()
	_button.flat = true
	_button.focus_mode = Control.FOCUS_NONE
	_button.add_theme_font_size_override("font_size", 10)
	_button.add_theme_color_override("font_color", P.N8)
	_button.add_theme_color_override("font_hover_color", P.H6)
	_button.add_theme_color_override("font_pressed_color", P.H5)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(P.N1, 0.82)
	style.border_color = P.W3
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	for st: String in ["normal", "hover", "pressed", "focus"]:
		_button.add_theme_stylebox_override(st, style)
	_button.pressed.connect(func() -> void: tapped.emit())
	add_child(_button)
	modulate.a = 0.0
	visible = false


## Sets the text ("Talk to Mara") and the device glyph ("E", "A", "Tap").
func set_text(verb: String, glyph: String) -> void:
	if verb == _verb and glyph == _glyph:
		return
	_verb = verb
	_glyph = glyph
	_button.text = "[%s] %s" % [glyph, verb] if not glyph.is_empty() else verb
	_button.tooltip_text = verb
	_button.reset_size()
	_button.position = Vector2(-roundf(_button.size.x / 2.0), -_button.size.y)


## Fades the prompt in or out.
func show_prompt(on: bool) -> void:
	if on == _shown:
		return
	_shown = on
	if _tween != null:
		_tween.kill()
	visible = true
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0 if on else 0.0, 0.12)
	if not on:
		_tween.tween_callback(func() -> void: visible = false)
