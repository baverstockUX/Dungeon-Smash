class_name MapNode
extends RefCounted
## One node of an act map (run-map.md): its row and position in the row,
## type, edges to the next row and generated content.
##
## Usage:
## [codeblock]
## var n := MapNode.new(1, 2, 0)   # act 1, row 2, leftmost
## n.type = MapNode.FIGHT
## [/codeblock]

const FIGHT: StringName = &"fight"
const ELITE: StringName = &"elite"
const EVENT: StringName = &"event"
const MERCHANT: StringName = &"merchant"
const HEARTH: StringName = &"hearth"
const TREASURE: StringName = &"treasure"
const BOSS: StringName = &"boss"
## The Final Hand above the Act 3 boss (hands_won 3, run-map.md Act Transitions).
const FINAL: StringName = &"final"
## Every node type.
const TYPES: Array[StringName] = [FIGHT, ELITE, EVENT, MERCHANT, HEARTH, TREASURE, BOSS, FINAL]
## Types fought in a combat room (V6 counts FIGHT and ELITE).
const COMBAT_TYPES: Array[StringName] = [FIGHT, ELITE, BOSS, FINAL]

## Act number, 1 to 3.
var act: int
## Row, 1 to 7; the boss row is rows + 1, the Final Hand rows + 2.
var row: int
## Position in the row, 0 = leftmost.
var index: int
## One of [constant TYPES].
var type: StringName = FIGHT
## Indices of children in the next row, ascending.
var children: Array[int] = []
## Indices of parents in the previous row, ascending.
var parents: Array[int] = []
## Map-space position (pixels, row 1 at the bottom).
var pos: Vector2 = Vector2.ZERO
## Locked by a Tale pin (never redrawn by repair).
var pinned: bool = false
## Generated content: room_seed, event_id, boss_id, relic_id, tale_pin ...
var content: Dictionary = {}


func _init(p_act: int = 1, p_row: int = 1, p_index: int = 0) -> void:
	act = p_act
	row = p_row
	index = p_index


## Stable id, e.g. "a1r3n2" (act 1, row 3, index 2).
func id() -> String:
	return "a%dr%dn%d" % [act, row, index]


## True for node types played in the combat room scene.
func is_combat() -> bool:
	return COMBAT_TYPES.has(type)


## Plain-data snapshot (tests and debug).
func to_dict() -> Dictionary:
	return {"id": id(), "type": String(type), "children": children.duplicate(), "content": content.duplicate(true), "pinned": pinned}
