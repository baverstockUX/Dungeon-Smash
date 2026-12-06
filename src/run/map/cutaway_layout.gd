class_name CutawayLayout
extends RefCounted
## Lays an act's [MapGraph] out as the cellar cutaway (run-map.md
## "Presentation"): a side-on slice through the earth below the Hollow
## Flagon, with the tavern floor at the top and the act's depth going down.
## Each map node becomes a [CutawayLayout.Chamber] (a cavity cut into the
## rock) and each edge a [CutawayLayout.Passage] (ladder, rope drop, stairs
## or crawl tunnel, chosen by the offset between the two chambers).
##
## Pure presentation: the graph is never changed, and the result is a pure
## function of the graph and [param look_seed], so the same run always
## draws the same cellars. Coordinates are world pixels of the cutaway
## (x 0 to [member width], y 0 at the top of the tavern).
##
## Guarantees (tests/unit/run/cutaway_layout_test.gd): chambers lie inside
## the bounds and never overlap; every passage leaves its parent through the
## floor and enters its child through the ceiling, crosses only the rock
## band between the two rows, never crosses another passage, and has a
## drawable kind.
##
## Usage:
## [codeblock]
## var plan := CutawayLayout.new()
## plan.build(graph, run.map_seed ^ run.act)
## var room: CutawayLayout.Chamber = plan.chamber(node.id())
## for p: CutawayLayout.Passage in plan.passages:
##     print(p.from_id, " -> ", p.to_id, " by ", p.kind)
## [/codeblock]

## Id of the landing below the cellar door, where every act starts.
const START_ID: String = "start"

## Passage kinds.
const LADDER: StringName = &"ladder"
const ROPE: StringName = &"rope"
const STAIRS: StringName = &"stairs"
const TUNNEL: StringName = &"tunnel"
const KINDS: Array[StringName] = [LADDER, ROPE, STAIRS, TUNNEL]

## Chamber shapes.
const ARCH: StringName = &"arch"
const VAULT: StringName = &"vault"
const LAIR: StringName = &"lair"
const LANDING: StringName = &"landing"

## Cavity widths per node type (world px).
const WIDTHS: Dictionary = {
	&"fight": 80.0, &"elite": 84.0, &"event": 76.0, &"merchant": 86.0,
	&"hearth": 80.0, &"treasure": 76.0, &"boss": 228.0, &"final": 132.0,
}

## World width (the map view's width).
var width: float = 468.0
## Left strip kept clear for the depth gauge.
var left_gutter: float = 30.0
## Right margin kept clear of chambers.
var right_margin: float = 12.0
## Top of the row 1 chambers.
var top_y: float = 180.0
## Vertical distance between rows.
var row_pitch: float = 90.0
## Height of an ordinary chamber cavity.
var chamber_h: float = 50.0
## Preferred horizontal distance between chamber centres.
var column_spacing: float = 112.0
## Deterministic jitter (world px) that keeps the cellars from looking gridded.
var jitter_x: float = 6.0
var jitter_y: float = 6.0
## Minimum rock between two chambers of a row.
var min_gap: float = 10.0
## Width of a vertical shaft (ladders and rope drops).
var shaft_w: float = 12.0
## Mouths closer than this horizontally are joined by a vertical shaft.
var snap_px: float = 10.0
## A vertical drop with more rock than this between the rooms takes a rope.
var rope_gap: float = 44.0
## A sloping passage flatter than this (dx / dy) is a crawl tunnel.
var tunnel_ratio: float = 1.7
## Clearance kept between a passage mouth and a chamber's side walls.
var mouth_margin: float = 10.0
## Extra rock above the boss lair and below it before the Final Hand.
var boss_drop: float = 22.0
var boss_h: float = 86.0
var final_h: float = 70.0
## Rock left below the deepest chamber.
var bottom_margin: float = 56.0

## Chambers by id ([constant START_ID] for the landing).
var chambers: Dictionary = {}
## Every passage, sorted by parent row then left to right.
var passages: Array[Passage] = []
## Total size of the cutaway in world px.
var world_size: Vector2 = Vector2.ZERO


## One cavity cut into the rock.
class Chamber:
	extends RefCounted
	## Node id, or [constant CutawayLayout.START_ID].
	var id: String = ""
	## The node, or null for the landing.
	var node: MapNode = null
	## Map row (0 for the landing).
	var row: int = 0
	## The air space of the chamber; the floor is its bottom edge.
	var rect: Rect2 = Rect2()
	## One of ARCH, VAULT, LAIR, LANDING.
	var shape: StringName = &"arch"
	## A small per-chamber number for decoration choices.
	var look: int = 0

	## Centre of the cavity.
	func centre() -> Vector2:
		return rect.get_center()

	## The floor line's y.
	func floor_y() -> float:
		return rect.end.y

	## Where the hero waits in this chamber (feet), left of the vignette.
	func stand() -> Vector2:
		return Vector2(roundf(rect.get_center().x - rect.size.x * 0.3), rect.end.y - 4.0)


## One physical connection between a parent chamber and a child below it.
class Passage:
	extends RefCounted
	var from_id: String = ""
	var to_id: String = ""
	## One of [constant CutawayLayout.KINDS].
	var kind: StringName = &"ladder"
	## Mouth in the parent's floor.
	var a: Vector2 = Vector2.ZERO
	## Mouth in the child's ceiling.
	var b: Vector2 = Vector2.ZERO
	## Width of the bore (vertical shafts) or its height (sloping passages).
	var bore: float = 12.0

	## True for ladders and rope drops.
	func is_vertical() -> bool:
		return kind == CutawayLayout.LADDER or kind == CutawayLayout.ROPE

	## Centre line from the parent's floor to the child's ceiling.
	func points() -> PackedVector2Array:
		return PackedVector2Array([a, b])


## Builds the cutaway of [param graph]. [param look_seed] varies only the
## look (jitter, shapes), never the graph.
func build(graph: MapGraph, look_seed: int) -> void:
	chambers.clear()
	passages.clear()
	var lo: float = left_gutter
	var hi: float = width - right_margin
	var mid: float = (lo + hi) * 0.5
	# The landing below the cellar door.
	var start := Chamber.new()
	start.id = START_ID
	start.shape = LANDING
	start.rect = Rect2(roundf(mid - 120.0), top_y - row_pitch + 14.0, 240.0, 36.0)
	chambers[START_ID] = start
	var bottom: float = start.rect.end.y
	var boss_top: float = 0.0
	for r: int in range(1, graph.row_count() + 1):
		var nodes: Array = graph.row_nodes(r)
		if nodes.is_empty():
			continue
		var first: MapNode = nodes[0]
		var big: bool = first.type == MapNode.BOSS or first.type == MapNode.FINAL
		if big:
			var rc := Chamber.new()
			rc.node = first
			rc.id = first.id()
			rc.row = r
			rc.look = _hash(look_seed, rc.id)
			var w: float = minf(float(WIDTHS.get(first.type, 200.0)), hi - lo)
			var h: float = boss_h if first.type == MapNode.BOSS else final_h
			var y: float = (bottom + row_pitch - chamber_h + boss_drop) if boss_top == 0.0 else bottom + row_pitch - chamber_h + 6.0
			if first.type == MapNode.BOSS:
				boss_top = y
			rc.rect = Rect2(roundf(mid - w * 0.5), roundf(y), w, h)
			rc.shape = LAIR if first.type == MapNode.BOSS else VAULT
			chambers[rc.id] = rc
			bottom = rc.rect.end.y
			continue
		_place_row(nodes, r, look_seed, lo, hi, mid)
		for n: MapNode in nodes:
			bottom = maxf(bottom, (chambers[n.id()] as Chamber).rect.end.y)
	world_size = Vector2(width, ceilf(bottom + bottom_margin))
	_build_passages(graph)


## The chamber of [param id], or null.
func chamber(id: String) -> Chamber:
	return chambers.get(id) as Chamber


## The landing below the cellar door.
func start_chamber() -> Chamber:
	return chambers[START_ID] as Chamber


## Passages leaving [param from_id].
func passages_from(from_id: String) -> Array[Passage]:
	var out: Array[Passage] = []
	for p: Passage in passages:
		if p.from_id == from_id:
			out.append(p)
	return out


## The passage from [param from_id] to [param to_id], or null.
func passage(from_id: String, to_id: String) -> Passage:
	for p: Passage in passages:
		if p.from_id == from_id and p.to_id == to_id:
			return p
	return null


## The hero's route from the stand spot of [param from_id] to the stand
## spot of [param to_id]: across the floor to the mouth, down the passage,
## through the ceiling hatch to the floor, then to the new stand spot.
## Empty when no passage joins them.
func walk_path(from_id: String, to_id: String) -> PackedVector2Array:
	var p: Passage = passage(from_id, to_id)
	var src: Chamber = chamber(from_id)
	var dst: Chamber = chamber(to_id)
	if p == null or src == null or dst == null:
		return PackedVector2Array()
	var feet_a: float = src.floor_y() - 4.0
	var feet_b: float = dst.floor_y() - 4.0
	var out := PackedVector2Array([src.stand(), Vector2(p.a.x, feet_a), Vector2(p.a.x, p.a.y + 6.0)])
	out.append(Vector2(p.b.x, p.b.y + 6.0))
	out.append(Vector2(p.b.x, feet_b))
	out.append(dst.stand())
	return out


# --- Placement ---------------------------------------------------------------

func _place_row(nodes: Array, r: int, look_seed: int, lo: float, hi: float, mid: float) -> void:
	var n: int = nodes.size()
	var max_w: float = 0.0
	for node: MapNode in nodes:
		max_w = maxf(max_w, float(WIDTHS.get(node.type, 80.0)))
	var spacing: float = column_spacing
	if n > 1:
		spacing = minf(column_spacing, (hi - lo - max_w - 2.0 * jitter_x) / float(n - 1))
	var row_top: float = top_y + float(r - 1) * row_pitch
	var placed: Array[Chamber] = []
	for i: int in n:
		var node: MapNode = nodes[i]
		var c := Chamber.new()
		c.node = node
		c.id = node.id()
		c.row = r
		c.look = _hash(look_seed, c.id)
		var w: float = float(WIDTHS.get(node.type, 80.0))
		var jx: float = _unit(c.look, 0) * jitter_x
		var jy: float = _unit(c.look, 1) * jitter_y
		var cx: float = mid + (float(i) - float(n - 1) * 0.5) * spacing + jx
		c.rect = Rect2(roundf(cx - w * 0.5), roundf(row_top + jy), w, chamber_h)
		c.shape = ARCH if posmod(c.look >> 8, 3) != 0 else VAULT
		placed.append(c)
	# Keep rock between neighbours, then pull the row back inside the bounds.
	for i: int in range(1, placed.size()):
		var prev: Rect2 = placed[i - 1].rect
		var cur: Rect2 = placed[i].rect
		if cur.position.x < prev.end.x + min_gap:
			placed[i].rect.position.x = prev.end.x + min_gap
	var over: float = placed[placed.size() - 1].rect.end.x - hi
	if over > 0.0:
		for c: Chamber in placed:
			c.rect.position.x -= over
	var under: float = lo - placed[0].rect.position.x
	if under > 0.0:
		for c: Chamber in placed:
			c.rect.position.x += under
	for c: Chamber in placed:
		chambers[c.id] = c


# --- Passages ----------------------------------------------------------------

func _build_passages(graph: MapGraph) -> void:
	# Mouths: each parent's floor is split into one slot per child (left to
	# right), each child's ceiling into one slot per parent. Slots are
	# disjoint and ordered, and edges never cross in index order, so no two
	# straight passages can cross.
	var edges: Array[Array] = []  # [parent_id, child_id]
	for n: MapNode in graph.row_nodes(1):
		edges.append([START_ID, n.id()])
	for n: MapNode in graph.all_nodes():
		for child: MapNode in graph.children_of(n):
			edges.append([n.id(), child.id()])
	var outs: Dictionary = {}
	var ins: Dictionary = {}
	for e: Array in edges:
		if not outs.has(e[0]):
			outs[e[0]] = []
		(outs[e[0]] as Array).append(e[1])
		if not ins.has(e[1]):
			ins[e[1]] = []
		(ins[e[1]] as Array).append(e[0])
	for k: Variant in outs:
		(outs[k] as Array).sort_custom(func(x: String, y: String) -> bool: return chamber(x).centre().x < chamber(y).centre().x)
	for k: Variant in ins:
		(ins[k] as Array).sort_custom(func(x: String, y: String) -> bool: return chamber(x).centre().x < chamber(y).centre().x)
	for e: Array in edges:
		var pa: Chamber = chamber(e[0])
		var ch: Chamber = chamber(e[1])
		if pa == null or ch == null:
			continue
		var po: Vector2 = _slot(pa, (outs[e[0]] as Array).find(e[1]), (outs[e[0]] as Array).size())
		var ci: Vector2 = _slot(ch, (ins[e[1]] as Array).find(e[0]), (ins[e[1]] as Array).size())
		var p := Passage.new()
		p.from_id = e[0]
		p.to_id = e[1]
		var top: float = pa.floor_y()
		var bot: float = ch.rect.position.y
		var gap: float = bot - top
		var lo_x: float = maxf(po.x, ci.x)
		var hi_x: float = minf(po.y, ci.y)
		# Mouths that line up (or nearly: within a few px, which a stair
		# could not show) share one vertical shaft.
		if hi_x >= lo_x - snap_px:
			var x: float = roundf((lo_x + hi_x) * 0.5)
			p.a = Vector2(x, top)
			p.b = Vector2(x, bot)
			p.kind = ROPE if gap > rope_gap else LADDER
			p.bore = shaft_w if p.kind == LADDER else shaft_w - 2.0
		else:
			var ax: float = po.x if ci.y < po.x else po.y
			var bx: float = ci.y if ci.y < po.x else ci.x
			p.a = Vector2(roundf(ax), top)
			p.b = Vector2(roundf(bx), bot)
			var dx: float = absf(p.b.x - p.a.x)
			p.kind = TUNNEL if dx > gap * tunnel_ratio else STAIRS
			p.bore = 14.0 if p.kind == STAIRS else 11.0
		passages.append(p)


## The x range [lo, hi] (as a Vector2) of mouth slot [param i] of
## [param count] across [param c]'s floor or ceiling.
func _slot(c: Chamber, i: int, count: int) -> Vector2:
	var margin: float = mouth_margin + shaft_w * 0.5
	var lo: float = c.rect.position.x + margin
	var hi: float = c.rect.end.x - margin
	if c.shape == LAIR or c.shape == LANDING:
		# Big rooms keep their mouths over the open floor, clear of the walls.
		lo += 6.0
		hi -= 6.0
	var step: float = (hi - lo) / float(maxi(count, 1))
	var pad: float = minf(4.0, step * 0.2) if count > 1 else 0.0
	var s0: float = lo + step * float(i) + pad
	var s1: float = lo + step * float(i + 1) - pad
	return Vector2(s0, s1)


static func _hash(look_seed: int, id: String) -> int:
	return StableHash.fnv1a64("%d:cut:%s" % [look_seed, id])


## A value in [-1, 1] from bits of [param h] (channel picks the bits).
static func _unit(h: int, channel: int) -> float:
	var bits: int = posmod(h >> (channel * 12), 4096)
	return float(bits) / 2047.5 - 1.0
