class_name ShopCounterView
extends Control
## The merchant's alcove drawn in code: shelves of bottles and jars, a hooded
## shopkeeper with lantern-lit eyes who sways and blinks, a hanging lantern,
## and the oak counter the stock sits on. Palette colours only.

## The shopkeeper was tapped or clicked (owner playtest 2026-12-06); they
## nod as press feedback.
signal tapped

## Act 1 to 3 (shelf glass takes the act ramp).
var act: int = 1:
	set(v):
		act = v
		queue_redraw()
## Brief nod when something is bought (0 to 1, decays).
var nod: float = 0.0

var _t: float = 0.0


func _init() -> void:
	# Only the shopkeeper takes taps (see _has_point).
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## The shopkeeper's tap target in local px (hood and shoulders), padded and
## grown to the 44 CSS px finger minimum.
func keeper_rect() -> Rect2:
	var counter_y: float = size.y - 18.0
	var r := Rect2(size.x * 0.5 - 46.0, counter_y - 92.0, 92.0, 94.0)
	return TapTargeting.ensure_min(r, TapTargeting.min_target_px(TapTargeting.MIN_TARGET_CSS, TapTargeting.live_css_scale()))


func _has_point(point: Vector2) -> bool:
	return keeper_rect().has_point(point)


func _gui_input(event: InputEvent) -> void:
	if TapTargeting.is_tap_press(event):
		accept_event()
		nod = 1.0
		tapped.emit()


func _process(delta: float) -> void:
	_t += delta
	nod = maxf(0.0, nod - delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var ramp: Array = NodeUiKit.act_ramp(act)
	var counter_y: float = h - 18.0
	# Back wall and shelves.
	draw_rect(Rect2(0, 0, w, counter_y), NodeUiKit.CHAR)
	for i: int in 3:
		var sy: float = 14.0 + float(i) * 26.0
		draw_rect(Rect2(8, sy + 16, w - 16, 3), NodeUiKit.DARK_OAK)
		draw_rect(Rect2(8, sy + 19, w - 16, 1), NodeUiKit.INK)
		var x: float = 14.0 + float((i * 11) % 17)
		var k: int = 0
		while x < w - 24:
			if absf(x - w * 0.5) > 52:
				_bottle(Vector2(x, sy + 16), k + i, ramp)
			x += 15.0 + float((k * 7 + i * 3) % 9)
			k += 1
	# Hanging lantern with a breathing glow.
	var lx: float = w * 0.5 + 70
	var glow: float = 0.85 + 0.15 * sin(_t * 2.1)
	for r: int in 4:
		draw_circle(Vector2(lx, 30), (34.0 - float(r) * 7.0) * glow, Color(NodeUiKit.HEARTH[4], 0.05 + 0.03 * float(r)))
	draw_line(Vector2(lx, 0), Vector2(lx, 22), NodeUiKit.ASH, 1.0)
	draw_rect(Rect2(lx - 5, 22, 10, 14), NodeUiKit.DARK_OAK, false, 2.0)
	draw_rect(Rect2(lx - 3, 25, 6, 9), NodeUiKit.HEARTH[4])
	# Shopkeeper: hood, shoulders, eyes.
	var cx: float = w * 0.5
	var sway: float = roundf(sin(_t * 0.9) * 1.5)
	var dip: float = roundf(nod * 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 44, counter_y), Vector2(cx + 44, counter_y),
		Vector2(cx + 26 + sway, counter_y - 46 + dip), Vector2(cx - 26 + sway, counter_y - 46 + dip)]), NodeUiKit.WINE)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 20 + sway, counter_y - 44 + dip), Vector2(cx + 20 + sway, counter_y - 44 + dip),
		Vector2(cx + 14 + sway, counter_y - 78 + dip), Vector2(cx + sway, counter_y - 88 + dip), Vector2(cx - 14 + sway, counter_y - 78 + dip)]), NodeUiKit.BLOOD)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 11 + sway, counter_y - 50 + dip), Vector2(cx + 11 + sway, counter_y - 50 + dip),
		Vector2(cx + 8 + sway, counter_y - 74 + dip), Vector2(cx - 8 + sway, counter_y - 74 + dip)]), NodeUiKit.INK)
	var blink: bool = fmod(_t, 4.3) < 0.12
	if not blink:
		draw_rect(Rect2(cx - 6 + sway, counter_y - 64 + dip, 3, 2), NodeUiKit.GOLD)
		draw_rect(Rect2(cx + 3 + sway, counter_y - 64 + dip, 3, 2), NodeUiKit.GOLD)
	# Scales on the counter.
	draw_line(Vector2(cx - 74, counter_y - 2), Vector2(cx - 74, counter_y - 22), NodeUiKit.GOLD, 1.0)
	var tilt: float = roundf(sin(_t * 1.3) * 2.0)
	draw_line(Vector2(cx - 88, counter_y - 20 + tilt), Vector2(cx - 60, counter_y - 20 - tilt), NodeUiKit.GOLD, 1.0)
	draw_rect(Rect2(cx - 92, counter_y - 16 + tilt, 8, 2), NodeUiKit.GOLD)
	draw_rect(Rect2(cx - 64, counter_y - 16 - tilt, 8, 2), NodeUiKit.GOLD)
	# Counter.
	draw_rect(Rect2(0, counter_y, w, h - counter_y), NodeUiKit.DARK_OAK)
	draw_rect(Rect2(0, counter_y, w, 2), NodeUiKit.HONEY)
	draw_rect(Rect2(0, counter_y + 2, w, 1), NodeUiKit.OAK)
	var px: float = 30.0
	while px < w:
		draw_rect(Rect2(px, counter_y + 6, 1, h - counter_y - 6), NodeUiKit.CHAR)
		px += 60.0


func _bottle(base: Vector2, k: int, ramp: Array) -> void:
	var tall: float = 8.0 + float(k % 4) * 2.0
	var colour: Color = [ramp[3], NodeUiKit.MOSS, NodeUiKit.WINE, ramp[4], NodeUiKit.ARCANE, NodeUiKit.HONEY][k % 6]
	if k % 5 == 3:
		draw_rect(Rect2(base.x - 4, base.y - 7, 8, 7), NodeUiKit.TAN)
		draw_rect(Rect2(base.x - 4, base.y - 8, 8, 1), NodeUiKit.STRAW)
		return
	draw_rect(Rect2(base.x - 3, base.y - tall, 6, tall), colour)
	draw_rect(Rect2(base.x - 1, base.y - tall - 3, 2, 3), colour.darkened(0.3))
	draw_rect(Rect2(base.x - 2, base.y - tall + 1, 1, tall - 3), Color(NodeUiKit.CANDLE, 0.35))
