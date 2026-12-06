class_name ChestView
extends Control
## The Treasure chest drawn in code: an oak chest bound in iron on a stone
## plinth, a padlock while locked, a lid that swings open with a spill of
## gold light and coins, and a rattle when the lock is tried. Palette colours
## only; cosmetic randomness only.
##
## Usage:
## [codeblock]
## var chest := ChestView.new()
## chest.locked = true
## chest.rattle()
## chest.open()      # tweens [member open_amount] to 1
## chest.tapped.connect(_on_chest_tapped)   # a tap or click on the chest
## [/codeblock]

## The chest itself was tapped or clicked (owner playtest 2026-12-06: tap
## the thing to use it). The chest hops as press feedback; the screen
## decides what a tap means.
signal tapped

## Seconds the lid takes to open.
const OPEN_S: float = 0.7

## Act 1 to 3 (alcove tint).
var act: int = 1:
	set(v):
		act = v
		queue_redraw()
## Show the padlock.
var locked: bool = false:
	set(v):
		locked = v
		queue_redraw()
## 0 shut to 1 fully open.
var open_amount: float = 0.0:
	set(v):
		open_amount = clampf(v, 0.0, 1.0)
		queue_redraw()

var _t: float = 0.0
var _rattle: float = 0.0
var _pop: float = 0.0
var _motes: Array[Dictionary] = []
var _rng: RandomNumberGenerator


func _init() -> void:
	# Only the chest and its plinth take taps (see _has_point).
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_rng = Rng.streams.cosmetic() if Rng != null and Rng.streams != null else RandomNumberGenerator.new()


## Shakes the chest (a lock attempt, a sprung trap).
func rattle() -> void:
	_rattle = 1.0


## Swings the lid open and drops the padlock.
func open() -> void:
	locked = false
	var tw := create_tween()
	tw.tween_property(self, "open_amount", 1.0, OPEN_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The chest's tap target in local px: body, lid and plinth, padded and
## grown to the 44 CSS px finger minimum.
func chest_rect() -> Rect2:
	var c := Vector2(size.x * 0.5, size.y - 40.0)
	var r := Rect2(c.x - 70.0, c.y - 84.0, 140.0, 96.0).grow(6.0)
	return TapTargeting.ensure_min(r, TapTargeting.min_target_px(TapTargeting.MIN_TARGET_CSS, TapTargeting.live_css_scale()))


func _has_point(point: Vector2) -> bool:
	return chest_rect().has_point(point)


func _gui_input(event: InputEvent) -> void:
	if TapTargeting.is_tap_press(event):
		accept_event()
		_pop = 1.0
		tapped.emit()


func _process(delta: float) -> void:
	_t += delta
	_rattle = maxf(0.0, _rattle - delta * 2.5)
	_pop = maxf(0.0, _pop - delta * 5.0)
	if open_amount > 0.5 and _motes.size() < 24 and _rng.randf() < delta * 14.0:
		_motes.append({"pos": _mouth() + Vector2(_rng.randf_range(-36.0, 36.0), 0),
			"vy": -_rng.randf_range(10.0, 26.0), "life": 1.6, "phase": _rng.randf_range(0.0, TAU)})
	for m: Dictionary in _motes:
		m["life"] = float(m["life"]) - delta
		m["pos"] = (m["pos"] as Vector2) + Vector2(sin(_t * 2.0 + float(m["phase"])) * 6.0 * delta, float(m["vy"]) * delta)
	_motes = _motes.filter(func(m: Dictionary) -> bool: return float(m["life"]) > 0.0)
	queue_redraw()


func _centre() -> Vector2:
	var shake: float = sin(_t * 60.0) * 3.0 * _rattle
	var hop: float = roundf(sin(_pop * PI) * 4.0)
	return Vector2(size.x * 0.5 + shake, size.y - 40.0 - hop)


func _mouth() -> Vector2:
	return _centre() + Vector2(0, -52)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var ramp: Array = NodeUiKit.act_ramp(act)
	var hr: Array[Color] = NodeUiKit.HEARTH
	draw_rect(Rect2(0, 0, w, h), NodeUiKit.INK)
	# Alcove arch and stone courses.
	var arch_c := Vector2(w * 0.5, h - 40.0)
	draw_circle(arch_c + Vector2(0, -60), 120.0, Color(ramp[0], 0.9))
	draw_rect(Rect2(arch_c.x - 120.0, arch_c.y - 60.0, 240.0, 60.0), Color(ramp[0], 0.9))
	var y: float = 2.0
	var row: int = 0
	while y < h - 40.0:
		var x: float = -14.0 if row % 2 == 1 else 0.0
		while x < w:
			draw_rect(Rect2(roundf(x) + 1, y + 1, 26, 11), Color(ramp[2], 0.10))
			x += 28.0
		y += 13.0
		row += 1
	draw_rect(Rect2(0, h - 40.0, w, 40.0), NodeUiKit.SOOT)
	draw_rect(Rect2(0, h - 40.0, w, 2.0), NodeUiKit.UMBRA)
	var c: Vector2 = _centre()
	# Light from inside the chest.
	var light: float = open_amount * (0.85 + 0.15 * sin(_t * 3.0))
	if light > 0.0:
		for i: int in 6:
			draw_circle(_mouth(), 150.0 - float(i) * 22.0, Color(NodeUiKit.GOLD, 0.05 * light))
		for i: int in 5:
			var a: float = -PI * 0.5 + (float(i) - 2.0) * 0.32 + sin(_t * 0.7 + float(i)) * 0.05
			var tip: Vector2 = _mouth() + Vector2(cos(a), sin(a)) * 120.0
			var side: Vector2 = Vector2(cos(a + PI * 0.5), sin(a + PI * 0.5)) * 9.0
			draw_colored_polygon(PackedVector2Array([_mouth() - side * 0.3, _mouth() + side * 0.3, tip + side, tip - side]),
				Color(NodeUiKit.SPARK, 0.07 * light))
	# Plinth.
	draw_rect(Rect2(c.x - 70, c.y + 2, 140, 10), NodeUiKit.DUSK)
	draw_rect(Rect2(c.x - 70, c.y + 2, 140, 2), NodeUiKit.ASH)
	_draw_body(c)
	_draw_lid(c)
	if open_amount > 0.0:
		_draw_coins(c)
	if locked:
		_draw_lock(c + Vector2(0, -30))
	for m: Dictionary in _motes:
		var a: float = clampf(float(m["life"]) / 1.6, 0.0, 1.0)
		draw_rect(Rect2((m["pos"] as Vector2).round(), Vector2(2, 2)), Color(hr[5] if a > 0.5 else NodeUiKit.GOLD, a))
	for i: int in 8:
		draw_rect(Rect2(i * 3, i * 3, w - i * 6, h - i * 6), Color(NodeUiKit.INK, 0.08), false, 3.0)


func _draw_body(c: Vector2) -> void:
	var r := Rect2(c.x - 60, c.y - 52, 120, 54)
	draw_rect(r, NodeUiKit.DARK_OAK)
	for i: int in 4:
		draw_rect(Rect2(r.position.x, r.position.y + 6 + i * 12, r.size.x, 1), NodeUiKit.CHAR)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3), NodeUiKit.OAK)
	for bx: float in [r.position.x + 12, r.end.x - 20]:
		draw_rect(Rect2(bx, r.position.y, 8, r.size.y), NodeUiKit.DUSK)
		draw_rect(Rect2(bx, r.position.y, 2, r.size.y), NodeUiKit.PEWTER)
		for k: int in 3:
			draw_rect(Rect2(bx + 3, r.position.y + 8 + k * 16, 2, 2), NodeUiKit.BONE)
	draw_rect(Rect2(r.position.x - 2, r.end.y - 4, r.size.x + 4, 4), NodeUiKit.DUSK)
	draw_rect(Rect2(c.x - 8, r.position.y + 2, 16, 14), NodeUiKit.DUSK)
	draw_rect(Rect2(c.x - 2, r.position.y + 6, 4, 6), NodeUiKit.INK)


func _draw_coins(c: Vector2) -> void:
	var top: float = c.y - 52.0
	draw_rect(Rect2(c.x - 56, top - 6, 112, 8), Color(NodeUiKit.CHAR, 1.0))
	var k: int = 0
	for row: int in 2:
		for i: int in 9:
			var x: float = c.x - 50.0 + float(i) * 12.5 + float(row) * 6.0
			var yy: float = top - 4.0 - float(row) * 4.0 - absf(sin(float(i + row))) * 3.0 * open_amount
			var col: Color = NodeUiKit.GOLD if (k % 3) != 0 else NodeUiKit.SPARK
			draw_circle(Vector2(x, yy), 4.0, col)
			draw_rect(Rect2(x - 1, yy - 2, 2, 1), NodeUiKit.CANDLE)
			k += 1


func _draw_lid(c: Vector2) -> void:
	var hinge_y: float = c.y - 52.0
	var lift: float = open_amount
	# The lid tilts back: its front edge rises and its depth shrinks.
	var front_y: float = hinge_y - 2.0 - lift * 44.0
	var back_y: float = hinge_y - 26.0 - lift * 8.0
	var shrink: float = lift * 6.0
	var pts := PackedVector2Array([Vector2(c.x - 62 + shrink, front_y), Vector2(c.x + 62 - shrink, front_y),
		Vector2(c.x + 58 - shrink, back_y), Vector2(c.x - 58 + shrink, back_y)])
	if lift > 0.0:
		pts = PackedVector2Array([Vector2(c.x - 60, hinge_y), Vector2(c.x + 60, hinge_y),
			Vector2(c.x + 62 - shrink, front_y), Vector2(c.x - 62 + shrink, front_y)])
		draw_colored_polygon(pts, NodeUiKit.CHAR)
		draw_line(pts[0], pts[3], NodeUiKit.DUSK, 3.0)
		draw_line(pts[1], pts[2], NodeUiKit.DUSK, 3.0)
		draw_line(Vector2(c.x - 58, (hinge_y + front_y) * 0.5), Vector2(c.x + 58, (hinge_y + front_y) * 0.5), NodeUiKit.DARK_OAK, 2.0)
		var cap := PackedVector2Array([Vector2(c.x - 62 + shrink, front_y), Vector2(c.x + 62 - shrink, front_y),
			Vector2(c.x + 56 - shrink, front_y - 14.0 * (1.0 - lift * 0.5)), Vector2(c.x - 56 + shrink, front_y - 14.0 * (1.0 - lift * 0.5))])
		draw_colored_polygon(cap, NodeUiKit.OAK)
		draw_line(cap[0], cap[1], NodeUiKit.DUSK, 3.0)
		return
	draw_colored_polygon(pts, NodeUiKit.OAK)
	draw_rect(Rect2(c.x - 62, front_y - 2, 124, 4), NodeUiKit.DUSK)
	draw_line(Vector2(c.x - 58, back_y), Vector2(c.x + 58, back_y), NodeUiKit.TAN, 2.0)
	for bx: float in [c.x - 48, c.x + 40]:
		draw_colored_polygon(PackedVector2Array([Vector2(bx, front_y), Vector2(bx + 8, front_y),
			Vector2(bx + 8, back_y), Vector2(bx, back_y)]), NodeUiKit.DUSK)


func _draw_lock(p: Vector2) -> void:
	draw_arc(p + Vector2(0, -6), 6.0, PI, TAU, 10, NodeUiKit.PEWTER, 3.0)
	draw_rect(Rect2(p.x - 9, p.y - 6, 18, 16), NodeUiKit.STRAW)
	draw_rect(Rect2(p.x - 9, p.y - 6, 18, 3), NodeUiKit.SPARK)
	draw_rect(Rect2(p.x - 9, p.y + 8, 18, 2), NodeUiKit.HONEY)
	draw_circle(p + Vector2(0, 1), 2.0, NodeUiKit.INK)
	draw_rect(Rect2(p.x - 1, p.y + 2, 2, 4), NodeUiKit.INK)
