class_name ChamberArt
extends RefCounted
## The small scenes inside cutaway chambers (run-map.md "Presentation"),
## drawn with CanvasItem calls in palette colours with a pixel-art flavour
## (whole-pixel blocks, Ink outlines, top-lit ramps). Each vignette stands on
## [param base] (centre of the chamber floor) and fits about 34 x 30 px, so
## the type reads at a glance and never by colour alone:
## Fight crossed blades on a shield, Elite a skull-marked iron door, Event a
## question-marked notice, Merchant a cask counter, Hearth a campfire,
## Treasure a chest, Boss a lair, Final Hand a dice-sealed door.
##
## Usage (inside a draw callback):
## [codeblock]
## ChamberArt.draw_vignette(self, &"merchant", Vector2(120, 240), theme)
## [/codeblock]

const P = preload("res://src/run/map/run_palette.gd")
const H := CutawayTheme.H


## Draws the vignette of [param type] on the floor point [param base].
static func draw_vignette(ci: CanvasItem, type: StringName, base: Vector2, th: CutawayTheme, look: int = 0) -> void:
	base = base.round()
	match type:
		&"fight":
			_fight(ci, base, look)
		&"elite":
			_elite(ci, base)
		&"event":
			_event(ci, base)
		&"merchant":
			_merchant(ci, base)
		&"hearth":
			_hearth(ci, base)
		&"treasure":
			_treasure(ci, base)
		&"boss":
			_lair(ci, base, th)
		&"final":
			_final(ci, base)


## Draws an icon-sized version (panel and legend) centred on [param c].
## [param s] scales the whole vignette.
static func draw_badge(ci: CanvasItem, type: StringName, c: Vector2, s: float, th: CutawayTheme) -> void:
	var base: Vector2 = c + Vector2(0, (15.0 if type != &"boss" else 20.0) * s)
	ci.draw_set_transform(base, 0.0, Vector2(s, s))
	draw_vignette(ci, type, Vector2.ZERO, th)
	if type == &"hearth":
		draw_flame(ci, Vector2(0, -3), 1.0, 0.0)
	ci.draw_set_transform(Vector2.ZERO)


static func _r(ci: CanvasItem, b: Vector2, x: float, y: float, w: float, h: float, col: Color) -> void:
	ci.draw_rect(Rect2(b.x + x, b.y + y, w, h), col)


static func _poly(ci: CanvasItem, b: Vector2, pts: Array, col: Color, outline: bool = true) -> void:
	var arr := PackedVector2Array()
	for p: Vector2 in pts:
		arr.append(b + p)
	ci.draw_colored_polygon(arr, col)
	if outline:
		arr.append(arr[0])
		ci.draw_polyline(arr, P.N1, 1.0)


static func _shadow(ci: CanvasItem, b: Vector2, w: float) -> void:
	_r(ci, b, -w * 0.5, -1, w, 1, Color(P.N1, 0.55))


# --- Fight: crossed blades over a round shield -------------------------------

static func _fight(ci: CanvasItem, b: Vector2, look: int) -> void:
	var c: Vector2 = b + Vector2(0, -24)
	# Wall plaque bracket.
	_r(ci, c, -1, -12, 2, 3, P.N4)
	# Shield.
	ci.draw_circle(c, 10.0, P.N1)
	ci.draw_circle(c, 9.0, P.W3)
	ci.draw_circle(c + Vector2(0, 1), 8.0, P.W2)
	ci.draw_arc(c, 8.5, PI * 1.1, PI * 1.9, 10, P.W4, 1.0)
	ci.draw_arc(c, 9.0, 0, TAU, 24, P.N5, 1.5)
	ci.draw_circle(c, 2.5, P.N6)
	ci.draw_circle(c + Vector2(-0.5, -0.5), 1.0, P.N7)
	# Blades.
	for dir: int in [-1, 1]:
		var tip: Vector2 = c + Vector2(dir * 12, -12)
		var hilt: Vector2 = c + Vector2(-dir * 9, 9)
		ci.draw_line(tip, hilt, P.N1, 4.0)
		ci.draw_line(tip, hilt, P.N6, 2.0)
		ci.draw_line(tip + Vector2(dir * -0.5, 0.5), hilt.lerp(tip, 0.4), P.N8, 1.0)
		var guard: Vector2 = hilt.lerp(tip, 0.18)
		var perp := Vector2(1, dir).normalized() * 4.0
		ci.draw_line(guard - perp, guard + perp, P.N1, 3.0)
		ci.draw_line(guard - perp, guard + perp, P.F5, 1.5)
		var grip_end: Vector2 = hilt + (hilt - tip).normalized() * 3.0
		ci.draw_line(hilt, grip_end, P.W2, 2.0)
		ci.draw_circle(grip_end, 1.5, P.F5)
	# A scatter of bones on the floor.
	var side: float = 1.0 if (look & 1) == 0 else -1.0
	_r(ci, b, side * 10 - 3, -2, 7, 2, P.N7)
	_r(ci, b, side * 10 - 4, -3, 2, 2, P.N7)
	_r(ci, b, side * 10 + 3, -3, 2, 2, P.N7)
	_r(ci, b, side * 10 - 3, -1, 7, 1, P.N5)


# --- Elite: iron door with a skull mark, gold elite rim ----------------------

static func _elite(ci: CanvasItem, b: Vector2) -> void:
	var w: float = 22.0
	var h: float = 30.0
	# Stone frame with the gold elite rim (art bible 4.3).
	_poly(ci, b, [Vector2(-w * 0.5 - 4, 0), Vector2(-w * 0.5 - 4, -h + 6), Vector2(-6, -h - 3), Vector2(6, -h - 3), Vector2(w * 0.5 + 4, -h + 6), Vector2(w * 0.5 + 4, 0)], P.N4)
	_poly(ci, b, [Vector2(-w * 0.5 - 2, 0), Vector2(-w * 0.5 - 2, -h + 6), Vector2(-5, -h - 1), Vector2(5, -h - 1), Vector2(w * 0.5 + 2, -h + 6), Vector2(w * 0.5 + 2, 0)], P.F5, false)
	# Door leaf.
	_poly(ci, b, [Vector2(-w * 0.5, 0), Vector2(-w * 0.5, -h + 7), Vector2(-4, -h + 1), Vector2(4, -h + 1), Vector2(w * 0.5, -h + 7), Vector2(w * 0.5, 0)], P.N5)
	for x: float in [-6.0, 0.0, 6.0]:
		_r(ci, b, x, -h + 4, 1, h - 4, P.N4)
	for y: float in [-24.0, -9.0]:
		_r(ci, b, -w * 0.5, y, w, 3, P.N3)
		_r(ci, b, -w * 0.5, y, w, 1, P.N6)
		for x: float in [-8.0, -3.0, 2.0, 7.0]:
			_r(ci, b, x, y + 1, 1, 1, P.N7)
	# Skull mark.
	var s: Vector2 = b + Vector2(0, -17)
	ci.draw_circle(s, 5.0, P.N1)
	ci.draw_circle(s, 4.0, P.N7)
	_r(ci, s, -3, 2, 6, 3, P.N7)
	_r(ci, s, -3, 5, 6, 1, P.N1)
	_r(ci, s, -3, -1, 2, 2, P.F3)
	_r(ci, s, 1, -1, 2, 2, P.F3)
	_r(ci, s, -1, 4, 1, 2, P.N1)
	_r(ci, s, 1, 4, 1, 1, P.N1)
	# Ring pull.
	ci.draw_arc(b + Vector2(6, -6), 2.0, 0, TAU, 8, P.N6, 1.0)


# --- Event: a question-marked notice on a post, with a candle ----------------

static func _event(ci: CanvasItem, b: Vector2) -> void:
	_shadow(ci, b, 18)
	_r(ci, b, -1, -18, 3, 18, P.N1)
	_r(ci, b, 0, -18, 1, 18, P.W2)
	# Board.
	_poly(ci, b, [Vector2(-11, -34), Vector2(11, -34), Vector2(11, -16), Vector2(-11, -16)], P.W3)
	_r(ci, b, -10, -33, 20, 1, P.W4)
	_r(ci, b, -10, -25, 20, 1, P.W2)
	# Pinned sheet, slightly askew.
	_poly(ci, b, [Vector2(-7, -32), Vector2(7, -33), Vector2(8, -18), Vector2(-6, -17)], P.W6)
	_r(ci, b, -6, -19, 13, 1, P.W5)
	_r(ci, b, -1, -33, 2, 2, P.F3)
	# Question mark.
	var q := PackedVector2Array([b + Vector2(-3, -28), b + Vector2(-2, -30), b + Vector2(2, -30), b + Vector2(3, -28), b + Vector2(3, -26), b + Vector2(0, -24), b + Vector2(0, -22)])
	ci.draw_polyline(q, P.F2, 2.0)
	_r(ci, b, -1, -21, 2, 2, P.F2)
	# Candle on a stub (its flame flickers in the effects layer).
	_r(ci, b, 11, -6, 4, 6, P.N7)
	_r(ci, b, 11, -6, 1, 6, P.N8)
	_r(ci, b, 9, -1, 8, 1, P.N5)


## The event candle's flame point for the effects layer.
static func candle_point(base: Vector2) -> Vector2:
	return base.round() + Vector2(13, -8)


# --- Merchant: a cask counter with its keeper ---------------------------------

static func _merchant(ci: CanvasItem, b: Vector2) -> void:
	_shadow(ci, b, 34)
	# Keeper behind the counter: hood, glinting eyes.
	_poly(ci, b, [Vector2(-6, -16), Vector2(-5, -27), Vector2(0, -31), Vector2(5, -27), Vector2(6, -16)], P.W1)
	_r(ci, b, -3, -26, 6, 5, P.N1)
	_r(ci, b, -2, -24, 1, 1, P.F6)
	_r(ci, b, 1, -24, 1, 1, P.F6)
	# Casks on their sides.
	for x: float in [-11.0, 11.0]:
		var c: Vector2 = b + Vector2(x, -6)
		ci.draw_circle(c, 6.5, P.N1)
		ci.draw_circle(c, 5.5, P.W3)
		ci.draw_circle(c + Vector2(0, 1), 4.0, P.W2)
		ci.draw_arc(c, 5.5, 0, TAU, 16, P.N5, 1.0)
		ci.draw_arc(c, 3.0, 0, TAU, 12, P.N5, 1.0)
		_r(ci, c, -1, -1, 2, 2, P.N1)
		_r(ci, c, -4, -5, 3, 1, P.W4)
	# Counter plank.
	_poly(ci, b, [Vector2(-18, -16), Vector2(18, -16), Vector2(18, -12), Vector2(-18, -12)], P.W4)
	_r(ci, b, -17, -16, 34, 1, P.W5)
	# Wares: a bottle, a coin stack.
	_r(ci, b, -12, -22, 4, 6, CutawayTheme.L1)
	_r(ci, b, -11, -24, 2, 2, CutawayTheme.L1)
	_r(ci, b, -11, -21, 1, 3, P.L2)
	_r(ci, b, 9, -18, 5, 2, P.F5)
	_r(ci, b, 9, -20, 5, 2, P.F5)
	_r(ci, b, 9, -20, 5, 1, P.F6)
	# Hanging coin sign.
	_r(ci, b, -7, -38, 1, 3, P.N5)
	_r(ci, b, 6, -38, 1, 3, P.N5)
	_poly(ci, b, [Vector2(-9, -36), Vector2(9, -36), Vector2(9, -30), Vector2(-9, -30)], P.W2)
	ci.draw_circle(b + Vector2(0, -33), 2.5, P.F5)
	_r(ci, b, -1, -34, 1, 1, P.F6)


# --- Hearth: a campfire with a bedroll ----------------------------------------

static func _hearth(ci: CanvasItem, b: Vector2) -> void:
	# Bedroll.
	_poly(ci, b, [Vector2(8, -4), Vector2(20, -4), Vector2(21, 0), Vector2(7, 0)], P.F1)
	_r(ci, b, 9, -4, 11, 1, P.W5)
	_r(ci, b, 18, -6, 4, 3, P.N7)
	# Kettle tripod.
	ci.draw_line(b + Vector2(-9, 0), b + Vector2(0, -18), P.N4, 1.0)
	ci.draw_line(b + Vector2(9, 0), b + Vector2(0, -18), P.N4, 1.0)
	_r(ci, b, -1, -18, 1, 6, P.N5)
	_poly(ci, b, [Vector2(-3, -13), Vector2(3, -13), Vector2(4, -9), Vector2(-4, -9)], P.N3)
	# Logs and stones.
	ci.draw_line(b + Vector2(-7, -1), b + Vector2(6, -4), P.N1, 4.0)
	ci.draw_line(b + Vector2(-7, -1), b + Vector2(6, -4), P.W2, 2.0)
	ci.draw_line(b + Vector2(7, -1), b + Vector2(-6, -4), P.N1, 4.0)
	ci.draw_line(b + Vector2(7, -1), b + Vector2(-6, -4), P.W3, 2.0)
	for x: float in [-9.0, -5.0, 5.0, 9.0]:
		_r(ci, b, x - 2, -2, 4, 2, P.N5)
		_r(ci, b, x - 2, -2, 4, 1, P.N6)


## The campfire's flame point for the effects layer.
static func fire_point(base: Vector2) -> Vector2:
	return base.round() + Vector2(0, -4)


## A flickering flame of height about 10 * [param s] at [param p];
## [param t] animates it.
static func draw_flame(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	var k: float = sin(t * 13.0) * 0.5 + sin(t * 7.3 + 1.7) * 0.5
	var h: float = (9.0 + k * 1.5) * s
	var w: float = 4.5 * s
	var lean: float = sin(t * 5.1) * 1.2 * s
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w, 0), p + Vector2(-w * 0.6, -h * 0.5), p + Vector2(lean, -h), p + Vector2(w * 0.6, -h * 0.45), p + Vector2(w, 0)]), H[3])
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.6, 0), p + Vector2(lean * 0.6, -h * 0.72), p + Vector2(w * 0.6, 0)]), H[4])
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.3, 0), p + Vector2(lean * 0.3, -h * 0.4), p + Vector2(w * 0.3, 0)]), P.F6)


# --- Treasure: a banded chest with spilled coin -------------------------------

static func _treasure(ci: CanvasItem, b: Vector2) -> void:
	_shadow(ci, b, 26)
	_poly(ci, b, [Vector2(-11, 0), Vector2(-11, -11), Vector2(11, -11), Vector2(11, 0)], P.W3)
	_poly(ci, b, [Vector2(-11, -11), Vector2(-10, -16), Vector2(-6, -18), Vector2(6, -18), Vector2(10, -16), Vector2(11, -11)], P.W2)
	_r(ci, b, -9, -17, 18, 1, P.W3)
	for x: float in [-8.0, 6.0]:
		_r(ci, b, x, -18, 2, 18, P.F5)
		_r(ci, b, x, -18, 1, 18, P.F6)
	_r(ci, b, -10, -11, 20, 1, P.N1)
	_r(ci, b, -2, -12, 4, 5, P.N1)
	_r(ci, b, -1, -11, 2, 2, P.F5)
	_r(ci, b, -10, -10, 20, 1, P.W4)
	# Spilled coin.
	for p: Vector2 in [Vector2(13, -2), Vector2(16, -1), Vector2(-15, -1)]:
		_r(ci, b, p.x, p.y, 3, 2, P.F5)
		_r(ci, b, p.x, p.y, 2, 1, P.F6)


# --- Boss: the lair ------------------------------------------------------------

static func _lair(ci: CanvasItem, b: Vector2, th: CutawayTheme) -> void:
	# Portcullis gate in a stone arch.
	var gw: float = 40.0
	var gh: float = 44.0
	_poly(ci, b, [Vector2(-gw * 0.5 - 6, 0), Vector2(-gw * 0.5 - 6, -gh + 8), Vector2(-10, -gh - 4), Vector2(10, -gh - 4), Vector2(gw * 0.5 + 6, -gh + 8), Vector2(gw * 0.5 + 6, 0)], P.N4)
	_poly(ci, b, [Vector2(-gw * 0.5, 0), Vector2(-gw * 0.5, -gh + 10), Vector2(-8, -gh + 2), Vector2(8, -gh + 2), Vector2(gw * 0.5, -gh + 10), Vector2(gw * 0.5, 0)], P.N1, false)
	for i: int in 6:
		var x: float = -gw * 0.5 + 4 + i * 6.4
		_r(ci, b, x, -gh + 4, 2, gh - 4, P.N5)
		_r(ci, b, x, -gh + 4, 1, gh - 4, P.N6)
	for y: float in [-30.0, -16.0]:
		_r(ci, b, -gw * 0.5, y, gw, 2, P.N5)
	for i: int in 6:
		_r(ci, b, -gw * 0.5 + 4 + i * 6.4, -3, 2, 3, P.N6)
	# Keystone skull with horns.
	var s: Vector2 = b + Vector2(0, -gh - 10)
	for dir: int in [-1, 1]:
		ci.draw_polyline(PackedVector2Array([s + Vector2(dir * 5, -2), s + Vector2(dir * 12, -6), s + Vector2(dir * 15, -13)]), P.N1, 4.0)
		ci.draw_polyline(PackedVector2Array([s + Vector2(dir * 5, -2), s + Vector2(dir * 12, -6), s + Vector2(dir * 15, -13)]), P.N7, 2.0)
	ci.draw_circle(s, 7.0, P.N1)
	ci.draw_circle(s, 6.0, P.N7)
	_r(ci, s, -4, 3, 8, 4, P.N7)
	_r(ci, s, -4, 6, 8, 1, P.N1)
	_r(ci, s, -4, -2, 3, 3, P.N1)
	_r(ci, s, 1, -2, 3, 3, P.N1)
	_r(ci, s, -3, -1, 1, 1, P.F3)
	_r(ci, s, 2, -1, 1, 1, P.F3)
	# Braziers either side (flames in the effects layer).
	for dir: int in [-1, 1]:
		var bp: Vector2 = b + Vector2(dir * 44, 0)
		_r(ci, bp, -1, -12, 2, 12, P.N4)
		_r(ci, bp, -4, -1, 8, 1, P.N4)
		_poly(ci, bp, [Vector2(-6, -16), Vector2(6, -16), Vector2(4, -12), Vector2(-4, -12)], P.N5)
	# Bones.
	for p: Vector2 in [Vector2(-70, -2), Vector2(62, -2), Vector2(-28, -2), Vector2(30, -2)]:
		_r(ci, b, p.x, p.y, 7, 2, P.N7)
		_r(ci, b, p.x - 1, p.y - 1, 2, 2, P.N7)
		_r(ci, b, p.x + 6, p.y - 1, 2, 2, P.N7)
	ci.draw_circle(b + Vector2(-58, -3), 3.0, P.N7)
	_r(ci, b, -59, -4, 1, 1, P.N1)
	_r(ci, b, -57, -4, 1, 1, P.N1)
	# Act drapes.
	for dir: int in [-1, 1]:
		var top: Vector2 = b + Vector2(dir * 76, -66)
		_poly(ci, top, [Vector2(-8, 0), Vector2(8, 0), Vector2(7, 34), Vector2(0, 28), Vector2(-7, 34)], th.accent[2])
		_r(ci, top, -7, 0, 2, 32, th.accent[3])
		_r(ci, top, -8, 2, 16, 1, P.F5)


## Brazier flame points of the lair for the effects layer.
static func brazier_points(base: Vector2) -> Array[Vector2]:
	var b: Vector2 = base.round()
	return [b + Vector2(-44, -16), b + Vector2(44, -16)]


# --- Final Hand: the dice-sealed door -----------------------------------------

static func _final(ci: CanvasItem, b: Vector2) -> void:
	var c: Vector2 = b + Vector2(0, -22)
	ci.draw_circle(c, 21.0, P.N1)
	ci.draw_circle(c, 20.0, P.N4)
	ci.draw_circle(c, 16.0, P.N5)
	ci.draw_arc(c, 18.0, 0, TAU, 32, P.F5, 1.0)
	for i: int in 3:
		var d: Vector2 = c + Vector2(-9 + i * 9, 0)
		_poly(ci, d, [Vector2(-3, -3), Vector2(3, -3), Vector2(3, 3), Vector2(-3, 3)], P.N7)
		ci.draw_circle(d, 1.0, P.F3)
	_r(ci, b, -21, -1, 42, 1, P.N4)
