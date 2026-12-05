class_name StatBar
extends Control
## A framed HUD bar with a damage trail (hud-and-menus.md rule 3 and Formula 6;
## art bible 7 "HUD visuals"): 1 px Ink frame, backing colour, fill, a pale
## chip segment from [BarChip], optional notches (boss phases) and a tick
## (spell cost). Whole pixels only.
## [codeblock]
## bar.configure(UiPalette.BLOOD, UiPalette.WINE, UiPalette.STRAW)
## bar.set_value(84, 110)
## [/codeblock]

## Fill colour.
var fill_colour: Color = UiPalette.BLOOD
## Backing colour (the empty part).
var back_colour: Color = UiPalette.WINE
## Damage trail colour.
var chip_colour: Color = UiPalette.STRAW
## Highlight line along the top of the fill (one pixel), or transparent.
var shine_colour: Color = Color(1, 1, 1, 0.22)
## Fractions 0..1 where notches are drawn (boss phase thresholds).
var notches: PackedFloat32Array = PackedFloat32Array()
## A tick mark at this value (spell cost), or a negative number for none.
var tick_value: float = -1.0
## Pulse strength 0..1 applied to the fill (low health pulse).
var pulse: float = 0.0
## Steady outline colour used instead of a pulse when flashing is reduced.
var alert_outline: Color = Color(0, 0, 0, 0)

var chip: BarChip = BarChip.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Sets the three colours.
func configure(fill: Color, back: Color, trail: Color) -> void:
	fill_colour = fill
	back_colour = back
	chip_colour = trail
	queue_redraw()


## Sets the timing of the trail (balance.ui.chip_delay_s, chip_drain_per_s).
func set_timing(delay_s: float, drain_per_s: float) -> void:
	chip.delay_s = delay_s
	chip.drain_per_s = drain_per_s


## New value; drops leave a trail.
func set_value(v: float, max_v: float) -> void:
	chip.set_value(v, max_v)
	queue_redraw()


## New value with no trail.
func reset(v: float, max_v: float) -> void:
	chip.reset(v, max_v)
	queue_redraw()


func _process(delta: float) -> void:
	if chip.has_chip():
		chip.tick(delta)
		queue_redraw()
	elif pulse > 0.0:
		queue_redraw()


func _draw() -> void:
	var w: int = int(size.x)
	var h: int = int(size.y)
	if w < 3 or h < 3:
		return
	var inner_w: int = w - 2
	var inner_h: int = h - 2
	draw_rect(Rect2(0, 0, w, h), UiPalette.INK)
	draw_rect(Rect2(1, 1, inner_w, inner_h), back_colour)
	var chip_w: int = UiFormat.bar_fill(inner_w, chip.chip, chip.max_value)
	var fill_w: int = UiFormat.bar_fill(inner_w, chip.value, chip.max_value)
	if chip_w > fill_w:
		draw_rect(Rect2(1 + fill_w, 1, chip_w - fill_w, inner_h), chip_colour)
	if fill_w > 0:
		var c: Color = fill_colour
		if pulse > 0.0:
			c = c.lerp(UiPalette.CANDLE, pulse * 0.45)
		draw_rect(Rect2(1, 1, fill_w, inner_h), c)
		if inner_h >= 3:
			draw_rect(Rect2(1, 1, fill_w, 1), Color(c.lightened(0.35), 1.0))
			draw_rect(Rect2(1, inner_h, fill_w, 1), c.darkened(0.3))
	for f: float in notches:
		var x: int = 1 + floori(inner_w * clampf(f, 0.0, 1.0))
		draw_rect(Rect2(x, 0, 1, h), UiPalette.INK)
		draw_rect(Rect2(x, 1, 1, 1), UiPalette.CANDLE)
	if tick_value >= 0.0 and chip.max_value > 0.0:
		var tx: int = 1 + floori(inner_w * clampf(tick_value / chip.max_value, 0.0, 1.0))
		draw_rect(Rect2(tx, 0, 1, h), UiPalette.CANDLE)
	if alert_outline.a > 0.0:
		draw_rect(Rect2(0.5, 0.5, w - 1, h - 1), alert_outline, false, 1.0)
