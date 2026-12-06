extends RefCounted
## Schema for data/fortune.json, a document file (game-data.md rule 2, owners: tavern-hub.md, d20-resolution.md).
## The band coverage rule (1 to 20, no gap or overlap) belongs to the fortune owner: add it as check().


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "fortune", "kind": "document", "file": "fortune.json",
		"fields": {
			"bands": {"type": "array", "of": {"type": "dict", "fields": {
				"min": {"type": "int", "min": 1, "max": 20},
				"max": {"type": "int", "min": 1, "max": 20},
				"label": {"type": "string"},
				"effects": {"type": "effects"},
				"id": {"type": "id", "optional": true},
				"desc": {"type": "string", "optional": true},
			}}},
			"pity": {"type": "dict", "fields": {
				"after_bad_rolls": {"type": "int", "min": 0},
				"bonus": {"type": "int", "min": 0},
			}},
		},
	}
