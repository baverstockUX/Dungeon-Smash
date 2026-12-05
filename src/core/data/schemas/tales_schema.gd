extends RefCounted
## Schema for data/tales.json (game-data.md rule 2, owner: tales.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "tales", "kind": "list", "file": "tales.json", "list_key": "tales",
		"fields": {
			"id": {"type": "id"},
			"name": {"type": "string"},
			"ledger_text": {"type": "string"},
			"unlock": {"type": "conditions"},
			"run_effects": {"type": "effects"},
			"boss_overrides": {"type": "map", "value": {"type": "ref", "to": "enemies"}},
			"extra_event_ids": {"type": "array", "of": {"type": "ref", "to": "events"}},
			"room_tags": {"type": "array", "of": {"type": "string"}},
			"completion": {"type": "conditions"},
			"completion_flag": {"type": "flag"},
		},
	}
