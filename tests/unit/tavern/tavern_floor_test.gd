extends GdUnitTestSuite
## TavernFloor and the tavern's 32 px floor props: the floor strip's terrain
## cells (blob lookup or the old rows), where a prop's feet land, and how
## [constant TavernView.FLOOR_PROPS] resolves against the atlas prop table.

const ATLAS := Vector2i(128, 224)


## Every tavern prop at its round 3 atlas rect.
static func _rects() -> Dictionary:
	var out: Dictionary = {}
	var ids: Array[String] = ["round_table", "bar_stool", "big_cask", "crates", "coat_rack", "dog_bowl", "tankard_tray", "bucket_broom"]
	for i: int in ids.size():
		out[ids[i]] = Rect2i((i % 4) * 32, 160 + (i / 4) * 32, 32, 32)
	return out


## A blob table with every reduced mask on rows 4 to 9.
static func _blob() -> BlobTerrain:
	var map: Dictionary = {}
	var seen: Array[int] = []
	for raw: int in 256:
		var m: int = BlobTerrain.reduce(raw)
		if not seen.has(m):
			seen.append(m)
	seen.sort()
	for i: int in seen.size():
		map[str(seen[i])] = [i % 8, 4 + i / 8]
	return BlobTerrain.new({"mask_to_cell": map})


func test_blob_floor_is_lit_tops_over_fills() -> void:
	var blob: BlobTerrain = _blob()
	for x: int in [0, 5, 79]:
		assert_int(TavernFloor.floor_coords(x, 0, blob).y).is_equal(TavernFloor.ROW_TOP)
		assert_int(TavernFloor.floor_coords(x, 1, blob).y).is_equal(TavernFloor.ROW_FILL)
		assert_int(TavernFloor.floor_coords(x, 3, blob).y).is_equal(TavernFloor.ROW_FILL)


func test_blob_floor_keeps_the_old_variants() -> void:
	var blob: BlobTerrain = _blob()
	for x: int in 12:
		for depth: int in 4:
			assert_that(TavernFloor.floor_coords(x, depth, blob)).is_equal(TavernFloor.floor_coords(x, depth, null))


func test_without_blob_uses_rows_zero_and_one() -> void:
	assert_that(TavernFloor.floor_coords(3, 0, null)).is_equal(Vector2i(TavernFloor.variant(3, 0), TavernFloor.ROW_TOP))
	assert_that(TavernFloor.floor_coords(3, 2, null)).is_equal(Vector2i(TavernFloor.variant(3, 15), TavernFloor.ROW_FILL))


func test_prop_feet_land_on_the_line() -> void:
	var at: Vector2 = TavernFloor.prop_origin(100.0, Vector2(32, 32), 304.0)
	assert_that(at).is_equal(Vector2(84, 272))
	var lifted: Vector2 = TavernFloor.prop_origin(100.0, Vector2(32, 32), 304.0, 26.0)
	assert_float(lifted.y + 32.0).is_equal(304.0 - 26.0)


func test_floor_props_resolve_every_prop_and_stack_the_tray() -> void:
	var props: Array[Dictionary] = TavernView.floor_props(_rects(), ATLAS)
	assert_int(props.size()).is_equal(TavernView.FLOOR_PROPS.size())
	for i: int in props.size():
		var spec: Dictionary = TavernView.FLOOR_PROPS[i]
		assert_str(str(props[i]["id"])).is_equal(str(spec["id"]))
		assert_that(props[i]["rect"]).is_equal(_rects()[spec["id"]])
		var expected: float = 0.0
		if spec.has("on"):
			expected = float(TavernView.PROP_STAND_PX[spec["on"]]) - float(TavernView.PROP_FOOT_GAP_PX.get(spec["id"], 0))
		assert_float(float(props[i]["lift"])).is_equal(expected)


func test_tray_rests_on_the_cask_top() -> void:
	# The round 3 cask's top row is 2 px into its cell; the tray's plank ends 4 px above its cell bottom.
	for p: Dictionary in TavernView.floor_props(_rects(), ATLAS):
		if p["id"] == "tankard_tray":
			var origin: Vector2 = TavernFloor.prop_origin(float(p["x"]), Vector2(32, 32), 304.0, float(p["lift"]))
			assert_float(origin.y + 32.0 - 4.0).is_equal(304.0 - 32.0 + 2.0)


func test_floor_props_skip_missing_out_of_atlas_and_baseless() -> void:
	var rects: Dictionary = _rects()
	rects.erase("coat_rack")
	rects.erase("big_cask")
	rects["crates"] = Rect2i(112, 208, 32, 32)
	var ids: Array[String] = []
	for p: Dictionary in TavernView.floor_props(rects, ATLAS):
		ids.append(str(p["id"]))
	for gone: String in ["coat_rack", "big_cask", "crates", "tankard_tray"]:
		assert_bool(ids.has(gone)).is_false()
	assert_int(ids.size()).is_equal(TavernView.FLOOR_PROPS.size() - 4)


func test_floor_props_empty_without_a_table() -> void:
	assert_array(TavernView.floor_props({}, ATLAS)).is_empty()


func test_props_stand_clear_of_every_station() -> void:
	for spec: Dictionary in TavernView.FLOOR_PROPS:
		for st: Dictionary in TavernView.STATIONS:
			assert_float(absf(float(spec["x"]) - float(st["x"]))).is_greater_equal(30.0)
