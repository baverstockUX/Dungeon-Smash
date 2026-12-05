class_name D20
extends RefCounted
## d20 resolution (d20-resolution.md R1 to R11, F1 to F4). CONTRACT: the
## method signatures are stable; the dice module owner refines internals.
##
## Refinements (dice owner, 2026-12-05):
## - [method configure] takes [code]balance.d20[/code]; numbers come from data.
## - Fumble pity (R5) persists in a run's [member RunData.pity] through
##   [method use_pity_store], so it survives rooms, nodes and save and load.
## - Advantage (R7) accepts a resolved +1, 0, -1 or a list of sources in the
##   attack mods ([code]advantage_sources[/code], see [RollModifiers]).
## - Pity redraws the whole roll (both dice with advantage) until the kept die is not 1.
##
## Usage:
## [codeblock]
## var d20 := D20.new(streams)
## d20.configure(db.balance("d20"))
## d20.use_pity_store(run.pity)
## var r: RollResult = d20.roll_attack(RollModifiers.attack_mods(mods, 1, db.balance("d20")))
## [/codeblock]

signal roll_resolved(result: RollResult)

## Key in the pity store that holds the previous kept attack natural.
const PITY_KEY: String = "attack_last_natural"

var _streams: RngStreams
var _cfg: Dictionary = {}
var _pity: Dictionary = {}
## Natural of the previous attack roll (R5 fumble pity); saved by the run
## through the pity store when one is bound.
var last_attack_natural: int:
	get:
		return int(_pity.get(PITY_KEY, 0))
	set(value):
		_pity[PITY_KEY] = value


func _init(streams: RngStreams) -> void:
	_streams = streams


## Uses [param d20_balance] (the [code]balance.d20[/code] section) for crit,
## fumble and clamp numbers. Without it the GDD defaults apply.
func configure(d20_balance: Dictionary) -> void:
	_cfg = d20_balance


## Binds the fumble pity memory to [param store] (pass [code]run.pity[/code]);
## the dictionary is written in place, so the run save carries it.
func use_pity_store(store: Dictionary) -> void:
	var previous: int = last_attack_natural
	_pity = store
	if not _pity.has(PITY_KEY):
		_pity[PITY_KEY] = previous


## Attack roll (R4). [param mods]: {"crit_min": 20, "advantage": 0} where
## advantage is +1, 0 or -1, or {"advantage_sources": [{"category": "attack",
## "value": 1, "label": ".."}]}. Never decides hit or miss, only crit or fumble.
func roll_attack(mods: Dictionary = {}) -> RollResult:
	var r := RollResult.new()
	r.kind = &"attack"
	var adv: int = int(mods.get("advantage", 0))
	if mods.has("advantage_sources"):
		adv = RollModifiers.resolve_advantage(mods["advantage_sources"], RollModifiers.CAT_ATTACK)
		r.advantage_sources = RollModifiers.source_labels(mods["advantage_sources"], RollModifiers.CAT_ATTACK)
	elif mods.has("sources"):
		r.advantage_sources = mods["sources"]
	r.advantage = clampi(adv, -1, 1)
	var fumble_face: int = _fumble_face()
	_roll_dice(r, &"attack", r.advantage)
	if r.natural == fumble_face and last_attack_natural == fumble_face:
		while r.natural == fumble_face:
			_roll_dice(r, &"attack", r.advantage)
		r.pity_redrawn = true
	last_attack_natural = r.natural
	var natural_crit: int = int(_cfg.get("crit_natural", 20))
	r.crit_min = clampi(int(mods.get("crit_min", natural_crit)), int(_cfg.get("crit_floor", 17)), natural_crit)
	r.is_crit = r.natural >= r.crit_min
	r.is_fumble = r.natural == fumble_face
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
	var natural_crit: int = int(_cfg.get("crit_natural", 20))
	if r.natural == natural_crit:
		r.modifier = 0
	else:
		var row: int = clampi(r.natural + pity_bonus + fortune_bonus, 1, int(_cfg.get("fortune_max_row", 19)))
		r.modifier = row - r.natural
	if pity_bonus > 0:
		r.modifier_parts.append({"label": "Pity", "value": pity_bonus})
	if fortune_bonus > 0:
		r.modifier_parts.append({"label": "Ysolde's Blessing", "value": fortune_bonus})
	r.is_crit = r.natural == natural_crit
	r.is_fumble = r.total() == 1
	r.success = r.total() > int(_cfg.get("fortune_bad_max_row", 7))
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


## F5: the saving throw DC for a hazard of base [param base_dc] in [param act].
func save_dc(base_dc: int, act: int) -> int:
	var per_act: int = int(_cfg.get("save_dc_per_act", 2))
	return mini(int(_cfg.get("save_dc_max", 20)), base_dc + per_act * (maxi(1, act) - 1))


func _fumble_face() -> int:
	return int(_cfg.get("fumble_natural", 1))


func _roll_vs_dc(kind: StringName, stat: StringName, stat_value: int, dc: int, situational: int, advantage: int) -> RollResult:
	var r := RollResult.new()
	r.kind = kind
	r.stat = stat
	r.dc = dc
	r.advantage = clampi(advantage, -1, 1)
	var cap: int = int(_cfg.get("situational_cap", 5))
	var sit: int = clampi(situational, -cap, cap)
	var stat_mod: int = clampi(stat_value, int(_cfg.get("stat_min", -1)), int(_cfg.get("stat_max", 5)))
	r.modifier = stat_mod + sit
	if stat != &"":
		r.modifier_parts.append({"label": String(stat).capitalize(), "value": stat_mod})
	if sit != 0:
		r.modifier_parts.append({"label": "Situation", "value": sit})
	r.chance = chance(r.modifier, dc, r.advantage)
	_roll_dice(r, &"checks", r.advantage)
	r.is_crit = r.natural == int(_cfg.get("crit_natural", 20))
	r.is_fumble = r.natural == _fumble_face()
	r.success = r.is_crit or (not r.is_fumble and r.total() >= dc)
	roll_resolved.emit(r)
	return r


func _roll_dice(r: RollResult, stream: StringName, advantage: int) -> void:
	var a: int = _streams.range_int(stream, 1, 20)
	var dice: Array[int] = [a]
	r.natural = a
	if advantage != 0:
		var b: int = _streams.range_int(stream, 1, 20)
		dice.append(b)
		r.natural = maxi(a, b) if advantage > 0 else mini(a, b)
	if r.dice.is_empty():
		r.dice = dice
	else:
		r.dice.append_array(dice)
