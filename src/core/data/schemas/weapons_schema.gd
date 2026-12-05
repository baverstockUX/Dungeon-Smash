extends RefCounted
## Schema for data/weapons.json (game-data.md rule 2, owners: weapons-and-relics.md, combat.md).


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	return {
		"type": "weapons", "kind": "list", "file": "weapons.json", "list_key": "weapons",
		"fields": {
			"id": {"type": "id"},
			"name": {"type": "string"},
			"starting": {"type": "bool"},
			"combo": {"type": "array", "of": {"type": "id"}},
			"attacks": {"type": "map", "value": {"type": "dict", "fields": {
				"startup_s": {"type": "number", "min": 0},
				"active_s": {"type": "number", "min": 0},
				"recovery_s": {"type": "number", "min": 0},
				"damage": {"type": "int", "min": 0},
				"knock": {"type": "array", "of": {"type": "number"}, "min_len": 2, "max_len": 2},
				"size": {"type": "array", "of": {"type": "number", "min": 0}, "min_len": 2, "max_len": 2},
				"offset": {"type": "array", "of": {"type": "number"}, "min_len": 2, "max_len": 2},
				"hit_stop_s": {"type": "number", "min": 0},
				"shake": {"type": "number", "min": 0},
				"lunge": {"type": "number"},
			}}},
			"scaling": {"type": "dict", "fields": {
				"might": {"type": "number"}, "finesse": {"type": "number"}, "wits": {"type": "number"},
			}},
			"crit_range_bonus": {"type": "int", "min": 0, "max": 3},
			"spell_power_mult": {"type": "number", "min": 0},
		},
	}


## Rules pass: exactly one starting weapon when any exist; combo names real attacks.
static func check(data: Dictionary, errors: Array[DataError]) -> void:
	var weapons: Dictionary = data.get("entries", {}).get("weapons", {})
	if weapons.is_empty():
		return
	var starting: int = 0
	for id: String in weapons:
		var w: Dictionary = weapons[id]
		if w.get("starting", false):
			starting += 1
		var attacks: Dictionary = w.get("attacks", {})
		var combo: Array = w.get("combo", [])
		for i: int in combo.size():
			if not attacks.has(combo[i]):
				errors.append(DataError.make_error("weapons.json", "", id, "",
					"combo[%d] \"%s\" is not an attack of this weapon" % [i, combo[i]]))
	if starting != 1:
		errors.append(DataError.make_error("weapons.json", "", "", "",
			"exactly one weapon must have starting true (found %d)" % starting))
