extends GdUnitTestSuite
## SpawnSelector: distance, hazard clearance and edge preference
## (rooms-and-floors.md rule 6, Acceptance Criterion 8 at unit level).

const MIN_PX: float = 192.0
const HAZARD_PX: float = 96.0
const EDGE_PX: float = 160.0
const VIEW := Rect2(0, 0, 640, 360)


func _selector(seed_value: int = 1) -> SpawnSelector:
	var s := RngStreams.new()
	s.begin_run(seed_value)
	return SpawnSelector.new(s, &"rooms", MIN_PX, HAZARD_PX, EDGE_PX)


func _markers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for x: int in range(40, 1280, 80):
		out.append({"pos": Vector2(x, 320), "group": "1" if x < 640 else "2"})
	return out


func test_never_within_min_distance_over_many_starts() -> void:
	var sel: SpawnSelector = _selector()
	var markers: Array[Dictionary] = _markers()
	for i: int in 1000:
		var player := Vector2(100 + (i * 37) % 1000, 320)
		var view := Rect2(clampf(player.x - 320, 0, 640), 0, 640, 360)
		var m: Dictionary = sel.choose(markers, "", player, [] as Array[Vector2], view)
		assert_float((m["pos"] as Vector2).distance_to(player)).is_greater_equal(MIN_PX)


func test_all_markers_close_picks_the_farthest() -> void:
	var markers: Array[Dictionary] = [{"pos": Vector2(100, 320), "group": "1"}, {"pos": Vector2(180, 320), "group": "1"}]
	var m: Dictionary = _selector().choose(markers, "1", Vector2(60, 320), [] as Array[Vector2], VIEW)
	assert_that(m["pos"]).is_equal(Vector2(180, 320))


func test_markers_near_hazards_are_skipped() -> void:
	var markers: Array[Dictionary] = [{"pos": Vector2(500, 320), "group": "1"}, {"pos": Vector2(600, 320), "group": "1"}]
	var hazards: Array[Vector2] = [Vector2(490, 320)]
	for i: int in 50:
		var m: Dictionary = _selector(i).choose(markers, "1", Vector2(0, 320), hazards, VIEW)
		assert_that(m["pos"]).is_equal(Vector2(600, 320))


func test_requested_group_is_used_when_present() -> void:
	for i: int in 50:
		var m: Dictionary = _selector(i).choose(_markers(), "2", Vector2(100, 320), [] as Array[Vector2], VIEW)
		assert_str(m["group"]).is_equal("2")


func test_edge_markers_preferred() -> void:
	var markers: Array[Dictionary] = [{"pos": Vector2(330, 320), "group": "1"}, {"pos": Vector2(620, 320), "group": "1"}]
	for i: int in 50:
		var m: Dictionary = _selector(i).choose(markers, "", Vector2(100, 320), [] as Array[Vector2], VIEW)
		assert_that(m["pos"]).is_equal(Vector2(620, 320))


func test_recent_markers_are_not_reused_back_to_back() -> void:
	var sel: SpawnSelector = _selector()
	var markers: Array[Dictionary] = [{"pos": Vector2(500, 320), "group": "1"}, {"pos": Vector2(600, 320), "group": "1"}]
	var a: Dictionary = sel.choose(markers, "1", Vector2(0, 320), [] as Array[Vector2], VIEW)
	var b: Dictionary = sel.choose(markers, "1", Vector2(0, 320), [] as Array[Vector2], VIEW)
	assert_that(a["pos"]).is_not_equal(b["pos"])
