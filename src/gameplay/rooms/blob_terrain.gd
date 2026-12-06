class_name BlobTerrain
extends RefCounted
## The 47-tile blob terrain set of a biome atlas (art manifest
## manifest-environments.md, "Tileset layout"): rows 4 to 9 of
## res://assets/art/tiles/<biome>/tiles.png, mapped by
## res://assets/art/tiles/<biome>/blob47.json.
##
## A solid cell's tile comes from its 8-neighbour mask. A diagonal bit counts
## only when both orthogonal neighbours beside it are solid (the standard 47
## reduction). Two masks use the contract rows instead of their blob cell, for
## variety: all solid (255) takes one of the 8 fills of row 1, and open above
## only (124) takes one of the 8 lit tops of row 0.
## [codeblock]
## var blob := BlobTerrain.load_biome("act1")   # null when the biome has none
## var mask: int = BlobTerrain.mask_at(cell, layout.is_solid)
## var coords: Vector2i = blob.lookup(mask, variant)
## [/codeblock]

const N: int = 1
const NE: int = 2
const E: int = 4
const SE: int = 8
const S: int = 16
const SW: int = 32
const W: int = 64
const NW: int = 128
## Every neighbour solid.
const MASK_FULL: int = 255
## Every neighbour solid except the three above (a walkable top).
const MASK_OPEN_ABOVE: int = E | SE | S | SW | W
## Contract rows used for the two variety masks.
const ROW_TOP: int = 0
const ROW_FILL: int = 1
const VARIANTS: int = 8
const PATH: String = "res://assets/art/tiles/%s/blob47.json"

## Reduced mask -> atlas cell.
var cells: Dictionary = {}
## Highest atlas row the table uses (sizes the TileSet).
var last_row: int = 0
## Optional larger props on the same atlas (the tavern's "props_32"):
## id -> pixel [Rect2i].
var props: Dictionary = {}


## Builds the table from the parsed blob47.json [param data]
## ({"mask_to_cell": {"<mask>": [col, row]}, optional "props_32": {"<id>":
## [x, y, w, h]}}). Malformed entries are skipped.
func _init(data: Dictionary = {}) -> void:
	var table: Variant = data.get("mask_to_cell", {})
	if not table is Dictionary:
		return
	for key: Variant in (table as Dictionary).keys():
		var v: Variant = (table as Dictionary)[key]
		if not (v is Array and (v as Array).size() == 2):
			continue
		var c := Vector2i(int((v as Array)[0]), int((v as Array)[1]))
		cells[int(str(key))] = c
		last_row = maxi(last_row, c.y)
	var extra: Variant = data.get("props_32", {})
	if extra is Dictionary:
		for id: Variant in (extra as Dictionary).keys():
			var r: Variant = (extra as Dictionary)[id]
			if r is Array and (r as Array).size() == 4:
				var a: Array = r
				props[str(id)] = Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))


## The blob table for [param biome], or null when the biome ships none (the
## caller then falls back to rows 0 to 3).
static func load_biome(biome: String) -> BlobTerrain:
	var path: String = PATH % biome
	if not FileAccess.file_exists(path):
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_warning("BlobTerrain: %s is not a JSON object" % path)
		return null
	var blob := BlobTerrain.new(parsed as Dictionary)
	return blob if not blob.cells.is_empty() else null


## The reduced 8-neighbour mask of [param cell]; [param is_solid] is a
## [code]func(cell: Vector2i) -> bool[/code].
static func mask_at(cell: Vector2i, is_solid: Callable) -> int:
	var m: int = 0
	if is_solid.call(cell + Vector2i.UP):
		m |= N
	if is_solid.call(cell + Vector2i.RIGHT):
		m |= E
	if is_solid.call(cell + Vector2i.DOWN):
		m |= S
	if is_solid.call(cell + Vector2i.LEFT):
		m |= W
	if m & N and m & E and is_solid.call(cell + Vector2i(1, -1)):
		m |= NE
	if m & S and m & E and is_solid.call(cell + Vector2i(1, 1)):
		m |= SE
	if m & S and m & W and is_solid.call(cell + Vector2i(-1, 1)):
		m |= SW
	if m & N and m & W and is_solid.call(cell + Vector2i(-1, -1)):
		m |= NW
	return m


## Drops the diagonal bits of a raw 8-bit mask whose orthogonal neighbours
## are not both solid (the same reduction as [method mask_at]).
static func reduce(raw: int) -> int:
	var m: int = raw & (N | E | S | W)
	for pair: Array in [[NE, N, E], [SE, S, E], [SW, S, W], [NW, N, W]]:
		if raw & int(pair[0]) and m & int(pair[1]) and m & int(pair[2]):
			m |= int(pair[0])
	return m


## True when the table has a cell for every one of the 47 reduced masks.
func is_complete() -> bool:
	for raw: int in 256:
		if not cells.has(reduce(raw)):
			return false
	return true


## Atlas cell for a solid tile with reduced [param mask]. [param variant]
## (any int, wrapped to 0 to 7) picks the fill or top variant for the two
## variety masks. A mask missing from the table falls back to a fill, or a
## lit top when the cell is open above.
func lookup(mask: int, variant: int) -> Vector2i:
	var v: int = posmod(variant, VARIANTS)
	if mask == MASK_FULL:
		return Vector2i(v, ROW_FILL)
	if mask == MASK_OPEN_ABOVE:
		return Vector2i(v, ROW_TOP)
	if cells.has(mask):
		return cells[mask]
	return Vector2i(v, ROW_FILL if mask & N else ROW_TOP)
