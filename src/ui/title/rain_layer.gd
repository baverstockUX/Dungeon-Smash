class_name RainLayer
extends Control
## Animated rain over the title art: slanted 1 px streaks in two depths
## (far: short, dim, slow; near: longer, brighter, faster) and tiny splashes
## where near drops land. Positions come from a fixed-seed LCG, so the rain
## needs no random stream and looks the same every launch.

## Drops per depth layer (balance.ui.title.rain_drops, split 60/40).
var drops: int = 140
## Fall speed of near drops in px per second.
var speed: float = 260.0
## Horizontal drift per px of fall (wind).
var slant: float = 0.28
## Ground band where near drops splash (y range).
var ground: Vector2 = Vector2(292, 356)

var _d: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
var _seed: int = 1234567


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if size.x < 1.0:
		size = get_viewport_rect().size
	_d.clear()
	for i: int in drops:
		var near: bool = i % 5 < 2
		_d.append({
			"x": _rand() * (size.x + 80.0) - 40.0, "y": _rand() * size.y,
			"near": near, "len": 9.0 if near else 5.0,
			"v": speed * (1.0 + 0.25 * _rand()) * (1.0 if near else 0.6),
			"stop": ground.x + _rand() * (ground.y - ground.x),
		})


func _process(delta: float) -> void:
	for d: Dictionary in _d:
		var dy: float = float(d["v"]) * delta
		d["y"] = float(d["y"]) + dy
		d["x"] = float(d["x"]) - dy * slant
		var limit: float = float(d["stop"]) if d["near"] else size.y + 10.0
		if float(d["y"]) > limit:
			if d["near"]:
				_splashes.append({"x": d["x"], "y": d["stop"], "t": 0.12})
			d["y"] = -10.0 - _rand() * 40.0
			d["x"] = _rand() * (size.x + 80.0)
	for i: int in range(_splashes.size() - 1, -1, -1):
		_splashes[i]["t"] = float(_splashes[i]["t"]) - delta
		if float(_splashes[i]["t"]) <= 0.0:
			_splashes.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var far := Color(UiPalette.FROST, 0.22)
	var near := Color(UiPalette.ICE, 0.42)
	for d: Dictionary in _d:
		# Sub-pixel, anti-aliased streaks: the screen draws the UI at full
		# resolution (canvas_items stretch), so rain falls smoothly at 1080p
		# instead of stepping a whole 640x360 pixel at a time.
		var x: float = float(d["x"])
		var y: float = float(d["y"])
		var l: float = float(d["len"])
		draw_line(Vector2(x, y), Vector2(x + l * slant, y - l), near if d["near"] else far, 0.75 if not d["near"] else 1.0, true)
	for s: Dictionary in _splashes:
		var x: float = floorf(float(s["x"]))
		var y: float = floorf(float(s["y"]))
		draw_rect(Rect2(x - 1, y - 1, 1, 1), near)
		draw_rect(Rect2(x + 1, y - 1, 1, 1), near)
		draw_rect(Rect2(x, y, 1, 1), Color(UiPalette.ICE, 0.25))


# Park-Miller LCG: deterministic cosmetic noise in 0..1.
func _rand() -> float:
	_seed = (_seed * 48271) % 2147483647
	return float(_seed) / 2147483647.0
