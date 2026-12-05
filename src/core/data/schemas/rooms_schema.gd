extends RefCounted
## Schema for data/rooms.json (game-data.md rule 2, architecture section 7, owner: rooms-and-floors.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "rooms", "kind": "list", "file": "rooms.json", "list_key": "rooms",
		"extra_envelope_keys": ["legend"],
		"fields": {
			"id": {"type": "id"},
			"act": {"type": "int", "min": 1, "max": 3},
			"kind": {"type": "enum", "values": ["fight", "elite", "boss"]},
			"grid": {"type": "array", "of": {"type": "string"}, "min_len": 1},
			"weight": {"type": "number", "min": 0, "max": 1000},
			"tags": {"type": "array", "of": {"type": "string"}},
			"tale_id": {"type": "ref", "to": "tales", "optional": true},
			"tileset": {"type": "string", "optional": true},
			"backdrop": {"type": "string", "optional": true},
			"legend": {"type": "map", "optional": true, "value": {"type": "any"}},
			"waves": {"type": "array", "min_len": 1, "max_len": 3, "of": {"type": "dict", "fields": {
				"delay_s": {"type": "number", "min": 0},
				"spawns": {"type": "array", "min_len": 1, "of": {"type": "dict", "fields": {
					"enemy_id": {"type": "ref", "to": "enemies"},
					"count": {"type": "int", "min": 1},
					"spawn_point": {"type": "string"},
				}}},
			}}},
		},
	}
