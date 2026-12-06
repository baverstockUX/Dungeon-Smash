class_name RoomTileset
extends RefCounted
## Builds the biome [TileSet] used by every room layer (ADR-0007, architecture
## section 7 stage 3). The atlas is res://assets/art/tiles/<biome>/tiles.png
## when it exists, otherwise a procedural atlas painted here from the act's
## palette ramp, with the same 16 x 16 layout so the builder never changes:
## [codeblock]
## row 0: 8 top-surface variants      row 1: 8 interior fill variants
## row 2: one-way left, middle, right, spikes, bottles, candle, cobweb, cask
## row 3 (optional, art atlases 128 x 64 only): top-left cap, top-right cap,
##        single-width top, left face, right face, ceiling underside,
##        ceiling left, ceiling right
## [/codeblock]
## Row 3 is the art manifest's extra edge row (manifest-environments.md, note
## 4): "left" means the side open to the air is the left one. When the atlas
## has it, [member has_edges] is true and [RoomBuilder] dresses exposed edges.
## Rows 4 to 9 (art atlases with a blob47.json beside them) are the 47-tile
## blob terrain set: [member blob] is then set and [RoomBuilder] picks every
## solid tile by its neighbour mask instead (see [BlobTerrain]).
## Physics layer 0 is world_solid, physics layer 1 is world_oneway (one-way
## collision on the plank tiles), set from [PhysicsLayers].

const CELL: int = 16
const COLS: int = 8
const ROWS: int = 3
const SOURCE_ID: int = 0
const ROW_TOP: int = 0
const ROW_FILL: int = 1
const ROW_PROPS: int = 2
const ROW_EDGE: int = 3
## Edge pieces in row 3 (only when [member has_edges]).
const EDGE_TOP_LEFT := Vector2i(0, 3)
const EDGE_TOP_RIGHT := Vector2i(1, 3)
const EDGE_TOP_SINGLE := Vector2i(2, 3)
const EDGE_FACE_LEFT := Vector2i(3, 3)
const EDGE_FACE_RIGHT := Vector2i(4, 3)
const EDGE_CEILING := Vector2i(5, 3)
const EDGE_CEILING_LEFT := Vector2i(6, 3)
const EDGE_CEILING_RIGHT := Vector2i(7, 3)
const ONEWAY_LEFT := Vector2i(0, 2)
const ONEWAY_MID := Vector2i(1, 2)
const ONEWAY_RIGHT := Vector2i(2, 2)
const SPIKES := Vector2i(3, 2)
const DECOR: Dictionary = {"bottles": Vector2i(4, 2), "candle": Vector2i(5, 2), "cobweb": Vector2i(6, 2), "cask": Vector2i(7, 2)}
## Plank thickness in pixels (art bible 6: one-way platforms are 6 px planks).
const PLANK_PX: int = 6
const PHYSICS_SOLID: int = 0
const PHYSICS_ONEWAY: int = 1

## Procedural atlases per ramp, painted once per session (art cache only).
static var _painted: Dictionary = {}

## The atlas texture (art or procedural).
var texture: Texture2D
## The built TileSet.
var tileset: TileSet
## True when the atlas came from an art file.
var from_art: bool = false
## True when the atlas carries the optional row 3 of edge pieces.
var has_edges: bool = false
## The blob terrain table, or null when the biome has no blob47.json (or the
## atlas is too short for it); solid tiles then use rows 0 to 3.
var blob: BlobTerrain = null


## Builds the tileset for [param biome] ("act1"...), falling back to a
## procedural atlas tinted with accent ramp [param ramp_id].
func _init(biome: String, ramp_id: String) -> void:
	var path: String = "res://assets/art/tiles/%s/tiles.png" % biome
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D
		from_art = texture != null and texture.get_width() >= CELL * COLS and texture.get_height() >= CELL * ROWS
	if not from_art:
		if not _painted.has(ramp_id):
			_painted[ramp_id] = ImageTexture.create_from_image(paint_atlas(ramp_id))
		texture = _painted[ramp_id]
	has_edges = from_art and texture.get_height() >= CELL * (ROW_EDGE + 1)
	var rows: int = ROW_EDGE + 1 if has_edges else ROWS
	if has_edges:
		blob = BlobTerrain.load_biome(biome)
		if blob != null and texture.get_height() < CELL * (blob.last_row + 1):
			push_warning("RoomTileset: %s atlas is shorter than its blob47.json; using rows 0 to 3" % biome)
			blob = null
		if blob != null:
			rows = blob.last_row + 1
	tileset = _build_tileset(texture, rows)


## A region of the atlas as its own texture (hazard and prop sprites).
func region(coords: Vector2i) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = texture
	t.region = Rect2(coords * CELL, Vector2(CELL, CELL))
	return t


static func _build_tileset(tex: Texture2D, rows: int) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(CELL, CELL)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(PHYSICS_SOLID, PhysicsLayers.WORLD_SOLID)
	ts.set_physics_layer_collision_mask(PHYSICS_SOLID, 0)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(PHYSICS_ONEWAY, PhysicsLayers.WORLD_ONEWAY)
	ts.set_physics_layer_collision_mask(PHYSICS_ONEWAY, 0)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(CELL, CELL)
	ts.add_source(src, SOURCE_ID)
	var h: float = CELL * 0.5
	var full := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	var plank := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, -h + PLANK_PX), Vector2(-h, -h + PLANK_PX)])
	for y: int in rows:
		for x: int in COLS:
			var c := Vector2i(x, y)
			src.create_tile(c)
			var td: TileData = src.get_tile_data(c, 0)
			if y == ROW_TOP or y == ROW_FILL or y >= ROW_EDGE:
				td.add_collision_polygon(PHYSICS_SOLID)
				td.set_collision_polygon_points(PHYSICS_SOLID, 0, full)
			elif c == ONEWAY_LEFT or c == ONEWAY_MID or c == ONEWAY_RIGHT:
				td.add_collision_polygon(PHYSICS_ONEWAY)
				td.set_collision_polygon_points(PHYSICS_ONEWAY, 0, plank)
				td.set_collision_polygon_one_way(PHYSICS_ONEWAY, 0, true)
	return ts


## Paints the 128 x 48 fallback atlas from the stone body and accent ramp
## [param ramp_id]: bricks with a lit lip, planks, spikes and four props.
static func paint_atlas(ramp_id: String) -> Image:
	var img := Image.create_empty(CELL * COLS, CELL * ROWS, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for v: int in COLS:
		_paint_bricks(img, Vector2i(v * CELL, ROW_FILL * CELL), ramp_id, v + COLS)
		_paint_bricks(img, Vector2i(v * CELL, ROW_TOP * CELL), ramp_id, v)
		_paint_lip(img, Vector2i(v * CELL, ROW_TOP * CELL), ramp_id, v)
	for i: int in 3:
		_paint_plank(img, Vector2i(i * CELL, ROW_PROPS * CELL), i, ramp_id)
	_paint_spikes(img, SPIKES * CELL)
	_paint_bottles(img, DECOR["bottles"] * CELL, ramp_id)
	_paint_candle(img, DECOR["candle"] * CELL)
	_paint_cobweb(img, DECOR["cobweb"] * CELL)
	_paint_cask(img, DECOR["cask"] * CELL)
	return img


static func _rect(img: Image, o: Vector2i, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(o.x + x, o.y + y, w, h), c)


static func _px(img: Image, o: Vector2i, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < CELL and y < CELL:
		img.set_pixel(o.x + x, o.y + y, c)


## Two courses of 8 px bricks, the second offset by half a brick; each brick
## gets a light top edge, a shadow bottom edge and a few stable speckles.
static func _paint_bricks(img: Image, o: Vector2i, ramp_id: String, variant: int) -> void:
	_rect(img, o, 0, 0, CELL, CELL, RoomPalette.stone(ramp_id, 1))
	for course: int in 2:
		var y0: int = course * 8
		var shift: int = (4 + variant % 3 * 2) if course == 1 else (variant % 2) * 2
		for b: int in range(-1, 2):
			var x0: int = b * 8 + shift
			var x1: int = x0 + 7
			var face: Color = RoomPalette.stone(ramp_id, 3 if RoomPalette.hash3(variant, course, b) % 4 else 2)
			for x: int in range(maxi(x0, 0), mini(x1, CELL)):
				for y: int in range(y0, y0 + 7):
					var c: Color = face
					if y == y0:
						c = RoomPalette.stone(ramp_id, 4)
					elif y == y0 + 6 or x == x1 - 1:
						c = RoomPalette.stone(ramp_id, 2)
					_px(img, o, x, y, c)
	for i: int in 3:
		var hx: int = RoomPalette.hash3(variant, i, 7) % CELL
		var hy: int = RoomPalette.hash3(variant, i, 11) % CELL
		_px(img, o, hx, hy, RoomPalette.stone(ramp_id, 2))
	if variant % 5 == 3:
		for k: int in 4:
			_px(img, o, 5 + k, 3 + k % 2 + k, RoomPalette.stone(ramp_id, 1))
	if variant % 4 == 1:
		_px(img, o, 10, 11, RoomPalette.ramp(ramp_id, 3))
		_px(img, o, 11, 11, RoomPalette.ramp(ramp_id, 4))


## The 2 px lit lip of a walkable surface plus a few hanging drips.
static func _paint_lip(img: Image, o: Vector2i, ramp_id: String, variant: int) -> void:
	_rect(img, o, 0, 0, CELL, 1, RoomPalette.ramp(ramp_id, 6))
	_rect(img, o, 0, 1, CELL, 2, RoomPalette.ramp(ramp_id, 5))
	_rect(img, o, 0, 3, CELL, 1, RoomPalette.ramp(ramp_id, 3))
	for i: int in 3:
		var x: int = RoomPalette.hash3(variant, i, 3) % CELL
		var drip: int = 1 + RoomPalette.hash3(variant, i, 5) % 3
		for y: int in drip:
			_px(img, o, x, 4 + y, RoomPalette.ramp(ramp_id, 4 if y == 0 else 3))


## A 6 px oak plank with a lit lip, bolts, and iron brackets on the end tiles.
static func _paint_plank(img: Image, o: Vector2i, part: int, ramp_id: String) -> void:
	_rect(img, o, 0, 0, CELL, 1, RoomPalette.ramp(ramp_id, 5))
	_rect(img, o, 0, 1, CELL, 4, RoomPalette.OAK)
	_rect(img, o, 0, 2, CELL, 1, RoomPalette.TAN)
	_rect(img, o, 0, 5, CELL, 1, RoomPalette.CHAR)
	_px(img, o, 2, 3, RoomPalette.PEWTER)
	_px(img, o, 13, 3, RoomPalette.PEWTER)
	_rect(img, o, 15 if part != 2 else 14, 1, 1, 4, RoomPalette.DARK_OAK)
	if part == 0 or part == 2:
		var x: int = 3 if part == 0 else 12
		var dir: int = 1 if part == 0 else -1
		for k: int in 7:
			_px(img, o, x - dir * (k >> 1), 6 + k, RoomPalette.DUSK)
			_px(img, o, x + dir - dir * (k >> 1), 6 + k, RoomPalette.UMBRA)


## Iron stakes with Ember red tips (art bible 4.3: hazards carry an F3 rim).
static func _paint_spikes(img: Image, o: Vector2i) -> void:
	_rect(img, o, 0, 13, CELL, 3, RoomPalette.UMBRA)
	_rect(img, o, 0, 13, CELL, 1, RoomPalette.ASH)
	for s: int in 4:
		var cx: int = 2 + s * 4
		for y: int in range(3, 13):
			var half: int = (y - 3) >> 2
			for x: int in range(cx - half, cx + half + 1):
				_px(img, o, x, y, RoomPalette.PEWTER if x <= cx else RoomPalette.ASH)
		_px(img, o, cx, 3, RoomPalette.EMBER_RED)
		_px(img, o, cx, 4, RoomPalette.EMBER_RED)


static func _paint_bottles(img: Image, o: Vector2i, ramp_id: String) -> void:
	for b: int in 2:
		var x: int = 3 + b * 6
		var glass: Color = RoomPalette.MOSS_DARK if b == 0 else RoomPalette.ramp(ramp_id, 2)
		_rect(img, o, x, 7, 4, 9, glass)
		_rect(img, o, x + 1, 3, 2, 4, glass)
		_rect(img, o, x + 1, 2, 2, 1, RoomPalette.DARK_OAK)
		_rect(img, o, x, 7, 1, 8, RoomPalette.MOSS if b == 0 else RoomPalette.ramp(ramp_id, 4))
		_rect(img, o, x, 10, 4, 3, RoomPalette.BONE)


static func _paint_candle(img: Image, o: Vector2i) -> void:
	_rect(img, o, 5, 14, 6, 2, RoomPalette.DUSK)
	_rect(img, o, 6, 8, 4, 6, RoomPalette.BONE)
	_rect(img, o, 6, 8, 1, 6, RoomPalette.CANDLE)
	_rect(img, o, 7, 7, 1, 1, RoomPalette.SOOT)
	_rect(img, o, 7, 4, 2, 3, RoomPalette.FLAME)
	_rect(img, o, 7, 5, 1, 2, RoomPalette.SPARK)


static func _paint_cobweb(img: Image, o: Vector2i) -> void:
	for k: int in CELL:
		_px(img, o, k, 0, RoomPalette.PEWTER)
		_px(img, o, 0, k, RoomPalette.PEWTER)
		_px(img, o, k, k, RoomPalette.ASH)
	for r: int in [5, 10]:
		for k: int in r + 1:
			_px(img, o, k, r - k, RoomPalette.PEWTER)


static func _paint_cask(img: Image, o: Vector2i) -> void:
	_rect(img, o, 2, 3, 12, 13, RoomPalette.DARK_OAK)
	_rect(img, o, 3, 3, 10, 13, RoomPalette.OAK)
	_rect(img, o, 5, 3, 2, 13, RoomPalette.TAN)
	for y: int in [5, 12]:
		_rect(img, o, 2, y, 12, 1, RoomPalette.DUSK)
	_rect(img, o, 2, 15, 12, 1, RoomPalette.CHAR)
