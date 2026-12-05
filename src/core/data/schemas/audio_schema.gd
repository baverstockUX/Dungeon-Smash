extends RefCounted
## Schema for data/audio.json (proposed in architecture section 4 row 20; owner: audio).
## Envelope: {"schema_version": 1, "cues": [...]}.


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "audio", "kind": "list", "file": "audio.json", "list_key": "cues",
		"fields": {
			"id": {"type": "id"},
			"stream": {"type": "res_path"},
			"bus": {"type": "enum", "values": ["Master", "Music", "SFX", "Ambience"]},
			"volume_db": {"type": "number", "optional": true},
			"loop": {"type": "bool", "optional": true},
		},
	}
