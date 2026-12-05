extends RefCounted
## Schema for data/spells.json (game-data.md rule 2, owner: combat.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "spells", "kind": "list", "file": "spells.json", "list_key": "spells",
		"fields": {
			"id": {"type": "id"},
			"name": {"type": "string"},
			"mana_cost": {"type": "int", "min": 0},
			"cooldown_s": {"type": "number", "min": 0},
			"power": {"type": "number", "min": 0},
			"effects": {"type": "effects"},
		},
	}
