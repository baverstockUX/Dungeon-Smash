extends RefCounted
## Schema for data/perks.json (game-data.md rule 2, owner: progression.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "perks", "kind": "list", "file": "perks.json", "list_key": "perks",
		"fields": {
			"id": {"type": "id"},
			"name": {"type": "string"},
			"description": {"type": "string"},
			"weight": {"type": "number", "min": 0, "max": 1000},
			"max_stacks": {"type": "int", "min": 1},
			"min_level": {"type": "int", "min": 1},
			"requires": {"type": "conditions"},
			"effects": {"type": "effects"},
		},
	}
