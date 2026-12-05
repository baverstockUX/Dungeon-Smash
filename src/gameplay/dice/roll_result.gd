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
## +1 advantage, -1 disadvantage, 0 a single die (R7, after cancelling).
var advantage: int = 0
## Lowest natural that crits for an attack roll (F3); 0 for other kinds.
var crit_min: int = 0
## True when fumble pity (R5) redrew this attack roll.
var pity_redrawn: bool = false
## Names of the advantage or disadvantage sources that applied (R10 display).
var advantage_sources: PackedStringArray = []


## Natural plus modifiers.
func total() -> int:
	return natural + modifier


## True when this attack crit inside a widened range (shown as "CRIT (18)").
func is_widened_crit() -> bool:
	return is_crit and kind == &"attack" and crit_min > 0 and natural < 20 and dice.size() > 0
