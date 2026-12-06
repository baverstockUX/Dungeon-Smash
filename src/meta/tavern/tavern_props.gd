class_name TavernProps
extends Node2D
## The tavern's drawn props over the painted background (tavern-hub.md,
## Layout): Ysolde's velvet table, the Tale board, the kegs stacked against
## the cold second forge, the dresser, the founder's portrait, the ghost
## table, the bell by the cellar door and the Croupier's card nailed to it.
## Drawn in art bible 4.1 colours with a one pixel ink outline so they sit
## with the painted art.
##
## Two instances are used: [member front] false behind the patrons, true in
## front of them (table tops, the ghost table). Purely visual.

const P = preload("res://src/meta/tavern/tavern_palette.gd")
## The cork of the notice board painted on near.png (first wall tile).
const PAINTED_BOARD: Rect2 = Rect2(553, 131, 61, 40)

## Front layer (drawn over the patrons).
var front: bool = false
## Number of Tale notes pinned to the board, and which one is chosen (-1 none).
var tale_notes: int = 3
var tale_chosen: int = -1
## Indices of notes never drawn before (a red pin).
var tale_new: Array[int] = []
## The cellar door may open (warm light under it).
var door_ready: bool = false
## Story progress 0 to 3 (the portrait's mourning ribbon comes off after the first).
var hands: int = 0
## The Croupier's card is nailed to the cellar door (the third Hand).
var card: bool = false
## The ghost regulars have come back.
var ghosts: bool = false
## near.png paints the notice board (manifest-environments.md, note 2): the
## Tale notes are pinned to it instead of a second, free-standing board.
var painted_board: bool = false

var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	if door_ready and not front:
		queue_redraw()


func _draw() -> void:
	if front:
		_ysolde_table(Vector2(1004, 304))
		_ghost_table(Vector2(694, 304))
	else:
		_dresser(Rect2(656, 130, 74, 132))
		_kegs(Vector2(1131, 262))
		_portrait(Vector2(865, 56))
		if painted_board:
			_tale_notes(PAINTED_BOARD)
		else:
			_tale_board(Rect2(566, 168, 54, 70))
		_cellar_door(Rect2(1210, 187, 46, 75))
		_bell(Vector2(1196, 168))


func _box(r: Rect2, fill: Color, ink: Color = P.N1) -> void:
	draw_rect(r.grow(1.0), ink)
	draw_rect(r, fill)


func _dresser(r: Rect2) -> void:
	_box(r, P.W2)
	draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 4)), P.W3)
	# Plate rack: three shelves of plates and jugs.
	for i: int in 3:
		var y: float = r.position.y + 12.0 + float(i) * 22.0
		draw_rect(Rect2(r.position.x + 4, y + 16, r.size.x - 8, 2), P.W1)
		for j: int in 5:
			var x: float = r.position.x + 9.0 + float(j) * 13.0
			if (i + j) % 2 == 0:
				draw_circle(Vector2(x, y + 9), 5.0, P.N1)
				draw_circle(Vector2(x, y + 9), 4.0, P.N7 if j % 3 != 1 else P.C4)
				draw_circle(Vector2(x, y + 9), 2.0, P.N6)
			else:
				draw_rect(Rect2(x - 3, y + 6, 6, 10), P.N1)
				draw_rect(Rect2(x - 2, y + 7, 4, 8), P.W4 if j != 3 else P.L2)
	# Cupboard doors.
	var cy: float = r.position.y + 80.0
	draw_rect(Rect2(r.position.x + 3, cy, r.size.x - 6, r.size.y - 84), P.W1)
	var half: float = (r.size.x - 10.0) / 2.0
	draw_rect(Rect2(r.position.x + 5, cy + 2, half, r.size.y - 88), P.W3)
	draw_rect(Rect2(r.position.x + 7 + half, cy + 2, half, r.size.y - 88), P.W3)
	draw_rect(Rect2(r.position.x + 5 + half - 3, cy + 20, 2, 4), P.H4)
	draw_rect(Rect2(r.position.x + 9 + half, cy + 20, 2, 4), P.H4)


func _barrel(c: Vector2, w: float, h: float) -> void:
	var r := Rect2(c.x - w / 2.0, c.y - h, w, h)
	_box(r, P.W3)
	draw_rect(Rect2(r.position.x, r.position.y, 3, h), P.W2)
	draw_rect(Rect2(r.end.x - 3, r.position.y, 3, h), P.W2)
	draw_rect(Rect2(r.position.x + 3, r.position.y + 2, 2, h - 4), P.W4)
	for k: float in [0.18, 0.82]:
		draw_rect(Rect2(r.position.x - 1, r.position.y + h * k - 1, w + 2, 3), P.N3)
		draw_rect(Rect2(r.position.x, r.position.y + h * k - 1, w, 1), P.N5)
	draw_circle(Vector2(c.x, c.y - h * 0.5), 2.0, P.N1)


func _kegs(base: Vector2) -> void:
	_barrel(base + Vector2(-24, 0), 24, 30)
	_barrel(base + Vector2(0, 0), 24, 30)
	_barrel(base + Vector2(24, 0), 24, 30)
	_barrel(base + Vector2(-12, -31), 24, 30)
	_barrel(base + Vector2(12, -31), 24, 30)
	# A crate on top and a sack against the stack.
	_box(Rect2(base.x - 8, base.y - 82, 18, 20), P.W4)
	draw_line(Vector2(base.x - 8, base.y - 82), Vector2(base.x + 10, base.y - 62), P.W2, 1.0)
	draw_line(Vector2(base.x + 10, base.y - 82), Vector2(base.x - 8, base.y - 62), P.W2, 1.0)
	var sack := PackedVector2Array([base + Vector2(36, 0), base + Vector2(37, -14), base + Vector2(44, -20), base + Vector2(50, -12), base + Vector2(50, 0)])
	draw_colored_polygon(sack, P.W5)
	draw_polyline(sack, P.N1, 1.0)


func _portrait(c: Vector2) -> void:
	var r := Rect2(c.x - 20, c.y - 24, 40, 48)
	_box(r, P.H3)
	draw_rect(r.grow(-3), P.H2)
	var canvas := r.grow(-5)
	draw_rect(canvas, P.C1)
	# Edric the founder: a stern head and shoulders in dark oils.
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - 13, canvas.end.y), Vector2(c.x - 9, c.y + 6), Vector2(c.x + 9, c.y + 6), Vector2(c.x + 13, canvas.end.y)]), P.W1)
	draw_circle(Vector2(c.x, c.y - 4), 7.0, P.W4)
	draw_rect(Rect2(c.x - 7, c.y - 12, 14, 4), P.N3)
	draw_rect(Rect2(c.x - 4, c.y - 5, 2, 1), P.N1)
	draw_rect(Rect2(c.x + 2, c.y - 5, 2, 1), P.N1)
	draw_rect(Rect2(c.x - 3, c.y + 1, 6, 1), P.W2)
	draw_rect(Rect2(c.x - 1, c.y + 8, 2, 8), P.H5)
	if hands < 1:
		# A black mourning ribbon across the corner until the first Hand is won.
		draw_colored_polygon(PackedVector2Array([r.position, r.position + Vector2(12, 0), r.position + Vector2(0, 12)]), P.N1)
	draw_rect(Rect2(c.x - 8, r.end.y + 2, 16, 4), P.H4)


func _tale_board(r: Rect2) -> void:
	# Legs, then the cork board.
	draw_rect(Rect2(r.position.x + 6, r.end.y - 4, 3, 28), P.W1)
	draw_rect(Rect2(r.end.x - 9, r.end.y - 4, 3, 28), P.W1)
	_box(r, P.W3)
	draw_rect(r.grow(-3), P.W4.lerp(P.W3, 0.4))
	draw_rect(Rect2(r.position.x - 3, r.position.y - 5, r.size.x + 6, 5), P.W2)
	_tale_notes(Rect2(r.position + Vector2(5, 8), Vector2(r.size.x - 10, r.size.y - 22)))
	# A chalked line at the bottom.
	draw_rect(Rect2(r.position.x + 6, r.end.y - 14, r.size.x - 12, 1), P.N7)
	draw_rect(Rect2(r.position.x + 6, r.end.y - 10, r.size.x - 20, 1), P.N7)


## Tonight's Tale notes pinned inside [param area]: up to three, staggered,
## the chosen one lit underneath and new ones with a red pin.
func _tale_notes(area: Rect2) -> void:
	var n: int = clampi(tale_notes, 0, 3)
	var step: float = floorf((area.size.x - 13.0) / 2.0)
	for i: int in n:
		var x: float = area.position.x + float(i) * step
		var y: float = area.position.y + float(i % 2) * 6.0
		var note := Rect2(x, y, 13, 18)
		draw_rect(note.grow(1.0), P.N1)
		draw_rect(note, P.N8 if i == tale_chosen else P.W6)
		for k: int in 4:
			draw_rect(Rect2(x + 2, y + 4 + float(k) * 3.0, 9 - (k % 2) * 3, 1), P.W3)
		draw_circle(Vector2(x + 6.5, y + 1), 1.5, P.F3 if tale_new.has(i) else P.N5)
		if i == tale_chosen:
			draw_rect(Rect2(x - 1, y + 18, 15, 2), P.H5)


func _cellar_door(r: Rect2) -> void:
	# The Croupier's card, nailed above the ring once the third Hand is won.
	if card:
		var c := Rect2(r.position.x + r.size.x / 2.0 - 5, r.position.y + 10, 10, 14)
		draw_rect(c.grow(1.0), P.N1)
		draw_rect(c, P.N2)
		draw_rect(c.grow(-1.0), P.H4, false, 1.0)
		draw_circle(c.get_center(), 2.0, P.F3)
		draw_rect(Rect2(c.get_center().x - 1, c.position.y - 2, 2, 2), P.N6)
	if door_ready:
		var glow: float = 0.55 + 0.15 * sin(_t * 3.0)
		draw_rect(Rect2(r.position.x + 2, r.end.y - 2, r.size.x - 4, 2), Color(P.H5, glow))
		draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 2, r.end.y), Vector2(r.end.x - 2, r.end.y), Vector2(r.end.x + 14, r.end.y + 10), Vector2(r.position.x - 14, r.end.y + 10)]), Color(P.H5, glow * 0.25))


func _bell(c: Vector2) -> void:
	draw_rect(Rect2(c.x - 1, c.y - 10, 12, 2), P.N1)
	draw_rect(Rect2(c.x + 9, c.y - 12, 2, 8), P.N1)
	draw_line(Vector2(c.x, c.y - 8), Vector2(c.x, c.y - 4), P.N4, 1.0)
	var bell := PackedVector2Array([c + Vector2(-3, -4), c + Vector2(3, -4), c + Vector2(5, 4), c + Vector2(-5, 4)])
	draw_colored_polygon(bell, P.H4)
	draw_polyline(bell + PackedVector2Array([bell[0]]), P.N1, 1.0)
	draw_rect(Rect2(c.x - 2, c.y - 3, 1, 5), P.H6)
	draw_rect(Rect2(c.x - 1, c.y + 4, 2, 2), P.N3)


func _ysolde_table(base: Vector2) -> void:
	# A round table with a velvet cloth, a candle, a dish of dice and a cup.
	var top_y: float = base.y - 26.0
	draw_rect(Rect2(base.x - 3, top_y, 6, 26), P.N1)
	draw_rect(Rect2(base.x - 2, top_y, 4, 26), P.W2)
	draw_rect(Rect2(base.x - 12, base.y - 2, 24, 2), P.W1)
	var cloth := PackedVector2Array([
		Vector2(base.x - 30, top_y), Vector2(base.x + 30, top_y), Vector2(base.x + 33, top_y + 13),
		Vector2(base.x + 22, top_y + 10), Vector2(base.x + 12, top_y + 15), Vector2(base.x, top_y + 11),
		Vector2(base.x - 12, top_y + 15), Vector2(base.x - 22, top_y + 10), Vector2(base.x - 33, top_y + 13)])
	draw_colored_polygon(cloth, P.V3)
	draw_polyline(cloth + PackedVector2Array([cloth[0]]), P.N1, 1.0)
	draw_rect(Rect2(base.x - 30, top_y, 60, 2), P.V4)
	for x: float in [-26.0, -6.0, 14.0]:
		draw_rect(Rect2(base.x + x, top_y + 4, 6, 1), P.H4)
	# Candle.
	var flick: float = 0.5 + 0.5 * sin(_t * 9.0)
	draw_rect(Rect2(base.x - 22, top_y - 9, 4, 9), P.N8)
	draw_rect(Rect2(base.x - 21, top_y - 13 + roundf(flick), 2, 4), P.H5)
	draw_circle(Vector2(base.x - 20, top_y - 12), 7.0, Color(P.H5, 0.15))
	# Dice dish and two dice.
	draw_rect(Rect2(base.x + 4, top_y - 3, 18, 3), P.H3)
	draw_rect(Rect2(base.x + 7, top_y - 7, 5, 5), P.V5)
	draw_rect(Rect2(base.x + 14, top_y - 6, 4, 4), P.N8)
	draw_rect(Rect2(base.x + 9, top_y - 6, 1, 1), P.H6)


func _ghost_table(base: Vector2) -> void:
	var top_y: float = base.y - 22.0
	draw_rect(Rect2(base.x - 22, top_y - 1, 44, 5), P.N1)
	draw_rect(Rect2(base.x - 21, top_y, 42, 3), P.W3)
	draw_rect(Rect2(base.x - 18, top_y + 3, 3, 19), P.W1)
	draw_rect(Rect2(base.x + 15, top_y + 3, 3, 19), P.W1)
	# Two untouched tankards, frothed: poured for the regulars who never came back.
	for x: float in [-12.0, 8.0]:
		draw_rect(Rect2(base.x + x - 1, top_y - 9, 8, 9), P.N1)
		draw_rect(Rect2(base.x + x, top_y - 8, 6, 8), P.N5)
		draw_rect(Rect2(base.x + x, top_y - 9, 6, 2), P.N8)
		draw_rect(Rect2(base.x + x + 6, top_y - 6, 2, 4), P.N4)
	if ghosts:
		draw_circle(Vector2(base.x, top_y - 2), 18.0, Color(P.C6, 0.06))
