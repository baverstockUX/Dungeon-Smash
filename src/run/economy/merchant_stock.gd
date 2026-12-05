class_name MerchantStock
extends RefCounted
## A Merchant visit (run-economy.md "Merchant node", "Haggle", Formulas).
## Stock is generated once on entry on the [code]loot[/code] stream and kept in
## a plain Dictionary ([member state]) that the scene stores in
## [code]RunData.node_state["merchant"][/code], so reloading never rerolls it.
##
## Usage:
## [codeblock]
## var shop := MerchantStock.new(db, streams, run, profile, RunState.flow.stat)
## shop.open(run.node_state.get("merchant", {}))     # generates when empty or for another node
## var p: int = shop.price_of(0)
## var roll := shop.haggle(0, D20.new(streams))      # then reroll_haggle(), finish_haggle()
## var r: Dictionary = shop.buy(0)                    # {"ok", "reason", "lines"}
## run.node_state["merchant"] = shop.state
## [/codeblock]

## Emitted after any purchase, reroll or haggle.
signal changed

const SEC: String = "economy"
const KIND_RELIC: String = "relic"
const KIND_SCROLL: String = "spell_scroll"
const KIND_CONSUMABLE: String = "consumable"
const KIND_LUCK: String = "luck_token"
const KIND_WEAPON: String = "weapon"
const KIND_WHET: String = "whet"
const KIND_DEBT: String = "debt"
## Kinds a stock reroll replaces.
const REROLLED_KINDS: Array[String] = [KIND_RELIC, KIND_SCROLL, KIND_CONSUMABLE]

## The visit: {"node_id", "act", "items": [item], "rerolls", "haggle_used",
## "haggle": {"slot", "tier"}, "debt_haggle_used", "debt_haggled"}. Each item is
## {"kind", "id", "base", "sold", "haggle"} where "haggle" is the haggle tier
## on that item ("", "success", "great", "fumble"); saves hold no floats.
var state: Dictionary = {}

var _db: GameDb
var _streams: RngStreams
var _run: RunData
var _profile: ProfileData
var _stat_of: Callable
var _pending_slot: int = -1
var _pending_roll: RollResult = null
var _d20: D20 = null


## [param stat_of]: func(stat: StringName) -> int (effective modifier).
func _init(db: GameDb, streams: RngStreams, run: RunData, profile: ProfileData, stat_of: Callable) -> void:
	_db = db
	_streams = streams
	_run = run
	_profile = profile
	_stat_of = stat_of


## Resumes [param saved] when it belongs to the current node, else generates.
func open(saved: Dictionary) -> void:
	if not saved.is_empty() and str(saved.get("node_id", "")) == _run.node_id:
		state = saved
		return
	generate()


## Generates fresh stock for the current node and act.
func generate() -> void:
	state = {"node_id": _run.node_id, "act": _run.act, "items": [], "rerolls": 0, "haggle_used": false,
		"haggle": {}, "debt_haggle_used": false, "debt_haggled": false}
	var stock: Array = state["items"]
	stock.append_array(_roll_rerollable([]))
	if _run.luck < EconomyRules.luck_cap(_db):
		stock.append(_item(KIND_LUCK, "", _db.balance_int(SEC, "prices.luck_token")))
	var weapon: String = _roll_weapon()
	if not weapon.is_empty():
		stock.append(_item(KIND_WEAPON, weapon, _db.balance_int(SEC, "prices.weapon")))
	stock.append(_item(KIND_WHET, "", _db.balance_int(SEC, "prices.whet")))
	if debt_open():
		stock.append(_item(KIND_DEBT, _db.balance_string(SEC, "merchant.debt_relic_id"), _db.balance_int(SEC, "prices.debt_settle")))


## The stock as an Array of item Dictionaries (see [member state]).
func items() -> Array:
	return state.get("items", [])


## The item in [param slot].
func item(slot: int) -> Dictionary:
	var all: Array = items()
	return all[slot] if slot >= 0 and slot < all.size() else {}


## Final price of [param slot] (F Price), or the flat debt price.
func price_of(slot: int) -> int:
	var it: Dictionary = item(slot)
	if it.is_empty():
		return 0
	if str(it["kind"]) == KIND_DEBT:
		return debt_price()
	var b: Dictionary = price_breakdown(slot)
	return EconomyRules.price(_db, int(it["base"]), int(state.get("act", _run.act)), float(b["d_total"]), float(b["s_total"]))


## Discount lines for the tooltip: {"charm", "relic", "haggle", "d_total",
## "surcharge", "s_total", "capped"}.
func price_breakdown(slot: int) -> Dictionary:
	var it: Dictionary = item(slot)
	var charm: int = int(_stat_of.call(&"charm"))
	var d_charm: float = EconomyRules.charm_discount(_db, charm)
	var d_relic: float = relic_discount()
	var d_haggle: float = haggle_discount(str(it.get("haggle", "")))
	var d_total: float = EconomyRules.discount_total(_db, charm, d_relic, d_haggle)
	var s_total: float = relic_surcharge() + haggle_surcharge(str(it.get("haggle", "")))
	return {"charm": d_charm, "relic": d_relic, "haggle": d_haggle, "d_total": d_total, "surcharge": s_total,
		"s_total": s_total, "capped": d_total < d_charm + d_relic + d_haggle}


## D_haggle for a haggle [param tier]: success 0.15, great 0.30, else 0.
func haggle_discount(tier: String) -> float:
	match tier:
		"great":
			return _db.balance_float(SEC, "haggle.nat20_discount")
		"success":
			return _db.balance_float(SEC, "haggle.success_discount")
	return 0.0


## Haggle surcharge for [param tier]: 0.10 after a natural 1, else 0.
func haggle_surcharge(tier: String) -> float:
	return _db.balance_float(SEC, "haggle.nat1_surcharge") if tier == "fumble" else 0.0


## D_relic: the sum of negative price_pct relic modifiers, as a positive fraction.
func relic_discount() -> float:
	var d: float = 0.0
	for e: Dictionary in EconomyRules.relic_effects(_db, _run, &"price_pct"):
		d += maxf(0.0, -EconomyRules.num(e))
	return d


## S from relics: the sum of positive price_pct modifiers (Golden Chain).
func relic_surcharge() -> float:
	var s: float = 0.0
	for e: Dictionary in EconomyRules.relic_effects(_db, _run, &"price_pct"):
		s += maxf(0.0, EconomyRules.num(e))
	return s


## Cost of the next stock reroll (25, 40, 55, ...).
func reroll_cost() -> int:
	return EconomyRules.reroll_cost(_db, int(state.get("rerolls", 0)))


## "" when [param slot] can be bought, else why not ("Not enough gold").
func unavailable_reason(slot: int) -> String:
	var it: Dictionary = item(slot)
	if it.is_empty():
		return "Nothing there"
	if bool(it.get("sold", false)):
		return "Sold"
	match str(it["kind"]):
		KIND_LUCK:
			if _run.luck >= EconomyRules.luck_cap(_db):
				return "Luck full"
		KIND_WHET:
			if _run.weapon_tier >= _db.balance_int(SEC, "merchant.weapon_tier_max"):
				return "Weapon at its best"
		KIND_CONSUMABLE:
			if _belt().is_full():
				return "Belt full"
	if price_of(slot) > _run.gold:
		return "Not enough gold"
	return ""


## Buys [param slot]: pays, applies, marks sold. {"ok", "reason", "lines": Array[String]}.
func buy(slot: int) -> Dictionary:
	var reason: String = unavailable_reason(slot)
	if not reason.is_empty():
		return {"ok": false, "reason": reason, "lines": []}
	var it: Dictionary = item(slot)
	var cost: int = price_of(slot)
	Wallet.new(_run).spend(cost)
	var lines: Array[String] = ["-%d gold" % cost]
	var id: String = str(it.get("id", ""))
	match str(it["kind"]):
		KIND_RELIC:
			RelicDraw.grant(_run, id)
			lines.append("Relic: %s" % display_name(slot))
		KIND_SCROLL:
			_run.spell_id = id
			lines.append("New spell: %s" % display_name(slot))
		KIND_CONSUMABLE:
			_belt().add(id)
			lines.append("+1 %s" % display_name(slot))
		KIND_LUCK:
			_run.luck = mini(EconomyRules.luck_cap(_db), _run.luck + 1)
			lines.append("+1 Luck")
		KIND_WEAPON:
			_run.weapon_id = id
			_run.weapon_tier = int(it.get("tier", 0))
			lines.append("New weapon: %s" % display_name(slot))
		KIND_WHET:
			_run.weapon_tier += 1
			lines.append("Weapon tier %d" % _run.weapon_tier)
		KIND_DEBT:
			RelicDraw.grant(_run, id)
			_run.tale_progress[_db.balance_string(SEC, "merchant.debt_settled_flag").trim_prefix(EventEffects.TALE_PROGRESS_PREFIX)] = 1
			lines.append("Debt settled: %s" % display_name(slot))
	it["sold"] = true
	changed.emit()
	return {"ok": true, "reason": "", "lines": lines}


## Pays for and rerolls the relics, scroll and consumables. The haggle stays
## used; a haggled item that is replaced loses its discount.
func reroll() -> bool:
	var cost: int = reroll_cost()
	if not Wallet.new(_run).spend(cost):
		return false
	var keep: Array = []
	var exclude: Array = []
	for it: Dictionary in items():
		if REROLLED_KINDS.has(str(it["kind"])):
			exclude.append(str(it.get("id", "")))
		else:
			keep.append(it)
	var fresh: Array = _roll_rerollable(exclude)
	state["items"] = fresh + keep
	state["rerolls"] = int(state.get("rerolls", 0)) + 1
	changed.emit()
	return true


## True when the one haggle of this visit is still available.
func can_haggle() -> bool:
	return not bool(state.get("haggle_used", false))


## Rolls the haggle (Charm DC from balance) on [param slot]. Call
## [method reroll_haggle] while [method can_reroll_haggle], then [method finish_haggle].
func haggle(slot: int, d20: D20) -> RollResult:
	var it: Dictionary = item(slot)
	var debt: bool = str(it.get("kind", "")) == KIND_DEBT
	if it.is_empty() or bool(it.get("sold", false)) or (debt and bool(state.get("debt_haggle_used", false))) or (not debt and not can_haggle()):
		return null
	_d20 = d20
	_pending_slot = slot
	_pending_roll = _roll_haggle()
	return _pending_roll


## True after a failed haggle roll while Luck is held.
func can_reroll_haggle() -> bool:
	return _pending_roll != null and not _pending_roll.success and _run.luck > 0


## Spends a Luck token and rerolls the pending haggle.
func reroll_haggle() -> RollResult:
	if not can_reroll_haggle():
		return _pending_roll
	_run.luck -= 1
	_pending_roll = _roll_haggle()
	_pending_roll.rerolled = true
	return _pending_roll


## Applies the pending haggle: success -15%, natural 20 -30%, failure nothing,
## natural 1 +10%. The debt haggle sets the debt to its haggled price instead.
## Returns the tier (&"great", &"success", &"failure", &"fumble").
func finish_haggle() -> StringName:
	if _pending_roll == null:
		return &""
	var r: RollResult = _pending_roll
	var it: Dictionary = item(_pending_slot)
	var t: StringName = &"success"
	if not r.success:
		t = &"fumble" if r.is_fumble else &"failure"
	elif r.natural == 20:
		t = &"great"
	if str(it.get("kind", "")) == KIND_DEBT:
		state["debt_haggle_used"] = true
		state["debt_haggled"] = r.success
	else:
		state["haggle_used"] = true
		state["haggle"] = {"slot": _pending_slot, "tier": String(t)}
		if t != &"failure":
			it["haggle"] = String(t)
	_pending_roll = null
	_pending_slot = -1
	changed.emit()
	return t


## Chance to win the haggle before rolling (F Haggle success chance).
func haggle_chance() -> float:
	var m: Dictionary = EconomyRules.check_mods(_db, _run, &"charm", int(_stat_of.call(&"charm")), &"check", [&"haggle_bonus"])
	return D20.chance(int(m["modifier"]), _db.balance_int(SEC, "haggle.dc"), int(m["advantage"]))


## True while "A Debt Called In" is active and the debt is unpaid.
func debt_open() -> bool:
	if _run.tale_id != _db.balance_string(SEC, "merchant.debt_tale_id"):
		return false
	return not EventEffects.truthy(EventEffects.read_flag(_db, _run, _profile, _db.balance_string(SEC, "merchant.debt_settled_flag")))


## Flat debt price: 150, or 100 after a won debt haggle, less 30 after paying the notice.
func debt_price() -> int:
	var p: int = _db.balance_int(SEC, "prices.debt_settle_haggled") if bool(state.get("debt_haggled", false)) else _db.balance_int(SEC, "prices.debt_settle")
	if EventEffects.truthy(EventEffects.read_flag(_db, _run, _profile, _db.balance_string(SEC, "merchant.debt_notice_flag"))):
		p -= _db.balance_int(SEC, "prices.debt_notice_discount")
	return maxi(p, 0)


## Display name of the item in [param slot].
func display_name(slot: int) -> String:
	var it: Dictionary = item(slot)
	var id: String = str(it.get("id", ""))
	match str(it.get("kind", "")):
		KIND_RELIC, KIND_DEBT:
			return str(_db.relic(id).get("name", id))
		KIND_SCROLL:
			return "%s scroll" % str(_db.spell(id).get("name", id))
		KIND_CONSUMABLE:
			return str(_db.consumable(id).get("name", id))
		KIND_LUCK:
			return "Luck token"
		KIND_WEAPON:
			return str(_db.weapon(id).get("name", id))
		KIND_WHET:
			return "Whet your blade"
	return id


## Tooltip body of the item in [param slot].
func description(slot: int) -> String:
	var it: Dictionary = item(slot)
	var id: String = str(it.get("id", ""))
	match str(it.get("kind", "")):
		KIND_RELIC:
			return "%s relic. %s" % [str(_db.relic(id).get("rarity", "")).capitalize(), str(_db.relic(id).get("description", ""))]
		KIND_DEBT:
			return "Settle what you owe the House and walk away with a receipt. %s" % str(_db.relic(id).get("description", ""))
		KIND_SCROLL:
			return "Replaces your spell. Old scrolls are left behind."
		KIND_CONSUMABLE:
			return str(_db.consumable(id).get("description", ""))
		KIND_LUCK:
			return "One more reroll for a failed check or save."
		KIND_WEAPON:
			return "Arrives at tier %d. Your current weapon is left on the counter." % int(it.get("tier", 0))
		KIND_WHET:
			return "Your weapon's tier rises by 1 (+15%% damage). Tier %d now." % _run.weapon_tier
	return ""


func _roll_haggle() -> RollResult:
	return EconomyRules.roll(_d20, _db, _run, &"charm", int(_stat_of.call(&"charm")), _db.balance_int(SEC, "haggle.dc"), &"check", [&"haggle_bonus"])


func _roll_rerollable(exclude: Array) -> Array:
	var out: Array = []
	var draw := RelicDraw.new(_db, _streams)
	var taken := PackedStringArray()
	for x: Variant in exclude:
		taken.append(str(x))
	var act: int = int(state.get("act", _run.act))
	var slots: Variant = _db.balance_value(SEC, "merchant.relic_slots.%d" % act, [])
	var all_slots: Array = (slots as Array).duplicate() if slots is Array else []
	if _profile != null and _profile.forge_level(_db.balance_string(SEC, "merchant.letter_of_credit_forge_id")) > 0:
		all_slots.append(_db.balance_value(SEC, "merchant.letter_of_credit_slot", []))
	for weights: Variant in all_slots:
		var w: Array[int] = []
		for x: Variant in (weights as Array):
			w.append(int(x))
		var id: String = draw.draw_rarity(draw.roll_rarity(w), _run, taken)
		if id.is_empty():
			continue
		taken.append(id)
		var rarity: String = str(_db.relic(id).get("rarity", "common"))
		out.append(_item(KIND_RELIC, id, _db.balance_int(SEC, "prices.relic.%s" % rarity)))
	var spells: Array[String] = []
	for s: Dictionary in _db.pool(&"spells"):
		var sid: String = str(s.get("id", ""))
		if sid != _run.spell_id and not exclude.has(sid):
			spells.append(sid)
	if spells.is_empty():
		for s: Dictionary in _db.pool(&"spells"):
			if str(s.get("id", "")) != _run.spell_id:
				spells.append(str(s.get("id", "")))
	if not spells.is_empty():
		out.append(_item(KIND_SCROLL, spells[_streams.range_int(RelicDraw.STREAM, 0, spells.size() - 1)], _db.balance_int(SEC, "prices.spell_scroll")))
	var excluded: Variant = _db.balance_value(SEC, "merchant.excluded_consumables", [])
	var pots: Array[Dictionary] = []
	for c: Dictionary in _db.pool(&"consumables"):
		if not (excluded as Array).has(str(c.get("id", ""))) and (c.get("price", {}) as Dictionary).has("gold"):
			pots.append(c)
	if not pots.is_empty():
		for n: int in _db.balance_int(SEC, "merchant.consumable_slots"):
			var c: Dictionary = pots[_streams.range_int(RelicDraw.STREAM, 0, pots.size() - 1)]
			out.append(_item(KIND_CONSUMABLE, str(c["id"]), int(c["price"]["gold"])))
	return out


func _roll_weapon() -> String:
	if _streams.range_float(RelicDraw.STREAM, 0.0, 1.0) >= _db.balance_float(SEC, "merchant.weapon_chance"):
		return ""
	var options: Array[String] = []
	for w: Dictionary in _db.pool(&"weapons"):
		var id: String = str(w.get("id", ""))
		var unlocked: bool = bool(w.get("starting", false)) or (_profile != null and _profile.is_unlocked(&"weapons", id))
		if id != _run.weapon_id and unlocked:
			options.append(id)
	if options.is_empty():
		return ""
	return options[_streams.range_int(RelicDraw.STREAM, 0, options.size() - 1)]


func _item(kind: String, id: String, base: int) -> Dictionary:
	var it: Dictionary = {"kind": kind, "id": id, "base": base, "sold": false, "haggle": ""}
	if kind == KIND_WEAPON:
		it["tier"] = TreasureRoll.found_tier(_db, _run, _profile)
	return it


func _belt() -> Belt:
	var lvl: int = _profile.forge_level(_db.balance_string(SEC, "belt.pouch_forge_id")) if _profile != null else 0
	return Belt.new(_db, _run, lvl)
