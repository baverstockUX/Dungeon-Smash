class_name ConsumableBuffs
extends RefCounted
## Timed buffs from belt consumables (run-economy.md Consumables): the
## [code]buff[/code] effect of consumables.json, e.g. the Mana Tonic's +50%
## mana regeneration for 10 s and the Flagon Ale's "tipsy" -10% run speed
## for 20 s. A buff of the same id never stacks: drinking again refreshes it.
##
## Each buff id adds its value (percent) to one stat, named by
## [code]balance.economy.belt.buff_stats[/code] (buff id -> stat). The combat
## room ticks this and applies [method pct] to the player.
##
## [codeblock]
## var buffs := ConsumableBuffs.new(db.balance_value("economy", "belt.buff_stats", {}))
## buffs.add("tipsy", -10, 20)
## var speed_mult: float = 1.0 + buffs.pct(ConsumableBuffs.RUN_SPEED) / 100.0
## [/codeblock]

## Emitted when a buff runs out (for the "wears off" status line).
signal expired(id: String)

const MANA_REGEN: String = "mana_regen_pct"
const RUN_SPEED: String = "run_speed_pct"

var _stats: Dictionary = {}
## id -> {"value": float, "left": float}
var _active: Dictionary = {}


## [param buff_stats] maps buff id to the stat it modifies.
func _init(buff_stats: Dictionary = {}) -> void:
	_stats = buff_stats


## Starts (or refreshes) buff [param id] at [param value] percent for
## [param seconds]. Non-positive durations are ignored.
func add(id: String, value: float, seconds: float) -> void:
	if seconds <= 0.0 or id.is_empty():
		return
	_active[id] = {"value": value, "left": seconds}


## Starts the buff described by a consumable effect or realtime intent
## [code]{"type": "buff", "id", "value", "seconds"}[/code].
func add_intent(intent: Dictionary) -> void:
	add(str(intent.get("id", "")), float(intent.get("value", 0.0)), float(intent.get("seconds", 0.0)))


## Advances every buff by [param dt] seconds. Returns true when one ran out.
func tick(dt: float) -> bool:
	var ended: Array[String] = []
	for id: String in _active:
		var b: Dictionary = _active[id]
		b["left"] = float(b["left"]) - dt
		if float(b["left"]) <= 0.0:
			ended.append(id)
	for id: String in ended:
		_active.erase(id)
		expired.emit(id)
	return not ended.is_empty()


## True while buff [param id] lasts.
func is_active(id: String) -> bool:
	return _active.has(id)


## Seconds left on buff [param id] (0 when inactive).
func seconds_left(id: String) -> float:
	return float((_active.get(id, {}) as Dictionary).get("left", 0.0))


## Sum of the active buffs' values that modify [param stat], in percent.
func pct(stat: String) -> float:
	var total: float = 0.0
	for id: String in _active:
		if str(_stats.get(id, "")) == stat:
			total += float((_active[id] as Dictionary)["value"])
	return total


## Multiplier for [param stat]: 1 + pct / 100, never below [param floor_mult].
func mult(stat: String, floor_mult: float = 0.1) -> float:
	return maxf(floor_mult, 1.0 + pct(stat) / 100.0)
