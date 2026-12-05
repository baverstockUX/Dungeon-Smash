class_name EventVignette
extends Control
## Procedural scene card for an event when no painted art exists
## (res://assets/art/events/<event_id>.png). A moody cellar wall in the act's
## accent ramp, a pool of candlelight that breathes, and a silhouette motif
## (events.json "_motif"). Pure drawing: no randomness, palette colours only.

## Motif id (cask, chest, candles, figure, table, dice, token, water, bells,
## desk, notice, chain, pillar, crown, glass).
var motif: String = "candles":
	set(v):
		motif = v
		queue_redraw()
## Act 1 to 3: picks the accent ramp.
var act: int = 1:
	set(v):
		act = v
		queue_redraw()

const OBJECT_SCALE: float = 1.5
const WIDE_MOTIFS: Array[String] = ["water", "bells", "chain", "pillar"]

var _t: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var ramp: Array = NodeUiKit.act_ramp(act)
	var w: float = size.x
	var h: float = size.y
	var floor_y: float = roundf(h * 0.74)
	# Wall: dark ramp bands, then stone courses.
	draw_rect(Rect2(0, 0, w, h), ramp[0])
	draw_rect(Rect2(0, 0, w, floor_y), ramp[1])
	var row: int = 0
	var y: float = 6.0
	while y < floor_y - 4.0:
		var off: float = 0.0 if row % 2 == 0 else 14.0
		var x: float = -off
		while x < w:
			draw_rect(Rect2(roundf(x) + 1, y + 1, 26, 10), Color(ramp[2], 0.35))
			x += 28.0
		y += 12.0
		row += 1
	# Floor.
	draw_rect(Rect2(0, floor_y, w, h - floor_y), NodeUiKit.UMBRA)
	draw_line(Vector2(0, floor_y), Vector2(w, floor_y), ramp[3], 1.0)
	for i: int in 6:
		var fx: float = roundf(w * float(i) / 6.0)
		draw_line(Vector2(fx, floor_y + 2), Vector2(fx - 10, h), Color(NodeUiKit.SOOT, 0.6), 1.0)
	# Breathing candlelight (concentric rings, Hearthlight ramp).
	var light_c := Vector2(roundf(w * 0.5), roundf(floor_y - h * 0.2))
	var breathe: float = 1.0 + 0.03 * sin(_t * 2.3) + 0.015 * sin(_t * 7.1)
	var rings: int = 10
	for i: int in rings:
		var k: float = float(i) / float(rings)
		var rr: float = roundf(h * (0.58 - 0.5 * k) * breathe)
		draw_circle(light_c, rr, Color(NodeUiKit.HEARTH[3 + mini(int(k * 3.0), 2)], 0.035 + 0.012 * float(i) * k))
	# Floor glow under the motif.
	draw_rect(Rect2(light_c.x - w * 0.3, floor_y + 1, w * 0.6, 3), Color(NodeUiKit.HEARTH[3], 0.18))
	# Object motifs are authored at 1x around the floor centre and drawn at
	# OBJECT_SCALE; scene-wide motifs (water, bells, pillar) are drawn as is.
	if motif in WIDE_MOTIFS:
		_draw_motif(light_c, floor_y, w, h, ramp)
		_edges(w, h)
		return
	var origin := Vector2(light_c.x, floor_y)
	draw_set_transform(origin * (1.0 - OBJECT_SCALE), 0.0, Vector2(OBJECT_SCALE, OBJECT_SCALE))
	_draw_motif(light_c, floor_y, w, h, ramp)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_edges(w, h)


func _edges(w: float, h: float) -> void:
	for i: int in 8:
		var a: float = 0.10 * float(8 - i) / 8.0
		draw_rect(Rect2(i * 2, i * 2, w - i * 4, h - i * 4), Color(NodeUiKit.INK, a), false, 2.0)


func _draw_motif(c: Vector2, floor_y: float, w: float, h: float, ramp: Array) -> void:
	match motif:
		"cask":
			_cask(Vector2(c.x - 36, floor_y), 1.0)
			_cask(Vector2(c.x + 30, floor_y), 0.8)
			draw_rect(Rect2(c.x - 40, floor_y + 6, 34, 4), NodeUiKit.WINE)
		"chest":
			_chest(Vector2(c.x, floor_y))
		"candles":
			_altar(Vector2(c.x, floor_y))
		"figure", "crown":
			_figure(Vector2(c.x, floor_y), motif == "crown")
		"table", "dice", "token", "glass":
			_table(Vector2(c.x, floor_y))
		"water":
			_water(floor_y, w, h, ramp)
		"bells":
			_bells(c, floor_y, w, ramp)
		"desk", "notice":
			_desk(Vector2(c.x, floor_y), motif == "notice")
		"chain", "pillar":
			_pillar(Vector2(c.x, floor_y), h, motif == "chain")
		_:
			_altar(Vector2(c.x, floor_y))


func _flame(p: Vector2, s: float) -> void:
	var flick: float = 1.0 + 0.15 * sin(_t * 9.0 + p.x)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7 * s * flick), p + Vector2(3 * s, 0), p + Vector2(-3 * s, 0)]), NodeUiKit.FLAME)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -4 * s * flick), p + Vector2(1.5 * s, 0), p + Vector2(-1.5 * s, 0)]), NodeUiKit.SPARK)


func _cask(base: Vector2, s: float) -> void:
	var r := Rect2(base.x - 22 * s, base.y - 46 * s, 44 * s, 46 * s)
	draw_rect(r, NodeUiKit.DARK_OAK)
	draw_rect(Rect2(r.position.x + 4 * s, r.position.y, 6 * s, r.size.y), NodeUiKit.OAK)
	for band: float in [0.18, 0.5, 0.82]:
		draw_rect(Rect2(r.position.x - 1, r.position.y + r.size.y * band, r.size.x + 2, 3), NodeUiKit.ASH)
	draw_rect(r, NodeUiKit.INK, false, 1.0)
	var drip: float = fmod(_t * 18.0, 14.0)
	draw_rect(Rect2(base.x + 6 * s, base.y - 18 * s + drip, 2, 3), NodeUiKit.HONEY)


func _chest(base: Vector2) -> void:
	draw_rect(Rect2(base.x - 34, base.y - 30, 68, 30), NodeUiKit.DARK_OAK)
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - 36, base.y - 30), Vector2(base.x + 36, base.y - 30),
		Vector2(base.x + 30, base.y - 44), Vector2(base.x - 30, base.y - 44)]), NodeUiKit.OAK)
	for bx: float in [-26.0, 22.0]:
		draw_rect(Rect2(base.x + bx, base.y - 44, 4, 44), NodeUiKit.ASH)
	draw_rect(Rect2(base.x - 6, base.y - 34, 12, 12), NodeUiKit.GOLD)
	draw_rect(Rect2(base.x - 2, base.y - 30, 4, 5), NodeUiKit.INK)
	draw_rect(Rect2(base.x - 36, base.y - 44, 72, 44), NodeUiKit.INK, false, 1.0)
	var glint: float = 0.5 + 0.5 * sin(_t * 3.0)
	draw_rect(Rect2(base.x + 2, base.y - 33, 2, 2), Color(NodeUiKit.SPARK, glint))


func _altar(base: Vector2) -> void:
	draw_rect(Rect2(base.x - 40, base.y - 26, 80, 26), NodeUiKit.DUSK)
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - 44, base.y - 26), Vector2(base.x + 44, base.y - 26),
		Vector2(base.x + 40, base.y - 18), Vector2(base.x - 40, base.y - 18)]), NodeUiKit.BONE)
	for i: int in 7:
		var dx: float = -36.0 + float(i) * 12.0
		draw_rect(Rect2(base.x + dx, base.y - 26, 3, 6 + (i * 5) % 9), NodeUiKit.CANDLE)
	for p: Vector2 in [Vector2(-18, 0), Vector2(0, 0), Vector2(18, 0)]:
		var hgt: float = 14.0 + absf(p.x) * 0.3
		draw_rect(Rect2(base.x + p.x - 3, base.y - 26 - hgt, 6, hgt), NodeUiKit.CANDLE)
		_flame(Vector2(base.x + p.x, base.y - 27 - hgt), 1.2)


func _figure(base: Vector2, crowned: bool) -> void:
	if crowned:
		draw_rect(Rect2(base.x - 20, base.y - 22, 40, 22), NodeUiKit.DARK_OAK)
		draw_circle(Vector2(base.x, base.y - 30), 9, NodeUiKit.ASH)
		draw_circle(Vector2(base.x + 8, base.y - 34), 4, NodeUiKit.ASH)
		draw_rect(Rect2(base.x - 6, base.y - 44, 12, 5), NodeUiKit.GOLD)
		draw_rect(Rect2(base.x - 6, base.y - 47, 2, 3), NodeUiKit.GOLD)
		draw_rect(Rect2(base.x + 4, base.y - 47, 2, 3), NodeUiKit.GOLD)
		draw_rect(Rect2(base.x + 10, base.y - 35, 2, 2), NodeUiKit.EMBER_RED)
		draw_line(Vector2(base.x - 9, base.y - 26), Vector2(base.x - 22, base.y - 20), NodeUiKit.PEWTER, 1.0)
		return
	var sway: float = roundf(sin(_t * 1.4) * 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - 16 + sway, base.y), Vector2(base.x + 16 + sway, base.y),
		Vector2(base.x + 9, base.y - 48), Vector2(base.x - 9, base.y - 48)]), NodeUiKit.INK)
	draw_circle(Vector2(base.x, base.y - 56), 9, NodeUiKit.INK)
	draw_rect(Rect2(base.x - 4, base.y - 58, 2, 2), NodeUiKit.ICE)
	draw_rect(Rect2(base.x + 2, base.y - 58, 2, 2), NodeUiKit.ICE)


func _table(base: Vector2) -> void:
	# A hooded figure behind the table (dealer, shadow, bride).
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - 22, base.y - 30), Vector2(base.x + 22, base.y - 30),
		Vector2(base.x + 12, base.y - 70), Vector2(base.x - 12, base.y - 70)]), NodeUiKit.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - 11, base.y - 68), Vector2(base.x + 11, base.y - 68),
		Vector2(base.x + 8, base.y - 86), Vector2(base.x, base.y - 92), Vector2(base.x - 8, base.y - 86)]), NodeUiKit.INK)
	draw_rect(Rect2(base.x - 52, base.y - 30, 104, 6), NodeUiKit.MOSS_DARK)
	draw_rect(Rect2(base.x - 52, base.y - 31, 104, 1), NodeUiKit.MOSS)
	draw_rect(Rect2(base.x - 46, base.y - 24, 4, 24), NodeUiKit.DARK_OAK)
	draw_rect(Rect2(base.x + 42, base.y - 24, 4, 24), NodeUiKit.DARK_OAK)
	for i: int in 3:
		var cx: float = base.x - 30 + float(i) * 22
		draw_rect(Rect2(cx, base.y - 42, 12, 16), NodeUiKit.CANDLE)
		draw_rect(Rect2(cx, base.y - 42, 12, 16), NodeUiKit.INK, false, 1.0)
		draw_rect(Rect2(cx + 4, base.y - 37, 4, 5), NodeUiKit.EMBER_RED if i == 1 else NodeUiKit.SOOT)
	match motif:
		"dice":
			for d: Vector2 in [Vector2(30, -36), Vector2(40, -34)]:
				draw_rect(Rect2(base.x + d.x, base.y + d.y, 6, 6), NodeUiKit.BONE)
				draw_rect(Rect2(base.x + d.x + 2, base.y + d.y + 2, 2, 2), NodeUiKit.INK)
		"token":
			draw_circle(Vector2(base.x + 38, base.y - 35), 5, NodeUiKit.ARCANE_LIGHT)
			draw_circle(Vector2(base.x + 38, base.y - 35), 2, NodeUiKit.ARCANE_DEEP)
		"glass":
			draw_rect(Rect2(base.x + 34, base.y - 44, 6, 12), Color(NodeUiKit.ICE, 0.6))
			_flame(Vector2(base.x + 37, base.y - 44), 1.0)


func _water(floor_y: float, w: float, h: float, ramp: Array) -> void:
	var y0: float = floor_y - 10
	draw_rect(Rect2(0, y0, w, h - y0), ramp[1])
	for i: int in 8:
		var yy: float = y0 + 6 + float(i) * 8
		var dx: float = roundf(sin(_t * 1.5 + float(i)) * 6.0)
		draw_line(Vector2(10 + dx, yy), Vector2(w * 0.45 + dx, yy), Color(ramp[4], 0.35), 1.0)
		draw_line(Vector2(w * 0.55 - dx, yy + 3), Vector2(w - 10 - dx, yy + 3), Color(ramp[3], 0.3), 1.0)
	draw_rect(Rect2(w * 0.5 - 14, y0 + 14, 28, 18), Color(NodeUiKit.DARK_OAK, 0.7))
	draw_line(Vector2(w * 0.5, y0 + 14), Vector2(w * 0.5 + 40, y0 - 60), NodeUiKit.ASH, 2.0)
	var bubble: float = fmod(_t * 10.0, 30.0)
	draw_circle(Vector2(w * 0.5 - 6, y0 + 10 - bubble), 1.5, Color(ramp[5], 0.7))


func _bells(c: Vector2, floor_y: float, w: float, ramp: Array) -> void:
	draw_rect(Rect2(0, 12, w, 4), NodeUiKit.DARK_OAK)
	for i: int in 5:
		var bx: float = w * (0.18 + 0.16 * float(i))
		var swing: float = sin(_t * 1.2 + float(i)) * 2.0
		var by: float = 34.0 + float((i * 7) % 18)
		draw_line(Vector2(bx, 16), Vector2(bx + swing, by), NodeUiKit.ASH, 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(bx + swing - 4, by), Vector2(bx + swing + 4, by),
			Vector2(bx + swing + 9, by + 16), Vector2(bx + swing - 9, by + 16)]), ramp[3])
		draw_rect(Rect2(bx + swing - 1, by + 16, 2, 3), NodeUiKit.INK)
	_water(floor_y + 8, w, size.y, ramp)


func _desk(base: Vector2, notice: bool) -> void:
	if notice:
		draw_rect(Rect2(base.x - 8, base.y - 90, 16, 90), NodeUiKit.DARK_OAK)
		draw_rect(Rect2(base.x - 26, base.y - 76, 52, 40), NodeUiKit.STRAW)
		for i: int in 4:
			draw_rect(Rect2(base.x - 20, base.y - 70 + i * 7, 40 - (i % 2) * 12, 2), NodeUiKit.SOOT)
		draw_circle(Vector2(base.x + 14, base.y - 44), 5, NodeUiKit.BLOOD)
		draw_rect(Rect2(base.x - 2, base.y - 79, 4, 4), NodeUiKit.ASH)
		return
	draw_rect(Rect2(base.x - 46, base.y - 32, 92, 6), NodeUiKit.OAK)
	draw_rect(Rect2(base.x - 42, base.y - 26, 4, 26), NodeUiKit.DARK_OAK)
	draw_rect(Rect2(base.x + 38, base.y - 26, 4, 26), NodeUiKit.DARK_OAK)
	draw_rect(Rect2(base.x - 30, base.y - 40, 40, 8), NodeUiKit.STRAW)
	draw_line(Vector2(base.x - 10, base.y - 40), Vector2(base.x - 10, base.y - 32), NodeUiKit.TAN, 1.0)
	draw_line(Vector2(base.x + 22, base.y - 32), Vector2(base.x + 30, base.y - 52), NodeUiKit.CANDLE, 1.0)
	draw_rect(Rect2(base.x + 14, base.y - 38, 6, 6), NodeUiKit.INK)


func _pillar(base: Vector2, h: float, chain: bool) -> void:
	draw_rect(Rect2(base.x - 18, 0, 36, base.y), NodeUiKit.DUSK)
	draw_rect(Rect2(base.x - 18, 0, 6, base.y), NodeUiKit.ASH)
	for i: int in 6:
		draw_rect(Rect2(base.x - 6, 20 + i * 14, 12, 2), NodeUiKit.FLAME if i % 3 != 2 else NodeUiKit.SOOT)
	if chain:
		var y: float = 10.0
		while y < base.y:
			draw_rect(Rect2(base.x + 22, y, 10, 14), NodeUiKit.ASH, false, 2.0)
			y += 12.0
		draw_rect(Rect2(base.x + 24, base.y - 50, 6, 4), NodeUiKit.FLAME)
