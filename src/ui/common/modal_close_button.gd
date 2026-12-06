class_name ModalCloseButton
extends Button
## The corner close button every modal panel shares: a small oak disc with a
## Candle cross, inside a square hit area large enough for a finger (44 CSS
## px on the smallest supported phone screen, [method CloseRules.hit_px]).
## Drawn in code so it needs no texture. Disabled, it greys to Ash: the
## panel cannot be closed yet (a die still tumbling). Mouse and touch only;
## keyboard and gamepad close with cancel, so it never takes focus.

## Diameter of the drawn disc in viewport px.
var disc_px: int = 24:
	set(value):
		disc_px = value
		queue_redraw()


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = tr("Close")
	accessibility_name = tr("Close")
	for s: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


## Sets the square hit area to [param px] viewport px a side.
func set_hit(px: int) -> void:
	custom_minimum_size = Vector2(px, px)
	size = Vector2(px, px)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW:
		_paint()


func _paint() -> void:
	var r: float = floorf(disc_px / 2.0)
	var c: Vector2 = (size / 2.0).floor()
	var fill: Color = UiPalette.DARK_OAK
	var rim: Color = UiPalette.HONEY
	var mark: Color = UiPalette.CANDLE
	if disabled:
		fill = UiPalette.SOOT
		rim = UiPalette.DUSK
		mark = UiPalette.ASH
	elif is_pressed() or get_draw_mode() == DRAW_PRESSED:
		fill = UiPalette.CHAR
		rim = UiPalette.STRAW
	elif is_hovered():
		fill = UiPalette.OAK
		rim = UiPalette.STRAW
	# A one-pixel ink shadow under the disc keeps it readable on any panel.
	draw_circle(c + Vector2(0, 1), r + 1.0, Color(UiPalette.INK, 0.7))
	draw_circle(c, r + 1.0, rim)
	draw_circle(c, r - 1.0, fill)
	var k: float = floorf(r * 0.45)
	draw_line(c + Vector2(-k, -k), c + Vector2(k, k), mark, 2.0)
	draw_line(c + Vector2(-k, k), c + Vector2(k, -k), mark, 2.0)
