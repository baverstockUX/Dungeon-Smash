class_name BuildEffects
extends RefCounted
## The effect vocabulary of the run build (weapons-and-relics.md relic effect
## keys, progression.md R7 perks, tales.md map rules), registered at boot so
## data/relics.json, data/perks.json and data/tales.json validate.
##
## Four effect types:
## [codeblock]
## {"type": "build_modifier", "key": "crit_range", "value": 1}                    # passive, summed by ModifierStack
## {"type": "build_modifier", "key": "check_bonus", "value": 2, "stat": "charm"}  # qualified by stat or tag
## {"type": "build_hook", "on": "on_crit", "action": "heal", "amount": 3, "cap": 15}  # fired by RelicHooks
## {"type": "map_pin", "event_id": "brewer_barrels", "act": 1, "row_min": 2, "row_max": 2}  # Tale event pin
## {"type": "map_swap_treasure", "event_id": "deed_room", "act": 3, "row": 4}     # Tale Treasure swap
## [/codeblock]
## Modifiers and hooks are read from owned relics and perks by
## [ModifierStack] and [RelicHooks]; applying them through the registry does
## nothing (they are passive). Map effects are read by [MapGenerator].

## Hook actions (see [RelicHooks]).
const HOOK_ACTIONS: PackedStringArray = [
	"heal", "heal_pct", "luck", "luck_refill", "gold", "reroll", "survive", "burst", "burn", "natural_as",
]
## Hook limits: how often a hook may fire before its scope resets.
const HOOK_LIMITS: PackedStringArray = ["none", "room", "act", "run"]


## Registers the four effect types into [param registry]. Called once from
## [method Composition.register_effects].
static func register(registry: EffectRegistry) -> void:
	registry.register(&"build_modifier", _passive, {
		"key": {"type": "enum", "values": Array(ModifierStack.KEYS)},
		"value": {"type": "number"},
		"stat": {"type": "string", "optional": true},
		"tag": {"type": "string", "optional": true},
	})
	registry.register(&"build_hook", _passive, {
		"on": {"type": "enum", "values": Array(RelicHooks.EVENTS)},
		"action": {"type": "enum", "values": Array(HOOK_ACTIONS)},
		"amount": {"type": "number", "optional": true},
		"per_level": {"type": "number", "optional": true},
		"radius": {"type": "number", "min": 0, "optional": true},
		"duration_s": {"type": "number", "min": 0, "optional": true},
		"every": {"type": "int", "min": 1, "optional": true},
		"limit": {"type": "enum", "values": Array(HOOK_LIMITS), "optional": true},
		"cap": {"type": "number", "min": 0, "optional": true},
		"node_types": {"type": "array", "of": {"type": "string"}, "optional": true},
		"natural": {"type": "int", "min": 1, "max": 20, "optional": true},
		"if_luck_at_most": {"type": "int", "min": 0, "optional": true},
		"invuln_s": {"type": "number", "min": 0, "optional": true},
		"heal_pct": {"type": "number", "min": 0, "optional": true},
		"inert_after": {"type": "bool", "optional": true},
		"group": {"type": "string", "optional": true},
	})
	registry.register(&"map_pin", _passive, {
		"event_id": {"type": "ref", "to": "events"},
		"act": {"type": "int", "min": 1, "max": 3},
		"row_min": {"type": "int", "min": 1},
		"row_max": {"type": "int", "min": 1},
	})
	registry.register(&"map_swap_treasure", _passive, {
		"event_id": {"type": "ref", "to": "events"},
		"act": {"type": "int", "min": 1, "max": 3},
		"row": {"type": "int", "min": 1},
	})


static func _passive(_effect: Dictionary, _ctx: EffectContext) -> void:
	return
