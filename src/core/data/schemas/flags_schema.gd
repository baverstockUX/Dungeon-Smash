extends RefCounted
## Schema for data/flags.json, the registry of every story flag (owner: dialogue-and-story.md).
## Ids use the flag pattern and may end in ".*" for keyed families.


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "flags", "kind": "list", "file": "flags.json", "list_key": "flags",
		"id_pattern": "flag",
		"fields": {
			"id": {"type": "string"},
			"type": {"type": "enum", "values": ["int", "bool", "string"]},
			"default": {"type": "any"},
			"key_type": {"type": "enum", "values": ["enemy", "boss", "tale"], "optional": true},
			"description": {"type": "string"},
		},
	}
