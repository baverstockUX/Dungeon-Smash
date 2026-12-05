class_name SpawnSelector
extends RefCounted
## Chooses the spawn marker for one enemy (rooms-and-floors.md rule 6 and the
## spawn edge cases). Pure; the draw among equally good markers uses the
## injected stream.
##
## Order: markers of the requested group (all markers when the group has none),
## minus markers within [code]hazard_px[/code] of a hazard (if that removes all,
## the hazard filter is dropped), then markers at least [code]min_px[/code] from
## the player (if none, the farthest marker), preferring markers within
## [code]edge_px[/code] of the camera's left or right edge or off screen, and
## markers not used by the last [member memory] spawns.

var _streams: RngStreams
var _stream: StringName
var min_px: float
var hazard_px: float
var edge_px: float
## How many recent picks to avoid repeating while other markers qualify.
var memory: int = 2
var _recent: Array[Vector2] = []


func _init(streams: RngStreams, stream: StringName, p_min_px: float, p_hazard_px: float, p_edge_px: float) -> void:
	_streams = streams
	_stream = stream
	min_px = p_min_px
	hazard_px = p_hazard_px
	edge_px = p_edge_px


## Picks a marker. [param markers]: [{"pos": Vector2, "group": String, ...}].
## Returns {} only when [param markers] is empty.
func choose(markers: Array[Dictionary], group: String, player_pos: Vector2, hazards: Array[Vector2], view: Rect2) -> Dictionary:
	if markers.is_empty():
		return {}
	var pool: Array[Dictionary] = []
	if group != "" and group != "any":
		for m: Dictionary in markers:
			if m["group"] == group:
				pool.append(m)
	if pool.is_empty():
		pool = markers.duplicate()
	var safe: Array[Dictionary] = []
	for m: Dictionary in pool:
		if not _near_hazard(m["pos"], hazards):
			safe.append(m)
	if safe.is_empty():
		safe = pool
	var far: Array[Dictionary] = []
	for m: Dictionary in safe:
		if (m["pos"] as Vector2).distance_to(player_pos) >= min_px:
			far.append(m)
	if far.is_empty():
		return _remember(_farthest(safe, player_pos))
	var edge: Array[Dictionary] = []
	for m: Dictionary in far:
		if _near_edge(m["pos"], view):
			edge.append(m)
	var final: Array[Dictionary] = edge if not edge.is_empty() else far
	var fresh: Array[Dictionary] = []
	for m: Dictionary in final:
		if not _recent.has(m["pos"]):
			fresh.append(m)
	if not fresh.is_empty():
		final = fresh
	return _remember(final[_streams.range_int(_stream, 0, final.size() - 1)])


func _remember(m: Dictionary) -> Dictionary:
	_recent.append(m["pos"])
	while _recent.size() > memory:
		_recent.pop_front()
	return m


func _near_hazard(pos: Vector2, hazards: Array[Vector2]) -> bool:
	for h: Vector2 in hazards:
		if pos.distance_to(h) < hazard_px:
			return true
	return false


func _near_edge(pos: Vector2, view: Rect2) -> bool:
	if view.size == Vector2.ZERO:
		return false
	if pos.x < view.position.x or pos.x > view.end.x:
		return true
	return pos.x - view.position.x <= edge_px or view.end.x - pos.x <= edge_px


static func _farthest(markers: Array[Dictionary], player_pos: Vector2) -> Dictionary:
	var best: Dictionary = markers[0]
	var best_d: float = -1.0
	for m: Dictionary in markers:
		var d: float = (m["pos"] as Vector2).distance_to(player_pos)
		if d > best_d:
			best_d = d
			best = m
	return best
