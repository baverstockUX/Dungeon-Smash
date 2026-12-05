class_name MapGraph
extends RefCounted
## The generated map of one act (run-map.md): rows of [MapNode] bottom to
## top, edges only between consecutive rows, a single Boss on the row above
## the last, and an optional Final Hand above the Boss.
##
## Usage:
## [codeblock]
## var graph: MapGraph = MapGenerator.new(db).generate(map_seed, 1)
## for n: MapNode in graph.reachable(run.node_id):
##     print(n.id(), " ", n.type)
## [/codeblock]

## Act number.
var act: int = 1
## Rows of nodes; rows[0] is map row 1.
var rows: Array = []
## True when the hand-made fallback replaced 50 failed attempts.
var used_fallback: bool = false
## Generation attempts used (1 when the first try validated).
var attempts: int = 0
## Map-space size in pixels (for the view).
var size: Vector2 = Vector2.ZERO


## Number of rows including the Boss (and Final Hand) rows.
func row_count() -> int:
	return rows.size()


## Nodes of map row [param row] (1-based); [] when out of range.
func row_nodes(row: int) -> Array:
	return rows[row - 1] if row >= 1 and row <= rows.size() else []


## The node at [param row], [param index], or null.
func node_at(row: int, index: int) -> MapNode:
	var r: Array = row_nodes(row)
	return r[index] if index >= 0 and index < r.size() else null


## The node with id [param node_id], or null.
func node(node_id: String) -> MapNode:
	for r: Array in rows:
		for n: MapNode in r:
			if n.id() == node_id:
				return n
	return null


## Every node, bottom row first.
func all_nodes() -> Array[MapNode]:
	var out: Array[MapNode] = []
	for r: Array in rows:
		for n: MapNode in r:
			out.append(n)
	return out


## Children of [param n] as nodes.
func children_of(n: MapNode) -> Array[MapNode]:
	var out: Array[MapNode] = []
	for c: int in n.children:
		var child: MapNode = node_at(n.row + 1, c)
		if child != null:
			out.append(child)
	return out


## Nodes the player may enter from [param current_id] ("" = before row 1).
func reachable(current_id: String) -> Array[MapNode]:
	if current_id == "":
		var out: Array[MapNode] = []
		for n: MapNode in row_nodes(1):
			out.append(n)
		return out
	var cur: MapNode = node(current_id)
	return children_of(cur) if cur != null else ([] as Array[MapNode])


## The Boss node, or null.
func boss() -> MapNode:
	for r: Array in rows:
		for n: MapNode in r:
			if n.type == MapNode.BOSS:
				return n
	return null


## Every edge as [row, parent_index, child_index] (row = parent's row).
func edges() -> Array[Array]:
	var out: Array[Array] = []
	for r: Array in rows:
		for n: MapNode in r:
			for c: int in n.children:
				out.append([n.row, n.index, c])
	return out


## Number of start-to-boss paths (F3).
func path_count() -> int:
	var counts: Array[int] = []
	for n: MapNode in row_nodes(1):
		counts.append(1)
	for r: int in range(2, rows.size() + 1):
		var next: Array[int] = []
		for n: MapNode in row_nodes(r):
			var total: int = 0
			for p: int in n.parents:
				total += counts[p] if p < counts.size() else 0
			next.append(total)
		counts = next
	var sum: int = 0
	for c: int in counts:
		sum += c
	return sum


## Every path through rows 1 to [param last_row] as an array of node
## indices per row (used by validation; maps have at most a few hundred).
func paths(last_row: int) -> Array[Array]:
	var out: Array[Array] = []
	for n: MapNode in row_nodes(1):
		_walk(n, [n.index], last_row, out)
	return out


func _walk(n: MapNode, acc: Array, last_row: int, out: Array[Array]) -> void:
	if n.row >= last_row:
		out.append(acc.duplicate())
		return
	for c: int in n.children:
		var child: MapNode = node_at(n.row + 1, c)
		acc.append(c)
		_walk(child, acc, last_row, out)
		acc.pop_back()


## A canonical text form of types, edges and content (determinism tests).
func signature() -> String:
	var parts: PackedStringArray = []
	for r: Array in rows:
		for n: MapNode in r:
			parts.append("%s:%s>%s%s" % [n.id(), n.type, ",".join(PackedStringArray(n.children.map(func(c: int) -> String: return str(c)))), JSON.stringify(n.content, "", true)])
	return "|".join(parts)
