class_name Belt
extends RefCounted
## Consumable belt (run-economy.md Consumables): 2 slots, 3 with the Belt
## Pouch forge upgrade. Slots live in [member RunData.consumables] (an id or
## null per slot). Multi-charge items (the Cask of Healing Ale) keep their
## remaining charges in [code]RunData.run_flags["belt_charges"][slot][/code].
##
## Usage:
## [codeblock]
## var belt := Belt.new(GameData.db, RunState.data, Profile.data.forge_level("belt_pouch"))
## if not belt.add("healing_draught"): show_belt_full()
## belt.use(0, GameData.effects, ctx)
## [/codeblock]

## Emitted after any slot changes.
signal changed

const CHARGES_KEY: String = "belt_charges"

var _db: GameDb
var _run: RunData
var _pouch_level: int


func _init(db: GameDb, run: RunData, pouch_level: int = 0) -> void:
	_db = db
	_run = run
	_pouch_level = pouch_level
	_normalise()


## Number of slots (2, or 3 with Belt Pouch).
func capacity() -> int:
	var key: String = "belt.pouch_slots" if _pouch_level > 0 else "belt.slots"
	return _db.balance_int(EconomyRules.SECTION, key)


## The item id in [param slot], or "" when empty.
func item(slot: int) -> String:
	if slot < 0 or slot >= _run.consumables.size() or _run.consumables[slot] == null:
		return ""
	return str(_run.consumables[slot])


## Every slot as an id or "" (length = capacity).
func items() -> PackedStringArray:
	var out := PackedStringArray()
	for i: int in capacity():
		out.append(item(i))
	return out


## Index of the first empty slot, or -1 when full.
func first_free() -> int:
	for i: int in capacity():
		if item(i).is_empty():
			return i
	return -1


## True when no slot is empty.
func is_full() -> bool:
	return first_free() == -1


## Remaining charges of the item in [param slot] (1 for single-use items).
func charges(slot: int) -> int:
	if item(slot).is_empty():
		return 0
	var table: Dictionary = _run.run_flags.get(CHARGES_KEY, {})
	return int(table.get(str(slot), 1))


## Puts [param consumable_id] in the first free slot. Returns false when the
## belt is full or the id is unknown (the caller offers discard or cancel).
func add(consumable_id: String) -> bool:
	var slot: int = first_free()
	if slot == -1 or not _db.has_entry(&"consumables", consumable_id):
		return false
	_run.consumables[slot] = consumable_id
	var n: int = _charges_in_data(consumable_id)
	if n > 1:
		var table: Dictionary = _run.run_flags.get(CHARGES_KEY, {})
		table[str(slot)] = n
		_run.run_flags[CHARGES_KEY] = table
	changed.emit()
	return true


## Empties [param slot] and returns what was there ("" when empty).
func remove(slot: int) -> String:
	var id: String = item(slot)
	if id.is_empty():
		return ""
	_run.consumables[slot] = null
	var table: Dictionary = _run.run_flags.get(CHARGES_KEY, {})
	table.erase(str(slot))
	_run.run_flags[CHARGES_KEY] = table
	changed.emit()
	return id


## Applies the item in [param slot] through [param registry] and spends one
## charge. Returns false when the slot is empty. Real-time effects (throw,
## mana, buff) leave their intent in [member EffectContext.extra] for the
## player view to act on.
func use(slot: int, registry: EffectRegistry, ctx: EffectContext) -> bool:
	var id: String = item(slot)
	if id.is_empty():
		return false
	var def: Dictionary = _db.consumable(id)
	ctx.source = StringName("consumable:" + id)
	registry.apply_all(def.get("effects", []), ctx)
	var left: int = charges(slot) - 1
	if left <= 0:
		remove(slot)
	else:
		var table: Dictionary = _run.run_flags.get(CHARGES_KEY, {})
		table[str(slot)] = left
		_run.run_flags[CHARGES_KEY] = table
		changed.emit()
	return true


func _charges_in_data(consumable_id: String) -> int:
	for e: Variant in _db.consumable(consumable_id).get("effects", []):
		if e is Dictionary and str(e.get("type", "")) == "charges":
			return int(e.get("count", 1))
	return 1


func _normalise() -> void:
	while _run.consumables.size() < capacity():
		_run.consumables.append(null)
