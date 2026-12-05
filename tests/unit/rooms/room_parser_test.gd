extends GdUnitTestSuite
## RoomParser: ASCII grid to RoomLayout (ADR-0007, architecture section 7 stage 2).

const GRID: Array = [
	"##########",
	"#c.......#",
	"#...==...#",
	"#.3......#",
	"I.P.1^^2.D",
	"##########",
]


func _room(grid: Array = GRID, extra: Dictionary = {}) -> Dictionary:
	var r: Dictionary = DataFactory.make_room({"id": "test_room", "grid": grid})
	r.merge(extra, true)
	return r


func test_parse_reads_size_and_tiles() -> void:
	var l: RoomLayout = RoomParser.parse(_room())
	assert_int(l.width).is_equal(10)
	assert_int(l.height).is_equal(6)
	assert_bool(l.is_solid(Vector2i(0, 0))).is_true()
	assert_bool(l.is_oneway(Vector2i(4, 2))).is_true()
	assert_bool(l.is_oneway(Vector2i(6, 2))).is_false()
	assert_array(l.errors).is_empty()


func test_parse_finds_player_doors_and_markers() -> void:
	var l: RoomLayout = RoomParser.parse(_room())
	assert_that(l.player_spawn).is_equal(Vector2i(2, 4))
	assert_array(l.entry_cells).contains_exactly([Vector2i(0, 4)])
	assert_array(l.exit_cells).contains_exactly([Vector2i(9, 4)])
	assert_int(l.spawn_markers.size()).is_equal(3)
	assert_array(Array(l.spawn_groups())).contains_exactly(["1", "2", "3"])
	assert_int(l.decor.size()).is_equal(1)


func test_spawn_marker_kinds_floor_and_air() -> void:
	var l: RoomLayout = RoomParser.parse(_room())
	var one: Dictionary = l.spawn_points("1")[0]
	var three: Dictionary = l.spawn_points("3")[0]
	assert_str(String(one["kind"])).is_equal("floor")
	assert_str(String(three["kind"])).is_equal("air")


func test_spawn_marker_on_platform_is_elevated() -> void:
	var grid: Array = ["##########", "#...4....#", "#...==...#", "#........#", "#.P......#", "##########"]
	var l: RoomLayout = RoomParser.parse(_room(grid))
	assert_str(String(l.spawn_points("4")[0]["kind"])).is_equal("elevated")


func test_adjacent_hazard_cells_group_into_one_instance() -> void:
	var l: RoomLayout = RoomParser.parse(_room())
	assert_int(l.hazards.size()).is_equal(1)
	assert_str(l.hazards[0]["hazard_id"]).is_equal("spikes")
	assert_int((l.hazards[0]["cells"] as Array).size()).is_equal(2)


func test_flip_mirrors_doors() -> void:
	var l: RoomLayout = RoomParser.parse(_room(), true)
	assert_array(l.entry_cells).contains_exactly([Vector2i(9, 4)])
	assert_array(l.exit_cells).contains_exactly([Vector2i(0, 4)])
	assert_that(l.player_spawn).is_equal(Vector2i(7, 4))


func test_room_legend_overrides_shared_legend() -> void:
	var grid: Array = ["#####", "#P.X#", "#####"]
	var l: RoomLayout = RoomParser.parse(_room(grid, {"legend": {"X": {"tile": "solid"}}}))
	assert_array(l.errors).is_empty()
	assert_bool(l.is_solid(Vector2i(3, 1))).is_true()


func test_unknown_character_is_an_error() -> void:
	var l: RoomLayout = RoomParser.parse(_room(["#####", "#P.?#", "#####"]))
	assert_int(l.errors.size()).is_equal(1)
	assert_str(l.errors[0]).contains("unknown character")


func test_ragged_grid_is_an_error() -> void:
	var l: RoomLayout = RoomParser.parse(_room(["#####", "#P.#", "#####"]))
	assert_str(l.errors[0]).contains("row 1")


func test_missing_or_double_player_spawn_is_an_error() -> void:
	assert_str(RoomParser.parse(_room(["#####", "#...#", "#####"])).errors[0]).contains("no player spawn")
	assert_str(RoomParser.parse(_room(["#####", "#P.P#", "#####"])).errors[0]).contains("2 player spawns")


func test_feet_px_is_bottom_centre_of_cell() -> void:
	var l: RoomLayout = RoomParser.parse(_room())
	assert_that(l.feet_px(Vector2i(2, 4))).is_equal(Vector2(40, 80))
	assert_that(l.bounds_px()).is_equal(Rect2(0, 0, 160, 96))


func test_outside_cells_count_as_solid() -> void:
	var l: RoomLayout = RoomParser.parse(_room())
	assert_bool(l.is_solid(Vector2i(-1, 3))).is_true()
	assert_bool(l.is_solid(Vector2i(3, 99))).is_true()
