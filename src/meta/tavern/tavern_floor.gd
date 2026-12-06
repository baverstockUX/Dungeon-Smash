class_name TavernFloor
extends Node2D
## The tavern floorboards drawn from the tavern tileset
## (res://assets/art/tiles/tavern/tiles.png: row 0 floorboard tops, row 1
## under-floor fills, row 2 bench planks, tankard, candle, stool, cask; rows 4
## to 9 the 47-tile blob terrain set; rows 10 to 13 eight 32 x 32 props).
## The floor is one solid strip from the walking line to the bottom of the
## screen with the room's walls at both ends, so with a [BlobTerrain] every
## cell takes the tile of its neighbour mask (lit tops along the line, fills
## below); without one, row 0 tops and row 1 fills as before. Props stand on
## the line: the 16 px row 2 cells in [member decor] and the 32 x 32 props in
## [member props].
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
## The tavern blob terrain table, or null (old rows 0 and 1).
var blob: BlobTerrain = null
## World y of the walking line: the top of the floorboard row.
var floor_y: float = 304.0
## Width of the room to cover, in pixels.
var width: float = 1280.0
## Props standing on the walking line: [{"x": float, "cell": int (row 2 column)}].
var decor: Array[Dictionary] = []
## Larger props: [{"x": float (centre), "rect": Rect2i (atlas pixels),
## "lift": float (pixels above the line its feet stand on, default 0)}].
var props: Array[Dictionary] = []


## Atlas column for the tile at grid column [param x] in row [param row]
## (a stable hash so neighbours rarely repeat).
static func variant(x: int, row: int) -> int:
	var h: int = (x * 73856093) ^ (row * 19349663)
	return absi(h) % COLS


## Atlas cell for floor column [param x], [param depth] rows below the
## walking line (0 is the row of tops). The strip is solid for every depth of
## 0 or more and the walls beyond both ends count as solid, so the line is
## open above only and everything under it is enclosed.
static func floor_coords(x: int, depth: int, terrain: BlobTerrain) -> Vector2i:
	var v: int = variant(x, ROW_TOP) if depth == 0 else variant(x, ROW_FILL + depth * 7)
	if terrain == null:
		return Vector2i(v, ROW_TOP if depth == 0 else ROW_FILL)
	var solid := func(c: Vector2i) -> bool: return c.y >= 0
	return terrain.lookup(BlobTerrain.mask_at(Vector2i(x, depth), solid), v)


## Top-left corner of a 32 px prop drawn with its feet on the line.
static func prop_origin(centre_x: float, rect_size: Vector2, line_y: float, lift: float = 0.0) -> Vector2:
	return Vector2(roundf(centre_x - rect_size.x * 0.5), line_y - lift - rect_size.y)


func _draw() -> void:
	if atlas == null:
		return
	var cols: int = ceili(width / CELL)
	for x: int in cols:
		var y: float = floor_y
		var depth: int = 0
		while y < SCREEN_BOTTOM:
			_cell(Vector2(float(x) * CELL, y), floor_coords(x, depth, blob))
			y += CELL
			depth += 1
	for d: Dictionary in decor:
		var cx: int = clampi(int(d.get("cell", 7)), 0, COLS - 1)
		_cell(Vector2(roundf(float(d.get("x", 0.0)) - CELL * 0.5), floor_y - CELL), Vector2i(cx, ROW_PROPS))
	for p: Dictionary in props:
		var r := Rect2(p.get("rect", Rect2i()) as Rect2i)
		if r.size == Vector2.ZERO:
			continue
		var at: Vector2 = prop_origin(float(p.get("x", 0.0)), r.size, floor_y, float(p.get("lift", 0.0)))
		draw_texture_rect_region(atlas, Rect2(at, r.size), r)


func _cell(at: Vector2, coords: Vector2i) -> void:
	draw_texture_rect_region(atlas, Rect2(at, Vector2(CELL, CELL)), Rect2(Vector2(coords) * CELL, Vector2(CELL, CELL)))
