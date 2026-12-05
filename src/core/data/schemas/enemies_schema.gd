extends RefCounted
## Schema for data/enemies.json (game-data.md rule 2, owner: enemies.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "enemies", "kind": "list", "file": "enemies.json", "list_key": "enemies",
		"fields": {
			"id": {"type": "id"},
			"name": {"type": "string"},
			"act": {"type": "int", "min": 1, "max": 3},
			"tier": {"type": "enum", "values": ["normal", "elite", "boss"]},
			"hp": {"type": "int", "min": 1},
			"contact_damage": {"type": "int", "min": 0},
			"move_speed": {"type": "number", "min": 0},
			"xp": {"type": "int", "min": 0},
			"gold": {"type": "array", "of": {"type": "int", "min": 0}, "min_len": 2, "max_len": 2},
			"embers": {"type": "int", "min": 0},
			"ai": {"type": "string"},
			"sprite": {"type": "res_path"},
			"attacks": {"type": "array", "of": {"type": "dict", "fields": {
				"id": {"type": "id"},
				"damage": {"type": "int", "min": 0},
				"telegraph_s": {"type": "number", "min": 0},
				"cooldown_s": {"type": "number", "min": 0},
				"save": {"type": "dict", "nullable": true, "fields": {
					"stat": {"type": "string"},
					"dc": {"type": "int", "min": 1, "max": 30},
				}},
			}}},
		},
	}


## Rules pass: every attack telegraph is at least balance.combat.min_telegraph_s.
static func check(data: Dictionary, errors: Array[DataError]) -> void:
	var combat: Dictionary = data.get("balance", {}).get("combat", {})
	if not combat.has("min_telegraph_s"):
		return
	var floor_s: float = float(combat["min_telegraph_s"])
	var enemies: Dictionary = data.get("entries", {}).get("enemies", {})
	for id: String in enemies:
		var attacks: Array = enemies[id].get("attacks", [])
		for i: int in attacks.size():
			var t: float = float(attacks[i].get("telegraph_s", 0.0))
			if t < floor_s:
				errors.append(DataError.make_error("enemies.json", "", id, "attacks[%d]" % i,
					"telegraph_s %s is below balance.combat.min_telegraph_s %s" % [t, floor_s]))
