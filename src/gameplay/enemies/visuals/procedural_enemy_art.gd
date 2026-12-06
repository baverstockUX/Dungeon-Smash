class_name ProceduralEnemyArt
extends Node2D
## Procedural fallback art for enemies without sprites (and for any sprite
## folder that goes missing). Every figure is built from palette shapes with
## an Ink outline, an act rim light, Ember red eyes and a readable pose per
## animation (art bible 4.3, 4.6, 5.3, 5.4). Origin at the feet, facing right;
## [EnemyVisual] flips it. The [code]enemy_fx[/code] shader on this node adds
## flashes, tints and the dissolve.

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

## Entity id that selects the drawing.
var archetype: String = ""
## Animation name (idle, move, windup, attack, hurt, death).
var anim: StringName = &"idle"
## Seconds into [member anim].
var anim_t: float = 0.0
## Act rim colour and elite gold rim.
var act: int = 1
var elite: bool = false
## Body size from data, used by the generic fallback.
var body_size: Vector2 = Vector2(28, 44)
## Per-entity live state the view feeds in (lantern, chains, phase, hand,
## dismounted, guard_up, guard_broken, die_face, hidden).
var extra: Dictionary = {}

var _pulse: float = 0.0


## Advances the pose clock.
func advance(delta: float) -> void:
	anim_t += delta
	_pulse += delta
	queue_redraw()


## Switches animation and restarts its clock.
func play(name_: StringName) -> void:
	if name_ != anim:
		anim = name_
		anim_t = 0.0
	queue_redraw()


func _draw() -> void:
	var rim: Color = P.GOLD if elite else P.act_rim(act)
	var pose: Dictionary = _pose()
	var lean: float = float(pose["lean"])
	var squash: float = float(pose["squash"])
	draw_set_transform(Vector2.ZERO, deg_to_rad(lean), Vector2(1.0 + (1.0 - squash) * 0.3, squash))
	match archetype:
		"drowned_thrall":
			_thrall(pose, rim)
		"eel_lurker":
			_eel(pose, rim)
		"choir_wisp":
			_wisp(pose, rim)
		"card_knight":
			_card_knight(pose, rim)
		"dice_imp":
			_dice_imp(pose, rim)
		"siren_matron":
			_siren(pose, rim)
		"hollow_cantor":
			_cantor(pose, rim)
		"debt_collector":
			_collector(pose, rim)
		"rat_king":
			_rat_king(pose, rim)
		"drowned_choirmaster":
			_choirmaster(pose, rim)
		"lantern_keeper":
			_lantern_keeper(pose, rim)
		"croupiers_champion":
			_champion(pose, rim)
		"croupier":
			_croupier(pose, rim)
		"rat_swarm":
			_rat(pose, rim)
		_:
			_generic(pose, rim)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- Pose ------------------------------------------------------------------

## bob (px, up negative), lean (deg), squash (y scale), arm (-1 extended,
## 0 rest, 1 raised), open (mouth or glow 0..1).
func _pose() -> Dictionary:
	var bob: float = 0.0
	var lean: float = 0.0
	var squash: float = 1.0
	var arm: float = 0.0
	var open: float = 0.0
	match anim:
		&"idle":
			bob = roundf(sin(anim_t * 3.0))
		&"move":
			bob = -roundf(absf(sin(anim_t * 10.0)) * 2.0)
			lean = 4.0
		&"windup":
			var k: float = clampf(anim_t / 0.25, 0.0, 1.0)
			arm = k
			lean = -5.0 * k
			open = k
			bob = roundf(sin(anim_t * 40.0) * 0.6)
		&"attack":
			arm = -1.0
			lean = 7.0
			open = 1.0
		&"hurt":
			lean = -8.0
			bob = -1.0
		&"death":
			var d: float = clampf(anim_t / 0.6, 0.0, 1.0)
			lean = -70.0 * d
			squash = 1.0 - 0.35 * d
	return {"bob": bob, "lean": lean, "squash": squash, "arm": arm, "open": open}


# --- Drawing helpers -------------------------------------------------------

func _ell(c: Vector2, r: Vector2, col: Color, seg: int = 14) -> void:
	var pts := PackedVector2Array()
	for k: int in seg:
		var a: float = TAU * float(k) / float(seg)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)


## Ellipse with a 1 px Ink outline.
func _oell(c: Vector2, r: Vector2, col: Color, seg: int = 14) -> void:
	_ell(c, r + Vector2.ONE, P.INK, seg)
	_ell(c, r, col, seg)


## Rectangle with a 1 px Ink outline.
func _obox(r: Rect2, col: Color) -> void:
	draw_rect(r.grow(1.0), P.INK)
	draw_rect(r, col)


## Polygon with an Ink outline.
func _opoly(pts: PackedVector2Array, col: Color) -> void:
	draw_colored_polygon(pts, col)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, P.INK, 1.0)


## Thick limb with outline.
func _limb(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	draw_line(a, b, P.INK, w + 2.0)
	draw_line(a, b, col, w)
	draw_circle(b, w * 0.5 + 1.0, P.INK)
	draw_circle(b, w * 0.5, col)


## Emissive Ember red eye with a spark pixel.
func _eye(p: Vector2, col: Color = P.EMBER_RED) -> void:
	draw_rect(Rect2(p, Vector2(2, 2)), col)
	draw_rect(Rect2(p + Vector2(1, 0), Vector2(1, 1)), P.SPARK if col == P.EMBER_RED else P.CANDLE)


## 1 px rim light arc over the top of an ellipse.
func _rim_arc(c: Vector2, r: Vector2, col: Color, from_deg: float = 200.0, to_deg: float = 340.0) -> void:
	var pts := PackedVector2Array()
	var n: int = 8
	for k: int in n + 1:
		var a: float = deg_to_rad(lerpf(from_deg, to_deg, float(k) / float(n)))
		pts.append(c + Vector2(cos(a) * (r.x - 1.0), sin(a) * (r.y - 1.0)))
	draw_polyline(pts, col, 1.0)


func _glow(c: Vector2, r: float, col: Color, alpha: float) -> void:
	draw_circle(c, r, Color(col, alpha * 0.35))
	draw_circle(c, r * 0.6, Color(col, alpha * 0.5))


func _suit(c: Vector2, size: float, col: Color, kind: int) -> void:
	match kind % 4:
		0:
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -size), c + Vector2(size * 0.7, 0), c + Vector2(0, size), c + Vector2(-size * 0.7, 0)]), col)
		1:
			draw_circle(c + Vector2(-size * 0.4, -size * 0.2), size * 0.45, col)
			draw_circle(c + Vector2(size * 0.4, -size * 0.2), size * 0.45, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-size * 0.85, 0), c + Vector2(size * 0.85, 0), c + Vector2(0, size)]), col)
		2:
			draw_circle(c + Vector2(0, -size * 0.45), size * 0.4, col)
			draw_circle(c + Vector2(-size * 0.45, size * 0.1), size * 0.4, col)
			draw_circle(c + Vector2(size * 0.45, size * 0.1), size * 0.4, col)
			draw_rect(Rect2(c + Vector2(-1, 0), Vector2(2, size)), col)
		_:
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -size), c + Vector2(size * 0.8, size * 0.2), c + Vector2(-size * 0.8, size * 0.2)]), col)
			draw_rect(Rect2(c + Vector2(-1, 0), Vector2(2, size)), col)


func _card(r: Rect2, suit: int) -> void:
	_obox(r, P.BONE)
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), P.CANDLE)
	_suit(r.get_center(), minf(r.size.x, r.size.y) * 0.28, P.EMBER_RED if suit % 2 == 0 else P.INK, suit)


func _die_face(c: Vector2, half: float, face: int) -> void:
	_obox(Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0), P.BONE)
	draw_rect(Rect2(c - Vector2(half, half), Vector2(half * 2.0, 1)), P.CANDLE)
	var o: float = half * 0.5
	var pips: Array[Vector2] = []
	match face:
		1:
			pips = [Vector2.ZERO]
		2:
			pips = [Vector2(-o, -o), Vector2(o, o)]
		3:
			pips = [Vector2(-o, -o), Vector2.ZERO, Vector2(o, o)]
		4:
			pips = [Vector2(-o, -o), Vector2(o, -o), Vector2(-o, o), Vector2(o, o)]
		5:
			pips = [Vector2(-o, -o), Vector2(o, -o), Vector2.ZERO, Vector2(-o, o), Vector2(o, o)]
		_:
			pips = [Vector2(-o, -o), Vector2(o, -o), Vector2(-o, 0), Vector2(o, 0), Vector2(-o, o), Vector2(o, o)]
	for p: Vector2 in pips:
		draw_rect(Rect2(c + p - Vector2(1, 1), Vector2(2, 2)), P.EMBER_RED)


# --- Figures ---------------------------------------------------------------

func _rat(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	_limb(Vector2(-10, -6 + b), Vector2(-24, -2), 2.0, P.TAN)
	_oell(Vector2(-2, -8 + b), Vector2(11, 7), P.DUSK)
	_oell(Vector2(9, -10 + b), Vector2(6, 5), P.ASH)
	_rim_arc(Vector2(-2, -8 + b), Vector2(11, 7), rim)
	draw_circle(Vector2(4, -15 + b), 2.5, P.PEWTER)
	_eye(Vector2(11, -12 + b))
	draw_rect(Rect2(14, -10 + b, 2, 1), P.TAN)


func _generic(pose: Dictionary, rim: Color) -> void:
	var h: float = body_size.y
	var w: float = body_size.x
	var b: float = pose["bob"]
	var body := Rect2(-w * 0.5, -h * 0.85 + b, w, h * 0.6)
	_obox(Rect2(-w * 0.35, -h * 0.28, w * 0.25, h * 0.28), P.DARK_OAK)
	_obox(Rect2(w * 0.1, -h * 0.28, w * 0.25, h * 0.28), P.DARK_OAK)
	_obox(body, P.UMBRA)
	_oell(Vector2(w * 0.15, -h * 0.9 + b), Vector2(w * 0.3, h * 0.13), P.ASH)
	_eye(Vector2(w * 0.25, -h * 0.92 + b))
	draw_line(body.position, body.position + Vector2(w, 0), rim, 1.0)
	var arm: float = pose["arm"]
	_limb(Vector2(w * 0.3, -h * 0.7 + b), Vector2(w * 0.3 + 14.0 * (1.0 - absf(arm)) + (20.0 if arm < 0.0 else 0.0), -h * 0.55 - 24.0 * maxf(arm, 0.0) + b), 4.0, P.OAK)


func _thrall(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	var arm: float = pose["arm"]
	var skin: Color = P.TEAL[3]
	_obox(Rect2(-11, -10, 8, 10), P.TEAL[1])
	_obox(Rect2(3, -10, 8, 10), P.TEAL[1])
	_oell(Vector2(-1, -24 + b), Vector2(16, 15), P.TEAL[2])
	_ell(Vector2(2, -20 + b), Vector2(9, 8), skin)
	draw_rect(Rect2(-14, -16 + b, 26, 3), P.DUSK)
	_oell(Vector2(8, -40 + b), Vector2(8, 7), skin)
	_rim_arc(Vector2(8, -40 + b), Vector2(8, 7), rim)
	_rim_arc(Vector2(-1, -24 + b), Vector2(16, 15), rim, 210.0, 300.0)
	_eye(Vector2(11, -42 + b))
	_eye(Vector2(6, -42 + b))
	draw_line(Vector2(2, -46 + b), Vector2(-4, -30 + b), P.MOSS, 2.0)
	draw_line(Vector2(6, -47 + b), Vector2(4, -36 + b), P.LICHEN, 1.0)
	var hand := Vector2(18, -10 + b)
	if arm > 0.0:
		hand = Vector2(-4, -58 - 4.0 * arm + b)
	elif arm < 0.0:
		hand = Vector2(34, -22 + b)
	_limb(Vector2(-6, -32 + b), hand + Vector2(-4, 2), 5.0, P.TEAL[2])
	_limb(Vector2(8, -32 + b), hand, 5.0, skin)
	if fmod(_pulse, 0.6) < 0.3:
		draw_rect(Rect2(-6, -6 + b, 1, 2), P.TEAL[4])


func _eel(pose: Dictionary, rim: Color) -> void:
	var rise: float = 30.0
	match anim:
		&"attack":
			rise = 150.0
		&"windup":
			rise = 0.0
		&"hurt", &"idle", &"move":
			rise = 40.0
		&"death":
			rise = 40.0 * (1.0 - clampf(anim_t / 0.6, 0.0, 1.0))
	if rise <= 2.0:
		return
	var n: int = 8
	var head := Vector2(6, -rise)
	for k: int in n:
		var t: float = float(k) / float(n - 1)
		var p: Vector2 = Vector2(sin(t * 3.0 + _pulse * 6.0) * 6.0 * (1.0 - t), -rise * t)
		_oell(p, Vector2(10, 9) * (1.0 - t * 0.25), P.TEAL[2])
		_ell(p + Vector2(3, 0), Vector2(4, 6) * (1.0 - t * 0.25), P.TEAL[4])
	var open: float = pose["open"] + (0.6 if anim == &"attack" else 0.0)
	_oell(head + Vector2(6, 0), Vector2(14, 7), P.TEAL[3])
	_rim_arc(head + Vector2(6, 0), Vector2(14, 7), rim)
	_opoly(PackedVector2Array([head + Vector2(8, 3), head + Vector2(24, 2 + 6.0 * open), head + Vector2(10, 8)]), P.TEAL[1])
	for k: int in 3:
		draw_rect(Rect2(head + Vector2(12 + k * 4, 3), Vector2(1, 2)), P.BONE)
	_eye(head + Vector2(8, -4))
	draw_colored_polygon(PackedVector2Array([head + Vector2(-8, -6), head + Vector2(-2, -14), head + Vector2(2, -6)]), P.EMBER_RED)


func _wisp(pose: Dictionary, rim: Color) -> void:
	var c := Vector2(0, -14 + sin(_pulse * 4.0) * 2.0)
	var open: float = pose["open"]
	_glow(c, 16.0 + open * 8.0, P.TEAL[4], 0.6 + open * 0.4)
	for k: int in 3:
		var t: float = float(k + 1)
		draw_circle(c + Vector2(-4.0 * t + sin(_pulse * 5.0 + t) * 2.0, 4.0 * t), 5.0 - t, P.TEAL[3])
	_oell(c, Vector2(8, 9), P.TEAL[4])
	_ell(c + Vector2(-2, -2), Vector2(4, 4), P.ICE)
	_rim_arc(c, Vector2(8, 9), rim)
	draw_rect(Rect2(c + Vector2(-1, -3), Vector2(2, 2)), P.EMBER_RED)
	draw_rect(Rect2(c + Vector2(3, -3), Vector2(2, 2)), P.EMBER_RED)
	_ell(c + Vector2(2, 3), Vector2(1.5 + open * 2.0, 1.5 + open * 2.5), P.TEAL[0], 8)


func _card_knight(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	var arm: float = pose["arm"]
	var plate: Color = P.VELVET[2]
	_obox(Rect2(-9, -14, 7, 14), P.VELVET[1])
	_obox(Rect2(2, -14, 7, 14), P.VELVET[1])
	_obox(Rect2(-11, -38 + b, 22, 24), plate)
	draw_rect(Rect2(-11, -38 + b, 22, 2), rim)
	draw_rect(Rect2(-3, -36 + b, 6, 20), P.VELVET[3])
	_obox(Rect2(-7, -50 + b, 14, 12), P.PEWTER)
	draw_rect(Rect2(-7, -50 + b, 14, 1), rim)
	draw_rect(Rect2(0, -46 + b, 7, 2), P.INK)
	_eye(Vector2(3, -46 + b))
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -50 + b), Vector2(-14, -58 + b), Vector2(-2, -52 + b)]), P.VELVET[4])
	var tip := Vector2(28, -28 + b)
	if arm > 0.0:
		tip = Vector2(-20, -40 + b)
	elif arm < 0.0:
		tip = Vector2(62, -28 + b)
	_limb(Vector2(-2, -32 + b), tip - (tip - Vector2(-2, -32 + b)).normalized() * 18.0, 4.0, plate)
	draw_line(tip - (tip - Vector2(-2, -32 + b)).normalized() * 18.0, tip, P.CANDLE, 2.0)
	if not bool(extra.get("guard_broken", false)):
		var up: bool = bool(extra.get("guard_up", false))
		var r := Rect2(10, -44 + b, 14, 22) if not up else Rect2(-8, -66 + b, 22, 14)
		_card(r, int(extra.get("suit", 0)))


func _dice_imp(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"] + sin(_pulse * 7.0) * 1.0
	var wing: float = sin(_pulse * 18.0) * 4.0
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -16 + b), Vector2(-18, -24 + b - wing), Vector2(-14, -12 + b)]), P.VELVET[1])
	_obox(Rect2(-5, -6, 3, 6), P.VELVET[1])
	_obox(Rect2(2, -6, 3, 6), P.VELVET[1])
	_oell(Vector2(0, -12 + b), Vector2(8, 8), P.VELVET[2])
	_ell(Vector2(2, -10 + b), Vector2(4, 4), P.VELVET[3])
	_oell(Vector2(3, -22 + b), Vector2(6, 5), P.VELVET[3])
	_rim_arc(Vector2(3, -22 + b), Vector2(6, 5), rim)
	draw_colored_polygon(PackedVector2Array([Vector2(-1, -25 + b), Vector2(-3, -32 + b), Vector2(1, -26 + b)]), P.BONE)
	draw_colored_polygon(PackedVector2Array([Vector2(5, -26 + b), Vector2(7, -33 + b), Vector2(8, -26 + b)]), P.BONE)
	_eye(Vector2(5, -23 + b))
	draw_line(Vector2(-6, -8 + b), Vector2(-14, -4 + b), P.VELVET[2], 1.0)
	if anim == &"windup":
		_die_face(Vector2(4, -40 + b), 5.0, int(extra.get("die_face", 6)))
	elif anim != &"attack":
		_die_face(Vector2(9, -12 + b), 3.0, 5)


func _siren(pose: Dictionary, _rim: Color) -> void:
	var b: float = sin(_pulse * 2.5) * 2.0
	var arm: float = pose["arm"]
	var sway: float = sin(_pulse * 3.0) * 4.0
	var tail := PackedVector2Array([Vector2(-10, -44 + b), Vector2(10, -44 + b), Vector2(8 + sway * 0.5, -22 + b), Vector2(sway, -6 + b), Vector2(-4 + sway, -8 + b), Vector2(-8, -24 + b)])
	_opoly(tail, P.TEAL[2])
	for k: int in 4:
		draw_line(Vector2(-6 + k * 3, -38 + b + k * 6), Vector2(-2 + k * 3, -36 + b + k * 6), P.TEAL[4], 1.0)
	_opoly(PackedVector2Array([Vector2(sway - 2, -8 + b), Vector2(sway - 16, 0 + b), Vector2(sway + 12, 0 + b)]), P.TEAL[4])
	_opoly(PackedVector2Array([Vector2(-9, -66 + b), Vector2(9, -66 + b), Vector2(11, -44 + b), Vector2(-11, -44 + b)]), P.TEAL[3])
	_opoly(PackedVector2Array([Vector2(-6, -78 + b), Vector2(-22, -40 + b), Vector2(-12, -60 + b)]), P.TEAL[0])
	_oell(Vector2(3, -74 + b), Vector2(7, 7), P.TEAL[4])
	for k: int in 3:
		draw_colored_polygon(PackedVector2Array([Vector2(-3 + k * 4, -80 + b), Vector2(-1 + k * 4, -86 + b), Vector2(1 + k * 4, -80 + b)]), P.BONE)
	_eye(Vector2(6, -76 + b))
	_ell(Vector2(7, -70 + b), Vector2(1 + pose["open"] * 2.0, 1 + pose["open"] * 2.0), P.TEAL[0], 8)
	var hand := Vector2(18, -50 + b)
	if arm > 0.0:
		hand = Vector2(4, -94 + b)
	elif arm < 0.0:
		hand = Vector2(46, -40 + b)
	_limb(Vector2(4, -62 + b), hand, 3.0, P.TEAL[4])
	_rim_arc(Vector2(3, -74 + b), Vector2(7, 7), P.GOLD if elite else P.TEAL[5])
	draw_line(Vector2(-9, -66 + b), Vector2(9, -66 + b), P.GOLD if elite else P.TEAL[5], 1.0)


func _cantor(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	var arm: float = pose["arm"]
	_opoly(PackedVector2Array([Vector2(-8, -62 + b), Vector2(10, -62 + b), Vector2(20, 0), Vector2(-18, 0)]), P.TEAL[1])
	draw_line(Vector2(-4, -50 + b), Vector2(-8, -2), P.TEAL[0], 1.0)
	draw_line(Vector2(6, -50 + b), Vector2(10, -2), P.TEAL[2], 1.0)
	_oell(Vector2(2, -68 + b), Vector2(10, 11), P.TEAL[2])
	_ell(Vector2(4, -66 + b), Vector2(6, 7), P.INK)
	_eye(Vector2(2, -69 + b))
	_eye(Vector2(6, -69 + b))
	_ell(Vector2(5, -62 + b), Vector2(1.5 + pose["open"] * 2.0, 1.5 + pose["open"] * 3.0), P.SOOT, 8)
	_rim_arc(Vector2(2, -68 + b), Vector2(10, 11), rim)
	draw_line(Vector2(-8, -62 + b), Vector2(10, -62 + b), rim, 1.0)
	var hand := Vector2(20, -36 + b)
	if arm > 0.0:
		hand = Vector2(10, -92 + b)
	elif arm < 0.0:
		hand = Vector2(44, -40 + b)
	_limb(Vector2(4, -54 + b), hand, 3.0, P.TEAL[2])
	_opoly(PackedVector2Array([hand + Vector2(-6, 2), hand + Vector2(-3, -8), hand + Vector2(3, -8), hand + Vector2(6, 2)]), P.GOLD)
	draw_rect(Rect2(hand + Vector2(-1, 2), Vector2(2, 2)), P.BONE)


func _collector(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	var arm: float = pose["arm"]
	_obox(Rect2(-7, -18, 5, 18), P.INK)
	_obox(Rect2(3, -18, 5, 18), P.INK)
	_opoly(PackedVector2Array([Vector2(-10, -58 + b), Vector2(10, -58 + b), Vector2(16, -14), Vector2(-16, -14)]), P.VELVET[1])
	draw_rect(Rect2(-3, -56 + b, 6, 30), P.VELVET[3])
	draw_line(Vector2(-10, -58 + b), Vector2(10, -58 + b), rim, 1.0)
	_oell(Vector2(3, -64 + b), Vector2(6, 8), P.ASH)
	_eye(Vector2(5, -66 + b))
	_obox(Rect2(-6, -84 + b, 16, 14), P.INK)
	_obox(Rect2(-10, -71 + b, 24, 2), P.INK)
	draw_rect(Rect2(-6, -74 + b, 16, 2), P.VELVET[3])
	draw_line(Vector2(-6, -84 + b), Vector2(10, -84 + b), rim, 1.0)
	var hand := Vector2(16, -36 + b)
	if arm > 0.0:
		hand = Vector2(-2, -92 + b)
	elif arm < 0.0:
		hand = Vector2(40, -32 + b)
	_limb(Vector2(2, -52 + b), hand, 3.0, P.VELVET[2])
	_obox(Rect2(hand + Vector2(-6, -10), Vector2(12, 14)), P.DARK_OAK)
	draw_rect(Rect2(hand + Vector2(-5, -9), Vector2(10, 2)), P.BONE)
	for k: int in 5:
		draw_circle(Vector2(-12 - (k % 2) * 2, -46 + k * 5 + b), 2.0, P.PEWTER)


## The Rat King (enemies.md): a crowned giant rat in a ragged wine cloak,
## enthroned on a squirming mound of his court (a true "rat king", tails
## knotted at the base). Phase 2 he dismounts and stands on his own feet.
## Layered Umbra, Dusk, Ash and Pewter fur with a Bone rim from above, Ember
## eyes, a Gold crown, a gnawed bone sceptre and a sickly Lichen cough glow.
func _rat_king(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	var dismounted: bool = bool(extra.get("dismounted", false))
	var base_y: float = 0.0
	if not dismounted:
		base_y = -40.0
		_rat_court(rim)
	var by: float = base_y + b
	var cough: float = float(pose["open"]) if anim == &"windup" else 0.0
	var arm: float = pose["arm"]
	# Tail: a long segmented whip curling out behind, thinning to the tip.
	var sway: float = sin(_pulse * 2.2) * 6.0
	var tail := PackedVector2Array()
	for k: int in 9:
		var t: float = float(k) / 8.0
		tail.append(Vector2(-26.0 - t * 52.0, by - 14.0 + t * (36.0 if dismounted else 26.0) - sin(t * PI) * 18.0 + sway * t))
	for k: int in tail.size() - 1:
		var w: float = lerpf(5.0, 1.0, float(k) / float(tail.size() - 1))
		draw_line(tail[k], tail[k + 1], P.INK, w + 2.0)
	for k: int in tail.size() - 1:
		var w2: float = lerpf(5.0, 1.0, float(k) / float(tail.size() - 1))
		draw_line(tail[k], tail[k + 1], P.TAN if k % 2 == 0 else P.OAK, w2)
	# Hind legs and feet (planted on the mound, or on the floor).
	_limb(Vector2(-14, by - 18), Vector2(-20, by - 2), 7.0, P.DUSK)
	_limb(Vector2(12, by - 18), Vector2(16, by - 2), 7.0, P.DUSK)
	for fx: float in [-20.0, 16.0]:
		_opoly(PackedVector2Array([Vector2(fx - 5, by), Vector2(fx + 9, by), Vector2(fx + 7, by - 4), Vector2(fx - 3, by - 5)]), P.TAN)
		for c: int in 3:
			draw_rect(Rect2(fx + 7.0 + float(c) * 0.0, by - 3.0 + float(c), 2, 1), P.BONE)
	# Body: hunched pear of fur, dark underside, pale belly, tufts along the spine.
	_oell(Vector2(-2, by - 40), Vector2(30, 32), P.DUSK)
	_ell(Vector2(-6, by - 30), Vector2(26, 20), P.UMBRA)
	_ell(Vector2(8, by - 34), Vector2(15, 20), P.ASH)
	_ell(Vector2(11, by - 32), Vector2(9, 14), P.PEWTER)
	for k: int in 6:
		var a: float = deg_to_rad(205.0 + float(k) * 16.0)
		var root := Vector2(-2, by - 40) + Vector2(cos(a) * 29.0, sin(a) * 31.0)
		var tip: Vector2 = root + Vector2(cos(a), sin(a)) * 5.0 + Vector2(-3, 0)
		draw_colored_polygon(PackedVector2Array([root + Vector2(-3, 1), tip, root + Vector2(3, 1)]), P.DUSK)
		draw_line(root + Vector2(-3, 1), tip, P.INK, 1.0)
	_rim_arc(Vector2(-2, by - 40), Vector2(30, 32), rim, 205.0, 290.0)
	# Cloak: ragged wine cape over the shoulders, gold-trimmed, torn hem.
	var hem_y: float = by - 12.0
	var cloak := PackedVector2Array([Vector2(-6, by - 70), Vector2(10, by - 66), Vector2(-8, by - 44)])
	for k: int in 7:
		var x: float = -10.0 - float(k) * 5.0
		cloak.append(Vector2(x, hem_y - (6.0 if k % 2 == 0 else 0.0) + sin(_pulse * 3.0 + float(k)) * 1.0))
	cloak.append(Vector2(-40, by - 48))
	cloak.append(Vector2(-30, by - 64))
	_opoly(cloak, P.WINE)
	draw_line(Vector2(-30, by - 64), Vector2(-40, by - 48), P.BLOOD, 2.0)
	draw_line(Vector2(-6, by - 70), Vector2(-30, by - 64), P.GOLD, 2.0)
	draw_line(Vector2(-6, by - 69), Vector2(-28, by - 63), P.SPARK, 1.0)
	draw_circle(Vector2(-4, by - 66), 3.0, P.INK)
	draw_circle(Vector2(-4, by - 66), 2.0, P.GOLD)
	# Head: long snout to the right, puffed cheeks during the cough.
	var hc := Vector2(20, by - 74)
	var puff: float = cough * 4.0
	_oell(Vector2(hc.x - 4, hc.y + 2), Vector2(14 + puff, 12 + puff * 0.6), P.ASH)
	_opoly(PackedVector2Array([hc + Vector2(2, -8), hc + Vector2(24, -2), hc + Vector2(26, 3), hc + Vector2(20, 7), hc + Vector2(2, 8)]), P.ASH)
	draw_colored_polygon(PackedVector2Array([hc + Vector2(4, 2), hc + Vector2(22, 3), hc + Vector2(18, 6), hc + Vector2(4, 7)]), P.PEWTER)
	_oell(hc + Vector2(26, 1), Vector2(3, 2.5), P.TAN)
	draw_rect(Rect2(hc + Vector2(26, 0), Vector2(1, 1)), P.HONEY)
	# Teeth: two long yellowed incisors.
	_obox(Rect2(hc + Vector2(19, 7), Vector2(2, 4)), P.BONE)
	_obox(Rect2(hc + Vector2(22, 7), Vector2(2, 3)), P.STRAW)
	# Whiskers.
	for w: int in 3:
		draw_line(hc + Vector2(22, 2 + w), hc + Vector2(34 + w * 2, -3 + w * 4), P.PEWTER, 1.0)
	# Ears: one up, one torn, wine-dark inside.
	_oell(hc + Vector2(-10, -12), Vector2(6, 8), P.ASH)
	_ell(hc + Vector2(-10, -11), Vector2(3, 5), P.BLOOD)
	_opoly(PackedVector2Array([hc + Vector2(-2, -10), hc + Vector2(2, -22), hc + Vector2(6, -18), hc + Vector2(4, -10)]), P.DUSK)
	_rim_arc(Vector2(hc.x - 4, hc.y + 2), Vector2(14, 12), rim)
	# Eyes: Ember red, with a faint glow.
	_glow(hc + Vector2(8, -3), 5.0, P.EMBER_RED, 0.5 + 0.2 * sin(_pulse * 5.0))
	_eye(hc + Vector2(6, -4))
	_eye(hc + Vector2(12, -4))
	draw_line(hc + Vector2(4, -7), hc + Vector2(14, -6), P.INK, 1.0)
	if cough > 0.0:
		_glow(hc + Vector2(30, 4), 10.0 + cough * 8.0, P.LICHEN, cough)
		for k: int in 4:
			var sp := hc + Vector2(30.0 + float(k) * 5.0 * cough, 2.0 - float(k % 2) * 6.0 * cough + sin(_pulse * 9.0 + float(k)) * 2.0)
			draw_rect(Rect2(sp, Vector2(2, 2)), P.MOULD[3 + k % 2])
	# Crown: tilted, dented, one red stone; gone while it is thrown.
	if not (anim == &"attack" and extra.get("attack_id", "") == "crown_toss"):
		var cy: float = hc.y - 16.0
		var crown := PackedVector2Array([Vector2(hc.x - 12, cy + 7), Vector2(hc.x - 11, cy - 5), Vector2(hc.x - 6, cy + 1),
			Vector2(hc.x - 1, cy - 9), Vector2(hc.x + 4, cy), Vector2(hc.x + 9, cy - 6), Vector2(hc.x + 10, cy + 5)])
		_opoly(crown, P.GOLD)
		draw_line(Vector2(hc.x - 12, cy + 5), Vector2(hc.x + 10, cy + 3), P.TAN, 2.0)
		draw_rect(Rect2(hc.x - 2, cy + 1, 3, 3), P.EMBER_RED)
		draw_rect(Rect2(hc.x - 2, cy + 1, 1, 1), P.SPARK)
		draw_rect(Rect2(hc.x - 11, cy - 4, 1, 3), P.SPARK)
	# Arm with a gnawed bone sceptre topped by a cork.
	var shoulder := Vector2(12, by - 56)
	var hand := Vector2(40, by - 40)
	if arm > 0.0:
		hand = Vector2(28, by - 104)
	elif arm < 0.0:
		hand = Vector2(64, by - 52)
	_limb(shoulder, hand, 6.0, P.ASH)
	var dir: Vector2 = (hand - shoulder).normalized()
	var top: Vector2 = hand + dir.rotated(-0.6) * 26.0
	var low: Vector2 = hand - dir.rotated(-0.6) * 8.0
	draw_line(low, top, P.INK, 5.0)
	draw_line(low, top, P.BONE, 3.0)
	draw_circle(top, 4.0, P.INK)
	draw_circle(top, 3.0, P.TAN)
	draw_rect(Rect2(top + Vector2(-1, -2), Vector2(1, 1)), P.HONEY)
	for c: int in 3:
		draw_rect(Rect2(hand + Vector2(-2 + c * 2, -2), Vector2(1, 3)), P.TAN)


## The Rat King's living throne: a heap of his court, tails knotted together
## at the base, heads and eyes poking out, the whole mound squirming.
func _rat_court(rim: Color) -> void:
	# The knot of tails at the foot of the heap.
	for k: int in 7:
		var x0: float = -36.0 + float(k) * 12.0
		var a := Vector2(x0, -6)
		var c := Vector2(x0 * 0.3 + sin(_pulse * 2.0 + float(k)) * 3.0, -2)
		draw_line(a, c, P.INK, 4.0)
		draw_line(a, c, P.TAN if k % 2 == 0 else P.OAK, 2.0)
	_oell(Vector2(0, -3), Vector2(8, 4), P.OAK)
	draw_line(Vector2(-5, -4), Vector2(5, -2), P.TAN, 1.0)
	# Back row, then front row, of rats in the heap.
	var rats: Array[Vector3] = [
		Vector3(-34, -30, 1), Vector3(-12, -38, -1), Vector3(12, -36, 1), Vector3(34, -28, -1),
		Vector3(-44, -12, 1), Vector3(-22, -16, -1), Vector3(0, -20, 1), Vector3(22, -14, -1), Vector3(44, -12, 1),
	]
	for i: int in rats.size():
		var r: Vector3 = rats[i]
		var wob: float = roundf(sin(_pulse * 4.0 + float(i) * 1.7) * 1.5)
		_court_rat(Vector2(r.x, r.y + wob), int(r.z), i, rim)


func _court_rat(c: Vector2, face: int, i: int, rim: Color) -> void:
	var f: float = float(face)
	var fur: Color = [P.DUSK, P.ASH, P.UMBRA][i % 3]
	_oell(c, Vector2(12, 8), fur)
	_ell(c + Vector2(f * 2.0, 3), Vector2(7, 3), P.UMBRA if fur != P.UMBRA else P.SOOT)
	var head := c + Vector2(f * 11.0, -2)
	_oell(head, Vector2(6, 5), fur.lightened(0.08))
	_opoly(PackedVector2Array([head + Vector2(f * 3.0, -3), head + Vector2(f * 10.0, 0), head + Vector2(f * 3.0, 3)]), fur.lightened(0.08))
	draw_rect(Rect2(head + Vector2(f * 9.0 - 0.5, -1), Vector2(2, 2)), P.TAN)
	_oell(head + Vector2(-f * 2.0, -5), Vector2(2.5, 3), P.ASH)
	draw_rect(Rect2(head + Vector2(-f * 2.0 - 0.5, -6), Vector2(1, 2)), P.BLOOD)
	_eye(head + Vector2(f * 2.0 - 1.0, -3))
	_rim_arc(c, Vector2(12, 8), rim, 215.0, 325.0)


func _choirmaster(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	var arm: float = pose["arm"]
	var on_pulpit: bool = int(extra.get("phase", 1)) == 1
	var base_y: float = -60.0 if on_pulpit else 0.0
	if on_pulpit:
		_obox(Rect2(-40, -60, 80, 60), P.DARK_OAK)
		draw_rect(Rect2(-40, -60, 80, 3), P.OAK)
		draw_rect(Rect2(-30, -48, 60, 36), P.CHAR)
		draw_line(Vector2(-40, -60), Vector2(40, -60), P.TEAL[5], 1.0)
		_obox(Rect2(-18, -66, 36, 6), P.BONE)
	var y: float = base_y + b
	_opoly(PackedVector2Array([Vector2(-22, y - 140), Vector2(22, y - 140), Vector2(40, y), Vector2(-40, y)]), P.TEAL[1])
	_opoly(PackedVector2Array([Vector2(-6, y - 140), Vector2(6, y - 140), Vector2(10, y), Vector2(-10, y)]), P.TEAL[3])
	draw_line(Vector2(-22, y - 140), Vector2(22, y - 140), rim, 2.0)
	_opoly(PackedVector2Array([Vector2(-26, y - 150), Vector2(26, y - 150), Vector2(18, y - 134), Vector2(-18, y - 134)]), P.TEAL[0])
	_oell(Vector2(4, y - 156), Vector2(13, 15), P.TEAL[4])
	_ell(Vector2(4, y - 150), Vector2(8, 5), P.TEAL[2])
	_eye(Vector2(8, y - 160))
	_eye(Vector2(0, y - 160))
	_rim_arc(Vector2(4, y - 156), Vector2(13, 15), rim)
	draw_line(Vector2(-10, y - 170), Vector2(-22, y - 120), P.MOSS, 2.0)
	draw_line(Vector2(14, y - 168), Vector2(20, y - 140), P.LICHEN, 1.0)
	var hand := Vector2(36, y - 96)
	if arm > 0.0:
		hand = Vector2(22, y - 196)
	elif arm < 0.0:
		hand = Vector2(64, y - 80)
	_limb(Vector2(10, y - 128), hand, 6.0, P.TEAL[2])
	draw_line(hand, hand + (hand - Vector2(10, y - 128)).normalized() * 26.0, P.BONE, 2.0)
	if anim == &"windup":
		_glow(hand + (hand - Vector2(10, y - 128)).normalized() * 26.0, 8.0, P.TEAL[5], pose["open"])


func _lantern_keeper(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	var arm: float = pose["arm"]
	var skin: Color = P.TAN
	_obox(Rect2(-18, -40, 14, 40), P.DARK_OAK)
	_obox(Rect2(4, -40, 14, 40), P.DARK_OAK)
	_oell(Vector2(0, -80 + b), Vector2(32, 44), skin)
	_opoly(PackedVector2Array([Vector2(-20, -100 + b), Vector2(22, -100 + b), Vector2(26, -36 + b), Vector2(-26, -36 + b)]), P.DARK_OAK)
	draw_rect(Rect2(-24, -60 + b, 48, 3), P.OAK)
	_rim_arc(Vector2(0, -80 + b), Vector2(32, 44), P.HEARTH[4], 200.0, 340.0)
	_oell(Vector2(6, -128 + b), Vector2(14, 15), skin)
	_opoly(PackedVector2Array([Vector2(-6, -124 + b), Vector2(20, -124 + b), Vector2(12, -104 + b), Vector2(0, -104 + b)]), P.HEARTH[1])
	_eye(Vector2(10, -132 + b))
	_eye(Vector2(2, -132 + b))
	_rim_arc(Vector2(6, -128 + b), Vector2(14, 15), rim)
	for k: int in 3:
		draw_line(Vector2(-30, -110 + k * 18 + b), Vector2(30, -96 + k * 18 + b), P.PEWTER, 2.0)
	var hand := Vector2(-30, -60 + b)
	if arm > 0.0:
		hand = Vector2(-10, -170 + b)
	elif arm < 0.0:
		hand = Vector2(40, -20 + b)
	_limb(Vector2(-16, -100 + b), hand, 7.0, skin)
	var dir: Vector2 = (hand - Vector2(-16, -100 + b)).normalized()
	_obox(Rect2(hand + dir * 18.0 - Vector2(12, 10), Vector2(24, 20)), P.ASH)
	draw_line(hand, hand + dir * 18.0, P.DARK_OAK, 4.0)
	var lantern: Vector2 = extra.get("lantern", Vector2(40, -150))
	var broken: int = int(extra.get("chains_broken", 0))
	_limb(Vector2(18, -100 + b), lantern + Vector2(-4, -18), 6.0, skin)
	draw_line(lantern + Vector2(0, -26), lantern + Vector2(0, -14), P.PEWTER, 2.0)
	_obox(Rect2(lantern + Vector2(-10, -14), Vector2(20, 24)), P.CHAR)
	_glow(lantern, 20.0, P.HEARTH[4], 0.8 + sin(_pulse * 6.0) * 0.2)
	draw_rect(Rect2(lantern + Vector2(-6, -10), Vector2(12, 16)), P.HEARTH[5])
	for k: int in 3:
		if k < broken:
			continue
		var y: float = -8.0 + float(k) * 8.0
		var col: Color = P.GOLD if k == broken else P.PEWTER
		draw_line(lantern + Vector2(-14, y), lantern + Vector2(14, y + 2), P.INK, 4.0)
		draw_line(lantern + Vector2(-14, y), lantern + Vector2(14, y + 2), col, 2.0)


func _champion(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	var arm: float = pose["arm"]
	_obox(Rect2(-12, -46, 9, 46), P.VELVET[0])
	_obox(Rect2(3, -46, 9, 46), P.VELVET[0])
	_opoly(PackedVector2Array([Vector2(-18, -124 + b), Vector2(18, -124 + b), Vector2(30, -40 + b), Vector2(-34, -36 + b)]), P.VELVET[2])
	_opoly(PackedVector2Array([Vector2(-8, -122 + b), Vector2(10, -122 + b), Vector2(8, -70 + b), Vector2(-8, -70 + b)]), P.VELVET[4])
	draw_line(Vector2(-8, -122 + b), Vector2(-8, -70 + b), P.GOLD, 1.0)
	draw_line(Vector2(10, -122 + b), Vector2(8, -70 + b), P.GOLD, 1.0)
	draw_line(Vector2(-18, -124 + b), Vector2(18, -124 + b), rim, 2.0)
	_oell(Vector2(4, -136 + b), Vector2(11, 12), P.BONE)
	draw_rect(Rect2(-4, -138 + b, 18, 4), P.INK)
	_eye(Vector2(8, -137 + b))
	_obox(Rect2(-10, -160 + b, 26, 16), P.VELVET[1])
	_obox(Rect2(-16, -146 + b, 38, 3), P.VELVET[1])
	draw_line(Vector2(-10, -160 + b), Vector2(16, -160 + b), rim, 1.0)
	var hand := Vector2(30, -84 + b)
	if arm > 0.0:
		hand = Vector2(-24, -110 + b)
	elif arm < 0.0:
		hand = Vector2(54, -88 + b)
	_limb(Vector2(8, -112 + b), hand, 5.0, P.VELVET[3])
	var blade: Vector2 = Vector2(1, -0.2).normalized() if arm <= 0.0 else Vector2(-1, -0.6).normalized()
	draw_line(hand, hand + blade * 56.0, P.INK, 4.0)
	draw_line(hand, hand + blade * 56.0, P.CANDLE, 2.0)
	var fan := Vector2(-24, -96 + b)
	for k: int in 3:
		draw_set_transform(fan, deg_to_rad(-30.0 + k * 22.0), Vector2.ONE)
		_card(Rect2(-6, -20, 12, 18), k)
	draw_set_transform(Vector2.ZERO, deg_to_rad(float(pose["lean"])), Vector2.ONE)


func _croupier(pose: Dictionary, rim: Color) -> void:
	var b: float = pose["bob"]
	var arm: float = pose["arm"]
	_opoly(PackedVector2Array([Vector2(-20, -160 + b), Vector2(20, -160 + b), Vector2(46, 0), Vector2(-46, 0)]), P.VELVET[1])
	_opoly(PackedVector2Array([Vector2(-8, -160 + b), Vector2(8, -160 + b), Vector2(18, 0), Vector2(-18, 0)]), P.VELVET[3])
	for k: int in 4:
		draw_line(Vector2(-30 + k * 20, -20), Vector2(-24 + k * 16, -150 + b), P.VELVET[0], 1.0)
	draw_line(Vector2(-20, -160 + b), Vector2(20, -160 + b), rim, 2.0)
	_opoly(PackedVector2Array([Vector2(-30, -168 + b), Vector2(30, -168 + b), Vector2(20, -150 + b), Vector2(-20, -150 + b)]), P.VELVET[4])
	_oell(Vector2(2, -180 + b), Vector2(13, 16), P.BONE)
	draw_line(Vector2(-6, -172 + b), Vector2(10, -172 + b), P.EMBER_RED, 1.0)
	draw_line(Vector2(-6, -172 + b), Vector2(-8, -175 + b), P.EMBER_RED, 1.0)
	draw_line(Vector2(10, -172 + b), Vector2(12, -175 + b), P.EMBER_RED, 1.0)
	_eye(Vector2(5, -184 + b))
	_eye(Vector2(-3, -184 + b))
	_rim_arc(Vector2(2, -180 + b), Vector2(13, 16), rim)
	var hand := Vector2(34, -100 + b)
	if arm > 0.0:
		hand = Vector2(20, -210 + b)
	elif arm < 0.0:
		hand = Vector2(64, -90 + b)
	_limb(Vector2(12, -150 + b), hand, 5.0, P.VELVET[2])
	draw_circle(hand, 4.0, P.BONE)
	var spectral := Vector2(-40, -214 + sin(_pulse * 2.0) * 4.0)
	_glow(spectral, 22.0, P.ARCANE_LIGHT, 0.6)
	match String(extra.get("hand", "dice")):
		"dice":
			_die_face(spectral + Vector2(-8, 0), 6.0, 5)
			_die_face(spectral + Vector2(8, 4), 6.0, 2)
		"cards":
			for k: int in 3:
				_card(Rect2(spectral + Vector2(-16 + k * 11, -10), Vector2(10, 16)), k)
		_:
			draw_circle(spectral, 14.0, P.INK)
			draw_circle(spectral, 13.0, P.VELVET[2])
			for k: int in 8:
				var a: float = TAU * float(k) / 8.0 + _pulse
				draw_line(spectral, spectral + Vector2(cos(a), sin(a)) * 13.0, P.EMBER_RED if k % 2 == 0 else P.INK, 2.0)
			draw_circle(spectral, 3.0, P.GOLD)
