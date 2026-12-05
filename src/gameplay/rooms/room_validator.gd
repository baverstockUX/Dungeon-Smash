class_name RoomValidator
extends RefCounted
## Checks a room against the platform grammar of rooms-and-floors.md
## (Acceptance Criterion 5) and the authoring rules of architecture section 7
## stage 1. Pure: works on a [RoomLayout] and the room's rooms.json entry.
##
## [param grammar] is [code]balance.rooms.grammar[/code]. Every problem is one
## human-readable line; an empty result means the room passes.
## Row distances are measured surface to surface: a walkable surface is the
## row of the solid or one-way tile an actor stands on.

## The size class of a room width: "S", "M", "L" or "boss".
static func size_class(kind: String, width: int, widths: Dictionary) -> String:
	if kind == "boss":
		return "boss"
	if width <= int(widths.get("S", 40)):
		return "S"
	if width <= int(widths.get("M", 60)):
		return "M"
	return "L"


## Every grammar problem in [param layout] built from [param room].
static func validate(layout: RoomLayout, room: Dictionary, grammar: Dictionary, size_widths: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = layout.errors.duplicate()
	if layout.width == 0:
		return out
	var kind: String = str(room.get("kind", "fight"))
	var size: String = size_class(kind, layout.width, size_widths)
	_check_dimensions(layout, kind, grammar, out)
	_check_doors(layout, kind, out)
	_check_floor(layout, grammar, out)
	_check_platforms(layout, grammar, out)
	_check_headroom(layout, grammar, out)
	_check_markers(layout, kind, size, grammar, out)
	_check_waves(layout, room, out)
	_check_counts(layout, size, grammar, out)
	_check_route(layout, grammar, out)
	return out


static func _check_dimensions(layout: RoomLayout, kind: String, grammar: Dictionary, out: PackedStringArray) -> void:
	var height: int = int(grammar.get("height", 22))
	if layout.height != height:
		out.append("height %d, expected %d" % [layout.height, height])
	var widths: Dictionary = grammar.get("widths", {})
	var allowed: Array = widths.get(kind, [])
	if not allowed.is_empty():
		var ok: bool = false
		for w: Variant in allowed:
			ok = ok or int(w) == layout.width
		if not ok:
			out.append("width %d not allowed for %s rooms %s" % [layout.width, kind, str(allowed)])


static func _check_doors(layout: RoomLayout, kind: String, out: PackedStringArray) -> void:
	if kind != "boss" and layout.exit_cells.is_empty():
		out.append("no exit door")
	for c: Vector2i in layout.exit_cells:
		if c.x != 0 and c.x != layout.width - 1:
			out.append("exit cell %s is not on a side wall" % str(c))
			break
	for c: Vector2i in layout.entry_cells:
		if c.x != 0 and c.x != layout.width - 1:
			out.append("entry cell %s is not on a side wall" % str(c))
			break


static func _check_floor(layout: RoomLayout, grammar: Dictionary, out: PackedStringArray) -> void:
	if layout.player_spawn.y < 0:
		return
	var ground: int = layout.player_spawn.y + 1
	var walkable: int = 0
	for x: int in layout.width:
		if layout.is_solid(Vector2i(x, ground)) and not layout.is_solid(Vector2i(x, ground - 1)):
			walkable += 1
	var coverage: float = float(walkable) / float(layout.width)
	var need: float = float(grammar.get("floor_coverage_min", 0.6))
	if coverage < need:
		out.append("floor coverage %.2f below %.2f" % [coverage, need])


static func _check_platforms(layout: RoomLayout, grammar: Dictionary, out: PackedStringArray) -> void:
	var w_range: Array = grammar.get("oneway_width", [4, 12])
	var top_row: int = int(grammar.get("highest_platform_row", 7))
	for run: Dictionary in _oneway_runs(layout):
		var row: int = run["row"]
		var length: int = run["length"]
		if length < int(w_range[0]) or length > int(w_range[1]):
			out.append("one-way platform at row %d col %d is %d wide (allowed %s)" % [row, run["x"], length, str(w_range)])
		if row < top_row:
			out.append("one-way platform at row %d is above row %d" % [row, top_row])


## Horizontal runs of one-way tiles: [{"row", "x", "length"}].
static func _oneway_runs(layout: RoomLayout) -> Array[Dictionary]:
	var runs: Array[Dictionary] = []
	for y: int in layout.height:
		var start: int = -1
		for x: int in layout.width + 1:
			var on: bool = x < layout.width and layout.is_oneway(Vector2i(x, y))
			if on and start < 0:
				start = x
			elif not on and start >= 0:
				runs.append({"row": y, "x": start, "length": x - start})
				start = -1
	return runs


## Headroom above every walkable surface (ceiling row 0 is exempt for solids,
## so Tier 2 platforms on row 7 remain legal as the GDD allows).
static func _check_headroom(layout: RoomLayout, grammar: Dictionary, out: PackedStringArray) -> void:
	var need_solid: int = int(grammar.get("headroom_solid", 8))
	var need_oneway: int = int(grammar.get("headroom_oneway", 5))
	var need_stack: int = int(grammar.get("oneway_spacing", 5))
	var reported: Dictionary = {}
	for y: int in range(1, layout.height):
		for x: int in range(1, layout.width - 1):
			var surface := Vector2i(x, y)
			var surf_kind: StringName = layout.tile_at(surface)
			if surf_kind != RoomLayout.TILE_SOLID and surf_kind != RoomLayout.TILE_ONEWAY:
				continue
			if layout.tile_at(surface + Vector2i.UP) != RoomLayout.TILE_AIR and layout.tile_at(surface + Vector2i.UP) != RoomLayout.TILE_WATER:
				continue
			for above: int in range(y - 1, -1, -1):
				var k: StringName = layout.tile_at(Vector2i(x, above))
				if k == RoomLayout.TILE_AIR or k == RoomLayout.TILE_WATER:
					continue
				var gap: int = y - above
				var key := Vector2i(y, above)
				if k == RoomLayout.TILE_SOLID and above > 0 and gap < need_solid and not reported.has(key):
					reported[key] = true
					out.append("headroom %d under solid row %d above surface row %d (col %d), need %d" % [gap, above, y, x, need_solid])
				elif k == RoomLayout.TILE_ONEWAY:
					var need: int = need_stack if surf_kind == RoomLayout.TILE_ONEWAY else need_oneway
					if gap < need and not reported.has(key):
						reported[key] = true
						out.append("headroom %d under one-way row %d above surface row %d (col %d), need %d" % [gap, above, y, x, need])
				break


static func _check_markers(layout: RoomLayout, kind: String, size: String, grammar: Dictionary, out: PackedStringArray) -> void:
	var mins: Dictionary = grammar.get("spawn_markers_min", {})
	var need: int = int(mins.get(size, 0))
	if layout.spawn_markers.size() < need:
		out.append("%d spawn markers, need %d for size %s" % [layout.spawn_markers.size(), need, size])
	if kind == "boss":
		return
	var half: int = layout.width >> 1
	var left: int = 0
	var right: int = 0
	var elevated: int = 0
	for m: Dictionary in layout.spawn_markers:
		var cell: Vector2i = m["cell"]
		if m["kind"] == RoomLayout.SPAWN_FLOOR:
			if cell.x < half:
				left += 1
			else:
				right += 1
		elif m["kind"] == RoomLayout.SPAWN_ELEVATED:
			elevated += 1
	var per_half: int = int(grammar.get("floor_markers_per_half", 2))
	if left < per_half or right < per_half:
		out.append("floor markers per half %d / %d, need %d" % [left, right, per_half])
	if elevated < int(grammar.get("elevated_markers_min", 1)):
		out.append("no elevated spawn marker")


static func _check_waves(layout: RoomLayout, room: Dictionary, out: PackedStringArray) -> void:
	var groups: PackedStringArray = layout.spawn_groups()
	for w: Variant in room.get("waves", []):
		if not (w is Dictionary):
			continue
		for s: Variant in w.get("spawns", []):
			if not (s is Dictionary):
				continue
			var p: String = str(s.get("spawn_point", ""))
			if p != "" and p != "any" and not groups.has(p):
				out.append("wave spawn_point \"%s\" has no marker" % p)


static func _check_counts(layout: RoomLayout, size: String, grammar: Dictionary, out: PackedStringArray) -> void:
	var hz_max: int = int(grammar.get("hazards_max", {}).get(size, 4))
	if layout.hazards.size() > hz_max:
		out.append("%d hazards, at most %d for size %s" % [layout.hazards.size(), hz_max, size])
	var lights_max: int = int(grammar.get("lights_max", 6))
	if layout.lights.size() > lights_max:
		out.append("%d lights, at most %d" % [layout.lights.size(), lights_max])
	var screens: float = maxf(1.0, float(layout.width) / 40.0)
	var decor_max: int = int(ceil(float(grammar.get("decor_per_screen_max", 6)) * screens))
	if layout.decor.size() > decor_max:
		out.append("%d decorations, at most %d" % [layout.decor.size(), decor_max])
	for h: Dictionary in layout.hazards:
		var first: Vector2i = h["cells"][0]
		if h["hazard_id"] == "spikes" or h["hazard_id"] == "mould":
			if not layout.is_solid(first + Vector2i.DOWN):
				out.append("%s at %s is not on solid ground" % [h["hazard_id"], str(first)])


## Walk-and-jump reachability from the player spawn to the exit, using the
## mandatory limits (single-jump step-up and gap). Ceilings are ignored.
static func _check_route(layout: RoomLayout, grammar: Dictionary, out: PackedStringArray) -> void:
	if layout.player_spawn.y < 0 or layout.exit_cells.is_empty():
		return
	var segments: Array[Dictionary] = surface_segments(layout)
	var start: int = _segment_of(segments, layout.player_spawn)
	if start < 0:
		out.append("player spawn is not on a walkable surface")
		return
	var reach: Dictionary = reachable(segments, start, int(grammar.get("max_step_up", 6)), int(grammar.get("max_gap", 8)), layout)
	for c: Vector2i in layout.exit_cells:
		var seg: int = _segment_of(segments, c)
		if seg >= 0 and reach.has(seg):
			return
	out.append("exit is not reachable from the player spawn within step-up %s and gap %s" % [grammar.get("max_step_up", 6), grammar.get("max_gap", 8)])


## Walkable surface segments: {"row": standing row, "x0", "x1"} (inclusive).
static func surface_segments(layout: RoomLayout) -> Array[Dictionary]:
	var segs: Array[Dictionary] = []
	for y: int in layout.height:
		var start: int = -1
		for x: int in layout.width + 1:
			var ok: bool = x < layout.width and _standable(layout, Vector2i(x, y))
			if ok and start < 0:
				start = x
			elif not ok and start >= 0:
				segs.append({"row": y, "x0": start, "x1": x - 1})
				start = -1
	return segs


static func _standable(layout: RoomLayout, cell: Vector2i) -> bool:
	if layout.is_standable(cell):
		return true
	# Wading: the bottom of a water channel.
	return layout.is_water(cell) and layout.is_solid(cell + Vector2i.DOWN)


static func _segment_of(segments: Array[Dictionary], cell: Vector2i) -> int:
	for i: int in segments.size():
		var s: Dictionary = segments[i]
		if s["row"] == cell.y and cell.x >= s["x0"] and cell.x <= s["x1"]:
			return i
	return -1


## Indices of segments reachable from [param start]: up to [param step_up] rows
## higher across at most [param gap] columns; any drop across the same gap.
## With [param layout], solid columns between two segments must also be
## cleared within the step-up.
static func reachable(segments: Array[Dictionary], start: int, step_up: int, gap: int, layout: RoomLayout = null) -> Dictionary:
	var seen: Dictionary = {start: true}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var a: Dictionary = segments[queue.pop_front()]
		for j: int in segments.size():
			if seen.has(j):
				continue
			var b: Dictionary = segments[j]
			var rise: int = a["row"] - b["row"]
			if rise > step_up:
				continue
			var dx: int = maxi(0, maxi(b["x0"] - a["x1"], a["x0"] - b["x1"]))
			# Water-to-ground transitions inside a channel are adjacent (dx 0 or 1).
			if dx - 1 > gap:
				continue
			if layout != null and _blocked(layout, a, b, step_up):
				continue
			seen[j] = true
			queue.append(j)
	return seen


## True when a solid stack between [param a] and [param b] is taller than the step-up.
static func _blocked(layout: RoomLayout, a: Dictionary, b: Dictionary, step_up: int) -> bool:
	var lo: int = mini(a["x1"], b["x1"]) + 1
	var hi: int = maxi(a["x0"], b["x0"]) - 1
	if a["x1"] < b["x0"]:
		lo = a["x1"] + 1
		hi = b["x0"] - 1
	elif b["x1"] < a["x0"]:
		lo = b["x1"] + 1
		hi = a["x0"] - 1
	else:
		return false
	var row: int = a["row"]
	for x: int in range(lo, hi + 1):
		var r: int = row
		while r >= 0 and layout.is_solid(Vector2i(x, r)):
			r -= 1
		if row - r > step_up:
			return true
	return false
