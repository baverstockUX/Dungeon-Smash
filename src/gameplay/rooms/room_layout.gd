class_name RoomLayout
extends RefCounted
## A parsed room: tile kinds per cell plus typed marker lists (architecture
## section 7, stage 2; ADR-0007). Pure data with no nodes, built by
## [RoomParser] and read by [RoomBuilder], [RoomValidator] and the combat room.
##
## Grid coordinates are (column, row) with row 0 at the ceiling. A cell's
## pixel rectangle is [code]cell * TILE_PX[/code]; markers that stand on the
## ground use [method feet_px] (the bottom centre of the cell), because every
## actor's origin is at its feet.

## Tile size in pixels (art bible 6, 16 x 16 px tiles).
const TILE_PX: int = 16

const TILE_AIR: StringName = &"air"
const TILE_SOLID: StringName = &"solid"
const TILE_ONEWAY: StringName = &"oneway"
const TILE_WATER: StringName = &"water"

const SPAWN_FLOOR: StringName = &"floor"
const SPAWN_ELEVATED: StringName = &"elevated"
const SPAWN_AIR: StringName = &"air"

## Room id from rooms.json.
var id: String = ""
## Grid width and height in tiles.
var width: int = 0
var height: int = 0
## Every non-air cell: Vector2i -> TILE_SOLID, TILE_ONEWAY or TILE_WATER.
var cells: Dictionary[Vector2i, StringName] = {}
## The player spawn cell, or (-1, -1) when the grid has none.
var player_spawn: Vector2i = Vector2i(-1, -1)
## Cells of the entry door opening (legend marker "entry").
var entry_cells: Array[Vector2i] = []
## Cells of the exit door opening (legend marker "exit").
var exit_cells: Array[Vector2i] = []
## Spawn markers: {"cell": Vector2i, "group": String, "kind": StringName}.
var spawn_markers: Array[Dictionary] = []
## Hazard instances: {"hazard_id": String, "cells": Array[Vector2i]} where the
## cells are one horizontal run of the same hazard character.
var hazards: Array[Dictionary] = []
## Light markers: {"cell": Vector2i, "light_id": String}.
var lights: Array[Dictionary] = []
## Decoration markers: {"cell": Vector2i, "decor_id": String}.
var decor: Array[Dictionary] = []
## True when the grid was mirrored left to right while parsing.
var flipped: bool = false
## Parse problems; an empty list means the layout is usable.
var errors: PackedStringArray = PackedStringArray()


## True when [param cell] is inside the grid.
func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


## The tile kind at [param cell]. Cells outside the grid count as solid, so
## edge checks never walk off the room.
func tile_at(cell: Vector2i) -> StringName:
	if not has_cell(cell):
		return TILE_SOLID
	return cells.get(cell, TILE_AIR)


func is_solid(cell: Vector2i) -> bool:
	return tile_at(cell) == TILE_SOLID


func is_oneway(cell: Vector2i) -> bool:
	return tile_at(cell) == TILE_ONEWAY


func is_water(cell: Vector2i) -> bool:
	return tile_at(cell) == TILE_WATER


## True when an actor can stand with its feet on top of [param cell]'s floor:
## the cell is open and the one below is solid or a one-way platform.
func is_standable(cell: Vector2i) -> bool:
	var here: StringName = tile_at(cell)
	if here == TILE_SOLID or here == TILE_ONEWAY:
		return false
	var below: StringName = tile_at(cell + Vector2i.DOWN)
	return below == TILE_SOLID or below == TILE_ONEWAY


## Top-left pixel of [param cell].
func cell_px(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE_PX)


## Bottom centre of [param cell] in pixels: where an actor's feet go.
func feet_px(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * TILE_PX, (cell.y + 1) * TILE_PX)


## Centre of [param cell] in pixels.
func centre_px(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * TILE_PX, (cell.y + 0.5) * TILE_PX)


## The room rectangle in pixels (origin at the top-left of cell (0, 0)).
func bounds_px() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(width * TILE_PX, height * TILE_PX))


## Spawn markers in [param group]; every marker when the group is "" or "any".
func spawn_points(group: String = "") -> Array[Dictionary]:
	if group == "" or group == "any":
		return spawn_markers.duplicate()
	var out: Array[Dictionary] = []
	for m: Dictionary in spawn_markers:
		if m["group"] == group:
			out.append(m)
	return out


## The distinct spawn groups present, sorted.
func spawn_groups() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for m: Dictionary in spawn_markers:
		if not out.has(m["group"]):
			out.append(m["group"])
	out.sort()
	return out


## Pixel centres of every hazard instance (used to keep spawns clear of them).
func hazard_centres_px() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for h: Dictionary in hazards:
		var run: Array = h["cells"]
		var first: Vector2i = run[0]
		var last: Vector2i = run[run.size() - 1]
		out.append((centre_px(first) + centre_px(last)) * 0.5)
	return out


## Count of cells of [param kind].
func count_tiles(kind: StringName) -> int:
	var n: int = 0
	for c: Vector2i in cells:
		if cells[c] == kind:
			n += 1
	return n
