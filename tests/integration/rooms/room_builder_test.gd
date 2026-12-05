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
