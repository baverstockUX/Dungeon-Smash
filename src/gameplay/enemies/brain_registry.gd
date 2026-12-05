class_name BrainRegistry
extends RefCounted
## Maps every [code]ai[/code] id in data/enemies.json to its brain script
## (architecture module 6). One brain per ai id; unknown ids fall back to
## [StandardBrain] with a warning so new data never crashes a room.

const BRAINS: Dictionary = {
	&"cellar_grunt": preload("res://src/gameplay/enemies/brains/cellar_grunt_brain.gd"),
	&"rat_swarm": preload("res://src/gameplay/enemies/brains/rat_swarm_brain.gd"),
	&"cellar_archer": preload("res://src/gameplay/enemies/brains/cellar_archer_brain.gd"),
	&"mould_caster": preload("res://src/gameplay/enemies/brains/mould_caster_brain.gd"),
	&"cinder_guest": preload("res://src/gameplay/enemies/brains/cinder_guest_brain.gd"),
	&"drowned_thrall": preload("res://src/gameplay/enemies/brains/drowned_thrall_brain.gd"),
	&"eel_lurker": preload("res://src/gameplay/enemies/brains/eel_lurker_brain.gd"),
	&"choir_wisp": preload("res://src/gameplay/enemies/brains/choir_wisp_brain.gd"),
	&"card_knight": preload("res://src/gameplay/enemies/brains/card_knight_brain.gd"),
	&"dice_imp": preload("res://src/gameplay/enemies/brains/dice_imp_brain.gd"),
	&"barrel_brute": preload("res://src/gameplay/enemies/brains/barrel_brute_brain.gd"),
	&"siren_matron": preload("res://src/gameplay/enemies/brains/siren_matron_brain.gd"),
	&"hollow_cantor": preload("res://src/gameplay/enemies/brains/hollow_cantor_brain.gd"),
	&"debt_collector": preload("res://src/gameplay/enemies/brains/debt_collector_brain.gd"),
	&"cellar_warden": preload("res://src/gameplay/enemies/bosses/cellar_warden_brain.gd"),
	&"rat_king": preload("res://src/gameplay/enemies/bosses/rat_king_brain.gd"),
	&"drowned_choirmaster": preload("res://src/gameplay/enemies/bosses/drowned_choirmaster_brain.gd"),
	&"lantern_keeper": preload("res://src/gameplay/enemies/bosses/lantern_keeper_brain.gd"),
	&"croupiers_champion": preload("res://src/gameplay/enemies/bosses/croupiers_champion_brain.gd"),
	&"croupier": preload("res://src/gameplay/enemies/bosses/croupier_brain.gd"),
}


## True when [param ai] has a registered brain.
static func has(ai: StringName) -> bool:
	return BRAINS.has(ai)


## Registered ai ids.
static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k: StringName in BRAINS:
		out.append(k)
	return out


## A new brain for [param def]. Bosses get no token pool (they hold their own).
static func create(def: EnemyDef, tune: EnemyTuning, rng: RandomNumberGenerator, tokens: AttackTokens = null, holder: int = 0) -> StandardBrain:
	var script: GDScript = BRAINS.get(def.ai, null)
	if script == null:
		push_warning("BrainRegistry: no brain for ai '%s' (%s); using StandardBrain" % [def.ai, def.id])
		return StandardBrain.new(def, tune, rng, null if def.is_boss() else tokens, holder)
	return script.new(def, tune, rng, null if def.is_boss() else tokens, holder)
