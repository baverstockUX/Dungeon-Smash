class_name TavernFloor
extends Node2D
## The tavern floorboards drawn from the tavern tileset
## (res://assets/art/tiles/tavern/tiles.png, the dungeon 8 x 3 layout:
## row 0 floorboard tops, row 1 under-floor fills, row 2 bench planks,
## tankard, candle, stool, cask). A row of tops sits on the walking line and
## fills run down to the bottom of the screen; a few props stand on the line.
##
## Purely visual: variants come from a fixed hash, never a random generator,
## so the floor is the same on every visit.

const CELL: float = 16.0
const COLS: int = 8
const ROW_TOP: int = 0
const ROW_FILL: int = 1
const ROW_PROPS: int = 2
const SCREEN_BOTTOM: float = 360.0

## The tileset atlas (at least 128 x 48).
var atlas: Texture2D
## World y of the walking line: the top of the floorboard row.
var floor_y: float = 304.0
## Width of the room to cover, in pixels.
var width: float = 1280.0
## Props standing on the walking line: [{"x": float, "cell": int (row 2 column)}].
var decor: Array[Dictionary] = []


## Atlas column for the tile at grid column [param x] in row [param row]
## (a stable hash so neighbours rarely repeat).
static func variant(x: int, row: int) -> int:
	var h: int = (x * 73856093) ^ (row * 19349663)
	return absi(h) % COLS


func _draw() -> void:
	if atlas == null:
		return
	var cols: int = ceili(width / CELL)
	for x: int in cols:
		_cell(Vector2(float(x) * CELL, floor_y), Vector2i(variant(x, ROW_TOP), ROW_TOP))
		var y: float = floor_y + CELL
		var row: int = 1
		while y < SCREEN_BOTTOM:
			_cell(Vector2(float(x) * CELL, y), Vector2i(variant(x, ROW_FILL + row * 7), ROW_FILL))
			y += CELL
			row += 1
	for d: Dictionary in decor:
		var cx: int = clampi(int(d.get("cell", 7)), 0, COLS - 1)
		_cell(Vector2(roundf(float(d.get("x", 0.0)) - CELL * 0.5), floor_y - CELL), Vector2i(cx, ROW_PROPS))


func _cell(at: Vector2, coords: Vector2i) -> void:
	draw_texture_rect_region(atlas, Rect2(at, Vector2(CELL, CELL)), Rect2(Vector2(coords) * CELL, Vector2(CELL, CELL)))
