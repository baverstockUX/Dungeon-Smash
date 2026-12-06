class_name EnemyDef
extends RefCounted
## One enemy as spawned: the data entry from data/enemies.json resolved for
## an act (F1 scaling), a Tale variant and spawn options. Pure data; built by
## [EnemyFactory] and read by [EnemyBrain] and [EnemyBody].

const TIER_NORMAL: StringName = &"normal"
const TIER_ELITE: StringName = &"elite"
const TIER_BOSS: StringName = &"boss"

var id: String = ""
var name: String = ""
## Name shown on boss and elite bars ("The Cellar Warden").
var display_name: String = ""
var tier: StringName = TIER_NORMAL
var home_act: int = 1
## Act the enemy was spawned in.
var act: int = 1
var max_hp: int = 1
var speed: float = 0.0
var poise: float = 0.0
var knock_mult: float = 1.0
var damage_taken_mult: float = 1.0
var base_xp: int = 0
var no_xp: bool = false
var gold_tier: int = 0
var ai: StringName = &""
## Folder under res://assets/art/sprites/ (may differ from [member id]).
var art_id: String = ""
## Body collision size in px (width, height); origin at the feet.
var body_size: Vector2 = Vector2(28, 44)
## Boss phase thresholds as HP ratios, descending (e.g. [0.6, 0.25]).
var phases: Array[float] = []
var attacks: Array[EnemyAttack] = []
## Tale id the enemy was spawned under ("" for none).
var tale: String = ""
## F1 ratios applied (stat_a / stat_h).
var hp_scale: float = 1.0
var dmg_scale: float = 1.0
## Kill rewards at the spawn act (0 when [member no_xp]).
var xp_value: int = 0
var gold_value: int = 0
## Members this one body stands for: 1, or pack_size when the art draws the
## whole pack in one cell (a Rat Swarm with art, see [method EnemyFactory.create_group]).
var pack_count: int = 1
var _params: Dictionary = {}
var _variant: Dictionary = {}


## Returns a copy of a data [param raw] entry with the extension marks
## removed: enemies.json writes the enemies.md fields the core schema does not
## list yet with a leading underscore ([code]_poise[/code]), which
## DataValidator skips. Applies to the entry, each attack and each attack's
## save. An unmarked key wins over its marked twin, so the data can drop the
## marks once the schema lists the fields.
static func unmark(raw: Dictionary) -> Dictionary:
	var entry: Dictionary = _unmark_level(raw)
	var attacks: Array = []
	for a: Variant in entry.get("attacks", []):
		if a is Dictionary:
			var ad: Dictionary = _unmark_level(a)
			if ad.get("save") is Dictionary:
				ad["save"] = _unmark_level(ad["save"])
			attacks.append(ad)
	entry["attacks"] = attacks
	return entry


static func _unmark_level(src: Dictionary) -> Dictionary:
	var out: Dictionary = src.duplicate()
	for key: Variant in src:
		var k: String = str(key)
		if k.length() > 1 and k.begins_with("_"):
			out.erase(key)
			var plain: String = k.substr(1)
			if not src.has(plain):
				out[plain] = src[key]
	return out


## Builds a def from a data [param entry] for [param p_act]. [param options]:
## [code]scale[/code] (float, replaces F1 with home value x scale),
## [code]no_xp[/code] (bool), [code]tale[/code] (String), [code]pack[/code]
## (int, one body standing for that many pack members: HP, XP and gold are
## multiplied by it and [code]params.pack_art[/code] sets the body size,
## the damage multiplier and the melee attack box).
static func from_entry(raw_entry: Dictionary, p_act: int, tune: EnemyTuning, options: Dictionary = {}) -> EnemyDef:
	var entry: Dictionary = unmark(raw_entry)
	var d := EnemyDef.new()
	d.id = String(entry.get("id", ""))
	d.name = String(entry.get("name", d.id))
	d.display_name = String(entry.get("display_name", d.name))
	d.tier = StringName(String(entry.get("tier", "normal")))
	d.home_act = int(entry.get("act", 1))
	d.act = clampi(p_act, 1, 3)
	d.tale = String(options.get("tale", ""))
	var base_hp: float = float(entry.get("hp", 1))
	if options.has("scale"):
		var s: float = float(options["scale"])
		d.max_hp = maxi(1, EnemyScaling.scale_by_factor(base_hp, s))
		d.hp_scale = s
		d.dmg_scale = s
	else:
		d.max_hp = maxi(1, EnemyScaling.scale_stat(base_hp, d.home_act, d.act, tune.f("hp_mult_step")))
		d.hp_scale = EnemyScaling.hp_mult(d.act, tune.f("hp_mult_step")) / EnemyScaling.hp_mult(d.home_act, tune.f("hp_mult_step"))
		d.dmg_scale = EnemyScaling.dmg_mult(d.act, tune.f("dmg_mult_step")) / EnemyScaling.dmg_mult(d.home_act, tune.f("dmg_mult_step"))
	d.speed = float(entry.get("move_speed", 0))
	d.poise = roundf(float(entry.get("poise", 0)) * (d.hp_scale if options.has("scale") else 1.0))
	d.knock_mult = float(entry.get("knock_mult", 1.0))
	d.damage_taken_mult = float(entry.get("damage_taken_mult", 1.0))
	d.base_xp = int(entry.get("base_xp", entry.get("xp", 0)))
	d.no_xp = bool(entry.get("no_xp", false)) or bool(options.get("no_xp", false))
	d.gold_tier = int(entry.get("gold_tier", 0))
	d.ai = StringName(String(entry.get("ai", d.id)))
	d.art_id = String(entry.get("art_id", d.id))
	var b: Array = entry.get("body", [28, 44])
	if b.size() == 2:
		d.body_size = Vector2(float(b[0]), float(b[1]))
	for p: Variant in entry.get("phases", []):
		d.phases.append(float(p))
	d._params = entry.get("params", {})
	var variants: Dictionary = entry.get("variants", {})
	d._variant = variants.get(d.tale, {})
	d.pack_count = maxi(1, int(options.get("pack", 1)))
	var pack_art: Dictionary = d._params.get("pack_art", {}) if d.pack_count > 1 else {}
	var dmg_mult: float = 1.0
	if d.pack_count > 1:
		d.max_hp *= d.pack_count
		var pb: Array = pack_art.get("body", [])
		if pb.size() == 2:
			d.body_size = Vector2(float(pb[0]), float(pb[1]))
		dmg_mult = float(pack_art.get("damage_mult", 1.0))
	for a: Variant in entry.get("attacks", []):
		if a is Dictionary:
			var ad: Dictionary = a
			if pack_art.has("attack_params") and String(ad.get("kind", "melee")) == "melee":
				ad = ad.duplicate()
				var ap: Dictionary = (ad.get("params", {}) as Dictionary).duplicate()
				ap.merge(pack_art["attack_params"], true)
				ad["params"] = ap
			d.attacks.append(EnemyAttack.from_entry(ad, d.dmg_scale * dmg_mult))
	if d.no_xp:
		d.xp_value = 0
		d.gold_value = 0
	else:
		d.xp_value = EnemyScaling.kill_xp(d.base_xp, d.act, tune.list("xp_act_mult")) * d.pack_count
		d.gold_value = EnemyScaling.kill_gold(d.gold_tier, d.act, tune.f("gold_act_step")) * d.pack_count
	return d


## True for bosses.
func is_boss() -> bool:
	return tier == TIER_BOSS


## True for elites.
func is_elite() -> bool:
	return tier == TIER_ELITE


## The attack with [param attack_id], or null.
func attack(attack_id: String) -> EnemyAttack:
	for a: EnemyAttack in attacks:
		if a.id == attack_id:
			return a
	return null


## A behaviour parameter; a Tale variant value overrides the base value.
func param(key: String, fallback: Variant = null) -> Variant:
	if _variant.has(key):
		return _variant[key]
	return _params.get(key, fallback)


## A behaviour parameter as float.
func pf(key: String, fallback: float = 0.0) -> float:
	return float(param(key, fallback))


## True when the Tale variant defines [param key].
func has_variant(key: String) -> bool:
	return _variant.has(key)


## Tell floor for [param a] by this enemy's tier (Core Rule 2).
func tell_floor(a: EnemyAttack, tune: EnemyTuning) -> float:
	return EnemyScaling.tell_floor(tier, a.is_save(), tune.f("tell_floor_normal"), tune.f("tell_floor_elite"), tune.f("tell_floor_save"))
