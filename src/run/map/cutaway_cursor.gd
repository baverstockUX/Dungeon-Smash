class_name CutawayCursor
extends RefCounted
## Selection and lantern logic of the cellar cutaway (run-map.md
## "Navigation" and "Presentation"), kept apart from drawing so it can be
## unit tested: which reachable chamber is selected, how left and right move
## between them, what a tap or click at a point hits, and how far the
## lantern reveals the cellars.
##
## Usage:
## [codeblock]
## var cursor := CutawayCursor.new(plan)
## cursor.set_reachable(flow.reachable_nodes(), hero_x)
## cursor.cycle(1)                      # next chamber to the right
## var n: MapNode = cursor.selected()
## var hit: MapNode = cursor.hit(Vector2(120, 300), 10.0)
## [/codeblock]

## Visibility tiers of a chamber.
enum Tier { CURRENT, VISITED, PASSED, LIT, DARK }

## Default number of rows below the hero the lantern reveals.
const LANTERN_ROWS: int = 2

var _plan: CutawayLayout
var _reachable: Array[MapNode] = []
var _index: int = -1


func _init(plan: CutawayLayout) -> void:
	_plan = plan


## Replaces the reachable chambers (sorted left to right) and selects the
## one nearest [param from_x] horizontally (the hero's position).
func set_reachable(nodes: Array[MapNode], from_x: float) -> void:
	_reachable = nodes.duplicate()
	_reachable.sort_custom(func(a: MapNode, b: MapNode) -> bool: return _cx(a) < _cx(b))
	_index = -1
	var best: float = INF
	for i: int in _reachable.size():
		var d: float = absf(_cx(_reachable[i]) - from_x)
		if d < best - 0.001:
			best = d
			_index = i


## Reachable chambers, left to right.
func reachable() -> Array[MapNode]:
	return _reachable


## The selected reachable node, or null.
func selected() -> MapNode:
	return _reachable[_index] if _index >= 0 and _index < _reachable.size() else null


## Index of the selection among [method reachable] (-1 for none).
func selected_index() -> int:
	return _index


## Moves the selection [param dir] steps (wrapping); returns the new selection.
func cycle(dir: int) -> MapNode:
	if _reachable.is_empty():
		return null
	_index = wrapi(_index + dir, 0, _reachable.size()) if _index >= 0 else (0 if dir > 0 else _reachable.size() - 1)
	return selected()


## Selects [param node] when it is reachable. Returns true on success.
func select(node: MapNode) -> bool:
	var i: int = _reachable.find(node)
	if i < 0:
		return false
	_index = i
	return true


## True when [param node] is one of the reachable chambers.
func is_reachable(node: MapNode) -> bool:
	return node != null and _reachable.has(node)


## Clears the reachable set (while walking or routing).
func clear() -> void:
	_reachable.clear()
	_index = -1


## The node whose chamber contains [param world_pos], grown by [param pad]
## px on every side (generous touch targets). When grown rectangles
## overlap, the chamber whose centre is nearest wins. Null on rock.
func hit(world_pos: Vector2, pad: float) -> MapNode:
	var best: MapNode = null
	var best_d: float = INF
	for c: CutawayLayout.Chamber in _plan.chambers.values():
		if c.node == null:
			continue
		if c.rect.grow(pad).has_point(world_pos):
			var d: float = c.centre().distance_squared_to(world_pos)
			if d < best_d:
				best_d = d
				best = c.node
	return best


## The visibility tier of [param node] for a hero in [param current_id]
## ("" on the landing) who has entered [param visited], with a lantern
## reaching [param lantern_rows] rows below the hero.
static func tier(node: MapNode, current_id: String, current_row: int, visited: Array[String], lantern_rows: int = LANTERN_ROWS) -> Tier:
	var id: String = node.id()
	if id == current_id:
		return Tier.CURRENT
	if visited.has(id):
		return Tier.VISITED
	if node.row <= current_row:
		return Tier.PASSED
	if node.row <= current_row + lantern_rows:
		return Tier.LIT
	return Tier.DARK


## True when the chamber's type may be shown: everything the lantern has
## reached, and always the boss lair and the Final Hand (the act's goal).
static func type_known(node: MapNode, t: Tier) -> bool:
	if node.type == MapNode.BOSS or node.type == MapNode.FINAL:
		return true
	return t != Tier.DARK


func _cx(n: MapNode) -> float:
	var c: CutawayLayout.Chamber = _plan.chamber(n.id())
	return c.centre().x if c != null else 0.0
