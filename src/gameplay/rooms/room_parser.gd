class_name RoomParser
extends RefCounted
## Parses a rooms.json entry's ASCII [code]grid[/code] into a [RoomLayout]
## (architecture section 7 stage 2, ADR-0007). Pure: no nodes, no file I/O.
##
## The shared legend below mirrors the [code]legend[/code] block at the top of
## data/rooms.json (GameDb keeps only the room list, so the shared legend is
## restated here). A room's own [code]legend[/code] map overrides or extends it
## character by character.
## [codeblock]
## var layout: RoomLayout = RoomParser.parse(db.room("a1_fight_cask_hall"))
## if not layout.errors.is_empty(): push_error(layout.errors)
## [/codeblock]

## Shared legend: character -> {"tile", "marker", and the marker's id field}.
const DEFAULT_LEGEND: Dictionary = {
	"#": {"tile": "solid"},
	"=": {"tile": "oneway"},
	".": {"tile": "air"},
	"~": {"tile": "water"},
	"P": {"tile": "air", "marker": "player_spawn"},
	"I": {"tile": "air", "marker": "entry"},
	"D": {"tile": "air", "marker": "exit"},
	"^": {"tile": "air", "marker": "hazard", "hazard_id": "spikes"},
	"B": {"tile": "air", "marker": "hazard", "hazard_id": "barrel_rack"},
	"m": {"tile": "air", "marker": "hazard", "hazard_id": "mould"},
	"L": {"tile": "air", "marker": "light", "light_id": "candle"},
	"b": {"tile": "air", "marker": "decor", "decor_id": "bottles"},
	"c": {"tile": "air", "marker": "decor", "decor_id": "cobweb"},
	"k": {"tile": "air", "marker": "decor", "decor_id": "cask"},
	"1": {"tile": "air", "marker": "spawn", "spawn_point": "1"},
	"2": {"tile": "air", "marker": "spawn", "spawn_point": "2"},
	"3": {"tile": "air", "marker": "spawn", "spawn_point": "3"},
	"4": {"tile": "air", "marker": "spawn", "spawn_point": "4"},
	"5": {"tile": "air", "marker": "spawn", "spawn_point": "5"},
	"6": {"tile": "air", "marker": "spawn", "spawn_point": "6"},
	"7": {"tile": "air", "marker": "spawn", "spawn_point": "7"},
	"8": {"tile": "air", "marker": "spawn", "spawn_point": "8"},
	"9": {"tile": "air", "marker": "spawn", "spawn_point": "9"},
}

const _TILE_KINDS: Dictionary = {
	"air": RoomLayout.TILE_AIR, "solid": RoomLayout.TILE_SOLID,
	"oneway": RoomLayout.TILE_ONEWAY, "water": RoomLayout.TILE_WATER,
}


## Parses [param room] (a rooms.json entry). [param flip] mirrors the grid left
## to right (the GDD's [code]flipped[/code] variant). Problems are listed in
## [member RoomLayout.errors]; the layout is still filled as far as possible.
static func parse(room: Dictionary, flip: bool = false, base_legend: Dictionary = DEFAULT_LEGEND) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = str(room.get("id", ""))
	layout.flipped = flip
	var legend: Dictionary = base_legend.duplicate()
	var own: Variant = room.get("legend", {})
	if own is Dictionary:
		legend.merge(own, true)
	var grid_v: Variant = room.get("grid", [])
	var grid: Array = grid_v if grid_v is Array else []
	if grid.is_empty():
		layout.errors.append("grid is empty")
		return layout
	layout.height = grid.size()
	layout.width = str(grid[0]).length()
	var players: int = 0
	for y: int in grid.size():
		var line: String = str(grid[y])
		if line.length() != layout.width:
			layout.errors.append("row %d is %d wide, expected %d" % [y, line.length(), layout.width])
		if flip:
			line = line.reverse()
		for x: int in mini(line.length(), layout.width):
			var ch: String = line[x]
			if not legend.has(ch):
				layout.errors.append("unknown character '%s' at (%d, %d)" % [ch, x, y])
				continue
			var def: Dictionary = legend[ch]
			var cell := Vector2i(x, y)
			var kind: StringName = _TILE_KINDS.get(str(def.get("tile", "air")), RoomLayout.TILE_AIR)
			if kind != RoomLayout.TILE_AIR:
				layout.cells[cell] = kind
			if _add_marker(layout, cell, def):
				players += 1
	if players == 0:
		layout.errors.append("no player spawn")
	elif players > 1:
		layout.errors.append("%d player spawns, expected exactly one" % players)
	_classify_spawns(layout)
	_group_hazards(layout, grid, legend, flip)
	return layout


## Adds the marker in [param def] at [param cell]; returns true for a player spawn.
static func _add_marker(layout: RoomLayout, cell: Vector2i, def: Dictionary) -> bool:
	match str(def.get("marker", "")):
		"player_spawn":
			layout.player_spawn = cell
			return true
		"entry":
			layout.entry_cells.append(cell)
		"exit":
			layout.exit_cells.append(cell)
		"spawn":
			layout.spawn_markers.append({"cell": cell, "group": str(def.get("spawn_point", "")), "kind": RoomLayout.SPAWN_AIR})
		"light":
			layout.lights.append({"cell": cell, "light_id": str(def.get("light_id", "candle"))})
		"decor":
			layout.decor.append({"cell": cell, "decor_id": str(def.get("decor_id", ""))})
	return false


## Floor marker: stands on the ground (the solid row of the room floor);
## elevated: stands on anything higher; air: nothing directly below.
static func _classify_spawns(layout: RoomLayout) -> void:
	var ground_row: int = _ground_row(layout)
	for m: Dictionary in layout.spawn_markers:
		var cell: Vector2i = m["cell"]
		if layout.is_standable(cell):
			m["kind"] = RoomLayout.SPAWN_FLOOR if cell.y + 1 >= ground_row else RoomLayout.SPAWN_ELEVATED
		else:
			m["kind"] = RoomLayout.SPAWN_AIR


## The highest row that is solid across most of the room's bottom: the floor.
## Rooms are authored with the floor surface on the row the player spawns on.
static func _ground_row(layout: RoomLayout) -> int:
	if layout.player_spawn.y >= 0:
		return layout.player_spawn.y + 1
	return layout.height - 2


## Groups hazard characters into horizontal runs of the same character.
static func _group_hazards(layout: RoomLayout, grid: Array, legend: Dictionary, flip: bool) -> void:
	for y: int in grid.size():
		var line: String = str(grid[y])
		if flip:
			line = line.reverse()
		var run: Array[Vector2i] = []
		var run_char: String = ""
		for x: int in line.length() + 1:
			var ch: String = line[x] if x < line.length() else ""
			var is_hazard: bool = ch != "" and legend.has(ch) and str(legend[ch].get("marker", "")) == "hazard"
			if is_hazard and ch == run_char:
				run.append(Vector2i(x, y))
				continue
			if not run.is_empty():
				layout.hazards.append({"hazard_id": str(legend[run_char].get("hazard_id", "")), "cells": run})
			run = []
			run_char = ""
			if is_hazard:
				run_char = ch
				run.append(Vector2i(x, y))
