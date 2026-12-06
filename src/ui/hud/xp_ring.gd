class_name XpRing
extends Control
## The level badge with an XP ring (hud-and-menus.md rule 3, Level and XP):
## a ring that fills clockwise from the top in Honey around the level number.
## Drawn with anti-aliased arcs rather than per-pixel squares, so with the
## canvas_items stretch mode it is as crisp as the text beside it at any
## screen resolution.

## Ring progress 0..1.
var progress: float = 0.0:
	set(v):
		progress = clampf(v, 0.0, 1.0)
		queue_redraw()
## The level shown in the middle.
var level: int = 1:
	set(v):
		level = v
		queue_redraw()
## Draws a one-frame bright ring (level up), unless flashing is reduced.
var flash: float = 0.0:
	set(v):
		flash = v
		queue_redraw()
## Fill colour.
var fill_colour: Color = UiPalette.HONEY

## Badge diameter in viewport px.
const SIZE: int = 22
## Ring thickness in viewport px.
const RING_W: float = 3.0
## Arc segments for a full circle (smooth at 4x).
const SEGMENTS: int = 64


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The filled arc for [param fraction] as (start, end) angles in radians,
## clockwise from twelve o'clock (Godot's y axis points down).
static func arc_angles(fraction: float) -> Vector2:
	var f: float = clampf(fraction, 0.0, 1.0)
	return Vector2(-PI / 2.0, -PI / 2.0 + TAU * f)


func _draw() -> void:
	var c := Vector2(SIZE, SIZE) / 2.0
	var r_out: float = SIZE / 2.0
	var r_mid: float = r_out - 1.0 - RING_W / 2.0
	draw_circle(c, r_out, UiPalette.INK, true, -1.0, true)
	draw_circle(c, r_mid - RING_W / 2.0, UiPalette.SOOT, true, -1.0, true)
	draw_arc(c, r_mid, 0.0, TAU, SEGMENTS, UiPalette.UMBRA, RING_W, true)
	var fill: Color = fill_colour.lerp(UiPalette.CANDLE, flash) if flash > 0.0 else fill_colour
	if progress > 0.0:
		var a: Vector2 = arc_angles(progress)
		var n: int = maxi(ceili(SEGMENTS * progress), 2)
		draw_arc(c, r_mid, a.x, a.y, n, fill, RING_W, true)
	var font: Font = get_theme_font(&"font", &"LabelHud")
	var fs: int = UiThemeBuilder.role_size(&"micro")
	var text: String = str(level)
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(c.x - w / 2.0, c.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 2, UiPalette.INK)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiPalette.STRAW)
