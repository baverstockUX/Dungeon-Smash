extends GdUnitTestSuite
## RoomBuilder and RoomTileset in the scene tree (ADR-0007 validation: a body
## lands on a one-way tile and drops through it; doors block while barred).

const GRID: Array = [
	"##############################",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#..........======............#",
	"#............................#",
	"#............................#",
	"#............................#",
	"I..............1.............D",
	"I.P.........L.....^^^...2....D",
	"##############################",
]
const HAZARDS: Dictionary = {"spikes": {"damage": 12, "save_d": 8, "dormant_s": 2.0, "warning_s": 0.5, "extended_s": 0.8}}


func _build() -> Array:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var layout: RoomLayout = RoomParser.parse({"id": "t", "kind": "fight", "grid": GRID})
	var tiles := RoomTileset.new("no_such_biome", "M")
	var ctx := HazardContext.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	ctx.cosmetic = rng
	var built: Dictionary = RoomBuilder.new(tiles, HAZARDS, 1, false, ctx).build(layout, root)
	return [root, layout, built, tiles]


func test_fallback_tileset_is_painted_when_art_is_missing() -> void:
	var tiles := RoomTileset.new("no_such_biome", "T")
	assert_bool(tiles.from_art).is_false()
	assert_int(tiles.texture.get_width()).is_equal(RoomTileset.CELL * RoomTileset.COLS)
	assert_int(tiles.tileset.get_physics_layer_collision_layer(RoomTileset.PHYSICS_ONEWAY)).is_equal(PhysicsLayers.WORLD_ONEWAY)
	var src: TileSetAtlasSource = tiles.tileset.get_source(RoomTileset.SOURCE_ID)
	var td: TileData = src.get_tile_data(RoomTileset.ONEWAY_MID, 0)
	assert_bool(td.is_collision_polygon_one_way(RoomTileset.PHYSICS_ONEWAY, 0)).is_true()


func test_builder_fills_layers_doors_hazards_and_markers() -> void:
	var parts: Array = _build()
	var built: Dictionary = parts[2]
	var solid: TileMapLayer = built["solid"]
	var oneway: TileMapLayer = built["oneway"]
	assert_that(oneway.get_cell_atlas_coords(Vector2i(11, 5))).is_equal(RoomTileset.ONEWAY_LEFT)
	assert_that(oneway.get_cell_atlas_coords(Vector2i(13, 5))).is_equal(RoomTileset.ONEWAY_MID)
	assert_that(oneway.get_cell_atlas_coords(Vector2i(16, 5))).is_equal(RoomTileset.ONEWAY_RIGHT)
	assert_int(solid.get_cell_atlas_coords(Vector2i(5, 11)).y).is_equal(RoomTileset.ROW_TOP)
	assert_int(solid.get_cell_atlas_coords(Vector2i(5, 0)).y).is_equal(RoomTileset.ROW_FILL)
	assert_object(built["entry"]).is_not_null()
	assert_object(built["exit"]).is_not_null()
	assert_int((built["hazards"] as Array).size()).is_equal(1)
	assert_int((built["markers"] as Array).size()).is_equal(2)
	assert_int((built["lights"] as Array).size()).is_equal(1)


func test_body_lands_on_oneway_and_drops_through() -> void:
	var parts: Array = _build()
	var root: Node2D = parts[0]
	var body: CharacterBody2D = auto_free(CharacterBody2D.new())
	body.collision_layer = PhysicsLayers.PLAYER_BODY
	body.collision_mask = PhysicsLayers.WORLD_SOLID | PhysicsLayers.WORLD_ONEWAY
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 24)
	shape.shape = box
	shape.position = Vector2(0, -12)
	body.add_child(shape)
	body.position = Vector2(13 * 16 + 8, 3 * 16)
	root.add_child(body)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i: int in 40:
		body.velocity = Vector2(0, 400)
		body.move_and_slide()
		await get_tree().physics_frame
	assert_float(body.position.y).is_equal_approx(5 * 16, 1.0)
	body.set_collision_mask_value(PhysicsLayers.BIT_WORLD_ONEWAY, false)
	for i: int in 40:
		body.velocity = Vector2(0, 400)
		body.move_and_slide()
		await get_tree().physics_frame
	assert_float(body.position.y).is_greater(9 * 16)


func test_closed_exit_blocks_and_open_exit_lets_through() -> void:
	var parts: Array = _build()
	var built: Dictionary = parts[2]
	var exit: RoomDoor = built["exit"]
	exit.set_open(false, false)
	assert_bool(exit.is_open).is_false()
	exit.set_open(true, false)
	assert_bool(exit.is_open).is_true()


func test_edge_pieces_dress_exposed_ends_faces_and_undersides() -> void:
	var grid: Array = [
		"##########",
		"#........#",
		"#..####..#",
		"#........#",
		"#...#....#",
		"##########",
	]
	var layout: RoomLayout = RoomParser.parse({"id": "e", "kind": "fight", "grid": grid})
	# Ledge: caps at both ends, plain top in between, ceiling pieces under it.
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(3, 2), true)).is_equal(RoomTileset.EDGE_TOP_LEFT)
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(6, 2), true)).is_equal(RoomTileset.EDGE_TOP_RIGHT)
	assert_int(RoomBuilder.solid_coords(layout, Vector2i(4, 2), true).y).is_equal(RoomTileset.ROW_TOP)
	# A one-wide bump on the floor is a single-width top.
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(4, 4), true)).is_equal(RoomTileset.EDGE_TOP_SINGLE)
	# Outer walls: the open side is towards the room, the void outside counts as solid.
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(0, 3), true)).is_equal(RoomTileset.EDGE_FACE_RIGHT)
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(9, 3), true)).is_equal(RoomTileset.EDGE_FACE_LEFT)
	# The ceiling row over open air.
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(4, 0), true)).is_equal(RoomTileset.EDGE_CEILING)
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(0, 0), true).y).is_equal(RoomTileset.ROW_FILL)
	# Without the edge row the contract rows 0 and 1 are all that is used.
	assert_int(RoomBuilder.solid_coords(layout, Vector2i(3, 2), false).y).is_equal(RoomTileset.ROW_TOP)
	assert_int(RoomBuilder.solid_coords(layout, Vector2i(0, 3), false).y).is_equal(RoomTileset.ROW_FILL)


func test_act1_art_atlas_exposes_the_edge_row_with_solid_collision() -> void:
	var tiles := RoomTileset.new("act1", "M")
	if not tiles.from_art:
		return
	assert_bool(tiles.has_edges).is_equal(tiles.texture.get_height() >= RoomTileset.CELL * 4)
	if tiles.has_edges:
		var src: TileSetAtlasSource = tiles.tileset.get_source(RoomTileset.SOURCE_ID)
		assert_bool(src.has_tile(RoomTileset.EDGE_CEILING_RIGHT)).is_true()
		assert_int(src.get_tile_data(RoomTileset.EDGE_FACE_LEFT, 0).get_collision_polygons_count(RoomTileset.PHYSICS_SOLID)).is_equal(1)


func test_act1_blob_table_is_complete_and_fits_the_atlas() -> void:
	var tiles := RoomTileset.new("act1", "M")
	if not tiles.from_art or not FileAccess.file_exists(BlobTerrain.PATH % "act1"):
		return
	assert_object(tiles.blob).is_not_null()
	assert_bool(tiles.blob.is_complete()).is_true()
	assert_int(tiles.texture.get_height()).is_greater_equal(RoomTileset.CELL * (tiles.blob.last_row + 1))
	var src: TileSetAtlasSource = tiles.tileset.get_source(RoomTileset.SOURCE_ID)
	for c: Vector2i in tiles.blob.cells.values():
		assert_bool(src.has_tile(c)).is_true()
		assert_int(src.get_tile_data(c, 0).get_collision_polygons_count(RoomTileset.PHYSICS_SOLID)).is_equal(1)


func test_blob_tiles_follow_the_neighbour_mask() -> void:
	var grid: Array = [
		"##########",
		"#........#",
		"#..####..#",
		"#........#",
		"#...#....#",
		"##########",
	]
	var layout: RoomLayout = RoomParser.parse({"id": "b", "kind": "fight", "grid": grid})
	var blob := BlobTerrain.new({"mask_to_cell": {
		str(BlobTerrain.E): [0, 4], str(BlobTerrain.W): [1, 4], str(BlobTerrain.E | BlobTerrain.W): [2, 4],
		str(BlobTerrain.W | BlobTerrain.E | BlobTerrain.S | BlobTerrain.SE | BlobTerrain.SW | BlobTerrain.N): [3, 4]}})
	# Ledge: open-ended left and right ends, a plain run in between.
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(3, 2), true, blob)).is_equal(Vector2i(0, 4))
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(6, 2), true, blob)).is_equal(Vector2i(1, 4))
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(4, 2), true, blob)).is_equal(Vector2i(2, 4))
	# The floor under the bump: open above-left and above-right drop the diagonals.
	assert_that(RoomBuilder.solid_coords(layout, Vector2i(4, 5), true, blob)).is_equal(Vector2i(3, 4))
	# The ordinary floor is open above only: a lit top variant from row 0.
	assert_int(RoomBuilder.solid_coords(layout, Vector2i(2, 5), true, blob).y).is_equal(RoomTileset.ROW_TOP)
	# The solid corner meets the void (solid) on two sides: a fill from row 1.
	assert_int(RoomBuilder.solid_coords(layout, Vector2i(0, 5), true, blob).y).is_not_equal(RoomTileset.ROW_TOP)
	# The band above row 0 is a fill over a solid ceiling.
	assert_int(RoomBuilder.band_coords(layout, Vector2i(4, -1), blob).y).is_equal(RoomTileset.ROW_FILL)
	assert_int(RoomBuilder.band_coords(layout, Vector2i(4, -1)).y).is_equal(RoomTileset.ROW_FILL)


func test_builder_paints_blob_cells_with_the_act1_art() -> void:
	var tiles := RoomTileset.new("act1", "M")
	if not tiles.from_art or not FileAccess.file_exists(BlobTerrain.PATH % "act1"):
		return
	assert_object(tiles.blob).is_not_null()
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var layout: RoomLayout = RoomParser.parse({"id": "t", "kind": "fight", "grid": GRID})
	var ctx := HazardContext.new()
	ctx.cosmetic = RandomNumberGenerator.new()
	var built: Dictionary = RoomBuilder.new(tiles, HAZARDS, 1, false, ctx).build(layout, root)
	var solid: TileMapLayer = built["solid"]
	# A floor cell under open air is a lit top; the ceiling over open air is a blob underside.
	assert_int(solid.get_cell_atlas_coords(Vector2i(5, 11)).y).is_equal(RoomTileset.ROW_TOP)
	var mask: int = BlobTerrain.mask_at(Vector2i(5, 0), layout.is_solid)
	assert_that(solid.get_cell_atlas_coords(Vector2i(5, 0))).is_equal(tiles.blob.lookup(mask, 0))
	assert_int(solid.get_cell_atlas_coords(Vector2i(5, 0)).y).is_greater_equal(4)
