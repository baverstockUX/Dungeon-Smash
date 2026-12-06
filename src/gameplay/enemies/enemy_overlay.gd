class_name EnemyOverlay
extends Node2D
## World-space status drawing for one enemy: the small HP bar of normal
## enemies once damaged (enemies.md UI), the elite crest pip, spawn sigil,
## Daze stars, frost crystals, Eel Lurker ripples and the debug state label.

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

var hp: int = 1
var max_hp: int = 1
var bar_width: float = 32.0
var bar_height: float = 3.0
## Height of the body in px (bar sits above it).
var top: float = 44.0
var show_bar: bool = true
var crest: bool = false
var spawning: float = 0.0
var dazed: bool = false
var frozen: bool = false
var ripples: bool = false
var ripple_at: Vector2 = Vector2.ZERO
var ripple_marker: bool = false
var debug_text: String = ""
var _t: float = 0.0


## Advances animation by [param delta].
func tick(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var y: float = -top - 10.0
	if spawning > 0.0:
		var k: float = spawning
		draw_arc(Vector2(0, -2), 10.0 + 20.0 * k, 0.0, TAU, 24, Color(P.ARCANE, 0.4 + 0.5 * (1.0 - k)), 2.0)
		draw_arc(Vector2(0, -2), 6.0 + 10.0 * k, _t * 4.0, _t * 4.0 + PI, 12, P.ARCANE_LIGHT, 1.0)
	if show_bar and hp < max_hp and hp > 0:
		var w: float = bar_width
		var r := Rect2(-w * 0.5, y, w, bar_height)
		draw_rect(r.grow(1.0), P.INK)
		draw_rect(r, P.WINE)
		draw_rect(Rect2(r.position, Vector2(w * float(hp) / float(max_hp), bar_height)), P.EMBER_RED)
		draw_rect(Rect2(r.position, Vector2(w * float(hp) / float(max_hp), 1)), P.FLAME)
	if crest:
		var c := Vector2(0, y - 4.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 2), c + Vector2(-3, -4), c + Vector2(0, 0), c + Vector2(3, -4), c + Vector2(5, 2)]), P.INK)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 1), c + Vector2(-3, -2), c + Vector2(0, 1), c + Vector2(3, -2), c + Vector2(4, 1)]), P.GOLD)
	if dazed:
		for k: int in 3:
			var a: float = _t * 5.0 + TAU * float(k) / 3.0
			var p := Vector2(cos(a) * 14.0, -top - 2.0 + sin(a) * 4.0)
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), P.INK)
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), P.SPARK)
	if frozen:
		for k: int in 4:
			var x: float = -12.0 + float(k) * 8.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 3, -10 - (k % 2) * 6), Vector2(x + 6, 0)]), Color(P.ICE, 0.8))
	if ripples:
		var at: Vector2 = ripple_at - global_position if ripple_marker else Vector2.ZERO
		for k: int in 3:
			var ph: float = fmod(_t * 1.5 + float(k) / 3.0, 1.0)
			draw_arc(at + Vector2(0, -2), 8.0 + 28.0 * ph, PI, TAU, 16, Color(P.TEAL[5] if ripple_marker else P.TEAL[4], 1.0 - ph), 1.0)
		if ripple_marker:
			for k: int in 4:
				var bx: float = sin(_t * 9.0 + k * 1.7) * 14.0
				draw_circle(at + Vector2(bx, -6.0 - fmod(_t * 40.0 + k * 9.0, 24.0)), 2.0, P.ICE)
	if debug_text != "":
		UiThemeBuilder.draw_world_text(self, Vector2(-60, y - 10.0), debug_text, UiThemeBuilder.live_role_size(&"micro"), P.CANDLE, 120.0, HORIZONTAL_ALIGNMENT_CENTER)
