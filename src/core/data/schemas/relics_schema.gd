extends RefCounted
## Schema for data/relics.json (game-data.md rule 2, owner: weapons-and-relics.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "relics", "kind": "list", "file": "relics.json", "list_key": "relics",
		"fields": {
			"id": {"type": "id"},
			"name": {"type": "string"},
			"rarity": {"type": "enum", "values": ["common", "uncommon", "rare", "boss"]},
			"description": {"type": "string"},
			"effects": {"type": "effects"},
			"tags": {"type": "array", "of": {"type": "string"}},
			"pool_weight": {"type": "number", "min": 0, "max": 1000},
			"unlock": {"type": "conditions", "optional": true},
		},
	}
