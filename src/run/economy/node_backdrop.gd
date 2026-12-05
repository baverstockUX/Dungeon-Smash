class_name NodeBackdrop
extends Control
## Full-screen backdrop for interlude scenes (events, merchant, treasure): the
## act's accent ramp fading to Soot, faint stone courses and a soft vignette.
## Static drawing, palette colours only.

## Act 1 to 3 (accent ramp).
var act: int = 1:
	set(v):
		act = v
		queue_redraw()
## Use the Hearthlight ramp instead of the act ramp (tavern-warm scenes).
var warm: bool = false:
	set(v):
		warm = v
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var ramp: Array = NodeUiKit.HEARTH if warm else NodeUiKit.act_ramp(act)
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(Vector2.ZERO, size), NodeUiKit.INK)
	var bands: int = 12
	for i: int in bands:
		var k: float = float(i) / float(bands)
		draw_rect(Rect2(0, roundf(h * k), w, ceilf(h / float(bands)) + 1), Color(ramp[1], 0.55 * (1.0 - k)))
	var y: float = 4.0
	var row: int = 0
	while y < h:
		var x: float = -16.0 if row % 2 == 1 else 0.0
		while x < w:
			draw_rect(Rect2(roundf(x) + 1, y + 1, 30, 12), Color(ramp[2], 0.08))
			x += 32.0
		y += 14.0
		row += 1
	for i: int in 10:
		draw_rect(Rect2(i * 3, i * 3, w - i * 6, h - i * 6), Color(NodeUiKit.INK, 0.06), false, 3.0)
