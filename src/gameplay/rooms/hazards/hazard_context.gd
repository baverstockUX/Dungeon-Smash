class_name HazardContext
extends RefCounted
## What every hazard node needs from the room, injected by the combat room so
## hazards never read autoloads (control manifest rule 20 for views too).

## Rolls the saving throws (d20-resolution.md R6).
var d20: D20 = null
## func(stat: StringName) -> int: the player's effective stat for a save.
var stat_lookup: Callable = Callable()
## func(result: RollResult) -> void: shows the roll to the rest of the game.
var on_roll: Callable = Callable()
## func(duration_s: float) -> void: requests hit-stop.
var on_hit_stop: Callable = Callable()
## func(amplitude: float, duration_s: float) -> void: requests a camera shake.
var on_shake: Callable = Callable()
## func(cue: StringName) -> void: plays a sound cue.
var on_sfx: Callable = Callable()
## Cosmetic randomness only (rattles, debris).
var cosmetic: RandomNumberGenerator = null
## The room tileset, for hazard sprites.
var tiles: RoomTileset = null
## The room's layout, for floor lookups.
var layout: RoomLayout = null


## The player's stat value, 0 when no lookup is wired.
func stat(stat_name: StringName) -> int:
	return int(stat_lookup.call(stat_name)) if stat_lookup.is_valid() else 0
