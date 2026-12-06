extends GdUnitTestSuite
## BlobTerrain: the 8-neighbour mask of a solid cell (with the standard 47
## reduction) and the blob47.json lookup (manifest-environments.md, "Tileset
## layout"). Fixtures are built in code; no files are read.

const B = preload("res://src/gameplay/rooms/blob_terrain.gd")


## Every reduced mask, ascending (the 47 the table must cover).
static func _masks() -> Array[int]:
	var out: Array[int] = []
	for raw: int in 256:
		var m: int = BlobTerrain.reduce(raw)
		if not out.has(m):
			out.append(m)
	out.sort()
	return out


## A complete table in the art's layout: masks in ascending order, 8 per row,
## from row 4.
static func _table() -> BlobTerrain:
	var map: Dictionary = {}
	var masks: Array[int] = _masks()
	for i: int in masks.size():
		map[str(masks[i])] = [i % 8, 4 + i / 8]
	return BlobTerrain.new({"mask_to_cell": map})


## A solid test over [param rows] ("#" solid); outside counts as [param outside].
static func _grid(rows: Array, outside: bool = false) -> Callable:
	return func(c: Vector2i) -> bool:
		if c.y < 0 or c.y >= rows.size() or c.x < 0 or c.x >= str(rows[c.y]).length():
			return outside
		return str(rows[c.y])[c.x] == "#"


func test_reduction_leaves_exactly_47_masks() -> void:
	assert_int(_masks().size()).is_equal(47)


func test_isolated_cell_has_mask_zero_and_full_cell_255() -> void:
	assert_int(B.mask_at(Vector2i(1, 1), _grid(["...", ".#.", "..."]))).is_equal(0)
	assert_int(B.mask_at(Vector2i(1, 1), _grid(["###", "###", "###"]))).is_equal(B.MASK_FULL)


func test_diagonal_counts_only_with_both_orthogonals() -> void:
	# The NE corner is solid but N is open: NE is dropped.
	assert_int(B.mask_at(Vector2i(1, 1), _grid(["..#", ".##", "..."]))).is_equal(B.E)
	# With N and E solid the NE corner counts.
	assert_int(B.mask_at(Vector2i(1, 1), _grid([".##", ".##", "..."]))).is_equal(B.N | B.NE | B.E)
	# An inner corner: everything but the SW diagonal.
	assert_int(B.mask_at(Vector2i(1, 1), _grid(["###", "###", ".##"]))).is_equal(B.MASK_FULL & ~B.SW)


func test_floor_surface_is_open_above() -> void:
	var g: Callable = _grid(["....", "####", "####"])
	assert_int(B.mask_at(Vector2i(1, 1), g)).is_equal(B.MASK_OPEN_ABOVE)
	# The left end of the same floor, with open air beside it.
	assert_int(B.mask_at(Vector2i(0, 1), g)).is_equal(B.E | B.SE | B.S)


func test_outside_counts_as_the_callable_says() -> void:
	# A cell in the corner of a solid border sees the void as solid.
	assert_int(B.mask_at(Vector2i(0, 0), _grid(["#.", ".."], true))).is_equal(B.N | B.W | B.NW)


func test_reduce_matches_mask_at() -> void:
	var rows: Array = ["#.#", "###", "..#"]
	# Raw neighbours of the centre: NE, E, SE, W, NW solid; N and S open.
	var raw: int = B.NE | B.E | B.SE | B.W | B.NW
	assert_int(B.reduce(raw)).is_equal(B.E | B.W)
	assert_int(B.mask_at(Vector2i(1, 1), _grid(rows))).is_equal(B.reduce(raw))


func test_lookup_uses_the_table() -> void:
	var t: BlobTerrain = _table()
	assert_bool(t.is_complete()).is_true()
	assert_int(t.last_row).is_equal(9)
	assert_that(t.lookup(0, 0)).is_equal(Vector2i(0, 4))
	assert_that(t.lookup(B.N, 5)).is_equal(Vector2i(1, 4))
	var last: Array[int] = _masks()
	assert_that(t.lookup(last[last.size() - 2], 0)).is_equal(Vector2i(5, 9))


func test_full_and_open_above_use_the_contract_rows() -> void:
	var t: BlobTerrain = _table()
	assert_that(t.lookup(B.MASK_FULL, 3)).is_equal(Vector2i(3, BlobTerrain.ROW_FILL))
	assert_that(t.lookup(B.MASK_OPEN_ABOVE, 6)).is_equal(Vector2i(6, BlobTerrain.ROW_TOP))
	# Variants wrap, negative too.
	assert_that(t.lookup(B.MASK_FULL, 11)).is_equal(Vector2i(3, BlobTerrain.ROW_FILL))
	assert_that(t.lookup(B.MASK_FULL, -1)).is_equal(Vector2i(7, BlobTerrain.ROW_FILL))


func test_missing_mask_falls_back_to_top_or_fill() -> void:
	var t := BlobTerrain.new({"mask_to_cell": {"0": [0, 4]}})
	assert_bool(t.is_complete()).is_false()
	assert_that(t.lookup(B.E | B.W, 2)).is_equal(Vector2i(2, BlobTerrain.ROW_TOP))
	assert_that(t.lookup(B.N | B.S, 2)).is_equal(Vector2i(2, BlobTerrain.ROW_FILL))


func test_malformed_entries_are_skipped() -> void:
	var t := BlobTerrain.new({"mask_to_cell": {"1": [1], "4": "x", "5": [3, 6]}})
	assert_int(t.cells.size()).is_equal(1)
	assert_int(t.last_row).is_equal(6)
	assert_int(BlobTerrain.new({}).cells.size()).is_equal(0)


func test_optional_props_table_is_read_as_pixel_rects() -> void:
	var t := BlobTerrain.new({"mask_to_cell": {"0": [0, 4]}, "props_32": {"crates": [96, 160, 32, 32], "bad": [1, 2]}})
	assert_int(t.props.size()).is_equal(1)
	assert_that(t.props["crates"]).is_equal(Rect2i(96, 160, 32, 32))
