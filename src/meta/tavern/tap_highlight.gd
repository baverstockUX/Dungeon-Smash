class_name TapHighlight
extends Node2D
## The touch affordance under a tavern station (owner playtest 2026-12-06):
## a soft pool of candlelight at the feet that breathes slowly, telling a
## touch player "this can be tapped". It brightens over the station the
## Newcomer is nearest to (or the mouse hovers), flares when tapped, and
## fades away on keyboard or gamepad, where the prompt alone is the cue.
##
## With [member marker] set it is instead the little ring that marks where
## a tap on bare floor sends the Newcomer; it shrinks and fades on its own.
##
## A thin view: [TavernView] sets [member level] and calls [method flash].

const P = preload("res://src/meta/tavern/tavern_palette.gd")

## Half width of the light pool in px.
var radius_x: float = 18.0
## Breathing speed in Hz.
var breathe_hz: float = 0.6
## 0 hidden, 1 tappable (touch idle), 2 focused (nearest or hovered).
var level: int = 0
## Draw the floor destination ring instead of a pool.
var marker: bool = false

var _shown: float = 0.0
var _flash: float = 0.0
var _t: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	_phase = fmod(position.x * 0.013, TAU)
	# Added light: it lifts the boards under the station like a candle would.
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


## A bright flare: the press feedback.
func flash() -> void:
	_flash = 1.0


## Starts the floor marker ring at its current position.
func ping() -> void:
	_t = 0.0
	_shown = 1.0
	visible = true


func _process(delta: float) -> void:
	_t += delta
	if marker:
		_shown = maxf(0.0, _shown - delta * 1.6)
		visible = _shown > 0.0
		queue_redraw()
		return
	var want: float = [0.0, 0.55, 1.0][clampi(level, 0, 2)]
	_shown = move_toward(_shown, want, delta * 4.0)
	_flash = maxf(0.0, _flash - delta * 3.5)
	visible = _shown > 0.01 or _flash > 0.01
	if visible:
		queue_redraw()


func _draw() -> void:
	if marker:
		var k: float = 1.0 - _shown
		var r := Vector2(10.0 - 5.0 * k, 3.0 - 1.5 * k)
		_ellipse(r, Color(P.H5, 0.0), Color(P.H6, 0.85 * _shown), 1.0)
		return
	var breathe: float = 0.5 + 0.5 * sin(_t * TAU * breathe_hz + _phase)
	# The room's CanvasModulate dims everything to about 40 percent at
	# night, so these alphas are set against that, not against white.
	var a: float = (0.30 + 0.14 * breathe) * _shown + 0.6 * _flash
	var rx: float = radius_x * (1.0 + 0.25 * _flash)
	# Four soft rings make a falloff without a texture.
	for i: int in 4:
		var f: float = 1.0 - float(i) * 0.22
		_ellipse(Vector2(rx * f, rx * 0.3 * f), Color(P.H5, a * (0.35 + 0.2 * float(i))), Color(0, 0, 0, 0), 0.0)
	var ring: float = (0.45 + 0.25 * breathe) * maxf(0.0, _shown - 0.4) / 0.6 + _flash
	if ring > 0.0:
		_ellipse(Vector2(rx + 2.0, rx * 0.3 + 1.0), Color(0, 0, 0, 0), Color(P.H6, minf(1.0, ring)), 1.0)


func _ellipse(r: Vector2, fill: Color, line: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i: int in 24:
		var a: float = TAU * float(i) / 24.0
		pts.append(Vector2(cos(a) * r.x, sin(a) * r.y))
	if fill.a > 0.0:
		draw_colored_polygon(pts, fill)
	if line.a > 0.0 and width > 0.0:
		pts.append(pts[0])
		draw_polyline(pts, line, width)
