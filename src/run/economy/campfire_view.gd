class_name CampfireView
extends Control
## The Hearth's campfire drawn in code: a cellar alcove, a ring of stones,
## a bedroll and a kettle on a tripod around the shared pixel-art fire
## ([HearthFire], "campfire" preset: flame tongues, logs, sparks, embers,
## smoke and crackle pops), with a glow on the floor and walls that breathes
## with the fire's own level. Palette colours only; cosmetic randomness only.
##
## Usage:
## [codeblock]
## var fire := CampfireView.new()
## fire.size = Vector2(300, 200)
## add_child(fire)
## fire.flare()   # a burst of sparks when an option is chosen
## fire.tapped.connect(_on_fire_tapped)   # a tap or click on the fire
## [/codeblock]

## The fire was tapped or clicked (owner playtest 2026-12-06); it flares as
## press feedback.
signal tapped

const SPARK_MAX: int = 28
const SPARK_BURST: int = 14
## Size of the fire pit relative to its drawn units.
const FIRE_SCALE: float = 1.6

## Show the kettle on its tripod (Brew is available).
var kettle: bool = false:
	set(v):
		kettle = v
		queue_redraw()

var _t: float = 0.0
var _flare: float = 0.0
var _sparks: Array[Dictionary] = []
var _rng: RandomNumberGenerator
## The animated fire (flames, logs, sparks); the alcove is drawn around it.
var _fire: HearthFire


func _init() -> void:
	# Only the fire pit takes taps (see _has_point).
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_rng = Rng.streams.cosmetic() if Rng != null and Rng.streams != null else RandomNumberGenerator.new()
	var settings: Dictionary = Profile.data.effective_settings() if Profile != null and Profile.data != null else {}
	_fire = HearthFire.new()
	_fire.setup("campfire", {}, HearthFire.reduced_motion_from(settings), _rng)
	add_child(_fire)



## The animated fire (null on the drawn fallback): its light level, its
## crackle pops and the place its sound comes from.
func fire() -> HearthFire:
	return _fire


## Reduce motion was toggled: the fire calms down or wakes up at once.
func set_reduced_motion(on: bool) -> void:
	if _fire != null:
		_fire.set_reduced_motion(on)


## A brief roar and a burst of sparks.
func flare() -> void:
	_flare = 1.0
	if _fire != null:
		_fire.flare(1.0)
		return
	for i: int in SPARK_BURST:
		_spawn_spark(true)


func _process(delta: float) -> void:
	_t += delta
	_flare = maxf(0.0, _flare - delta * 1.2)
	if _fire != null:
		# Sit the logs down inside the ring of stones.
		_fire.position = (_fire_base() + Vector2(0, 9)).round()
		queue_redraw()
		return
	if _sparks.size() < SPARK_MAX and _rng.randf() < delta * (6.0 + 20.0 * _flare):
		_spawn_spark(false)
	for s: Dictionary in _sparks:
		s["life"] = float(s["life"]) - delta
		var p: Vector2 = s["pos"]
		var v: Vector2 = s["vel"]
		v.x += sin(_t * 3.0 + float(s["phase"])) * 14.0 * delta
		s["pos"] = p + v * delta
		s["vel"] = v
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s["life"]) > 0.0)
	queue_redraw()


func _spawn_spark(burst: bool) -> void:
	var base: Vector2 = _fire_base()
	var life: float = _rng.randf_range(0.8, 1.8)
	_sparks.append({"pos": base + Vector2(_rng.randf_range(-16.0, 16.0), -20.0),
		"vel": Vector2(_rng.randf_range(-12.0, 12.0), -_rng.randf_range(22.0, 48.0) * (1.6 if burst else 1.0)),
		"life": life, "max": life, "phase": _rng.randf_range(0.0, TAU)})


## The fire's tap target in local px: stones, logs and flames, padded and
## grown to the 44 CSS px finger minimum.
func fire_rect() -> Rect2:
	var base: Vector2 = _fire_base()
	var r := Rect2(base.x - 56.0, base.y - 96.0, 112.0, 112.0)
	return TapTargeting.ensure_min(r, TapTargeting.min_target_px(TapTargeting.MIN_TARGET_CSS, TapTargeting.live_css_scale()))


func _has_point(point: Vector2) -> bool:
	return fire_rect().has_point(point)


func _gui_input(event: InputEvent) -> void:
	if TapTargeting.is_tap_press(event):
		accept_event()
		flare()
		tapped.emit()


func _fire_base() -> Vector2:
	return Vector2(size.x * 0.5, size.y - 30.0)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var hr: Array[Color] = NodeUiKit.HEARTH
	var base: Vector2 = _fire_base()
	var flick: float = 0.5 + 0.25 * sin(_t * 7.3) + 0.15 * sin(_t * 13.1 + 1.7) + 0.1 * sin(_t * 2.1)
	if _fire != null:
		# The glow breathes with the flame itself.
		flick = clampf((_fire.level() - 0.8) / 0.4, 0.0, 1.0)
	var glow: float = 0.75 + 0.25 * flick + 0.35 * _flare
	# Alcove: dark wall with stone courses, an arch, and the floor.
	draw_rect(Rect2(0, 0, w, h), NodeUiKit.INK)
	var floor_y: float = h - 40.0
	var y: float = 2.0
	var row: int = 0
	while y < floor_y:
		var x: float = -14.0 if row % 2 == 1 else 0.0
		while x < w:
			var d: float = Vector2(x + 14.0, y + 6.0).distance_to(base) / maxf(w, h)
			var lit: float = clampf(1.0 - d * 1.7, 0.0, 1.0) * glow
			draw_rect(Rect2(roundf(x) + 1, y + 1, 26, 11), Color(hr[1], 0.12 + 0.5 * lit))
			x += 28.0
		y += 13.0
		row += 1
	draw_rect(Rect2(0, floor_y, w, h - floor_y), hr[0])
	for i: int in 6:
		var k: float = float(i) / 6.0
		draw_rect(Rect2(0, floor_y + k * (h - floor_y), w, 2), Color(NodeUiKit.INK, 0.25 * k))
	# Floor glow (flattened ellipse of rings).
	for i: int in 7:
		var r: float = (110.0 - float(i) * 14.0) * (0.92 + 0.08 * flick)
		_ellipse(base + Vector2(0, 8), Vector2(r * 1.6, r * 0.32), Color(hr[3], 0.05 * glow))
	# Wall glow.
	for i: int in 6:
		draw_circle(base + Vector2(0, -30), (130.0 - float(i) * 20.0) * (0.95 + 0.05 * flick), Color(hr[2], 0.035 * glow))
	_draw_bedroll(Vector2(base.x - 140.0, floor_y + 14.0))
	if kettle:
		_draw_tripod(Vector2(base.x + 110.0, floor_y + 18.0))
	draw_set_transform(base, 0.0, Vector2(FIRE_SCALE, FIRE_SCALE))
	_draw_stones(Vector2.ZERO)
	if _fire == null:
		_draw_logs(Vector2.ZERO)
		_draw_flames(Vector2.ZERO, flick)
	draw_set_transform(Vector2.ZERO)
	for s: Dictionary in _sparks:
		var a: float = clampf(float(s["life"]) / float(s["max"]), 0.0, 1.0)
		var c: Color = hr[5] if a > 0.6 else (hr[4] if a > 0.3 else hr[3])
		var p: Vector2 = (s["pos"] as Vector2).round()
		draw_rect(Rect2(p, Vector2(2, 2) if a > 0.5 else Vector2(1, 1)), Color(c, a))
	# Vignette.
	for i: int in 8:
		draw_rect(Rect2(i * 3, i * 3, w - i * 6, h - i * 6), Color(NodeUiKit.INK, 0.08), false, 3.0)


func _draw_stones(base: Vector2) -> void:
	var hr: Array[Color] = NodeUiKit.HEARTH
	var count: int = 9
	for i: int in count:
		var a: float = PI * float(i) / float(count - 1)
		var p: Vector2 = base + Vector2(cos(a) * 30.0, sin(a) * 6.0 + 4.0)
		draw_rect(Rect2(p - Vector2(5, 3), Vector2(10, 7)), NodeUiKit.DUSK)
		draw_rect(Rect2(p - Vector2(5, 3), Vector2(10, 2)), Color(hr[3], 0.55))
		draw_rect(Rect2(p + Vector2(-5, 3), Vector2(10, 1)), NodeUiKit.INK)


func _draw_logs(base: Vector2) -> void:
	var hr: Array[Color] = NodeUiKit.HEARTH
	for side: int in [-1, 1]:
		var a: Vector2 = base + Vector2(-22.0 * side, 4)
		var b: Vector2 = base + Vector2(14.0 * side, -8)
		draw_line(a, b, NodeUiKit.DARK_OAK, 6.0)
		draw_line(a + Vector2(0, -2), b + Vector2(0, -2), NodeUiKit.OAK, 2.0)
		draw_circle(a, 3.0, NodeUiKit.TAN)
		draw_circle(a, 1.5, NodeUiKit.DARK_OAK)
	draw_rect(Rect2(base + Vector2(-16, -2), Vector2(32, 5)), hr[2])
	for i: int in 5:
		var x: float = -12.0 + float(i) * 6.0
		var on: float = 0.5 + 0.5 * sin(_t * 5.0 + float(i) * 1.3)
		draw_rect(Rect2(base + Vector2(x, -1), Vector2(3, 2)), Color(hr[4], on))


func _draw_flames(base: Vector2, flick: float) -> void:
	var hr: Array[Color] = NodeUiKit.HEARTH
	var scale_y: float = 1.0 + 0.35 * _flare
	var layers: Array = [[hr[2], 26.0, 52.0], [hr[3], 20.0, 42.0], [hr[4], 13.0, 30.0], [hr[5], 6.0, 16.0]]
	for li: int in layers.size():
		var c: Color = layers[li][0]
		var half: float = layers[li][1]
		var tall: float = float(layers[li][2]) * scale_y * (0.9 + 0.12 * flick)
		var pts := PackedVector2Array()
		var steps: int = 10
		for i: int in steps + 1:
			var k: float = float(i) / float(steps)
			var x: float = lerpf(-half, half, k)
			var tongue: float = absf(sin(k * PI * 2.0 + _t * (5.0 + float(li)) + float(li)))
			var top: float = tall * (1.0 - absf(k - 0.5) * 1.6) * (0.75 + 0.25 * tongue)
			var sway: float = sin(_t * 3.1 + k * 4.0 + float(li)) * 3.0 * (1.0 - k * 0.3)
			pts.append(base + Vector2(x + sway * (top / maxf(tall, 1.0)), -maxf(top, 2.0)))
		pts.append(base + Vector2(half * 0.8, 0))
		pts.append(base + Vector2(-half * 0.8, 0))
		draw_colored_polygon(pts, c)


func _draw_bedroll(p: Vector2) -> void:
	var hr: Array[Color] = NodeUiKit.HEARTH
	draw_rect(Rect2(p + Vector2(-34, -6), Vector2(68, 12)), NodeUiKit.WINE)
	draw_rect(Rect2(p + Vector2(-34, -6), Vector2(68, 3)), Color(hr[3], 0.45))
	draw_rect(Rect2(p + Vector2(-34, 6), Vector2(68, 2)), NodeUiKit.INK)
	draw_circle(p + Vector2(-30, -2), 7.0, NodeUiKit.BLOOD)
	draw_rect(Rect2(p + Vector2(18, -9), Vector2(16, 6)), NodeUiKit.BONE)
	draw_rect(Rect2(p + Vector2(18, -9), Vector2(16, 2)), Color(hr[4], 0.4))


func _draw_tripod(p: Vector2) -> void:
	var hr: Array[Color] = NodeUiKit.HEARTH
	var top: Vector2 = p + Vector2(0, -46)
	for dx: float in [-14.0, 14.0, 3.0]:
		draw_line(p + Vector2(dx, 4), top, NodeUiKit.DUSK, 2.0)
	draw_line(top, top + Vector2(0, 12), NodeUiKit.PEWTER, 1.0)
	var k: Vector2 = top + Vector2(0, 22)
	draw_circle(k, 10.0, NodeUiKit.UMBRA)
	draw_rect(Rect2(k + Vector2(-10, -10), Vector2(20, 4)), NodeUiKit.DUSK)
	draw_arc(k, 10.0, PI * 1.1, PI * 1.6, 6, Color(hr[3], 0.6), 2.0)
	for i: int in 3:
		var sy: float = fmod(_t * 10.0 + float(i) * 7.0, 20.0)
		draw_circle(k + Vector2(sin(_t * 2.0 + float(i)) * 3.0, -12.0 - sy), 2.0 + sy * 0.1, Color(NodeUiKit.BONE, 0.25 * (1.0 - sy / 20.0)))


func _ellipse(c: Vector2, r: Vector2, colour: Color) -> void:
	var pts := PackedVector2Array()
	var n: int = 24
	for i: int in n:
		var a: float = TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, colour)
