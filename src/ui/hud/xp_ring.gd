class_name XpRing
extends Control
## The level badge with an XP ring (hud-and-menus.md rule 3, Level and XP):
## a pixel ring that fills clockwise from the top in Honey, the level number
## in the middle, "MAX" at the level cap. Every pixel is computed, so the
## ring stays crisp at 1x.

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

const SIZE: int = 20


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Whether pixel ([param x], [param y]) of a [param size] badge lies on the ring,
## and its clockwise fraction from the top. Returns {"ring": bool, "f": float}.
static func ring_pixel(x: int, y: int, size: int) -> Dictionary:
	var c: float = (size - 1) / 2.0
	var dx: float = x - c
	var dy: float = y - c
	var d: float = sqrt(dx * dx + dy * dy)
	var r_out: float = size / 2.0 - 0.6
	var r_in: float = r_out - 2.4
	var f: float = fposmod(atan2(dx, -dy) / TAU, 1.0)
	return {"ring": d <= r_out and d >= r_in, "f": f, "inside": d < r_in, "edge": d > r_out and d <= r_out + 1.0}


func _draw() -> void:
	for y: int in SIZE:
		for x: int in SIZE:
			var p: Dictionary = ring_pixel(x, y, SIZE)
			var c: Color
			if p["edge"]:
				c = UiPalette.INK
			elif p["ring"]:
				c = fill_colour if float(p["f"]) < progress or progress >= 1.0 else UiPalette.UMBRA
				if flash > 0.0:
					c = c.lerp(UiPalette.CANDLE, flash)
			elif p["inside"]:
				c = UiPalette.SOOT
			else:
				continue
			draw_rect(Rect2(x, y, 1, 1), c)
	var font: Font = get_theme_default_font()
	var fs: int = 10
	var text: String = str(level)
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(roundf((SIZE - w) / 2.0), roundf(SIZE / 2.0 + font.get_ascent(fs) / 2.0 - 1.0))
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 2, UiPalette.INK)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiPalette.STRAW)
