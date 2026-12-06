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
			"changes": {"type": "array", "of": {"type": "string"}, "optional": true},
			"reward_relic": {"type": "string", "optional": true},
			"reward_text": {"type": "string", "optional": true},
			"boss_line": {"type": "string", "optional": true},
			"planned_boss_overrides": {"type": "map", "value": {"type": "ref", "to": "enemies"}, "optional": true},
			"planned_events": {"type": "map", "optional": true, "value": {"type": "dict", "fields": {
				"act": {"type": "int", "min": 1, "max": 3},
				"rows": {"type": "array", "of": {"type": "int", "min": 1}, "min_len": 2, "max_len": 2},
				"replaces": {"type": "string", "optional": true},
			}}},
			"pinned": {"type": "bool", "optional": true},
			"requires_act": {"type": "int", "min": 1, "max": 3, "optional": true},
			"base_weight": {"type": "number", "min": 0, "optional": true},
			"on_complete": {"type": "effects", "optional": true},
			"on_first_complete": {"type": "effects", "optional": true},
			"enemy_weight_mult": {"type": "map", "value": {"type": "number", "min": 0}, "optional": true},
			"enemy_swaps": {"type": "map", "value": {"type": "ref", "to": "enemies"}, "optional": true},
			"elite_overrides": {"type": "map", "value": {"type": "ref", "to": "enemies"}, "optional": true},
			"event_pool": {"type": "map", "value": {"type": "string"}, "optional": true},
			"debt": {"type": "dict", "optional": true, "fields": {
				"amount": {"type": "int", "min": 0},
				"haggle_cut": {"type": "int", "min": 0},
				"collector_scale": {"type": "array", "of": {"type": "number", "min": 0}},
			}},
		},
	}
