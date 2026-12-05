extends RefCounted
## Schema for data/events.json (game-data.md rule 2, owner: events.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "events", "kind": "list", "file": "events.json", "list_key": "events",
		"fields": {
			"id": {"type": "id"},
			"title": {"type": "string"},
			"acts": {"type": "array", "of": {"type": "int", "min": 1, "max": 3}},
			"text": {"type": "string"},
			"art": {"type": "res_path"},
			"weight": {"type": "number", "min": 0, "max": 1000},
			"once_per_run": {"type": "bool"},
			"requires": {"type": "conditions"},
			"options": {"type": "array", "min_len": 1, "of": {"type": "dict", "fields": {
				"id": {"type": "id"},
				"text": {"type": "string"},
				"requires": {"type": "conditions", "optional": true},
				"cost": {"type": "dict", "optional": true, "fields": {
					"gold": {"type": "int", "min": 0, "optional": true},
					"hp": {"type": "int", "min": 0, "optional": true},
				}},
				"check": {"type": "dict", "optional": true, "nullable": true, "fields": {
					"stat": {"type": "string"},
					"dc": {"type": "int", "min": 1, "max": 30},
				}},
				"success": {"type": "effects"},
				"failure": {"type": "effects", "optional": true},
			}}},
		},
	}
