extends RefCounted
## Schema for data/consumables.json (game-data.md rule 2, owner: run-economy.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "consumables", "kind": "list", "file": "consumables.json", "list_key": "consumables",
		"fields": {
			"id": {"type": "id"},
			"name": {"type": "string"},
			"description": {"type": "string"},
			"price": {"type": "dict", "fields": {
				"gold": {"type": "int", "min": 0, "optional": true},
				"embers": {"type": "int", "min": 0, "optional": true},
			}},
			"effects": {"type": "effects"},
		},
	}
