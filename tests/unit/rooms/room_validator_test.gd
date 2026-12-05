extends GdUnitTestSuite
## RoomValidator: the platform grammar of rooms-and-floors.md (Acceptance Criterion 5).

const GRAMMAR: Dictionary = {
	"height": 22, "widths": {"fight": [40]}, "floor_coverage_min": 0.6, "max_step_up": 6, "max_gap": 8,
	"headroom_solid": 8, "headroom_oneway": 5, "oneway_spacing": 5, "oneway_width": [4, 12],
	"highest_platform_row": 7, "spawn_markers_min": {"S": 6}, "floor_markers_per_half": 2,
	"elevated_markers_min": 1, "hazards_max": {"S": 2}, "lights_max": 6, "decor_per_screen_max": 6,
}
const WIDTHS: Dictionary = {"S": 40, "M": 60, "L": 80}


## A legal 40 x 22 room; [param rows] replaces rows by index.
func _grid(rows: Dictionary = {}) -> Array:
	var g: Array = []
	for y: int in 22:
		if y == 0 or y >= 20:
			g.append("#".repeat(40))
		else:
			g.append("#" + ".".repeat(38) + "#")
	g[14] = "#" + ".".repeat(4) + "======" + ".".repeat(28) + "#"
	g[13] = "#" + ".".repeat(5) + "3" + ".".repeat(32) + "#"
	g[16] = "I" + ".".repeat(37) + "." + "D"
	g[17] = "I" + ".".repeat(38) + "D"
	g[18] = "I" + ".".repeat(38) + "D"
	g[19] = "I.P.1...1.......1" + ".".repeat(7) + "2.....^^...2...D"
	for k: int in rows:
		g[k] = rows[k]
	return g


func _check(grid: Array) -> PackedStringArray:
	var room: Dictionary = {"id": "t", "kind": "fight", "grid": grid, "waves": []}
	return RoomValidator.validate(RoomParser.parse(room), room, GRAMMAR, WIDTHS)


func test_legal_room_passes() -> void:
	assert_array(Array(_check(_grid()))).is_empty()


func test_wrong_width_fails() -> void:
	var g: Array = []
	for row: String in _grid():
		g.append(row + "#")
	assert_str(", ".join(_check(g))).contains("width 41")


func test_platform_above_row_7_fails() -> void:
	var out: String = ", ".join(_check(_grid({5: "#" + ".".repeat(10) + "=====" + ".".repeat(23) + "#"})))
	assert_str(out).contains("above row 7")


func test_platform_too_narrow_fails() -> void:
	var out: String = ", ".join(_check(_grid({8: "#" + ".".repeat(10) + "===" + ".".repeat(25) + "#"})))
	assert_str(out).contains("3 wide")


func test_low_oneway_headroom_fails() -> void:
	var out: String = ", ".join(_check(_grid({16: "I" + ".".repeat(20) + "=====" + ".".repeat(13) + "D"})))
	assert_str(out).contains("headroom")


func test_low_floor_coverage_fails() -> void:
	var g: Array = _grid()
	g[20] = "#" + "~".repeat(20) + "#".repeat(19)
	g[21] = "#" + "~".repeat(20) + "#".repeat(19)
	assert_str(", ".join(_check(g))).contains("floor coverage")


func test_too_few_markers_fails() -> void:
	var out: String = ", ".join(_check(_grid({19: "I.P.1" + ".".repeat(34) + "D"})))
	assert_str(out).contains("spawn markers")


func test_unreachable_exit_fails() -> void:
	var g: Array = _grid()
	for y: int in range(9, 20):
		var row: String = g[y]
		g[y] = row.substr(0, 30) + "#" + row.substr(31)
	assert_str(", ".join(_check(g))).contains("exit is not reachable")


func test_reachable_segments_respect_step_up() -> void:
	var segs: Array[Dictionary] = [{"row": 19, "x0": 0, "x1": 10}, {"row": 13, "x0": 5, "x1": 8}, {"row": 12, "x0": 5, "x1": 8}]
	var reach: Dictionary = RoomValidator.reachable(segs, 0, 6, 8)
	assert_bool(reach.has(1)).is_true()
	assert_bool(reach.has(2)).is_true()   # reached from segment 1 (rise 1)
	var direct: Dictionary = RoomValidator.reachable([segs[0], segs[2]] as Array[Dictionary], 0, 6, 8)
	assert_bool(direct.has(1)).is_false()   # rise 7 from the floor


func test_size_class_by_width() -> void:
	assert_str(RoomValidator.size_class("fight", 40, WIDTHS)).is_equal("S")
	assert_str(RoomValidator.size_class("fight", 60, WIDTHS)).is_equal("M")
	assert_str(RoomValidator.size_class("elite", 80, WIDTHS)).is_equal("L")
	assert_str(RoomValidator.size_class("boss", 50, WIDTHS)).is_equal("boss")
