class_name SpellCaster
extends RefCounted
## The one spell slot and the mana pool (combat.md R7, F2, F3). Pure: the body
## asks [method can_cast], starts the Cast state, and on completion calls
## [method spend] and builds the effect from [method effect]. Mana regenerates
## at all times, including during casts.
##
## A spell entry is [code]data/spells.json[/code]: [code]mana_cost[/code],
## [code]power[/code] (base damage, or Ward absorb per point of spell power)
## and one effect of type [code]spell_projectile[/code], [code]spell_nova[/code],
## [code]spell_ward[/code] or [code]spell_blink[/code] (see [CombatEffects]).
##
## Usage:
## [codeblock]
## var caster := SpellCaster.new(db, DamageCalc.new(db))
## caster.configure("firebolt", mods, weapon)
## if caster.can_cast(): ...
## [/codeblock]

signal mana_changed(mana: int, max_mana: int)
## Cast input with too little mana (combat.md acceptance 11: fizzle sound).
signal fizzled(spell_id: String)

const KIND_PROJECTILE: StringName = &"spell_projectile"
const KIND_NOVA: StringName = &"spell_nova"
const KIND_WARD: StringName = &"spell_ward"
const KIND_BLINK: StringName = &"spell_blink"

var spell_id: String = ""
var spell: Dictionary = {}
var mana: int = 0
var max_mana: int = 100
var _db: GameDb
var _calc: DamageCalc
var _mods: Dictionary = {}
var _weapon_spell_mult: float = 1.0
var _regen_carry: float = 0.0


func _init(db: GameDb, calc: DamageCalc) -> void:
	_db = db
	_calc = calc


## Equips [param id] (empty for none) and recomputes F3 from [param mods] and
## [param weapon]. Mana is clamped to the new maximum.
func configure(id: String, mods: Dictionary, weapon: Dictionary) -> void:
	_mods = mods
	_weapon_spell_mult = float(weapon.get("spell_power_mult", 1.0))
	equip(id)
	var wits: int = _calc.stat_mod(mods, &"wits")
	max_mana = maxi(1, _calc.mana_max(wits, int(mods.get("deep_reserves", 0)), int(mods.get("mana_max_bonus", 0))))
	mana = clampi(mana, 0, max_mana)
	mana_changed.emit(mana, max_mana)


## Swaps the spell (weapons-and-relics.md: the new spell starts ready; mana unchanged).
func equip(id: String) -> void:
	spell_id = id
	spell = _db.spell(id) if id != "" else {}
	if spell.is_empty():
		spell_id = ""


## True when a spell is equipped.
func has_spell() -> bool:
	return not spell.is_empty()


## The spell's single effect dictionary.
func effect() -> Dictionary:
	var effects: Array = spell.get("effects", [])
	return effects[0] if effects.size() > 0 and effects[0] is Dictionary else {}


## Effect type (KIND_*), or &"" without a spell.
func kind() -> StringName:
	return StringName(String(effect().get("type", "")))


## F3 cost after Arcane Echo stacks and relic reduction.
func cost() -> int:
	if not has_spell():
		return 0
	return _calc.spell_cost(int(spell.get("mana_cost", 0)), int(_mods.get("arcane_echo", 0)), float(_mods.get("spell_cost_reduction", 0.0)))


## Cast time in seconds (0 for instant Blink).
func cast_time() -> float:
	return float(effect().get("cast_s", 0.0))


## True when a spell is equipped and affordable.
func can_cast() -> bool:
	return has_spell() and mana >= cost()


## F2 spell power for the equipped weapon, Wits and relics.
func spell_power() -> float:
	return _calc.spell_power(_calc.stat_mod(_mods, &"wits"), _weapon_spell_mult, float(_mods.get("spell_power_bonus", 0.0)))


## Base power from data (damage for bolts and novas, absorb per SP for Ward).
func base_power() -> float:
	return float(spell.get("power", 0.0))


## Spends the cost when the cast completes. Returns false (and fizzles) when short.
func spend() -> bool:
	if not can_cast():
		fizzled.emit(spell_id)
		return false
	mana -= cost()
	mana_changed.emit(mana, max_mana)
	return true


## Adds [param amount] mana (Oak Staff Channel, relic hooks), capped.
func add_mana(amount: int) -> void:
	var before: int = mana
	mana = clampi(mana + amount, 0, max_mana)
	if mana != before:
		mana_changed.emit(mana, max_mana)


## Regenerates mana_regen per second over [param dt].
func regen(dt: float) -> void:
	if mana >= max_mana:
		_regen_carry = 0.0
		return
	_regen_carry += _db.balance_float("combat", "mana_regen", 5.0) * dt
	var whole: int = int(floor(_regen_carry))
	if whole > 0:
		_regen_carry -= whole
		add_mana(whole)


## Ward absorb amount: power x SP, rounded.
func ward_absorb() -> int:
	return roundi(base_power() * spell_power())


## Builds the HitInfo of a damaging spell with its single [param roll].
## [param facing] orients the knockback; T is applied by the target.
func build_hit(roll: RollResult, facing: int, source: Node2D) -> HitInfo:
	var e: Dictionary = effect()
	var hit := HitInfo.new()
	hit.source = source
	hit.team = &"player"
	hit.roll = roll
	hit.move_id = StringName(spell_id)
	hit.is_crit = roll != null and roll.is_crit
	hit.is_fumble = roll != null and roll.is_fumble
	hit.raw_damage = _calc.spell_raw(base_power(), spell_power(), _calc.roll_factor(roll, _mods))
	hit.damage = _calc.clamp_damage(hit.raw_damage)
	hit.element = StringName(String(e.get("element", "arcane")))
	hit.tags = [&"spell", StringName(spell_id)]
	var knock: Variant = e.get("knock", [0, 0])
	if knock is Array and (knock as Array).size() >= 2:
		hit.knockback = _calc.knockback(Vector2(float(knock[0]), float(knock[1])), roll, facing)
	hit.freeze_s = float(e.get("freeze_s", 0.0))
	hit.slow_pct = float(e.get("boss_slow_pct", 0.0))
	hit.poise_damage = float(e.get("poise", 0.0)) if not hit.is_fumble else 0.0
	hit.can_stagger = not hit.is_fumble and hit.knockback != Vector2.ZERO
	hit.stagger_base = _db.balance_float("combat", "stagger_base", 0.22)
	hit.stagger_per_knock = _db.balance_float("combat", "stagger_per_knock", 2800.0)
	if kind() == KIND_PROJECTILE:
		hit.tags.append(&"projectile")
	return hit
