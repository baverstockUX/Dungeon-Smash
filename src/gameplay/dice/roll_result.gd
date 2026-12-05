class_name RollResult
extends RefCounted
## The outcome of one d20 roll (d20-resolution.md). CONTRACT: other modules
## (HUD, roll panel, events) read these fields; add, never rename.

## &"attack", &"check", &"save", &"fortune".
var kind: StringName = &"check"
## The die face, 1 to 20 (the kept die when rolled with advantage).
var natural: int = 10
## Every die rolled (two with advantage or disadvantage), in order.
var dice: Array[int] = []
## Sum of modifiers added to the natural roll.
var modifier: int = 0
## Human-readable modifier sources: [{"label": "Might", "value": 2}].
var modifier_parts: Array[Dictionary] = []
## Difficulty class for checks and saves (0 for attacks).
var dc: int = 0
## &"might", &"finesse", &"wits", &"charm" or &"" for attacks.
var stat: StringName = &""
var success: bool = false
var is_crit: bool = false
var is_fumble: bool = false
## Chance of success shown to the player before the roll, 0.0 to 1.0.
var chance: float = 0.0
## True once a Luck token rerolled this result.
var rerolled: bool = false


func total() -> int:
	return natural + modifier
