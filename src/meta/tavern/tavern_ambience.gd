class_name TavernAmbience
extends Node2D
## The living weather and time of the tavern (tavern-hub.md, The tavern
## changes): rain streaks behind the window glass, an occasional lightning
## flash, the clock above the bar creeping towards midnight as Hands are won,
## and, after the Final Hand, dawn light through the windows.
##
## The tavern composition root sets every number from balance.meta.tavern.
## Purely visual; the cosmetic generator only places streaks and lightning.

## Lightning lit the windows (for the thunder and the room flash).
signal lightning

const P = preload("res://src/meta/tavern/tavern_palette.gd")

## Window glass rectangles in world space.
var windows: Array[Rect2] = []
## Rain: 0 (stopped) to 1 (downpour).
var rain_intensity: float = 1.0
var streaks_per_window: int = 14
var rain_speed: float = 260.0
## Seconds between lightning flashes [min, max]; [0, 0] disables.
var lightning_s: Vector2 = Vector2(40, 90)
## Clock centre, radius and minutes past eleven (60 or more is past midnight).
var clock_centre: Vector2 = Vector2(225, 53)
var clock_radius: float = 15.0
var clock_minutes: int = 57
## The clock runs (from the second Hand); before that it is stopped.
var clock_running: bool = false
## Grey pre-dawn light at the window edges (the third Hand).
var predawn: bool = false
## Dawn has broken (the Final Hand).
var dawn: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _t: float = 0.0
var _streaks: Array = []
var _flash: float = 0.0
var _next_flash: float = 0.0
var _second: float = 0.0


func _ready() -> void:
	for w: Rect2 in windows:
		var list: Array[Vector3] = []
		for i: int in streaks_per_window:
			list.append(Vector3(rng.randf_range(0.0, w.size.x), rng.randf_range(0.0, w.size.y), rng.randf_range(0.7, 1.3)))
		_streaks.append(list)
	_schedule_flash()


## Forces a lightning flash now (demo and tests of the look).
func flash_now() -> void:
	_flash = 1.0
	lightning.emit()


func _schedule_flash() -> void:
	_next_flash = rng.randf_range(lightning_s.x, lightning_s.y) if lightning_s.y > 0.0 and rain_intensity > 0.3 else -1.0


func _process(delta: float) -> void:
	_t += delta
	_second += delta
	if _next_flash > 0.0:
		_next_flash -= delta
		if _next_flash <= 0.0:
			flash_now()
			_schedule_flash()
	_flash = maxf(0.0, _flash - delta * 2.5)
	for i: int in _streaks.size():
		var w: Rect2 = windows[i]
		var list: Array = _streaks[i]
		for j: int in list.size():
			var s: Vector3 = list[j]
			s.y += rain_speed * s.z * delta
			s.x -= rain_speed * 0.18 * s.z * delta
			if s.y > w.size.y:
				s.y -= w.size.y + 8.0
				s.x = rng.randf_range(0.0, w.size.x + 8.0)
			if s.x < -4.0:
				s.x += w.size.x + 4.0
			list[j] = s
	queue_redraw()


func _draw() -> void:
	for i: int in windows.size():
		_window(i)
	_clock()


func _window(i: int) -> void:
	var w: Rect2 = windows[i]
	if dawn:
		draw_rect(w, Color(P.W6, 0.55))
		draw_rect(Rect2(w.position, Vector2(w.size.x, w.size.y * 0.45)), Color(P.H6, 0.35))
		# Long shafts of morning light falling into the room.
		var shaft := PackedVector2Array([w.position + Vector2(0, w.size.y), w.end, w.end + Vector2(70, 150), w.position + Vector2(40, w.size.y + 150)])
		draw_colored_polygon(shaft, Color(P.H6, 0.07))
		return
	draw_rect(w, Color(P.C1, 0.35))
	if _flash > 0.0:
		draw_rect(w, Color(P.C6, 0.75 * _flash))
	var count: int = roundi(float(streaks_per_window) * clampf(rain_intensity, 0.0, 1.0))
	var list: Array = _streaks[i] if i < _streaks.size() else []
	for j: int in mini(count, list.size()):
		var s: Vector3 = list[j]
		var a := Vector2(w.position.x + s.x, w.position.y + s.y)
		var b := a + Vector2(-2, 6) * s.z
		if b.y > w.end.y or a.x > w.end.x or b.x < w.position.x:
			continue
		draw_line(a, b, Color(P.C5, 0.55), 1.0)
	if predawn:
		var g := Color(P.C6, 0.35)
		draw_rect(Rect2(w.position, Vector2(w.size.x, 2)), g)
		draw_rect(Rect2(w.position, Vector2(2, w.size.y)), g)
		draw_rect(Rect2(w.end.x - 2, w.position.y, 2, w.size.y), g)
	# Droplets running down the lower sill.
	draw_rect(Rect2(w.position.x, w.end.y - 2, w.size.x, 2), Color(P.C4, 0.3 * rain_intensity))


func _clock() -> void:
	var c: Vector2 = clock_centre
	draw_circle(c, clock_radius, P.W2)
	draw_arc(c, clock_radius, 0.0, TAU, 32, P.W1, 1.0)
	for k: int in 12:
		var a: float = TAU * float(k) / 12.0
		var tick: float = 3.0 if k % 3 == 0 else 1.5
		draw_line(c + Vector2(sin(a), -cos(a)) * (clock_radius - 1.0 - tick), c + Vector2(sin(a), -cos(a)) * (clock_radius - 1.0), P.W5, 1.0)
	var minutes: float = float(clock_minutes % 60)
	var hours: float = 11.0 + float(clock_minutes) / 60.0
	var ma: float = TAU * minutes / 60.0
	var ha: float = TAU * fmod(hours, 12.0) / 12.0
	draw_line(c, c + Vector2(sin(ha), -cos(ha)) * (clock_radius * 0.5), P.W6, 2.0)
	draw_line(c, c + Vector2(sin(ma), -cos(ma)) * (clock_radius * 0.8), P.W6, 1.0)
	# Stopped at a minute to midnight for sixty years; from the second Hand it ticks again.
	var sa: float = TAU * float(int(_second) % 60) / 60.0 if clock_running else 0.0
	draw_line(c, c + Vector2(sin(sa), -cos(sa)) * (clock_radius * 0.85), P.F4, 1.0)
	draw_circle(c, 1.5, P.H5)
