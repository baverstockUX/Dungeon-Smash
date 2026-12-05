class_name SchemaTable
extends RefCounted
## The table of content types: which file holds each, its envelope key and the
## field schema the [DataValidator] checks (game-data.md rules 1 and 2).
##
## Each type's schema lives in its own file,
## [code]src/core/data/schemas/<type>_schema.gd[/code], so feature programmers
## extend their own type without touching anyone else's. A schema script has:
## [codeblock]
## static func schema() -> Dictionary      # required
## static func check(data: Dictionary, errors: Array[DataError]) -> void  # optional rules pass
## [/codeblock]
##
## Schema dictionary keys:
## [codeblock]
## {
##   "type": "enemies",            # type id, also the GameDb lookup key
##   "kind": "list",               # "list" (entries with ids) or "document" (one object)
##   "file": "enemies.json",       # data-relative file, or "dialogue/" for one file per entry
##   "list_key": "enemies",        # envelope key holding the list (list kind)
##   "id_field": "id",             # optional, default "id"
##   "id_pattern": "id",           # optional: "id" (default) or "flag"
##   "fields": {"hp": {"type": "int", "min": 1}, ...},
## }
## [/codeblock]
## Field specs are described in [DataValidator]. A test can build its own
## table with [code]SchemaTable.new(false)[/code] and [method set_schema].
##
## Usage:
## [codeblock]
## var table := SchemaTable.new()
## var t: StringName = table.type_for_file("relics.json")  # &"relics"
## [/codeblock]

## Every built-in content type and its schema script. Add one line per new type.
const SCRIPTS: Dictionary[StringName, GDScript] = {
	&"enemies": preload("res://src/core/data/schemas/enemies_schema.gd"),
	&"rooms": preload("res://src/core/data/schemas/rooms_schema.gd"),
	&"acts": preload("res://src/core/data/schemas/acts_schema.gd"),
	&"weapons": preload("res://src/core/data/schemas/weapons_schema.gd"),
	&"spells": preload("res://src/core/data/schemas/spells_schema.gd"),
	&"relics": preload("res://src/core/data/schemas/relics_schema.gd"),
	&"perks": preload("res://src/core/data/schemas/perks_schema.gd"),
	&"consumables": preload("res://src/core/data/schemas/consumables_schema.gd"),
	&"events": preload("res://src/core/data/schemas/events_schema.gd"),
	&"tales": preload("res://src/core/data/schemas/tales_schema.gd"),
	&"fortune": preload("res://src/core/data/schemas/fortune_schema.gd"),
	&"forge": preload("res://src/core/data/schemas/forge_schema.gd"),
	&"flags": preload("res://src/core/data/schemas/flags_schema.gd"),
	&"dialogue": preload("res://src/core/data/schemas/dialogue_schema.gd"),
	&"controls": preload("res://src/core/data/schemas/controls_schema.gd"),
	&"audio": preload("res://src/core/data/schemas/audio_schema.gd"),
}

## Folder (data-relative) holding one file per balance section.
const BALANCE_DIR: String = "balance/"

var _schemas: Dictionary[StringName, Dictionary] = {}
var _checks: Dictionary[StringName, Callable] = {}


## [param with_builtins] false gives an empty table for tests.
func _init(with_builtins: bool = true) -> void:
	if not with_builtins:
		return
	for type_name: StringName in SCRIPTS:
		var script: GDScript = SCRIPTS[type_name]
		var schema: Dictionary = script.call("schema")
		var check: Callable = Callable()
		if script.has_method("check"):
			check = Callable(script, "check")
		set_schema(schema, check)


## Adds or replaces a schema. [param check] is an optional rules pass with the
## signature [code]func(data: Dictionary, errors: Array[DataError]) -> void[/code].
## [codeblock]
## table.set_schema({"type": "widgets", "kind": "list", "file": "widgets.json",
##     "list_key": "widgets", "fields": {"id": {"type": "id"}}})
## [/codeblock]
func set_schema(schema: Dictionary, check: Callable = Callable()) -> void:
	var type_name := StringName(schema.get("type", ""))
	if type_name == &"":
		push_error("SchemaTable.set_schema: schema without a type")
		return
	_schemas[type_name] = schema
	if check.is_valid():
		_checks[type_name] = check
	else:
		_checks.erase(type_name)


## All known type ids.
func types() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_schemas.keys())
	return out


## True when [param type_name] has a schema.
func has_type(type_name: StringName) -> bool:
	return _schemas.has(type_name)


## The schema dictionary for [param type_name], or empty.
func schema(type_name: StringName) -> Dictionary:
	return _schemas.get(type_name, {})


## The rules pass for [param type_name], or an invalid Callable.
func check(type_name: StringName) -> Callable:
	return _checks.get(type_name, Callable())


## Maps a data-relative file name to its type, or &"" when unknown.
## Balance files ("balance/player.json") return &"" (see [method balance_section]).
## [codeblock]
## table.type_for_file("dialogue/pip.json")  # &"dialogue"
## [/codeblock]
func type_for_file(file: String) -> StringName:
	for type_name: StringName in _schemas:
		var f: String = _schemas[type_name].get("file", "")
		if f.ends_with("/"):
			if file.begins_with(f) and file.ends_with(".json"):
				return type_name
		elif f == file:
			return type_name
	return &""


## For "balance/<section>.json" returns the section name, otherwise "".
func balance_section(file: String) -> String:
	if file.begins_with(BALANCE_DIR) and file.ends_with(".json") and file.count("/") == 1:
		return file.get_file().get_basename()
	return ""
