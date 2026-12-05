class_name BarChip
extends RefCounted
## The damage trail of a HUD bar (hud-and-menus.md rule 3, Health row):
## damage leaves a pale "chip" segment that waits [member delay_s], then drains
## down to the real value at [member drain_per_s] of the maximum per second.
## Healing moves both at once. Pure state, unit-tested; [StatBar] draws it.
## [codeblock]
## var chip := BarChip.new(0.4, 1.5)
## chip.set_value(84, 110)
## chip.tick(delta)
## [/codeblock]

## Current value.
var value: float = 0.0
## Maximum value.
var max_value: float = 1.0
## Where the trailing chip segment ends (always >= value).
var chip: float = 0.0
## Seconds the chip holds before draining (balance.ui.chip_delay_s).
var delay_s: float = 0.4
## Drain speed as a fraction of the maximum per second (balance.ui.chip_drain_per_s).
var drain_per_s: float = 1.5

var _wait: float = 0.0


func _init(p_delay_s: float = 0.4, p_drain_per_s: float = 1.5) -> void:
	delay_s = p_delay_s
	drain_per_s = p_drain_per_s


## Sets the value. A drop keeps the chip at the old value and restarts the
## delay; a rise (or a new maximum below the chip) snaps the chip.
func set_value(new_value: float, new_max: float) -> void:
	max_value = maxf(new_max, 1.0)
	new_value = clampf(new_value, 0.0, max_value)
	if new_value < value:
		chip = maxf(chip, value)
		_wait = delay_s
	value = new_value
	if chip < value or chip > max_value:
		chip = value


## Snaps chip and value together with no trail (first bind).
func reset(new_value: float, new_max: float) -> void:
	max_value = maxf(new_max, 1.0)
	value = clampf(new_value, 0.0, max_value)
	chip = value
	_wait = 0.0


## Advances time by [param dt] seconds. Returns true while the chip is visible.
func tick(dt: float) -> bool:
	if chip <= value:
		return false
	if _wait > 0.0:
		_wait -= dt
		if _wait > 0.0:
			return true
		dt = -_wait
		_wait = 0.0
	chip = maxf(value, chip - drain_per_s * max_value * dt)
	return chip > value


## True while a chip segment is showing.
func has_chip() -> bool:
	return chip > value
