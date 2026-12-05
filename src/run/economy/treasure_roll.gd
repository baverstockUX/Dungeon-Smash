class_name TreasureRoll
extends RefCounted
## The Treasure node (run-economy.md "Treasure node"): a chest with
## 30 x M_act gold and 1 relic (Treasure weights), a 25% spell scroll, a 20%
## weapon offer, and a 30% chance to be locked. A locked chest is picked
## (Finesse) or forced (Might) at DC 12: success adds 20 x M_act gold, a
## natural 20 adds 40 x M_act; failure springs a needle trap (Wits save DC 12,
## 8 x M_act damage, half on a save, never below 1 HP). The chest opens either
## way: no roll can deny the relic (acceptance criterion 9).
##
## [member state] is stored in [code]RunData.node_state["treasure"][/code].
##
## Usage:
## [codeblock]
## var chest := TreasureRoll.new(db, streams, run, profile, RunState.flow.stat)
## chest.open_node(run.node_state.get("treasure", {}))
## if chest.is_locked(): var r := chest.lock_check(&"finesse", d20)   # then finish_lock()
## chest.open_chest(); chest.take(&"relic")
## [/codeblock]

const SEC: String = "economy"

## {"node_id", "act", "gold", "relic_id", "scroll_id", "weapon_id", "weapon_tier",
##  "locked", "lock": "" | "success" | "great" | "failure" | "fumble",
##  "bonus_gold", "trap_damage", "opened", "taken": {"relic", "scroll", "weapon"}}.
var state: Dictionary = {}

var _db: GameDb
var _streams: RngStreams
var _run: RunData
var _profile: ProfileData
var _stat_of: Callable
var _d20: D20 = null
var _pending: RollResult = null
var _pending_kind: StringName = &""


func _init(db: GameDb, streams: RngStreams, run: RunData, profile: ProfileData, stat_of: Callable) -> void:
	_db = db
	_streams = streams
	_run = run
	_profile = profile
	_stat_of = stat_of


## T_found = min(tier max, max(0, act - 1) + masterwork) (weapons-and-relics.md).
static func found_tier(db: GameDb, run: RunData, profile: ProfileData) -> int:
	var masterwork: int = 1 if profile != null and profile.forge_level(db.balance_string(SEC, "weapon_found.masterwork_forge_id")) > 0 else 0
	return mini(db.balance_int(SEC, "merchant.weapon_tier_max"), maxi(0, run.act - 1) + masterwork)


## Resumes [param saved] for the current node, else rolls a new chest.
func open_node(saved: Dictionary) -> void:
	if not saved.is_empty() and str(saved.get("node_id", "")) == _run.node_id:
		state = saved
	else:
		generate()


## Rolls the chest contents on the loot stream.
func generate() -> void:
	var draw := RelicDraw.new(_db, _streams)
	var m_act: float = EconomyRules.act_mult(_db, _run.act)
	state = {"node_id": _run.node_id, "act": _run.act, "gold": 0, "relic_id": "", "scroll_id": "", "weapon_id": "",
		"weapon_tier": 0, "locked": false, "lock": "", "bonus_gold": 0, "trap_damage": 0, "opened": false,
		"taken": {"relic": false, "scroll": false, "weapon": false}}
	state["gold"] = EconomyRules.other_gold(_db, _run, roundi(float(_db.balance_int(SEC, "treasure.base_gold")) * m_act))
	state["relic_id"] = draw.draw_for_source(&"treasure", _run)
	if str(state["relic_id"]).is_empty():
		state["gold"] = int(state["gold"]) + draw.empty_pool_gold(_run)
	if _roll_chance("treasure.scroll_chance"):
		var spells: Array[String] = []
		for s: Dictionary in _db.pool(&"spells"):
			if str(s.get("id", "")) != _run.spell_id:
				spells.append(str(s["id"]))
		if not spells.is_empty():
			state["scroll_id"] = spells[_streams.range_int(RelicDraw.STREAM, 0, spells.size() - 1)]
	if _roll_chance("treasure.weapon_chance"):
		var weapons: Array[String] = []
		for w: Dictionary in _db.pool(&"weapons"):
			var id: String = str(w.get("id", ""))
			if id != _run.weapon_id and (bool(w.get("starting", false)) or (_profile != null and _profile.is_unlocked(&"weapons", id))):
				weapons.append(id)
		if not weapons.is_empty():
			state["weapon_id"] = weapons[_streams.range_int(RelicDraw.STREAM, 0, weapons.size() - 1)]
			state["weapon_tier"] = found_tier(_db, _run, _profile)
	state["locked"] = _roll_chance("treasure.locked_chance")


## True while the chest is locked and the lock has not been tried.
func is_locked() -> bool:
	return bool(state.get("locked", false)) and str(state.get("lock", "")).is_empty()


## Success chance for the lock check with [param stat] (finesse or might).
func lock_chance(stat: StringName) -> float:
	var m: Dictionary = EconomyRules.check_mods(_db, _run, stat, int(_stat_of.call(stat)))
	return D20.chance(int(m["modifier"]), _db.balance_int(SEC, "treasure.lock_dc"), int(m["advantage"]))



## What a lock button shows for [param stat]: {"stat", "dc", "modifier",
## "need", "chance", "label"} ("Finesse 12: need 10+, 55%").
func lock_view(stat: StringName) -> Dictionary:
	var m: Dictionary = EconomyRules.check_mods(_db, _run, stat, int(_stat_of.call(stat)))
	var dc: int = _db.balance_int(SEC, "treasure.lock_dc")
	var mod: int = int(m["modifier"])
	var p: float = D20.chance(mod, dc, int(m["advantage"]))
	var need: int = EconomyRules.need(mod, dc)
	return {"stat": stat, "dc": dc, "modifier": mod, "need": need, "chance": p,
		"label": "%s %d: need %d+, %d%%" % [String(stat).capitalize(), dc, need, roundi(p * 100.0)]}


## Rolls the lock check. Follow with [method reroll] while [method can_reroll], then [method finish_lock].
func lock_check(stat: StringName, d20: D20) -> RollResult:
	if not is_locked():
		return null
	_d20 = d20
	_pending_kind = stat
	_pending = EconomyRules.roll(d20, _db, _run, stat, int(_stat_of.call(stat)), _db.balance_int(SEC, "treasure.lock_dc"))
	return _pending


## Rolls the needle trap save after a failed lock (Wits by default).
func trap_save(d20: D20) -> RollResult:
	_d20 = d20
	var stat := StringName(_db.balance_string(SEC, "treasure.trap_save_stat"))
	_pending_kind = &"save"
	_pending = EconomyRules.roll(d20, _db, _run, stat, int(_stat_of.call(stat)), _db.balance_int(SEC, "treasure.trap_save_dc"), &"save")
	return _pending


## True after a failed check or save while Luck is held (d20 R8).
func can_reroll() -> bool:
	return _pending != null and not _pending.success and _run.luck > 0


## Spends a Luck token and rerolls the pending check or save.
func reroll() -> RollResult:
	if not can_reroll():
		return _pending
	_run.luck -= 1
	if _pending_kind == &"save":
		_pending = trap_save(_d20)
	else:
		_pending = lock_check(_pending_kind, _d20)
	_pending.rerolled = true
	return _pending


## Applies the lock result. Returns its tier; on &"failure" or &"fumble" call
## [method trap_save], then [method finish_trap].
func finish_lock() -> StringName:
	if _pending == null or _pending_kind == &"save":
		return &""
	var r: RollResult = _pending
	var t: StringName = &"great" if r.success and r.natural == 20 else (&"success" if r.success else (&"fumble" if r.is_fumble else &"failure"))
	var m_act: float = EconomyRules.act_mult(_db, _run.act)
	if t == &"great":
		state["bonus_gold"] = EconomyRules.other_gold(_db, _run, roundi(float(_db.balance_int(SEC, "treasure.nat20_bonus_gold")) * m_act))
	elif t == &"success":
		state["bonus_gold"] = EconomyRules.other_gold(_db, _run, roundi(float(_db.balance_int(SEC, "treasure.bonus_gold")) * m_act))
	state["lock"] = String(t)
	_pending = null
	return t


## Applies the trap save: full damage on a failed save, half (min 1) on a
## success, never below 1 HP. Returns the damage dealt.
func finish_trap() -> int:
	if _pending == null or _pending_kind != &"save":
		return 0
	var full: int = roundi(float(_db.balance_int(SEC, "treasure.trap_damage")) * EconomyRules.act_mult(_db, _run.act))
	var dmg: int = full if not _pending.success else maxi(1, floori(float(full) / 2.0))
	var before: int = _run.hp
	_run.hp = maxi(1, _run.hp - dmg)
	state["trap_damage"] = before - _run.hp
	_pending = null
	return before - _run.hp


## Opens the chest and banks its gold (and any lock bonus). Idempotent.
func open_chest() -> int:
	if bool(state.get("opened", false)):
		return 0
	var total: int = int(state.get("gold", 0)) + int(state.get("bonus_gold", 0))
	Wallet.new(_run).add(total)
	state["opened"] = true
	return total


## Takes the relic, scroll or weapon offer. Returns false when absent or taken.
func take(kind: StringName) -> bool:
	var taken: Dictionary = state.get("taken", {})
	if not bool(state.get("opened", false)) or bool(taken.get(String(kind), false)):
		return false
	match kind:
		&"relic":
			if not RelicDraw.grant(_run, str(state.get("relic_id", ""))):
				return false
		&"scroll":
			if str(state.get("scroll_id", "")).is_empty():
				return false
			_run.spell_id = str(state["scroll_id"])
		&"weapon":
			if str(state.get("weapon_id", "")).is_empty():
				return false
			_run.weapon_id = str(state["weapon_id"])
			_run.weapon_tier = int(state.get("weapon_tier", 0))
		_:
			return false
	taken[String(kind)] = true
	state["taken"] = taken
	return true


func _roll_chance(key: String) -> bool:
	return _streams.range_float(RelicDraw.STREAM, 0.0, 1.0) < _db.balance_float(SEC, key)
