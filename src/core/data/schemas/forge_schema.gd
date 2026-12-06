extends RefCounted
## Schema for data/forge.json (game-data.md rule 2, owner: meta-progression.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "forge", "kind": "list", "file": "forge.json", "list_key": "forge",
		"fields": {
			"id": {"type": "id"},
			"name": {"type": "string"},
			"max_level": {"type": "int", "min": 1},
			"cost_embers": {"type": "array", "of": {"type": "int", "min": 0}},
			"effects_per_level": {"type": "effects"},
			"category": {"type": "string", "optional": true},
			"kind": {"type": "string", "optional": true},
			"desc": {"type": "string", "optional": true},
			"vendor": {"type": "ref", "to": "dialogue", "optional": true},
			"unlock": {"type": "conditions", "optional": true},
			"unlock_levels": {"type": "array", "of": {"type": "conditions"}, "optional": true},
			"requires_any": {"type": "array", "of": {"type": "ref", "to": "forge"}, "optional": true},
			"requires_all": {"type": "array", "of": {"type": "ref", "to": "forge"}, "optional": true},
		},
	}


## Rules pass: one Ember cost per level.
static func check(data: Dictionary, errors: Array[DataError]) -> void:
	var forge: Dictionary = data.get("entries", {}).get("forge", {})
	for id: String in forge:
		var e: Dictionary = forge[id]
		if e.get("cost_embers", []).size() != int(e.get("max_level", 0)):
			errors.append(DataError.make_error("forge.json", "", id, "",
				"cost_embers must have one entry per level (max_level %d)" % int(e.get("max_level", 0))))
