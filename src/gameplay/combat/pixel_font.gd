class_name PixelFont
extends RefCounted
## The art bible's custom 5 x 7 bitmap face for damage numbers, die faces and
## combat words (art-bible.md 7: "Custom bitmap numerals, 5 x 7 px (2x for
## crits) with Ink outline"). Drawn as whole-pixel rectangles so it stays on
## the pixel grid at 1x and 2x. Lower-case input is drawn upper-case.

const GLYPH_W: int = 5
const GLYPH_H: int = 7
const SPACING: int = 1

## Each glyph is 7 rows; bit 4 is the leftmost pixel.
const GLYPHS: Dictionary = {
	"0": [14, 17, 19, 21, 25, 17, 14],
	"1": [4, 12, 4, 4, 4, 4, 14],
	"2": [14, 17, 1, 6, 8, 16, 31],
	"3": [30, 1, 1, 14, 1, 1, 30],
	"4": [2, 6, 10, 18, 31, 2, 2],
	"5": [31, 16, 30, 1, 1, 17, 14],
	"6": [6, 8, 16, 30, 17, 17, 14],
	"7": [31, 1, 2, 4, 8, 8, 8],
	"8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 2, 12],
	"A": [14, 17, 17, 31, 17, 17, 17],
	"B": [30, 17, 17, 30, 17, 17, 30],
	"C": [14, 17, 16, 16, 16, 17, 14],
	"D": [28, 18, 17, 17, 17, 18, 28],
	"E": [31, 16, 16, 30, 16, 16, 31],
	"F": [31, 16, 16, 30, 16, 16, 16],
	"G": [14, 17, 16, 23, 17, 17, 15],
	"H": [17, 17, 17, 31, 17, 17, 17],
	"I": [14, 4, 4, 4, 4, 4, 14],
	"J": [7, 2, 2, 2, 2, 18, 12],
	"K": [17, 18, 20, 24, 20, 18, 17],
	"L": [16, 16, 16, 16, 16, 16, 31],
	"M": [17, 27, 21, 21, 17, 17, 17],
	"N": [17, 17, 25, 21, 19, 17, 17],
	"O": [14, 17, 17, 17, 17, 17, 14],
	"P": [30, 17, 17, 30, 16, 16, 16],
	"Q": [14, 17, 17, 17, 21, 18, 13],
	"R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30],
	"T": [31, 4, 4, 4, 4, 4, 4],
	"U": [17, 17, 17, 17, 17, 17, 14],
	"V": [17, 17, 17, 17, 17, 10, 4],
	"W": [17, 17, 17, 21, 21, 21, 10],
	"X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4],
	"Z": [31, 1, 2, 4, 8, 16, 31],
	"!": [4, 4, 4, 4, 4, 0, 4],
	".": [0, 0, 0, 0, 0, 12, 12],
	"(": [2, 4, 8, 8, 8, 4, 2],
	")": [8, 4, 2, 2, 2, 4, 8],
	":": [0, 12, 12, 0, 12, 12, 0],
	"+": [0, 4, 4, 31, 4, 4, 0],
	"-": [0, 0, 0, 31, 0, 0, 0],
	"/": [1, 2, 2, 4, 8, 8, 16],
	"?": [14, 17, 1, 2, 4, 0, 4],
	"'": [4, 4, 8, 0, 0, 0, 0],
}


## Width in px of [param text] at [param scale].
static func measure(text: String, scale: int = 1) -> int:
	if text.is_empty():
		return 0
	return (text.length() * (GLYPH_W + SPACING) - SPACING) * scale


## Draws [param text] on [param canvas] with its top-left at [param pos]
## (snapped to whole pixels), in [param colour] with a 1 px (x scale) outline.
static func draw(canvas: CanvasItem, pos: Vector2, text: String, colour: Color, scale: int = 1, outline: Color = Color("#0E0A12")) -> void:
	var origin := Vector2(roundf(pos.x), roundf(pos.y))
	var up: String = text.to_upper()
	if outline.a > 0.0:
		for oy: int in [-1, 0, 1]:
			for ox: int in [-1, 0, 1]:
				if ox == 0 and oy == 0:
					continue
				_draw_run(canvas, origin + Vector2(ox, oy) * scale, up, outline, scale)
	_draw_run(canvas, origin, up, colour, scale)


## Draws [param text] centred horizontally on [param centre_x].
static func draw_centred(canvas: CanvasItem, centre_x: float, top: float, text: String, colour: Color, scale: int = 1, outline: Color = Color("#0E0A12")) -> void:
	draw(canvas, Vector2(centre_x - measure(text, scale) / 2.0, top), text, colour, scale, outline)


static func _draw_run(canvas: CanvasItem, origin: Vector2, text: String, colour: Color, scale: int) -> void:
	var x: float = origin.x
	for i: int in text.length():
		var ch: String = text[i]
		if GLYPHS.has(ch):
			var rows: Array = GLYPHS[ch]
			for r: int in GLYPH_H:
				var bits: int = int(rows[r])
				for c: int in GLYPH_W:
					if bits & (1 << (GLYPH_W - 1 - c)):
						canvas.draw_rect(Rect2(x + c * scale, origin.y + r * scale, scale, scale), colour)
		x += (GLYPH_W + SPACING) * scale
