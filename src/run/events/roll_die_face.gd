class_name RollDieFace
extends Control
## A face-on d20 (art bible section 7 "The d20"): hexagonal silhouette point
## up, a central triangular face with the numeral, six facets in three tones,
## Ink outline. Natural 20 turns Gold and Spark; natural 1 turns Pewter and
## Ash with a crack. [member dropped] greys out the die not kept.

## The numeral shown.
var value: int = 20:
	set(v):
		value = v
		queue_redraw()
## Draws the natural 20 or natural 1 treatment when true.
var final_face: bool = false:
	set(v):
		final_face = v
		queue_redraw()
## Greys the die (the dropped die of an advantage roll).
var dropped: bool = false:
	set(v):
		dropped = v
		queue_redraw()
## Whole-pixel squash on landing (1.0 = none).
var squash: float = 1.0:
	set(v):
		squash = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(64, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 2.0
	var light: Color = NodeUiKit.CANDLE
	var mid: Color = NodeUiKit.BONE
	var dark: Color = NodeUiKit.PEWTER
	var ink: Color = NodeUiKit.SOOT
	if final_face and value == 20:
		light = NodeUiKit.SPARK
		mid = NodeUiKit.GOLD
		dark = NodeUiKit.FLAME
		ink = NodeUiKit.CHAR
	elif final_face and value == 1:
		light = NodeUiKit.PEWTER
		mid = NodeUiKit.ASH
		dark = NodeUiKit.DUSK
	if dropped:
		light = NodeUiKit.ASH
		mid = NodeUiKit.DUSK
		dark = NodeUiKit.UMBRA
		ink = NodeUiKit.PEWTER
	var hex := PackedVector2Array()
	for i: int in 6:
		var a: float = -PI / 2.0 + float(i) * PI / 3.0
		hex.append((c + Vector2(cos(a) * r, sin(a) * r * squash)).round())
	var tri := PackedVector2Array([
		(c + Vector2(0, -r * 0.62 * squash)).round(),
		(c + Vector2(r * 0.58, r * 0.36 * squash)).round(),
		(c + Vector2(-r * 0.58, r * 0.36 * squash)).round()])
	draw_colored_polygon(hex, dark)
	# Upper facets lighter, lower facets darker (light from the top left).
	draw_colored_polygon(PackedVector2Array([hex[5], hex[0], tri[0]]), light)
	draw_colored_polygon(PackedVector2Array([hex[0], hex[1], tri[1], tri[0]]), mid)
	draw_colored_polygon(PackedVector2Array([hex[4], hex[5], tri[0], tri[2]]), mid)
	draw_colored_polygon(PackedVector2Array([hex[3], hex[4], tri[2]]), dark)
	draw_colored_polygon(tri, light)
	draw_polyline(hex + PackedVector2Array([hex[0]]), NodeUiKit.INK, 2.0)
	draw_polyline(tri + PackedVector2Array([tri[0]]), Color(NodeUiKit.INK, 0.6), 1.0)
	var font: Font = get_theme_default_font()
	var fs: int = int(r * 0.62)
	var text: String = str(value)
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, (c + Vector2(-tw * 0.5, fs * 0.42)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if final_face and value == 1 and not dropped:
		draw_polyline(PackedVector2Array([(c + Vector2(-r * 0.5, -r * 0.6)).round(), (c + Vector2(-r * 0.1, -r * 0.1)).round(),
			(c + Vector2(-r * 0.25, r * 0.15)).round(), (c + Vector2(r * 0.3, r * 0.7)).round()]), NodeUiKit.INK, 2.0)
