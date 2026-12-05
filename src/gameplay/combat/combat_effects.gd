class_name CombatEffects
extends RefCounted
## Registers the spell effect types used by [code]data/spells.json[/code] so
## the validator checks their parameters at boot (game-data.md rule 3). The
## handlers only record the effect in [code]ctx.extra["spell_actions"][/code];
## [SpellCaster] and the player body carry the spell out in the world.


## Called once from [code]Composition.register_effects[/code].
static func register(registry: EffectRegistry) -> void:
	var cast: Dictionary = {"type": "number", "min": 0}
	var knock: Dictionary = {"type": "array", "of": {"type": "number"}, "min_len": 2, "max_len": 2}
	var element: Dictionary = {"type": "enum", "values": ["physical", "fire", "frost", "arcane", "poison"]}
	registry.register(&"spell_projectile", CombatEffects._record, {
		"cast_s": cast, "speed": {"type": "number", "min": 0}, "radius": {"type": "number", "min": 1},
		"life_s": {"type": "number", "min": 0}, "knock": knock, "element": element,
	})
	registry.register(&"spell_nova", CombatEffects._record, {
		"cast_s": cast, "radius": {"type": "number", "min": 1}, "freeze_s": {"type": "number", "min": 0},
		"boss_slow_pct": {"type": "number", "min": 0, "max": 1}, "poise": {"type": "number", "min": 0}, "element": element,
	})
	registry.register(&"spell_ward", CombatEffects._record, {"cast_s": cast, "duration_s": {"type": "number", "min": 0}})
	registry.register(&"spell_blink", CombatEffects._record, {
		"cast_s": cast, "distance": {"type": "number", "min": 0}, "invuln_s": {"type": "number", "min": 0},
	})


static func _record(effect: Dictionary, ctx: EffectContext) -> void:
	var actions: Array = ctx.extra.get("spell_actions", [])
	actions.append(effect)
	ctx.extra["spell_actions"] = actions
