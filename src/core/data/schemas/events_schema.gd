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
			"tags": {"type": "array", "of": {"type": "string"}, "optional": true},
			"motif": {"type": "string", "optional": true},
			"text_by_tale": {"type": "map", "value": {"type": "string"}, "optional": true},
			"tale_only": {"type": "ref", "to": "tales", "optional": true},
			"placement": {"type": "dict", "optional": true, "fields": {
				"act": {"type": "int", "min": 1, "max": 3},
				"rows": {"type": "array", "of": {"type": "int", "min": 1}, "min_len": 2, "max_len": 2},
				"replaces": {"type": "string", "optional": true},
			}},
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
				"round": {"type": "int", "min": 1, "optional": true},
			}}},
		},
	}
