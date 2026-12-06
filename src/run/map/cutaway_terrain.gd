class_name CutawayTerrain
extends Control
## The still layer of the cellar cutaway (run-map.md "Presentation"): the
## room above (the Hollow Flagon's taproom in Act 1, the floor of the act
## above later), the foundations, strata and stones of the act's earth,
## every passage (ladder, rope drop, stairs, crawl tunnel) and every chamber
## with its vignette. Unlit chambers beyond the lantern are drawn as bare
## cavities: their contents are not painted at all, so nothing leaks.
##
## Drawn once per change (see [method paint]); the view scrolls it by moving
## its parent, and the light overlay darkens it.

const P = preload("res://src/run/map/run_palette.gd")
const H := CutawayTheme.H
## Top of the earth below the room above (world px).
const GROUND_Y: float = 72.0

var _plan: CutawayLayout
var _th: CutawayTheme
var _tiers: Dictionary = {}
var _seed: int = 0


## Paints [param plan] in [param th] colours. [param tiers] maps node ids to
## [enum CutawayCursor.Tier]; [param look_seed] varies only decoration.
func paint(plan: CutawayLayout, th: CutawayTheme, tiers: Dictionary, look_seed: int) -> void:
	_plan = plan
	_th = th
	_tiers = tiers
	_seed = look_seed
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = plan.world_size
	queue_redraw()


func _draw() -> void:
	if _plan == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	_draw_strata(rng)
	_draw_stones(rng)
	_draw_accents(rng)
	_draw_foundations(rng)
	_draw_room_above()
	for p: CutawayLayout.Passage in _plan.passages:
		_carve_passage(p)
	for c: CutawayLayout.Chamber in _plan.chambers.values():
		_carve_chamber(c)
	for p: CutawayLayout.Passage in _plan.passages:
		_furnish_passage(p)
	for c: CutawayLayout.Chamber in _plan.chambers.values():
		_furnish_chamber(c)


func _known(c: CutawayLayout.Chamber) -> bool:
	if c.node == null:
		return true
	var t: int = int(_tiers.get(c.id, CutawayCursor.Tier.DARK))
	return CutawayCursor.type_known(c.node, t as CutawayCursor.Tier)


# --- Earth -------------------------------------------------------------------

func _wave(x: float, base: float, ph: Vector3, amp: float) -> float:
	return roundf(base + sin(x * 0.021 + ph.x) * amp + sin(x * 0.057 + ph.y) * amp * 0.45 + sin(x * 0.13 + ph.z) * amp * 0.2)


func _draw_strata(rng: RandomNumberGenerator) -> void:
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(0, GROUND_Y, w, h - GROUND_Y), _th.rock[1])
	var y: float = GROUND_Y + 60.0
	var i: int = 0
	var cycle: Array[int] = [2, 1, 3, 1, 2, 0]
	while y < h:
		var ph := Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		var amp: float = rng.randf_range(3.0, 7.0)
		var depth: float = clampf((y - GROUND_Y) / maxf(h - GROUND_Y, 1.0), 0.0, 1.0)
		var col: Color = _th.rock[cycle[i % cycle.size()]].lerp(_th.rock[0], depth * 0.45)
		var top := PackedVector2Array()
		var x: float = 0.0
		while x <= w:
			var yy: float = _wave(x, y, ph, amp)
			top.append(Vector2(x, yy))
			top.append(Vector2(minf(x + 4.0, w), yy))
			x += 4.0
		var poly := top.duplicate()
		poly.append(Vector2(w, h))
		poly.append(Vector2(0, h))
		draw_colored_polygon(poly, col)
		draw_polyline(top, Color(_th.rock_hi, 0.55), 1.0)
		var under := PackedVector2Array()
		for p: Vector2 in top:
			under.append(p + Vector2(0, 1))
		draw_polyline(under, Color(_th.rock_lo, 0.5), 1.0)
		y += rng.randf_range(46.0, 84.0)
		i += 1


func _draw_stones(rng: RandomNumberGenerator) -> void:
	var count: int = int(size.x * (size.y - GROUND_Y) / 240.0)
	for i: int in count:
		var p := Vector2(roundf(rng.randf() * size.x), roundf(GROUND_Y + 40.0 + rng.randf() * (size.y - GROUND_Y - 40.0)))
		var sw: float = float(rng.randi_range(2, 7))
		var sh: float = float(rng.randi_range(2, 4))
		var tone: int = rng.randi_range(0, 9)
		if tone < 6:
			# Pebbles: body, lit top, shadowed base.
			var body: Color = _th.rock[2 + (tone % 2)].lerp(_th.rock_hi, 0.15)
			draw_rect(Rect2(p, Vector2(sw, sh)), body)
			draw_rect(Rect2(p, Vector2(sw, 1)), _th.rock_hi)
			draw_rect(Rect2(p + Vector2(0, sh), Vector2(sw, 1)), _th.rock_lo)
		elif tone < 9:
			# Grit specks.
			draw_rect(Rect2(p, Vector2(1, 1)), _th.rock_hi)
		else:
			# A larger rounded stone: dark rim, body, lit crown.
			var rx: float = sw * 0.5 + 3.0
			var ry: float = sh * 0.5 + 2.0
			var body := PackedVector2Array()
			for k: int in 8:
				var a: float = TAU * float(k) / 8.0
				var wob: float = 1.0 + (rng.randf() - 0.5) * 0.3
				body.append((p + Vector2(cos(a) * rx * wob, sin(a) * ry * wob)).round())
			var rim := PackedVector2Array()
			for q: Vector2 in body:
				rim.append(q + (q - p).normalized())
			draw_colored_polygon(rim, _th.rock_lo)
			draw_colored_polygon(body, _th.rock[3].lerp(_th.rock_hi, 0.3))
			draw_rect(Rect2(p + Vector2(-rx * 0.5, -ry + 1.0), Vector2(rx, 1)).abs(), _th.rock_hi.lerp(P.N6, 0.2))


func _draw_accents(rng: RandomNumberGenerator) -> void:
	match _th.act:
		1:
			# Roots reaching down from the tavern's foundations, mould blooms.
			for i: int in 7:
				var x: float = roundf(rng.randf_range(10.0, size.x - 10.0))
				var y: float = GROUND_Y + 70.0
				var pts := PackedVector2Array([Vector2(x, y)])
				for s: int in rng.randi_range(4, 7):
					x += rng.randf_range(-5.0, 5.0)
					y += rng.randf_range(6.0, 11.0)
					pts.append(Vector2(roundf(x), roundf(y)))
				draw_polyline(pts, P.W1, 2.0)
				draw_polyline(pts, P.W2.lerp(_th.rock[2], 0.4), 1.0)
			for i: int in 26:
				var c := Vector2(roundf(rng.randf() * size.x), roundf(GROUND_Y + 90.0 + rng.randf() * (size.y - GROUND_Y - 120.0)))
				for k: int in rng.randi_range(3, 7):
					var o := Vector2(rng.randi_range(-5, 5), rng.randi_range(-3, 3))
					draw_rect(Rect2(c + o, Vector2(2, 2)), _th.accent[rng.randi_range(1, 2)])
				draw_rect(Rect2(c, Vector2(1, 1)), _th.accent[4])
		2:
			# Seepage streaks, lead pipes and a flooded bottom.
			for i: int in 22:
				var x: float = roundf(rng.randf() * size.x)
				var y: float = roundf(GROUND_Y + 60.0 + rng.randf() * (size.y - 200.0))
				var l: float = rng.randf_range(14.0, 46.0)
				draw_rect(Rect2(x, y, 1, l), Color(_th.accent[3], 0.35))
				draw_rect(Rect2(x, y + l, 1, 1), _th.accent[5])
			for i: int in 3:
				var y: float = roundf(GROUND_Y + 140.0 + float(i) * (size.y - 260.0) / 3.0 + rng.randf_range(-20, 20))
				var x0: float = rng.randf_range(-20.0, 60.0)
				var x1: float = x0 + rng.randf_range(140.0, 260.0)
				draw_rect(Rect2(x0, y - 3, x1 - x0, 6), P.N1)
				draw_rect(Rect2(x0, y - 2, x1 - x0, 4), P.N5.lerp(_th.accent[2], 0.3))
				draw_rect(Rect2(x0, y - 2, x1 - x0, 1), P.N6)
				var j: float = x0 + 30.0
				while j < x1:
					draw_rect(Rect2(j, y - 4, 3, 8), P.N4)
					j += 48.0
			var water_y: float = size.y - 44.0
			draw_rect(Rect2(0, water_y, size.x, size.y - water_y), _th.accent[1])
			draw_rect(Rect2(0, water_y, size.x, 2), _th.accent[3])
			var x2: float = 6.0
			while x2 < size.x:
				draw_rect(Rect2(x2, water_y + 6 + fmod(x2 * 0.37, 9.0), 6, 1), Color(_th.accent[4], 0.45))
				x2 += 23.0
		3:
			# Gold veins and coin glints in the velvet rock.
			for i: int in 9:
				var x: float = rng.randf() * size.x
				var y: float = GROUND_Y + 80.0 + rng.randf() * (size.y - GROUND_Y - 120.0)
				var pts := PackedVector2Array([Vector2(roundf(x), roundf(y))])
				for s: int in rng.randi_range(3, 6):
					x += rng.randf_range(6.0, 14.0) * (1.0 if i % 2 == 0 else -1.0)
					y += rng.randf_range(-5.0, 6.0)
					pts.append(Vector2(roundf(x), roundf(y)))
				draw_polyline(pts, Color(P.F5, 0.55), 1.0)
				draw_rect(Rect2(pts[pts.size() / 2], Vector2(1, 1)), P.F6)
			for i: int in 30:
				var p := Vector2(roundf(rng.randf() * size.x), roundf(GROUND_Y + 60.0 + rng.randf() * (size.y - GROUND_Y - 80.0)))
				draw_rect(Rect2(p, Vector2(2, 1)), Color(P.F5, 0.6))


func _draw_foundations(rng: RandomNumberGenerator) -> void:
	# Brick courses under the room above, crumbling into the earth.
	var bw: float = 14.0
	var bh: float = 7.0
	var rows: int = 9
	for r: int in rows:
		var y: float = GROUND_Y + float(r) * bh
		var x: float = -bw * 0.5 if r % 2 == 1 else 0.0
		var keep: float = 1.0 - float(r) / float(rows) * 0.85
		while x < size.x:
			if rng.randf() < keep:
				var col: Color = _th.brick[rng.randi_range(0, 1)]
				draw_rect(Rect2(x, y, bw, bh), _th.mortar)
				draw_rect(Rect2(x + 1, y + 1, bw - 1, bh - 1), col)
				draw_rect(Rect2(x + 1, y + 1, bw - 1, 1), col.lerp(_th.rock_hi, 0.5))
				if rng.randf() < 0.12:
					draw_rect(Rect2(x + 3, y + 3, 4, 2), _th.accent[2] if _th.act == 1 else col.darkened(0.25))
			x += bw


func _draw_room_above() -> void:
	var w: float = size.x
	var mid: float = _plan.start_chamber().centre().x
	match _th.act:
		1:
			# The Hollow Flagon's taproom: panelled wall, fireplace, bar.
			draw_rect(Rect2(0, 0, w, 62), H[1].lerp(P.W1, 0.35))
			var x: float = 0.0
			while x < w:
				draw_rect(Rect2(x, 0, 1, 40), P.W1)
				draw_rect(Rect2(x + 1, 0, 1, 40), H[1].lerp(P.W3, 0.25))
				x += 11.0
			draw_rect(Rect2(0, 38, w, 4), P.W3)
			draw_rect(Rect2(0, 38, w, 1), P.W4)
			draw_rect(Rect2(0, 42, w, 20), P.W2)
			x = 4.0
			while x < w:
				draw_rect(Rect2(x, 45, 20, 14), P.W2.lerp(P.W1, 0.4))
				draw_rect(Rect2(x, 45, 20, 1), P.W1)
				x += 26.0
			_fireplace(Vector2(56, 62))
			_bar(Vector2(w - 118, 62))
			for sx: float in [w - 168.0, w - 144.0]:
				draw_rect(Rect2(sx - 6, 46, 12, 3), P.W3)
				draw_rect(Rect2(sx - 6, 46, 12, 1), P.W4)
				draw_rect(Rect2(sx - 5, 49, 2, 13), P.W1)
				draw_rect(Rect2(sx + 3, 49, 2, 13), P.W1)
			_floorboards(P.W3, P.W4, P.W1)
		2:
			# The lowest cellar of Act 1: mouldy brick, barrels, a broken grate.
			var m: Array[Color] = CutawayTheme.M
			draw_rect(Rect2(0, 0, w, 62), P.N3.lerp(m[1], 0.3))
			var y: float = 0.0
			var r: int = 0
			while y < 62.0:
				var x: float = -7.0 if r % 2 == 1 else 0.0
				while x < w:
					draw_rect(Rect2(x + 1, y + 1, 13, 6), P.N4.lerp(m[2], 0.25))
					draw_rect(Rect2(x + 1, y + 1, 13, 1), P.N5.lerp(m[3], 0.2))
					x += 14.0
				y += 7.0
				r += 1
			for bx: float in [30.0, 52.0, w - 60.0]:
				_barrel(Vector2(bx, 62))
			_floorboards(P.N4, P.N5, P.N2)
		3:
			# The cistern floor of Act 2: arches over dark water.
			var t: Array[Color] = CutawayTheme.T
			draw_rect(Rect2(0, 0, w, 62), t[1])
			var ax: float = -20.0
			while ax < w:
				draw_rect(Rect2(ax, 6, 8, 56), CutawayTheme.C2)
				draw_rect(Rect2(ax, 6, 1, 56), t[2])
				draw_arc(Vector2(ax + 44, 30), 36.0, PI, TAU, 18, CutawayTheme.C2, 6.0)
				ax += 88.0
			draw_rect(Rect2(0, 44, w, 18), t[2])
			draw_rect(Rect2(0, 44, w, 1), t[4])
			var gx: float = 8.0
			while gx < w:
				draw_rect(Rect2(gx, 50 + fmod(gx, 7.0), 8, 1), Color(t[5], 0.5))
				gx += 31.0
			_floorboards(P.N4.lerp(CutawayTheme.C2, 0.4), P.C3, P.C1)
	# The way down: an open hatch and its ladder to the landing.
	var land: CutawayLayout.Chamber = _plan.start_chamber()
	var hx: float = roundf(mid)
	draw_rect(Rect2(hx - 13, 60, 26, GROUND_Y - 60 + 2), P.N1)
	draw_rect(Rect2(hx - 11, 62, 22, GROUND_Y - 60), _th.cavity)
	draw_rect(Rect2(hx - 12, GROUND_Y, 24, land.rect.position.y - GROUND_Y + 2), P.N1)
	draw_rect(Rect2(hx - 11, GROUND_Y, 22, land.rect.position.y - GROUND_Y + 2), _th.cavity)
	# Open lid leaning back.
	draw_colored_polygon(PackedVector2Array([Vector2(hx + 13, 60), Vector2(hx + 16, 38), Vector2(hx + 20, 38), Vector2(hx + 18, 60)]), P.W3)
	draw_polyline(PackedVector2Array([Vector2(hx + 13, 60), Vector2(hx + 16, 38), Vector2(hx + 20, 38), Vector2(hx + 18, 60)]), P.N1, 1.0)
	_ladder(hx, 58.0, land.floor_y() - 1.0, 12.0)


func _floorboards(base: Color, hi: Color, seam: Color) -> void:
	var w: float = size.x
	draw_rect(Rect2(0, 60, w, GROUND_Y - 60), base)
	draw_rect(Rect2(0, 60, w, 1), hi)
	draw_rect(Rect2(0, GROUND_Y - 1, w, 1), seam)
	var x: float = 7.0
	var k: int = 0
	while x < w:
		draw_rect(Rect2(x, 61 + (k % 2) * 5, 1, 5), seam)
		x += 23.0
		k += 1
	# Joists into the foundations.
	x = 18.0
	while x < w:
		draw_rect(Rect2(x, GROUND_Y, 6, 9), seam)
		draw_rect(Rect2(x + 1, GROUND_Y, 4, 8), base.darkened(0.2))
		x += 64.0


func _fireplace(b: Vector2) -> void:
	draw_rect(Rect2(b.x - 30, b.y - 46, 60, 46), P.N4)
	draw_rect(Rect2(b.x - 30, b.y - 46, 60, 2), P.N6)
	draw_rect(Rect2(b.x - 34, b.y - 48, 68, 4), P.W3)
	draw_rect(Rect2(b.x - 34, b.y - 48, 68, 1), P.W4)
	draw_rect(Rect2(b.x - 18, b.y - 30, 36, 30), P.N1)
	draw_rect(Rect2(b.x - 16, b.y - 28, 32, 28), H[0])
	draw_rect(Rect2(b.x - 12, b.y - 5, 24, 3), P.W2)
	# Mugs on the mantel.
	for mx: float in [-24.0, 16.0, 22.0]:
		draw_rect(Rect2(b.x + mx, b.y - 53, 4, 5), P.N6)
		draw_rect(Rect2(b.x + mx, b.y - 53, 4, 1), P.N7)


## Where the taproom fire burns (effects layer); Act 1 only.
static func taproom_fire() -> Vector2:
	return Vector2(56, 58)


func _bar(b: Vector2) -> void:
	# Shelf of kegs behind the counter.
	draw_rect(Rect2(b.x - 6, b.y - 52, 120, 3), P.W3)
	for i: int in 4:
		var c := Vector2(b.x + 8 + i * 26, b.y - 44)
		draw_circle(c, 7.0, P.W1)
		draw_circle(c, 6.0, P.W3)
		draw_arc(c, 6.0, 0, TAU, 16, P.N5, 1.0)
		draw_rect(Rect2(c.x - 1, c.y - 1, 2, 2), P.F5)
	# Counter.
	draw_rect(Rect2(b.x - 4, b.y - 24, 124, 24), P.W2)
	draw_rect(Rect2(b.x - 8, b.y - 27, 132, 4), P.W4)
	draw_rect(Rect2(b.x - 8, b.y - 27, 132, 1), P.W5)
	var x: float = b.x
	while x < b.x + 118.0:
		draw_rect(Rect2(x, b.y - 22, 1, 20), P.W1)
		x += 20.0
	# Taps and a tankard.
	for tx: float in [20.0, 30.0]:
		draw_rect(Rect2(b.x + tx, b.y - 34, 2, 7), P.F5)
		draw_rect(Rect2(b.x + tx - 1, b.y - 35, 4, 2), P.W1)
	draw_rect(Rect2(b.x + 60, b.y - 33, 6, 6), P.N6)
	draw_rect(Rect2(b.x + 60, b.y - 34, 6, 2), P.N8)


func _barrel(b: Vector2) -> void:
	draw_rect(Rect2(b.x - 9, b.y - 22, 18, 22), P.N1)
	draw_rect(Rect2(b.x - 8, b.y - 21, 16, 21), P.W3)
	draw_rect(Rect2(b.x - 8, b.y - 21, 3, 21), P.W4)
	for y: float in [-18.0, -6.0]:
		draw_rect(Rect2(b.x - 8, b.y + y, 16, 2), P.N5)


# --- Passages -----------------------------------------------------------------

func _carve_passage(p: CutawayLayout.Passage) -> void:
	if p.is_vertical():
		var r := Rect2(p.a.x - p.bore * 0.5, p.a.y - 3.0, p.bore, p.b.y - p.a.y + 6.0)
		draw_rect(r.grow_individual(1, 0, 1, 0), P.N1)
		draw_rect(r, _th.cavity)
		draw_rect(Rect2(r.position.x, r.position.y, 2, r.size.y), _th.cavity.darkened(0.25))
	else:
		draw_line(p.a, p.b, P.N1, p.bore + 2.0)
		draw_circle(p.a, (p.bore + 2.0) * 0.5, P.N1)
		draw_circle(p.b, (p.bore + 2.0) * 0.5, P.N1)
		draw_line(p.a, p.b, _th.cavity, p.bore)
		draw_circle(p.a, p.bore * 0.5, _th.cavity)
		draw_circle(p.b, p.bore * 0.5, _th.cavity)
		# Ceiling shadow along the bore.
		var n: Vector2 = (p.b - p.a).normalized().orthogonal()
		if n.y > 0.0:
			n = -n
		draw_line(p.a + n * (p.bore * 0.5 - 1.5), p.b + n * (p.bore * 0.5 - 1.5), _th.cavity.darkened(0.3), 2.0)


func _furnish_passage(p: CutawayLayout.Passage) -> void:
	var pa: CutawayLayout.Chamber = _plan.chamber(p.from_id)
	var ch: CutawayLayout.Chamber = _plan.chamber(p.to_id)
	var child_floor: float = ch.floor_y() - 1.0
	# Inside the child the way down is kept dim, so the vignette reads first.
	var inner_top: float = ch.rect.position.y + 2.0
	match p.kind:
		CutawayLayout.LADDER:
			_ladder(p.a.x, p.a.y - 1.0, inner_top, 9.0)
			_ladder(p.a.x, inner_top, child_floor, 9.0, true)
		CutawayLayout.ROPE:
			_rope(p.a.x, p.a.y, child_floor)
		CutawayLayout.STAIRS:
			_stairs(p)
			_ladder(p.b.x, p.b.y - 2.0, child_floor, 8.0, true)
		CutawayLayout.TUNNEL:
			_tunnel(p)
			_ladder(p.b.x, p.b.y - 2.0, child_floor, 8.0, true)
	# The mouth in the parent's floor: a dark gap framed in timber.
	var fy: float = pa.floor_y()
	var hw: float = p.bore * 0.5 + 1.0
	draw_rect(Rect2(p.a.x - hw, fy - 4.0, hw * 2.0, 5.0), P.N1)
	draw_rect(Rect2(p.a.x - hw - 2.0, fy - 4.0, 2.0, 4.0), P.W2)
	draw_rect(Rect2(p.a.x + hw, fy - 4.0, 2.0, 4.0), P.W2)
	if p.kind == CutawayLayout.ROPE:
		draw_rect(Rect2(p.a.x - hw - 3.0, fy - 6.0, hw * 2.0 + 6.0, 3.0), P.W2)
		draw_rect(Rect2(p.a.x - hw - 3.0, fy - 6.0, hw * 2.0 + 6.0, 1.0), P.W3)
		draw_rect(Rect2(p.a.x - 1.0, fy - 6.0, 2.0, 3.0), P.W5)
	# The hatch in the child's ceiling: two timber stubs.
	var cy: float = p.b.y
	draw_rect(Rect2(p.b.x - hw - 2.0, cy - 1.0, 3.0, 3.0), P.W2)
	draw_rect(Rect2(p.b.x + hw - 1.0, cy - 1.0, 3.0, 3.0), P.W2)


func _ladder(x: float, y0: float, y1: float, wide: float, dim: bool = false) -> void:
	var l: float = roundf(x - wide * 0.5)
	var r: float = roundf(x + wide * 0.5) - 2.0
	var ink: Color = P.N1.lerp(_th.cavity, 0.4) if dim else P.N1
	var wood: Color = P.W2 if dim else P.W3
	var lit: Color = P.W3 if dim else P.W4
	draw_rect(Rect2(l - 1, y0, 4, y1 - y0), ink)
	draw_rect(Rect2(r - 1, y0, 4, y1 - y0), ink)
	var y: float = roundf(y0) + 3.0
	while y < y1 - 1.0:
		draw_rect(Rect2(l, y, r - l + 2.0, 2), ink)
		draw_rect(Rect2(l + 1, y, r - l, 1), wood)
		y += 5.0
	draw_rect(Rect2(l, y0, 2, y1 - y0), wood)
	draw_rect(Rect2(r, y0, 2, y1 - y0), wood)
	draw_rect(Rect2(l, y0, 1, y1 - y0), lit)
	draw_rect(Rect2(r, y0, 1, y1 - y0), lit)


func _rope(x: float, y0: float, y1: float) -> void:
	var pts := PackedVector2Array()
	var y: float = y0 - 5.0
	while y <= y1 - 2.0:
		pts.append(Vector2(roundf(x + sin(y * 0.15) * 1.0), y))
		y += 2.0
	draw_polyline(pts, P.N1, 3.0)
	draw_polyline(pts, P.W5, 1.5)
	var k: float = y0 + 6.0
	while k < y1 - 6.0:
		draw_rect(Rect2(roundf(x + sin(k * 0.15)) - 1.5, k, 3, 2), P.W4)
		k += 10.0
	# Coil on the floor below.
	draw_rect(Rect2(x - 5, y1 - 2, 10, 2), P.W4)
	draw_rect(Rect2(x - 4, y1 - 3, 8, 1), P.W5)


func _stairs(p: CutawayLayout.Passage) -> void:
	var dir: float = signf(p.b.x - p.a.x)
	var dx: float = absf(p.b.x - p.a.x)
	var slope: float = (p.b.y - p.a.y) / maxf(dx, 1.0)
	var half: float = p.bore * 0.5 * sqrt(1.0 + slope * slope)
	var tread: float = clampf(6.0 / maxf(slope, 0.4), 4.0, 8.0)
	var steps: int = maxi(2, floori(dx / tread))
	var tw: float = dx / float(steps)
	for i: int in steps:
		var x0: float = p.a.x + dir * tw * float(i)
		var x1: float = x0 + dir * tw
		var yb0: float = p.a.y + slope * tw * float(i) + half - 1.0
		var yb1: float = yb0 + slope * tw
		var tri := PackedVector2Array([Vector2(x0, yb0), Vector2(x1, yb0), Vector2(x1, yb1 + 1.0), Vector2(x0, yb1 + 1.0)])
		draw_colored_polygon(tri, _th.floor_col[0].darkened(0.15))
		draw_line(Vector2(x0, yb0), Vector2(x1, yb0), _th.floor_col[1], 1.0)
		draw_line(Vector2(x1, yb0), Vector2(x1, yb1), P.N1, 1.0)


func _tunnel(p: CutawayLayout.Passage) -> void:
	var dir: Vector2 = (p.b - p.a).normalized()
	var n: Vector2 = dir.orthogonal()
	if n.y < 0.0:
		n = -n
	var half: float = p.bore * 0.5
	# Plank floor.
	draw_line(p.a + n * (half - 1.0), p.b + n * (half - 1.0), P.W2, 2.0)
	# Shoring frames.
	var length: float = p.a.distance_to(p.b)
	var s: float = 10.0
	while s < length - 6.0:
		var c: Vector2 = p.a + dir * s
		draw_line(c - n * half, c + n * half, P.N1, 3.0)
		draw_line(c - n * half, c + n * half, P.W3, 1.0)
		draw_line(c - n * half - dir * 3.0, c - n * half + dir * 3.0, P.W2, 2.0)
		s += 15.0


# --- Chambers ------------------------------------------------------------------

## The cavity outline of [param c] (floor-left corner first, then up and over).
static func outline_of(c: CutawayLayout.Chamber) -> PackedVector2Array:
	var r: Rect2 = c.rect
	var pts := PackedVector2Array()
	match c.shape:
		CutawayLayout.ARCH:
			var ah: float = minf(16.0, r.size.x * 0.22)
			pts.append(Vector2(r.position.x, r.end.y))
			pts.append(Vector2(r.position.x, r.position.y + ah))
			for i: int in range(1, 12):
				var t: float = PI + PI * float(i) / 12.0
				pts.append(Vector2(roundf(r.get_center().x + cos(t) * r.size.x * 0.5), roundf(r.position.y + ah + sin(t) * ah)))
			pts.append(Vector2(r.end.x, r.position.y + ah))
			pts.append(Vector2(r.end.x, r.end.y))
		CutawayLayout.VAULT:
			var rad: float = 9.0
			pts.append(Vector2(r.position.x, r.end.y))
			for i: int in 5:
				var t: float = PI + PI * 0.5 * float(i) / 4.0
				pts.append(Vector2(roundf(r.position.x + rad + cos(t) * rad), roundf(r.position.y + rad + sin(t) * rad)))
			for i: int in 5:
				var t: float = PI * 1.5 + PI * 0.5 * float(i) / 4.0
				pts.append(Vector2(roundf(r.end.x - rad + cos(t) * rad), roundf(r.position.y + rad + sin(t) * rad)))
			pts.append(Vector2(r.end.x, r.end.y))
		CutawayLayout.LAIR:
			var rng := RandomNumberGenerator.new()
			rng.seed = c.look
			pts.append(Vector2(r.position.x + 6, r.end.y))
			pts.append(Vector2(r.position.x, r.end.y - 22))
			pts.append(Vector2(r.position.x + 6, r.position.y + 26))
			var x: float = r.position.x + 14.0
			while x < r.end.x - 14.0:
				var dip: float = 1.0 - absf((x - r.get_center().x) / (r.size.x * 0.5))
				var ty: float = r.position.y + 18.0 - dip * 18.0
				pts.append(Vector2(roundf(x), roundf(ty + rng.randf_range(-2.0, 3.0))))
				if rng.randf() < 0.45:
					pts.append(Vector2(roundf(x + 3.0), roundf(ty + rng.randf_range(7.0, 13.0))))
				x += 8.0
			pts.append(Vector2(r.end.x - 6, r.position.y + 26))
			pts.append(Vector2(r.end.x, r.end.y - 22))
			pts.append(Vector2(r.end.x - 6, r.end.y))
		_:
			pts.append(Vector2(r.position.x, r.end.y))
			pts.append(Vector2(r.position.x, r.position.y))
			pts.append(Vector2(r.end.x, r.position.y))
			pts.append(Vector2(r.end.x, r.end.y))
	return pts


func _carve_chamber(c: CutawayLayout.Chamber) -> void:
	var r: Rect2 = c.rect
	var pts: PackedVector2Array = outline_of(c)
	# Cut edge: a lit lip around the cavity, then Ink.
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, _th.rock_hi.lerp(_th.rock[3], 0.3), 5.0)
	draw_polyline(ring, P.N1, 3.0)
	draw_colored_polygon(pts, _th.cavity)
	var known: bool = _known(c)
	# Back wall: brick courses in arches and the landing, rough rock in vaults.
	if c.shape == CutawayLayout.ARCH or c.shape == CutawayLayout.LANDING:
		var y: float = r.end.y - 11.0
		var k: int = 0
		var top: float = r.position.y + (minf(16.0, r.size.x * 0.22) if c.shape == CutawayLayout.ARCH else 4.0)
		while y > top:
			draw_rect(Rect2(r.position.x + 2, y, r.size.x - 4, 1), _th.cavity_line)
			var x: float = r.position.x + 4.0 + (6.0 if k % 2 == 1 else 0.0)
			while x < r.end.x - 3.0:
				draw_rect(Rect2(x, y - 6, 1, 6), _th.cavity_line)
				x += 13.0
			y -= 7.0
			k += 1
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = c.look
		for i: int in int(r.size.x * r.size.y / 90.0):
			var p := Vector2(roundf(rng.randf_range(r.position.x + 6, r.end.x - 8)), roundf(rng.randf_range(r.position.y + 12, r.end.y - 8)))
			draw_rect(Rect2(p, Vector2(rng.randi_range(2, 5), 1)), _th.cavity_line)
	# Ceiling shadow.
	var ceiling := PackedVector2Array()
	for i: int in range(1, pts.size() - 1):
		ceiling.append(pts[i] + Vector2(0, 2))
	draw_polyline(ceiling, Color(_th.rock_lo, 0.55), 3.0)
	# Floor.
	var fl: Rect2 = Rect2(r.position.x + 1, r.end.y - 4, r.size.x - 2, 4)
	if c.shape == CutawayLayout.LAIR:
		fl = Rect2(r.position.x + 6, r.end.y - 5, r.size.x - 12, 5)
	draw_rect(fl, _th.floor_col[0])
	draw_rect(Rect2(fl.position, Vector2(fl.size.x, 1)), _th.floor_col[1])
	var jx: float = fl.position.x + 9.0 + float(posmod(c.look, 7))
	while jx < fl.end.x - 2.0:
		draw_rect(Rect2(jx, fl.position.y + 1, 1, fl.size.y - 1), P.N1.lerp(_th.floor_col[0], 0.4))
		jx += 15.0
	if not known:
		return
	# Act dressing: mould, water or velvet at the ceiling.
	match _th.act:
		1:
			for i: int in 4:
				var x: float = r.position.x + 8.0 + float(posmod(c.look >> (i * 3), int(r.size.x) - 16))
				draw_rect(Rect2(x, r.position.y + (14.0 if c.shape == CutawayLayout.ARCH else 3.0), 2, 2 + posmod(c.look >> i, 3)), _th.accent[3])
		2:
			var px: float = r.position.x + 10.0 + float(posmod(c.look, int(r.size.x) - 30))
			draw_rect(Rect2(px, r.end.y - 5, 16, 1), _th.accent[3])
			draw_rect(Rect2(px + 3, r.end.y - 5, 4, 1), _th.accent[5])
		3:
			if c.shape != CutawayLayout.LAIR:
				var swag := PackedVector2Array()
				for i: int in 9:
					var t: float = float(i) / 8.0
					swag.append(Vector2(roundf(r.position.x + 6 + t * (r.size.x - 12)), roundf(r.position.y + 14 + sin(t * PI) * 5.0)))
				draw_polyline(swag, Color(_th.accent[2], 0.85), 2.0)
				for i: int in range(1, swag.size() - 1, 2):
					draw_rect(Rect2(swag[i] + Vector2(0, 1), Vector2(1, 2)), Color(P.F5, 0.7))


func _furnish_chamber(c: CutawayLayout.Chamber) -> void:
	if c.node == null:
		_landing_props(c)
		return
	if not _known(c):
		return
	ChamberArt.draw_vignette(self, c.node.type, vignette_base(c), _th, c.look)


## The floor point a chamber's vignette stands on (effects layer anchors).
static func vignette_base(c: CutawayLayout.Chamber) -> Vector2:
	var centred: bool = c.shape == CutawayLayout.LAIR or (c.node != null and c.node.type == MapNode.FINAL)
	return Vector2(c.centre().x + (0.0 if centred else roundf(c.rect.size.x * 0.1)), c.floor_y() - 4.0).round()


func _landing_props(c: CutawayLayout.Chamber) -> void:
	var r: Rect2 = c.rect
	var b := Vector2(r.position.x + 16, r.end.y - 4)
	# Crates and a cask by the steps.
	draw_rect(Rect2(b.x - 1, b.y - 13, 16, 13), P.N1)
	draw_rect(Rect2(b.x, b.y - 12, 14, 12), P.W3)
	draw_rect(Rect2(b.x, b.y - 12, 14, 1), P.W4)
	draw_line(Vector2(b.x, b.y - 12), Vector2(b.x + 14, b.y), P.W2, 1.0)
	draw_rect(Rect2(b.x + 4, b.y - 22, 10, 10), P.N1)
	draw_rect(Rect2(b.x + 5, b.y - 21, 8, 9), P.W2)
	_barrel(Vector2(r.end.x - 20, r.end.y - 4))
	# Wall hook with a coil of rope.
	draw_rect(Rect2(r.end.x - 48, r.position.y + 8, 2, 3), P.N5)
	draw_arc(Vector2(r.end.x - 47, r.position.y + 15), 4.0, 0, TAU, 10, P.W5, 1.5)
