class_name InteractionPrompt
extends Node2D
## The floating "[E] Talk to Mara" prompt above a tavern station
## (tavern-hub.md, Interaction). Shows the device's glyph for the interact
## action ("E", "Up", or "Tap" on a touchscreen) and fades in over the station
## the Newcomer can use. On touch it also shows over the nearest station that
## is still a walk away, a little dimmer, so a player can read what a tap will
## do before making it.
##
## The prompt takes no input itself: [TavernView] hit-tests taps against the
## station's body and this prompt's [method rect] together, so one finger
## path serves the figure and its label alike.
##
## The label is drawn on its own camera-following [CanvasLayer], so the
## room's night CanvasModulate and firelight never dim it to grey: it reads at
## full Candle like the rest of the UI while still sitting over its station.

const P = preload("res://src/meta/tavern/tavern_palette.gd")
## Opacity of a prompt over a station that is a walk away (touch only): dim
## enough to read as "not here yet", bright enough to stay legible.
const FAR_ALPHA: float = 0.85

var _panel: PanelContainer
var _label: Label
var _glyph: String = "E"
var _verb: String = ""
var _shown: bool = false
var _alpha: float = 1.0
var _tween: Tween
var _pulse: Tween
## Canvas layer (follows the camera) that holds the visible label.
var _layer: CanvasLayer
## Mirrors this node's position, scale and opacity on [member _layer].
var _anchor: Node2D


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(P.N1, 0.82)
	style.border_color = P.W3
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	_panel.add_theme_stylebox_override("panel", style)
	_layer = CanvasLayer.new()
	_layer.layer = 1
	_layer.follow_viewport_enabled = true
	add_child(_layer)
	_anchor = Node2D.new()
	_layer.add_child(_anchor)
	_anchor.add_child(_panel)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# HUD role size at the player's Text size, Candle with the world-text
	# outline: the prompt floats over lamplit tables and bright windows.
	UiThemeBuilder.style_world_label(_label, &"hud", UiPalette.readable_on(UiPalette.CANDLE, P.N1))
	_panel.add_child(_label)
	modulate.a = 0.0
	visible = false
	_sync()


func _process(_delta: float) -> void:
	_sync()


## Copies this node's world placement, scale and fade to the label's layer
## (a CanvasLayer does not inherit them from its parent).
func _sync() -> void:
	if _layer == null:
		return
	_layer.visible = is_visible_in_tree()
	_anchor.global_position = global_position
	_anchor.scale = scale
	_anchor.modulate = modulate


## Sets the text ("Talk to Mara") and the device glyph ("E", "Up", "Tap").
func set_text(verb: String, glyph: String) -> void:
	if verb == _verb and glyph == _glyph:
		return
	_verb = verb
	_glyph = glyph
	_label.text = "[%s] %s" % [glyph, verb] if not glyph.is_empty() else verb
	_panel.reset_size()
	_panel.size = _panel.get_combined_minimum_size()
	_panel.position = Vector2(-roundf(_panel.size.x / 2.0), -_panel.size.y)


## The prompt's text, for tests and accessibility.
func text() -> String:
	return _label.text


## True while the prompt is shown (or fading in).
func is_shown() -> bool:
	return _shown


## The prompt's box in the parent's coordinates (where it is, or would be).
func rect() -> Rect2:
	return Rect2(position + _panel.position, _panel.size)


## Fades the prompt in or out. [param near] false shows it a little dimmer
## (a station a walk away, on touch).
func show_prompt(on: bool, near: bool = true) -> void:
	var alpha: float = 1.0 if near else FAR_ALPHA
	if on == _shown and (not on or is_equal_approx(alpha, _alpha)):
		return
	_shown = on
	_alpha = alpha
	if _tween != null:
		_tween.kill()
	visible = true
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", alpha if on else 0.0, 0.12)
	if not on:
		_tween.tween_callback(func() -> void: visible = false)


## A quick scale pulse: the press feedback when the station is tapped.
func pulse(peak: float = 1.12, seconds: float = 0.18) -> void:
	if _pulse != null:
		_pulse.kill()
	scale = Vector2.ONE
	_pulse = create_tween().set_trans(Tween.TRANS_QUAD)
	_pulse.tween_property(self, "scale", Vector2(peak, peak), seconds * 0.4).set_ease(Tween.EASE_OUT)
	_pulse.tween_property(self, "scale", Vector2.ONE, seconds * 0.6).set_ease(Tween.EASE_IN)
