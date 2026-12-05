class_name D20
extends RefCounted
## d20 resolution (d20-resolution.md R1 to R11, F1 to F4). CONTRACT: the
## method signatures are stable; the dice module owner may refine internals
## (advantage sources, pity persistence, crit range) to the GDD.

signal roll_resolved(result: RollResult)

var _streams: RngStreams
## Natural of the previous attack roll (R5 fumble pity); saved by the run.
var last_attack_natural: int = 0


func _init(streams: RngStreams) -> void:
	_streams = streams


## Attack roll (R4). [param mods]: {"crit_min": 20, "advantage": 0} where
## advantage is +1, 0 or -1. Never decides hit or miss, only crit or fumble.
func roll_attack(mods: Dictionary = {}) -> RollResult:
	var r := RollResult.new()
	r.kind = &"attack"
	_roll_dice(r, &"attack", int(mods.get("advantage", 0)))
	if r.natural == 1 and last_attack_natural == 1:
		while r.natural == 1:
			r.natural = _streams.range_int(&"attack", 1, 20)
		r.dice.append(r.natural)
	last_attack_natural = r.natural
	r.is_crit = r.natural >= int(mods.get("crit_min", 20))
	r.is_fumble = r.natural == 1
	r.success = not r.is_fumble
	roll_resolved.emit(r)
	return r


## Skill check (R3, F1). Natural 20 always succeeds, natural 1 always fails.
func roll_check(stat: StringName, stat_value: int, dc: int, situational: int = 0, advantage: int = 0) -> RollResult:
	return _roll_vs_dc(&"check", stat, stat_value, dc, situational, advantage)


## Saving throw (R6, F5); same rules as a check, kind &"save".
func roll_save(stat: StringName, stat_value: int, dc: int, situational: int = 0, advantage: int = 0) -> RollResult:
	return _roll_vs_dc(&"save", stat, stat_value, dc, situational, advantage)


## Fortune Roll (R11, F4). Returns a RollResult whose [member RollResult.total]
## is the table row 1 to 20. [param pity_bonus] is 0 or 5, [param fortune_bonus] 0 to 2.
func roll_fortune(pity_bonus: int, fortune_bonus: int) -> RollResult:
	var r := RollResult.new()
	r.kind = &"fortune"
	_roll_dice(r, &"fortune", 0)
	if r.natural == 20:
		r.modifier = 0
	else:
		var row: int = clampi(r.natural + pity_bonus + fortune_bonus, 1, 19)
		r.modifier = row - r.natural
	if pity_bonus > 0:
		r.modifier_parts.append({"label": "Pity", "value": pity_bonus})
	if fortune_bonus > 0:
		r.modifier_parts.append({"label": "Ysolde's Blessing", "value": fortune_bonus})
	r.is_crit = r.natural == 20
	r.is_fumble = r.total() == 1
	r.success = r.total() >= 8
	roll_resolved.emit(r)
	return r


## F2: chance that d20 + [param modifier] meets [param dc], natural 20 and 1 rules applied.
static func chance(modifier: int, dc: int, advantage: int = 0) -> float:
	var need: int = clampi(dc - modifier, 2, 20)
	var p: float = float(21 - need) / 20.0
	if advantage > 0:
		p = 1.0 - (1.0 - p) * (1.0 - p)
	elif advantage < 0:
		p = p * p
	return clampf(p, 0.05, 0.95)


func _roll_vs_dc(kind: StringName, stat: StringName, stat_value: int, dc: int, situational: int, advantage: int) -> RollResult:
	var r := RollResult.new()
	r.kind = kind
	r.stat = stat
	r.dc = dc
	var sit: int = clampi(situational, -5, 5)
	r.modifier = clampi(stat_value, -1, 5) + sit
	if stat != &"":
		r.modifier_parts.append({"label": String(stat).capitalize(), "value": clampi(stat_value, -1, 5)})
	if sit != 0:
		r.modifier_parts.append({"label": "Situation", "value": sit})
	r.chance = chance(r.modifier, dc, advantage)
	_roll_dice(r, &"checks", advantage)
	r.is_crit = r.natural == 20
	r.is_fumble = r.natural == 1
	r.success = r.is_crit or (not r.is_fumble and r.total() >= dc)
	roll_resolved.emit(r)
	return r


func _roll_dice(r: RollResult, stream: StringName, advantage: int) -> void:
	var a: int = _streams.range_int(stream, 1, 20)
	r.dice = [a]
	r.natural = a
	if advantage != 0:
		var b: int = _streams.range_int(stream, 1, 20)
		r.dice.append(b)
		r.natural = maxi(a, b) if advantage > 0 else mini(a, b)
