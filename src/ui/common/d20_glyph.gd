@tool
class_name D20Glyph
extends Control
## A face-on d20 drawn in code (art bible 7 "The d20"): hexagonal outline,
## point up, a central triangular face bearing the numeral and six facets in
## three tones, 1 px Ink outline. Every vertex lands on a whole pixel.
##
## Looks: [code]&"bone"[/code] (checks and swings), [code]&"crit"[/code]
## (Gold and Spark, natural 20), [code]&"fumble"[/code] (Pewter and Ash with a
## crack), [code]&"dropped"[/code] (the greyed die of advantage),
## [code]&"velvet"[/code] (Ysolde's Fortune die), [code]&"hollow"[/code]
## (an empty Luck pip). Set [member face] to 0 to hide the numeral.
## [codeblock]
## var die := D20Glyph.new()
## die.die_size = 64
## die.face = 17
## [/codeblock]

## Edge length of the square the die fills, in viewport px (16, 32 or 64).
@export var die_size: int = 32:
	set(v):
		die_size = maxi(v, 6)
		custom_minimum_size = Vector2(die_size, die_size)
		queue_redraw()
## The numeral on the central face (0 hides it).
@export var face: int = 20:
	set(v):
		face = v
		queue_redraw()
## Colour set; see the class description.
@export var look: StringName = &"bone":
	set(v):
		look = v
		queue_redraw()
## Pixels the die is squashed by (landing squash, art bible 7 UI motion).
var squash_px: int = 0:
	set(v):
		squash_px = v
		queue_redraw()
## A one-frame Candle flash over the face (numeral reveal).
var flash: bool = false:
	set(v):
		flash = v
		queue_redraw()
## Font size of the numeral; 0 picks one from [member die_size].
var numeral_size: int = 0

## Smallest die that shows its numeral: below this the face is too small
## for a 10 px numeral (hud-and-menus.md: nothing under 10 px is drawn).
const MIN_NUMERAL_DIE: int = 16

const LOOKS: Dictionary[StringName, Array] = {
	# light, mid, dark, face, numeral
	&"bone": [UiPalette.CANDLE, UiPalette.BONE, UiPalette.PEWTER, UiPalette.CANDLE, UiPalette.SOOT],
	&"crit": [UiPalette.SPARK, UiPalette.GOLD, UiPalette.HEARTH_3, UiPalette.SPARK, UiPalette.CHAR],
	&"fumble": [UiPalette.PEWTER, UiPalette.ASH, UiPalette.DUSK, UiPalette.PEWTER, UiPalette.INK],
	&"dropped": [UiPalette.ASH, UiPalette.DUSK, UiPalette.UMBRA, UiPalette.DUSK, UiPalette.BONE],
	&"velvet": [Color("#8E2C6E"), Color("#631C55"), Color("#3A1238"), Color("#8E2C6E"), UiPalette.GOLD],
	&"hollow": [UiPalette.UMBRA, UiPalette.SOOT, UiPalette.INK, UiPalette.SOOT, UiPalette.ASH],
}


func _init() -> void:
	custom_minimum_size = Vector2(die_size, die_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The six hexagon corners for a die of size [param s] squashed by [param sq]
## px, whole pixels only (top, upper right, lower right, bottom, lower left,
## upper left).
static func hex_points(s: int, sq: int = 0) -> PackedVector2Array:
	var top: int = sq
	var h: int = s - 1 - top
	var q: int = floori(h / 4.0)
	var w: int = s - 1
	var mid: int = floori(w / 2.0)
	return PackedVector2Array([
		Vector2(mid, top), Vector2(w, top + q), Vector2(w, top + h - q),
		Vector2(mid, top + h), Vector2(0, top + h - q), Vector2(0, top + q),
	])


## The central face triangle (point up) for a die of size [param s].
static func face_points(s: int, sq: int = 0) -> PackedVector2Array:
	var hex: PackedVector2Array = hex_points(s, sq)
	var top: float = hex[0].y
	var h: float = hex[3].y - top
	var w: float = s - 1
	return PackedVector2Array([
		Vector2(floorf(w / 2.0), top + floorf(h * 0.22)),
		Vector2(floorf(w * 0.84), top + floorf(h * 0.70)),
		Vector2(ceilf(w * 0.16), top + floorf(h * 0.70)),
	])


func _draw() -> void:
	var colours: Array = LOOKS.get(look, LOOKS[&"bone"])
	var s: int = die_size
	var hex: PackedVector2Array = hex_points(s, squash_px)
	var tri: PackedVector2Array = face_points(s, squash_px)
	var light: Color = colours[0]
	var mid: Color = colours[1]
	var dark: Color = colours[2]
	# Six facets around the central face: top two light, sides mid, bottom dark.
	draw_colored_polygon(PackedVector2Array([hex[0], hex[1], tri[1], tri[0]]), light)
	draw_colored_polygon(PackedVector2Array([hex[0], tri[0], tri[2], hex[5]]), light.lerp(mid, 0.5))
	draw_colored_polygon(PackedVector2Array([hex[1], hex[2], tri[1]]), mid)
	draw_colored_polygon(PackedVector2Array([hex[5], tri[2], hex[4]]), mid)
	draw_colored_polygon(PackedVector2Array([hex[2], hex[3], tri[1]]), dark)
	draw_colored_polygon(PackedVector2Array([hex[3], hex[4], tri[2], tri[1]]), dark)
	draw_colored_polygon(tri, UiPalette.CANDLE if flash else colours[3])
	# Facet edges in the dark tone, outline in Ink, 1 px.
	var edges: Array[PackedVector2Array] = [
		PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]),
		PackedVector2Array([hex[0], tri[0]]), PackedVector2Array([hex[1], tri[1]]),
		PackedVector2Array([hex[2], tri[1]]), PackedVector2Array([hex[3], tri[1]]),
		PackedVector2Array([hex[4], tri[2]]), PackedVector2Array([hex[5], tri[2]]),
	]
	if s >= 12:
		for e: PackedVector2Array in edges:
			draw_polyline(_offset(e), dark.darkened(0.25), 1.0)
	var outline: PackedVector2Array = hex.duplicate()
	outline.append(hex[0])
	draw_polyline(_offset(outline), UiPalette.INK, 1.0)
	if look == &"fumble":
		var crack: PackedVector2Array = PackedVector2Array([
			Vector2(floorf(s * 0.3), floorf(s * 0.18)), Vector2(floorf(s * 0.45), floorf(s * 0.42)),
			Vector2(floorf(s * 0.38), floorf(s * 0.55)), Vector2(floorf(s * 0.58), floorf(s * 0.86)),
		])
		draw_polyline(_offset(crack), UiPalette.INK, 1.0)
	if face > 0 and s >= MIN_NUMERAL_DIE:
		_draw_numeral(tri, colours[4])


func _draw_numeral(tri: PackedVector2Array, colour: Color) -> void:
	var font: Font = get_theme_default_font()
	var size: int = numeral_size if numeral_size > 0 else numeral_size_for(die_size)
	var text: String = str(face)
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var cx: float = tri[0].x + 0.5
	var cy: float = (tri[0].y + tri[1].y * 2.0) / 3.0 + 1.0
	var pos := Vector2(roundf(cx - text_size.x / 2.0), roundf(cy + font.get_ascent(size) / 2.0 - 1.0))
	# A halo in the face colour keeps facet lines from cutting through the
	# digits; at full resolution those crossings were the die's noisiest detail.
	var face_col: Color = UiPalette.CANDLE if flash else (LOOKS.get(look, LOOKS[&"bone"]) as Array)[3]
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(2, floori(size / 8.0)), face_col)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


## Numeral font size for a die of [param die_px]: a third of the die, never
## under [constant UiThemeBuilder.MIN_FONT_SIZE].
static func numeral_size_for(die_px: int) -> int:
	return maxi(UiThemeBuilder.MIN_FONT_SIZE, floori(die_px * 0.36))


# Lines are drawn through pixel centres so 1 px widths stay crisp.
func _offset(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p + Vector2(0.5, 0.5))
	return out
