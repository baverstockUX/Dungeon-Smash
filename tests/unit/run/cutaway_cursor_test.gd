extends GdUnitTestSuite
## CutawayCursor (run-map.md "Navigation" and "Presentation"): default
## selection, cycling, tap and click hit areas, and the lantern's reveal.


func _setup() -> Array:
	var g: MapGraph = MapGenerator.new(RunFixture.db()).generate(20261206, 1)
	var plan := CutawayLayout.new()
	plan.width = 466.0
	plan.build(g, 3)
	return [g, plan, CutawayCursor.new(plan)]


func _row(g: MapGraph, r: int) -> Array[MapNode]:
	var out: Array[MapNode] = []
	for n: MapNode in g.row_nodes(r):
		out.append(n)
	return out


func _cx(plan: CutawayLayout, n: MapNode) -> float:
	return plan.chamber(n.id()).centre().x


func test_reachable_are_sorted_left_to_right_and_nearest_is_default() -> void:
	var s: Array = _setup()
	var g: MapGraph = s[0]
	var plan: CutawayLayout = s[1]
	var cur: CutawayCursor = s[2]
	var row: Array[MapNode] = _row(g, 1)
	row.reverse()
	var last: MapNode = row[0]
	cur.set_reachable(row, _cx(plan, last) + 3.0)
	var sorted: Array[MapNode] = cur.reachable()
	for i: int in range(1, sorted.size()):
		assert_float(_cx(plan, sorted[i])).is_greater(_cx(plan, sorted[i - 1]))
	assert_object(cur.selected()).is_same(last)


func test_cycle_wraps_both_ways() -> void:
	var s: Array = _setup()
	var cur: CutawayCursor = s[2]
	var row: Array[MapNode] = _row(s[0], 1)
	cur.set_reachable(row, -1000.0)
	assert_int(cur.selected_index()).is_equal(0)
	cur.cycle(-1)
	assert_int(cur.selected_index()).is_equal(row.size() - 1)
	cur.cycle(1)
	assert_int(cur.selected_index()).is_equal(0)
	for i: int in row.size():
		cur.cycle(1)
	assert_int(cur.selected_index()).is_equal(0)


func test_cycle_and_select_with_nothing_reachable() -> void:
	var s: Array = _setup()
	var cur: CutawayCursor = s[2]
	cur.set_reachable([] as Array[MapNode], 0.0)
	assert_object(cur.cycle(1)).is_null()
	assert_object(cur.selected()).is_null()
	assert_bool(cur.select((s[0] as MapGraph).row_nodes(1)[0])).is_false()


func test_select_accepts_only_reachable_nodes() -> void:
	var s: Array = _setup()
	var g: MapGraph = s[0]
	var cur: CutawayCursor = s[2]
	var row: Array[MapNode] = _row(g, 1)
	cur.set_reachable(row, 0.0)
	assert_bool(cur.select(g.row_nodes(3)[0])).is_false()
	assert_bool(cur.select(row[row.size() - 1])).is_true()
	assert_object(cur.selected()).is_same(row[row.size() - 1])
	cur.clear()
	assert_object(cur.selected()).is_null()
	assert_bool(cur.is_reachable(row[0])).is_false()


func test_hit_uses_generous_areas_and_misses_rock() -> void:
	var s: Array = _setup()
	var g: MapGraph = s[0]
	var plan: CutawayLayout = s[1]
	var cur: CutawayCursor = s[2]
	var n: MapNode = g.row_nodes(2)[0]
	var r: Rect2 = plan.chamber(n.id()).rect
	assert_object(cur.hit(r.get_center(), 0.0)).is_same(n)
	var just_outside := Vector2(r.get_center().x, r.end.y + 10.0)
	assert_object(cur.hit(just_outside, 0.0)).is_null()
	assert_object(cur.hit(just_outside, 16.0)).is_same(n)
	assert_object(cur.hit(Vector2(2.0, 2.0), 16.0)).is_null()


func test_hit_never_returns_the_landing() -> void:
	var s: Array = _setup()
	var plan: CutawayLayout = s[1]
	var cur: CutawayCursor = s[2]
	assert_object(cur.hit(plan.start_chamber().centre(), 4.0)).is_null()


func test_lantern_tiers() -> void:
	var s: Array = _setup()
	var g: MapGraph = s[0]
	var cur_node: MapNode = g.row_nodes(2)[0]
	var visited: Array[String] = [g.row_nodes(1)[0].id(), cur_node.id()]
	var T := CutawayCursor.Tier
	assert_int(CutawayCursor.tier(cur_node, cur_node.id(), 2, visited)).is_equal(T.CURRENT)
	assert_int(CutawayCursor.tier(g.row_nodes(1)[0], cur_node.id(), 2, visited)).is_equal(T.VISITED)
	if g.row_nodes(1).size() > 1:
		assert_int(CutawayCursor.tier(g.row_nodes(1)[1], cur_node.id(), 2, visited)).is_equal(T.PASSED)
	assert_int(CutawayCursor.tier(g.row_nodes(3)[0], cur_node.id(), 2, visited)).is_equal(T.LIT)
	assert_int(CutawayCursor.tier(g.row_nodes(4)[0], cur_node.id(), 2, visited)).is_equal(T.LIT)
	assert_int(CutawayCursor.tier(g.row_nodes(5)[0], cur_node.id(), 2, visited)).is_equal(T.DARK)
	# A longer lantern reveals further.
	assert_int(CutawayCursor.tier(g.row_nodes(5)[0], cur_node.id(), 2, visited, 3)).is_equal(T.LIT)
	# On the landing the first two rows are lit.
	var none: Array[String] = []
	assert_int(CutawayCursor.tier(g.row_nodes(2)[0], "", 0, none)).is_equal(T.LIT)
	assert_int(CutawayCursor.tier(g.row_nodes(3)[0], "", 0, none)).is_equal(T.DARK)


func test_dark_chambers_hide_their_type_except_the_lair() -> void:
	var s: Array = _setup()
	var g: MapGraph = s[0]
	var T := CutawayCursor.Tier
	assert_bool(CutawayCursor.type_known(g.row_nodes(6)[0], T.DARK)).is_false()
	assert_bool(CutawayCursor.type_known(g.row_nodes(6)[0], T.LIT)).is_true()
	assert_bool(CutawayCursor.type_known(g.row_nodes(6)[0], T.PASSED)).is_true()
	assert_bool(CutawayCursor.type_known(g.boss(), T.DARK)).is_true()
