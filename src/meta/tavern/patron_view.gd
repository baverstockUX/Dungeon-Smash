class_name PatronView
extends Node2D
## One tavern regular, drawn: a [PixelFigures] figure that breathes with a
## gentle bob, turns to face the Newcomer when near, shows a candle marker
## when they have something new to say (dialogue-and-story.md R9), and plays
## a small idle action on a timer (Brenna's hammer, Ysolde's dice, Mara's
## glance). Pip can patrol between two x positions.
##
## A thin view: the tavern composition root sets every number from
## balance.meta.tavern and decides what is fresh.
##
## Usage:
## [codeblock]
## var p := PatronView.new()
## p.patron_id = "mara"
## p.bob_px = 1.5
## add_child(p)
## p.set_fresh(selector.has_fresh_line("mara"))
## [/codeblock]

## The idle action fired (for a sound or a spark).
signal idle_action(patron_id: String)

const P = preload("res://src/meta/tavern/tavern_palette.gd")

var patron_id: String = ""
## Bob height in pixels and speed in Hz.
var bob_px: float = 1.5
var bob_hz: float = 0.5
## Seconds between idle actions, [min, max]; [0, 0] disables.
var idle_every_s: Vector2 = Vector2.ZERO
## Patrol (Pip): left and right x, speed, pause range. Speed 0 disables.
var patrol_min_x: float = 0.0
var patrol_max_x: float = 0.0
var patrol_speed: float = 0.0
var patrol_pause_s: Vector2 = Vector2(2, 4)
## Stops patrolling while the Newcomer is within this many pixels.
var notice_px: float = 96.0
## The node to face (the Newcomer).
var watch: Node2D = null
## Ghostly patrons are translucent and drift.
var ghostly: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _sprite: Sprite2D
var _candle: Node2D
var _t: float = 0.0
var _phase: float = 0.0
var _idle_left: float = 0.0
var _action_t: float = 0.0
var _dir: float = 1.0
var _pause_left: float = 0.0
var _fresh: bool = false
var _held: bool = false
## Press feedback: a squash-and-stretch about the feet (1 at rest).
var _press: float = 1.0
var _press_tween: Tween


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = PixelFigures.texture(patron_id)
	_sprite.centered = false
	_sprite.offset = PixelFigures.offset(patron_id)
	add_child(_sprite)
	if ghostly:
		_sprite.modulate = Color(1.5, 1.8, 1.9, 0.55)
	_candle = Node2D.new()
	_candle.position = Vector2(0, -70)
	_candle.visible = false
	_candle.draw.connect(_draw_candle)
	add_child(_candle)
	_phase = rng.randf() * TAU
	_reset_idle()


## Shows or hides the "something new to say" candle.
func set_fresh(fresh: bool) -> void:
	_fresh = fresh
	if _candle != null:
		_candle.visible = fresh


## Holds the patron still (in conversation): no patrol, faces the Newcomer.
func hold(value: bool) -> void:
	_held = value


## The figure's box in the parent's coordinates (the tap target's body).
func body_rect() -> Rect2:
	return Rect2(position + PixelFigures.offset(patron_id), Vector2(PixelFigures.W, PixelFigures.H))


## The press feedback when the patron is tapped: a quick stretch about the
## feet to [param peak] and back over [param seconds].
func pulse(peak: float = 1.12, seconds: float = 0.18) -> void:
	if _press_tween != null:
		_press_tween.kill()
	_press = 1.0
	_press_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	_press_tween.tween_property(self, "_press", peak, seconds * 0.4).set_ease(Tween.EASE_OUT)
	_press_tween.tween_property(self, "_press", 1.0, seconds * 0.6).set_ease(Tween.EASE_IN)


## Turns to face [param x].
func face_x(x: float) -> void:
	if _sprite != null and absf(x - global_position.x) > 2.0:
		_sprite.flip_h = x < global_position.x


func _process(delta: float) -> void:
	_t += delta
	var bob: float = sin(_t * TAU * bob_hz + _phase) * bob_px
	if ghostly:
		bob += sin(_t * 0.9 + _phase) * bob_px
	var squash: float = 0.0
	if _action_t > 0.0:
		_action_t = maxf(0.0, _action_t - delta)
		squash = sin((1.0 - _action_t / 0.3) * PI) * 2.0
	_sprite.position = Vector2(0, roundf(bob + squash))
	# A pop about the feet (the sprite's origin), a little taller than wide.
	_sprite.scale = Vector2(1.0 + (_press - 1.0) * 0.6, _press)
	if _candle.visible:
		_candle.position.y = -70 + roundf(sin(_t * 3.0) * 1.0)
		_candle.queue_redraw()
	var near: bool = watch != null and absf(watch.global_position.x - global_position.x) < notice_px
	if near:
		face_x(watch.global_position.x)
	if patrol_speed > 0.0 and not _held and not near:
		_patrol(delta)
	if idle_every_s.y > 0.0 and not _held:
		_idle_left -= delta
		if _idle_left <= 0.0:
			_reset_idle()
			_action_t = 0.3
			idle_action.emit(patron_id)


func _patrol(delta: float) -> void:
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	position.x += _dir * patrol_speed * delta
	_sprite.flip_h = _dir < 0.0
	if position.x >= patrol_max_x or position.x <= patrol_min_x:
		position.x = clampf(position.x, patrol_min_x, patrol_max_x)
		_dir = -_dir
		_pause_left = rng.randf_range(patrol_pause_s.x, patrol_pause_s.y)


func _reset_idle() -> void:
	if idle_every_s.y > 0.0:
		_idle_left = rng.randf_range(idle_every_s.x, idle_every_s.y)


func _draw_candle() -> void:
	var flick: float = 0.5 + 0.5 * sin(_t * 11.0 + _phase)
	_candle.draw_circle(Vector2(0, -5), 6.0, Color(P.H5, 0.18 + 0.1 * flick))
	_candle.draw_rect(Rect2(-2, -1, 4, 6), P.N8)
	_candle.draw_rect(Rect2(-2, 5, 4, 1), P.W3)
	_candle.draw_rect(Rect2(-1, -6 + roundf(flick), 2, 4), P.H5)
	_candle.draw_rect(Rect2(0, -5 + roundf(flick), 1, 2), P.H6)
