class_name RelicIcon
extends Control
## One 16x16 relic in the HUD strip (hud-and-menus.md rule 3; art bible 7
## rarity frames: common plain iron with square corners, uncommon steel with
## notched corners, rare gilded with a gem, boss a crown). Uses
## res://assets/art/ui/relics/<id>.png when it exists, else a monogram of the
## relic's name. The tooltip gives name, rarity and description.

const ICON_DIR: String = "res://assets/art/ui/relics/"

var relic_id: String = ""
var relic_name: String = ""
var rarity: String = "common"
## Colour-blind safe frame colours.
var safe_palette: bool = false
## Seconds left of the "new relic" pulse.
var pulse_s: float = 0.0

var _art: Texture2D


func _init() -> void:
	custom_minimum_size = Vector2(16, 16)
	mouse_filter = Control.MOUSE_FILTER_PASS


## Fills the icon from a relics.json entry.
func setup(id: String, entry: Dictionary, safe: bool) -> void:
	relic_id = id
	relic_name = str(entry.get("name", id.capitalize()))
	rarity = str(entry.get("rarity", "common"))
	safe_palette = safe
	tooltip_text = "%s (%s)\n%s" % [relic_name, rarity.capitalize(), str(entry.get("description", ""))]
	accessibility_name = relic_name
	var path: String = ICON_DIR + id + ".png"
	_art = load(path) as Texture2D if ResourceLoader.exists(path) else null
	queue_redraw()


func _process(delta: float) -> void:
	if pulse_s > 0.0:
		pulse_s = maxf(pulse_s - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	var frame: Color = UiPalette.rarity(rarity, safe_palette)
	draw_rect(Rect2(0, 0, 16, 16), UiPalette.INK)
	draw_rect(Rect2(1, 1, 14, 14), frame)
	draw_rect(Rect2(2, 2, 12, 12), UiPalette.SOOT)
	match rarity:
		"uncommon":
			for c: Vector2 in [Vector2(1, 1), Vector2(14, 1), Vector2(1, 14), Vector2(14, 14)]:
				draw_rect(Rect2(c, Vector2.ONE), UiPalette.INK)
		"rare":
			draw_rect(Rect2(7, 0, 2, 2), UiPalette.ICE)
		"boss":
			draw_rect(Rect2(4, 0, 1, 2), UiPalette.SPARK)
			draw_rect(Rect2(7, 0, 2, 2), UiPalette.SPARK)
			draw_rect(Rect2(11, 0, 1, 2), UiPalette.SPARK)
	if _art != null:
		draw_texture_rect(_art, Rect2(2, 2, 12, 12), false)
	else:
		var font: Font = get_theme_default_font()
		var letter: String = relic_name.left(1).to_upper()
		var fs: int = UiThemeBuilder.role_size(&"micro")
		var w: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base_y: float = 8.0 + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
		draw_string(font, Vector2(8.0 - w / 2.0, base_y), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiPalette.readable_on(frame.lightened(0.2), UiPalette.SOOT))
	if pulse_s > 0.0 and fmod(pulse_s, 0.5) > 0.25:
		draw_rect(Rect2(0.5, 0.5, 15, 15), UiPalette.CANDLE, false, 1.0)
