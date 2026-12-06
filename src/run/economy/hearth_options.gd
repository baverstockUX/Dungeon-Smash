class_name HearthOptions
extends RefCounted
## The Hearth node (run-economy.md "Hearth node"): choose one of Rest, Upgrade
## weapon, Luck, and Brew (with the Hearth Kettle forge upgrade). One choice
## per node, kept in [member state] ({"node_id", "chosen"}) which the scene
## stores in [code]RunData.node_state["hearth"][/code].
##
## Usage:
## [codeblock]
## var hearth := HearthOptions.new(db, streams, run, profile)
## hearth.open(run.node_state.get("hearth", {}))
## for o: Dictionary in hearth.options(): ...
## var lines: Array[String] = hearth.choose(&"rest")
## [/codeblock]

const SEC: String = "economy"
const REST: StringName = &"rest"
const UPGRADE: StringName = &"upgrade"
const LUCK: StringName = &"luck"
const BREW: StringName = &"brew"

var state: Dictionary = {}

var _db: GameDb
var _streams: RngStreams
var _run: RunData
var _profile: ProfileData


func _init(db: GameDb, streams: RngStreams, run: RunData, profile: ProfileData) -> void:
	_db = db
	_streams = streams
	_run = run
	_profile = profile


## Resumes [param saved] when it belongs to the current node.
func open(saved: Dictionary) -> void:
	if not saved.is_empty() and str(saved.get("node_id", "")) == _run.node_id:
		state = saved
	else:
		state = {"node_id": _run.node_id, "chosen": ""}


## True once a choice has been made at this Hearth.
func is_done() -> bool:
	return not str(state.get("chosen", "")).is_empty()


## Rest heal share: Hal's Lantern's hearth_rest_pct when owned, else balance (0.30).
func rest_pct() -> float:
	var mods: Array[Dictionary] = EconomyRules.relic_effects(_db, _run, &"hearth_rest_pct")
	var pct: float = _db.balance_float(SEC, "hearth.rest_pct")
	for e: Dictionary in mods:
		pct = maxf(pct, EconomyRules.num(e))
	# Fortune Cold Hearth or Second Wind: the first Rest heals this instead.
	if RunModifiers.is_active(_run, "hearth_heal_pct"):
		pct = float(RunModifiers.value(_run, "hearth_heal_pct")) / 100.0
	return pct


## HP that Rest heals: floor(rest_pct x max HP) (140 max HP heals 42).
func rest_heal() -> int:
	return floori(rest_pct() * float(_run.max_hp))


## Every option: [{"id", "name", "detail", "available", "reason"}].
func options() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rest_luck: int = int(EconomyRules.relic_sum(_db, _run, &"hearth_rest_luck"))
	var rest_detail: String = "Heal %d HP" % rest_heal()
	if rest_luck > 0:
		rest_detail += " and gain %d Luck" % rest_luck
	out.append(_opt(REST, "Rest", rest_detail, ""))
	var top: int = _db.balance_int(SEC, "hearth.weapon_tier_max")
	out.append(_opt(UPGRADE, "Upgrade weapon", "Tier %d to %d (+15%% damage)" % [_run.weapon_tier, mini(top, _run.weapon_tier + 1)],
		"Weapon at its best" if _run.weapon_tier >= top else ""))
	var cap: int = EconomyRules.luck_cap(_db)
	out.append(_opt(LUCK, "Luck", "Gain 1 Luck token (%d of %d held)" % [_run.luck, cap], "Luck full" if _run.luck >= cap else ""))
	if _profile != null and _profile.forge_level(_db.balance_string(SEC, "hearth.kettle_forge_id")) > 0:
		out.append(_opt(BREW, "Brew", "Brew a random consumable", "Belt full" if _belt().is_full() else ""))
	return out


## Applies [param id] once. Returns the reward lines, or [] when refused.
func choose(id: StringName) -> Array[String]:
	var lines: Array[String] = []
	if is_done():
		return lines
	for o: Dictionary in options():
		if o["id"] == id and not bool(o["available"]):
			return lines
	match id:
		REST:
			var before: int = _run.hp
			_run.hp = mini(_run.max_hp, _run.hp + rest_heal())
			lines.append("Healed %d HP" % (_run.hp - before))
			var rest_luck: int = int(EconomyRules.relic_sum(_db, _run, &"hearth_rest_luck"))
			if rest_luck > 0:
				_run.luck = mini(EconomyRules.luck_cap(_db), _run.luck + rest_luck)
				lines.append("+%d Luck" % rest_luck)
		UPGRADE:
			_run.weapon_tier += 1
			lines.append("Weapon tier %d" % _run.weapon_tier)
		LUCK:
			_run.luck += 1
			lines.append("+1 Luck")
		BREW:
			var pool: Array[String] = []
			var excluded: Variant = _db.balance_value(SEC, "merchant.excluded_consumables", [])
			for c: Dictionary in _db.pool(&"consumables"):
				if not (excluded as Array).has(str(c["id"])):
					pool.append(str(c["id"]))
			if pool.is_empty():
				return lines
			var pick: String = pool[_streams.range_int(RelicDraw.STREAM, 0, pool.size() - 1)]
			_belt().add(pick)
			lines.append("+1 %s" % str(_db.consumable(pick).get("name", pick)))
		_:
			return lines
	state["chosen"] = String(id)
	return lines


func _opt(id: StringName, name: String, detail: String, reason: String) -> Dictionary:
	return {"id": id, "name": name, "detail": detail, "available": reason.is_empty(), "reason": reason}


func _belt() -> Belt:
	return Belt.new(_db, _run, _profile.forge_level(_db.balance_string(SEC, "belt.pouch_forge_id")) if _profile != null else 0)
