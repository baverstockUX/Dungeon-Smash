extends RefCounted
## Schema for data/dialogue/<speaker_id>.json, one file per speaker (owner: dialogue-and-story.md).
## Envelope: {"schema_version": 1, "dialogue": [ {speaker entry} ]}.


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "dialogue", "kind": "list", "file": "dialogue/", "list_key": "dialogue",
		"id_field": "speaker_id",
		"fields": {
			"speaker_id": {"type": "id"},
			"name": {"type": "string"},
			"portrait": {"type": "res_path"},
			"lines": {"type": "array", "min_len": 1, "of": {"type": "dict", "fields": {
				"id": {"type": "id"},
				"text": {"type": "string"},
				"priority": {"type": "int"},
				"conditions": {"type": "conditions"},
				"once": {"type": "bool"},
				"effects": {"type": "effects"},
				"next": {"type": "string", "optional": true, "nullable": true},
				"focus": {"type": "string", "optional": true},
				"chain": {"type": "bool", "optional": true},
				"choices": {"type": "array", "optional": true, "of": {"type": "dict", "fields": {
					"text": {"type": "string"},
					"next": {"type": "string"},
					"conditions": {"type": "conditions", "optional": true},
				}}},
			}}},
		},
	}


## Rules pass: unique line ids per speaker, a fallback line with no conditions,
## and every next names a line of the same speaker.
static func check(data: Dictionary, errors: Array[DataError]) -> void:
	var speakers: Dictionary = data.get("entries", {}).get("dialogue", {})
	for id: String in speakers:
		var file: String = "dialogue/%s.json" % id
		var lines: Array = speakers[id].get("lines", [])
		var seen: Dictionary = {}
		var has_fallback: bool = false
		for line: Dictionary in lines:
			var line_id: String = line.get("id", "")
			if seen.has(line_id):
				errors.append(DataError.make_error(file, "", id, "", "line id \"%s\" is used twice" % line_id))
			seen[line_id] = true
			if line.get("conditions", []).is_empty():
				has_fallback = true
		if not has_fallback:
			errors.append(DataError.make_error(file, "", id, "", "speaker needs at least one line with no conditions"))
		for line: Dictionary in lines:
			var targets: Array = []
			if line.get("next") is String:
				targets.append(line["next"])
			for c: Dictionary in line.get("choices", []):
				targets.append(c.get("next", ""))
			for t: Variant in targets:
				if not seen.has(t):
					errors.append(DataError.make_error(file, "", id, "lines id=%s" % line.get("id", ""),
						"next \"%s\" is not a line of this speaker" % t))
