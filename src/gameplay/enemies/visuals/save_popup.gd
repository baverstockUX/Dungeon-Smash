class_name SavePopup
extends Node2D
## The real-time save pop-up (d20-resolution.md R10): a small die icon and
## "SAVE 15 vs 12: HALF" above the player for 0.8 s, no pause. Success text
## is Lichen with a tick, failure Ember red with a cross (art bible 4.3).

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

var text: String = ""
var success: bool = false
var natural: int = 10
var life: float = 0.8
var _t: float = 0.0


## A pop-up for [param r] at [param at] lasting [param seconds]; [param on_save]
## words a success (HALF or AVOIDED).
static func make(r: RollResult, at: Vector2, seconds: float, on_save: StringName = &"half") -> SavePopup:
	var s := SavePopup.new()
	s.global_position = at
	s.success = r.success
	s.natural = r.natural
	s.life = seconds
	s.z_index = 50
	var outcome: String = "FAIL"
	if r.success:
		outcome = "HALF" if on_save == &"half" else "AVOIDED"
	s.text = "SAVE %d vs %d: %s" % [r.total(), r.dc, outcome]
	return s


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var y: float = -8.0 * clampf(_t / life, 0.0, 1.0)
	var col: Color = P.LICHEN if success else P.EMBER_RED
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var x0: float = -(w + 14.0) * 0.5
	draw_rect(Rect2(x0 - 2, y - 10, w + 18, 13), Color(P.SOOT, 0.85))
	draw_rect(Rect2(x0, y - 8, 9, 9), P.INK)
	draw_rect(Rect2(x0 + 1, y - 7, 7, 7), P.BONE)
	draw_rect(Rect2(x0 + 3, y - 5, 3, 3), col)
	draw_string(font, Vector2(x0 + 12, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
