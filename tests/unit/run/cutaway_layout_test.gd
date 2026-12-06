extends GdUnitTestSuite
## CutawayLayout (run-map.md "Presentation", cellar cutaway): deterministic,
## chambers inside the bounds and never overlapping, every edge drawn as a
## passage of a known kind that leaves through the parent's floor, enters
## through the child's ceiling, crosses no other chamber and no other passage.

const SEEDS_PER_ACT: int = 60
const WIDTH: float = 466.0


func _graphs() -> Array[MapGraph]:
	var gen := MapGenerator.new(RunFixture.db())
	var out: Array[MapGraph] = []
	for act: int in [1, 2, 3]:
		for s: int in SEEDS_PER_ACT:
			out.append(gen.generate(s * 104729 + act, act, {}, {"final_hand": act == 3 and s % 4 == 0}))
	return out


func _plan(g: MapGraph, look: int = 7) -> CutawayLayout:
	var plan := CutawayLayout.new()
	plan.width = WIDTH
	plan.build(g, look)
	return plan


func _snapshot(plan: CutawayLayout) -> String:
	var parts: PackedStringArray = []
	var ids: Array = plan.chambers.keys()
	ids.sort()
	for id: String in ids:
		var c: CutawayLayout.Chamber = plan.chambers[id]
		parts.append("%s:%s:%s" % [id, c.rect, c.shape])
	for p: CutawayLayout.Passage in plan.passages:
		parts.append("%s>%s:%s:%s:%s" % [p.from_id, p.to_id, p.kind, p.a, p.b])
	return "|".join(parts)


func test_layout_is_deterministic() -> void:
	var gen := MapGenerator.new(RunFixture.db())
	for act: int in [1, 2, 3]:
		var g: MapGraph = gen.generate(5551 + act, act)
		var g2: MapGraph = MapGenerator.new(RunFixture.db()).generate(5551 + act, act)
		assert_str(_snapshot(_plan(g, 99))).is_equal(_snapshot(_plan(g2, 99)))


func test_look_seed_changes_only_the_look() -> void:
	var g: MapGraph = MapGenerator.new(RunFixture.db()).generate(808, 1)
	var sig: String = g.signature()
	var a: CutawayLayout = _plan(g, 1)
	var b: CutawayLayout = _plan(g, 2)
	assert_str(g.signature()).is_equal(sig)
	assert_int(a.passages.size()).is_equal(b.passages.size())
	assert_str(_snapshot(a)).is_not_equal(_snapshot(b))


func test_every_node_has_a_chamber_inside_the_bounds() -> void:
	for g: MapGraph in _graphs():
		var plan: CutawayLayout = _plan(g)
		assert_int(plan.chambers.size()).is_equal(g.all_nodes().size() + 1)
		for c: CutawayLayout.Chamber in plan.chambers.values():
			var inside: bool = c.rect.position.x >= plan.left_gutter - 0.01 and c.rect.end.x <= WIDTH - plan.right_margin + 0.01 \
				and c.rect.position.y >= 0.0 and c.rect.end.y <= plan.world_size.y
			assert_bool(inside).override_failure_message("act %d %s at %s out of bounds" % [g.act, c.id, c.rect]).is_true()
			if not inside:
				return


func test_chambers_never_overlap() -> void:
	for g: MapGraph in _graphs():
		var plan: CutawayLayout = _plan(g)
		var all: Array = plan.chambers.values()
		for i: int in all.size():
			for j: int in range(i + 1, all.size()):
				var a: CutawayLayout.Chamber = all[i]
				var b: CutawayLayout.Chamber = all[j]
				var clash: bool = a.rect.grow(plan.min_gap * 0.5 - 0.01).intersects(b.rect.grow(plan.min_gap * 0.5 - 0.01))
				assert_bool(clash).override_failure_message("act %d: %s %s overlaps %s %s" % [g.act, a.id, a.rect, b.id, b.rect]).is_false()
				if clash:
					return


func test_every_edge_is_a_drawable_passage() -> void:
	for g: MapGraph in _graphs():
		var plan: CutawayLayout = _plan(g)
		var expected: int = g.row_nodes(1).size() + g.edges().size()
		assert_int(plan.passages.size()).is_equal(expected)
		for p: CutawayLayout.Passage in plan.passages:
			var pa: CutawayLayout.Chamber = plan.chamber(p.from_id)
			var ch: CutawayLayout.Chamber = plan.chamber(p.to_id)
			var ok: bool = pa != null and ch != null and CutawayLayout.KINDS.has(p.kind)
			ok = ok and is_equal_approx(p.a.y, pa.floor_y()) and is_equal_approx(p.b.y, ch.rect.position.y)
			ok = ok and p.b.y - p.a.y >= 20.0
			ok = ok and p.a.x - p.bore * 0.5 >= pa.rect.position.x and p.a.x + p.bore * 0.5 <= pa.rect.end.x
			ok = ok and p.b.x - p.bore * 0.5 >= ch.rect.position.x and p.b.x + p.bore * 0.5 <= ch.rect.end.x
			if p.is_vertical():
				ok = ok and is_equal_approx(p.a.x, p.b.x)
			assert_bool(ok).override_failure_message("act %d: bad passage %s > %s %s %s %s" % [g.act, p.from_id, p.to_id, p.kind, p.a, p.b]).is_true()
			if not ok:
				return


func test_passages_cross_no_other_chamber() -> void:
	for g: MapGraph in _graphs():
		var plan: CutawayLayout = _plan(g)
		for p: CutawayLayout.Passage in plan.passages:
			for c: CutawayLayout.Chamber in plan.chambers.values():
				if c.id == p.from_id or c.id == p.to_id:
					continue
				if c.rect.end.y < p.a.y - p.bore or c.rect.position.y > p.b.y + p.bore:
					continue
				for i: int in range(1, 20):
					var q: Vector2 = p.a.lerp(p.b, float(i) / 20.0)
					var hit: bool = c.rect.grow(p.bore * 0.5).has_point(q)
					assert_bool(hit).override_failure_message("act %d: %s > %s runs through %s" % [g.act, p.from_id, p.to_id, c.id]).is_false()
					if hit:
						return


func test_passages_never_cross_each_other() -> void:
	for g: MapGraph in _graphs():
		var plan: CutawayLayout = _plan(g)
		var ps: Array[CutawayLayout.Passage] = plan.passages
		for i: int in ps.size():
			for j: int in range(i + 1, ps.size()):
				var a: CutawayLayout.Passage = ps[i]
				var b: CutawayLayout.Passage = ps[j]
				if a.a.y != b.a.y and a.b.y != b.b.y and plan.chamber(a.from_id).row != plan.chamber(b.from_id).row:
					continue
				if a.a.is_equal_approx(b.a) or a.b.is_equal_approx(b.b):
					assert_bool(false).override_failure_message("act %d: passages share a mouth: %s>%s and %s>%s" % [g.act, a.from_id, a.to_id, b.from_id, b.to_id]).is_true()
					return
				var cross: Variant = Geometry2D.segment_intersects_segment(a.a, a.b, b.a, b.b)
				assert_bool(cross == null).override_failure_message("act %d: %s>%s crosses %s>%s" % [g.act, a.from_id, a.to_id, b.from_id, b.to_id]).is_true()
				if cross != null:
					return


func test_passage_kind_follows_the_offset() -> void:
	var seen: Dictionary = {}
	for g: MapGraph in _graphs():
		var plan: CutawayLayout = _plan(g)
		for p: CutawayLayout.Passage in plan.passages:
			seen[p.kind] = true
			var dx: float = absf(p.b.x - p.a.x)
			var gap: float = p.b.y - p.a.y
			match p.kind:
				CutawayLayout.LADDER:
					assert_float(gap).is_less_equal(plan.rope_gap)
				CutawayLayout.ROPE:
					assert_float(gap).is_greater(plan.rope_gap)
				CutawayLayout.STAIRS:
					assert_bool(dx > 0.0 and dx <= gap * plan.tunnel_ratio).is_true()
				CutawayLayout.TUNNEL:
					assert_float(dx).is_greater(gap * plan.tunnel_ratio)
	for k: StringName in CutawayLayout.KINDS:
		assert_bool(seen.has(k)).override_failure_message("kind %s never chosen" % k).is_true()


func test_walk_path_joins_the_two_stand_spots() -> void:
	var g: MapGraph = MapGenerator.new(RunFixture.db()).generate(4242, 2)
	var plan: CutawayLayout = _plan(g)
	var first: MapNode = g.row_nodes(1)[0]
	var path: PackedVector2Array = plan.walk_path(CutawayLayout.START_ID, first.id())
	assert_int(path.size()).is_greater_equal(4)
	assert_vector(path[0]).is_equal(plan.start_chamber().stand())
	assert_vector(path[path.size() - 1]).is_equal(plan.chamber(first.id()).stand())
	var child: MapNode = g.children_of(first)[0]
	assert_int(plan.walk_path(first.id(), child.id()).size()).is_greater_equal(4)
	assert_int(plan.walk_path(child.id(), first.id()).size()).is_equal(0)


func test_boss_lair_is_the_deepest_and_widest_node_chamber() -> void:
	var g: MapGraph = MapGenerator.new(RunFixture.db()).generate(31337, 1)
	var plan: CutawayLayout = _plan(g)
	var lair: CutawayLayout.Chamber = plan.chamber(g.boss().id())
	assert_str(String(lair.shape)).is_equal(String(CutawayLayout.LAIR))
	for c: CutawayLayout.Chamber in plan.chambers.values():
		if c != lair and c.node != null:
			assert_float(c.rect.end.y).is_less(lair.rect.position.y)
			assert_float(c.rect.size.x).is_less(lair.rect.size.x)


func test_mouths_on_one_floor_or_ceiling_keep_rock_between_them() -> void:
	for g: MapGraph in _graphs():
		var plan: CutawayLayout = _plan(g)
		var by_floor: Dictionary = {}
		var by_ceiling: Dictionary = {}
		for p: CutawayLayout.Passage in plan.passages:
			if not by_floor.has(p.from_id):
				by_floor[p.from_id] = []
			(by_floor[p.from_id] as Array).append(p)
			if not by_ceiling.has(p.to_id):
				by_ceiling[p.to_id] = []
			(by_ceiling[p.to_id] as Array).append(p)
		for groups: Dictionary in [by_floor, by_ceiling]:
			for k: String in groups:
				var list: Array = groups[k]
				for i: int in list.size():
					for j: int in range(i + 1, list.size()):
						var x1: float = (list[i] as CutawayLayout.Passage).a.x if groups == by_floor else (list[i] as CutawayLayout.Passage).b.x
						var x2: float = (list[j] as CutawayLayout.Passage).a.x if groups == by_floor else (list[j] as CutawayLayout.Passage).b.x
						var room: float = absf(x1 - x2)
						assert_float(room).override_failure_message("act %d %s: mouths %.0f px apart" % [g.act, k, room]).is_greater_equal(plan.shaft_w + 2.0)
						if room < plan.shaft_w + 2.0:
							return
