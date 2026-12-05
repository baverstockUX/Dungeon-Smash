extends RefCounted
## Schema for data/acts.json (game-data.md rule 2, owner: run-map.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "acts", "kind": "list", "file": "acts.json", "list_key": "acts",
		"fields": {
			"id": {"type": "id"},
			"number": {"type": "int", "min": 1, "max": 3},
			"name": {"type": "string"},
			"rows": {"type": "int", "min": 1},
			"nodes_per_row": {"type": "array", "of": {"type": "int", "min": 1}, "min_len": 2, "max_len": 2},
			"fixed_rows": {"type": "array", "of": {"type": "dict", "fields": {
				"row": {"type": "int", "min": 0},
				"type": {"type": "string"},
				"rule": {"type": "enum", "values": ["all", "at_least_one"]},
			}}},
			"node_weights": {"type": "map", "value": {"type": "number", "min": 0, "max": 1000}},
			"default_boss_id": {"type": "ref", "to": "enemies"},
		},
	}
