# PROTOTYPE - NOT FOR PRODUCTION
# Question: Is moving and fighting in one room fun for 60 seconds?
# Date: 2026-12-05
#
# The Fortune Roll: a twenty-sided die that tumbles on screen between waves,
# lands, and shows what fate decided. Drawn in screen space on the HUD layer.
extends Node2D

const CENTRE := Vector2(320, 92)
const RADIUS := 22.0

var main
var value := 20
var result := 20
var rolling := 0.0
var tick := 0.0
var visible_time := 0.0
var caption := ""
var caption_colour := Color(1, 1, 1)
var spin := 0.0


func roll(r: int) -> void:
	result = r
	rolling = 0.9
	visible_time = 3.4
	caption = "Fortune roll..."
	caption_colour = Color(0.9, 0.85, 0.75)


func _process(delta: float) -> void:
	if visible_time <= 0.0:
		return
	visible_time -= delta
	if rolling > 0.0:
		rolling -= delta
		tick -= delta
		spin += delta * 14.0
		if tick <= 0.0:
			tick = 0.06
			value = randi_range(1, 20)
		if rolling <= 0.0:
			value = result
			spin = 0.0
			var outcome: Array = main.apply_fortune(result)
			caption = outcome[0]
			caption_colour = outcome[1]
	queue_redraw()


func _draw() -> void:
	if visible_time <= 0.0:
		return
	var pts := PackedVector2Array()
	for i in 6:
		var a := spin + PI / 6.0 + i * PI / 3.0
		pts.append(CENTRE + Vector2(cos(a), sin(a)) * RADIUS)
	var face := Color(0.32, 0.1, 0.12)
	var edge := Color(1.0, 0.82, 0.4)
	if rolling <= 0.0 and value == 20:
		face = Color(0.55, 0.4, 0.08)
	elif rolling <= 0.0 and value == 1:
		face = Color(0.15, 0.15, 0.18)
	draw_colored_polygon(pts, face)
	for i in 6:
		draw_line(pts[i], pts[(i + 1) % 6], edge, 1.5)
	# Inner triangle facets suggest the d20 shape.
	var tri := PackedVector2Array([pts[0], pts[2], pts[4], pts[0]])
	draw_polyline(tri, Color(edge, 0.5), 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, CENTRE + Vector2(-20, 6), str(value), HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color(1, 0.97, 0.88))
	draw_string_outline(font, CENTRE + Vector2(-200, 44), caption, HORIZONTAL_ALIGNMENT_CENTER, 400, 12, 4, Color(0.08, 0.04, 0.04))
	draw_string(font, CENTRE + Vector2(-200, 44), caption, HORIZONTAL_ALIGNMENT_CENTER, 400, 12, caption_colour)
