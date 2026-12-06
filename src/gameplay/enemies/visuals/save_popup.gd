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
	# Micro role text at the player's Text size; the verdict colour is the
	# semantic success or failure colour made readable on the Soot plate.
	var col: Color = UiPalette.semantic_text(&"success" if success else &"failure", P.SOOT, UiThemeBuilder.live_colourblind())
	var fs: int = UiThemeBuilder.live_role_size(&"micro")
	var w: float = UiThemeBuilder.text_width(text, fs)
	var x0: float = roundf(-(w + 14.0) * 0.5)
	var h: float = float(fs) + 6.0
	var top: float = y - h + 3.0
	draw_rect(Rect2(x0 - 3, top, w + 20, h), Color(P.SOOT, 0.9))
	var icon_y: float = top + roundf((h - 9.0) * 0.5)
	draw_rect(Rect2(x0, icon_y, 9, 9), P.INK)
	draw_rect(Rect2(x0 + 1, icon_y + 1, 7, 7), P.BONE)
	draw_rect(Rect2(x0 + 3, icon_y + 3, 3, 3), col)
	UiThemeBuilder.draw_world_text(self, Vector2(x0 + 12, roundf(top + h * 0.5 + fs * 0.36)), text, fs, col)
