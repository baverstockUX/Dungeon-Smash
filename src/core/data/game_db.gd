class_name GameDb
extends RefCounted
## Read-only, validated game content (game-data.md, ADR-0003).
##
## Built two ways: [method load_from_dir] for the game and content tests,
## [method load_from_dicts] (or [method load_from_texts]) for unit tests, which
## must never read files. Systems receive the GameDb they use by injection and
## read every number through it on use, never caching at boot, so debug hot
## reload takes effect on the next read.
##
## Returned dictionaries are the live data: treat them as read-only. Integer
## fields declared [code]int[/code] in a schema are real [int]s. Balance
## sections are raw JSON (numbers are floats): read them with the typed
## helpers such as [method balance_int] and [method balance_float].
##
## Usage:
## [codeblock]
## var db := GameDb.new()
## db.load_from_dir("res://data")
## var grunt: Dictionary = db.enemy("cellar_grunt")
## var coyote_s: float = db.balance_float("player", "coyote_s", 0.1)
## var test_db := GameDb.new()
## test_db.load_from_dicts({"relics.json": {"schema_version": 1, "relics": [...]}})
## [/codeblock]

## Emitted after a successful [method reload] swap. [param file] names a changed file, or "*".
signal reloaded(file: String)

## Default data folder.
const DATA_DIR: String = "res://data"

## Transitional: fields that module data once carried with a leading
## underscore (unknown to their schema) and that are now declared schema
## fields under their plain names. After loading, each such field is also
## exposed under its old "_name" so readers not yet migrated keep working.
## Remove a type's line once every reader of that type uses the plain name,
## and delete the table (and [method _alias_legacy_keys]) when it is empty.
## New code must read the plain names.
const LEGACY_UNDERSCORE_KEYS: Dictionary[StringName, PackedStringArray] = {
	&"events": ["tags", "motif", "text_by_tale", "tale_only", "placement", "round"],
	&"tales": ["changes", "reward_relic", "reward_text", "boss_line", "planned_boss_overrides",
		"planned_events", "pinned", "requires_act", "base_weight", "on_complete", "on_first_complete",
		"enemy_weight_mult", "debt", "event_pool", "elite_overrides", "enemy_swaps"],
	&"forge": ["category", "kind", "desc", "vendor", "requires_any", "unlock", "requires_all", "unlock_levels"],
	&"fortune": ["id", "desc"],
	&"dialogue": ["focus", "chain"],
}

## Schema table used for validation.
var schemas: SchemaTable
## Effect registry used for validation (null skips effect checks).
var effects: EffectRegistry
## When false, res_path fields skip the existence check (unit tests).
var check_paths: bool = true

var _entries: Dictionary = {}
var _order: Dictionary = {}
var _documents: Dictionary = {}
var _balance: Dictionary = {}
var _errors: Array[DataError] = []
var _fingerprint: String = ""
var _loaded: bool = false
var _source_dir: String = ""
var _missing_sections_reported: Dictionary = {}


func _init(p_schemas: SchemaTable = null, p_effects: EffectRegistry = null) -> void:
	schemas = p_schemas if p_schemas != null else SchemaTable.new()
	effects = p_effects


# ---------------------------------------------------------------- loading

## Loads and validates every .json file under [param dir] (top level and one
## folder deep, for balance/ and dialogue/). Returns the number of errors.
## [codeblock]
## var n: int = db.load_from_dir("res://tests/fixtures/data")
## [/codeblock]
func load_from_dir(dir: String = DATA_DIR) -> int:
	_source_dir = dir
	var texts: Dictionary = {}
	_read_dir(dir, "", texts)
	for sub: String in DirAccess.get_directories_at(dir):
		_read_dir(dir.path_join(sub), sub + "/", texts)
	return load_from_texts(texts)


## Loads from raw JSON text keyed by data-relative file name. Parse errors are
## reported with line numbers. Returns the number of errors.
## [codeblock]
## db.load_from_texts({"relics.json": "{\"schema_version\": 1, \"relics\": []}"})
## [/codeblock]
func load_from_texts(texts: Dictionary) -> int:
	var validator := _make_validator()
	var roots: Dictionary = {}
	var names: Array = texts.keys()
	names.sort()
	var fp_source: String = ""
	for file: String in names:
		fp_source += file + "\n" + str(texts[file]) + "\n"
		var root: Variant = validator.parse_json(file, texts[file])
		if root != null:
			roots[file] = root
	var result: Dictionary = validator.validate(roots)
	_apply(result, validator.errors, StableHash.to_hex(StableHash.fnv1a64(fp_source)))
	return error_count()


## Loads from parsed dictionaries keyed by data-relative file name (no file
## I/O). The input is deep-copied, so the caller's dictionaries are untouched.
## Returns the number of errors.
## [codeblock]
## db.load_from_dicts({"balance/player.json": {"schema_version": 1, "player": {"run_speed": 140}}})
## [/codeblock]
func load_from_dicts(dicts: Dictionary) -> int:
	var validator := _make_validator()
	var roots: Dictionary = dicts.duplicate(true)
	var names: Array = roots.keys()
	names.sort()
	var fp_source: String = ""
	for file: String in names:
		fp_source += file + "\n" + JSON.stringify(roots[file], "", true) + "\n"
	var result: Dictionary = validator.validate(roots)
	_apply(result, validator.errors, StableHash.to_hex(StableHash.fnv1a64(fp_source)))
	return error_count()


## Debug hot reload: reloads the last directory into a staging copy and swaps
## it in only when it has zero errors. Returns true on swap (and emits
## [signal reloaded]); on failure the live data stays and the staging errors
## are returned through [param out_errors].
func reload(out_errors: Array[DataError] = [], changed_file: String = "*") -> bool:
	if _source_dir.is_empty():
		return false
	var staging := GameDb.new(schemas, effects)
	staging.check_paths = check_paths
	if staging.load_from_dir(_source_dir) > 0:
		out_errors.append_array(staging.errors())
		return false
	_entries = staging._entries
	_order = staging._order
	_documents = staging._documents
	_balance = staging._balance
	_errors = staging._errors
	_fingerprint = staging._fingerprint
	reloaded.emit(changed_file)
	return true


## The folder last passed to [method load_from_dir], or "".
func source_dir() -> String:
	return _source_dir


## True once any load method has run.
func is_loaded() -> bool:
	return _loaded


# ---------------------------------------------------------------- errors

## Every error and warning from the last load.
func errors() -> Array[DataError]:
	return _errors


## Number of ERROR records (debug builds refuse to start a run while above 0).
func error_count() -> int:
	var n: int = 0
	for e: DataError in _errors:
		if e.is_error():
			n += 1
	return n


## Number of WARNING records.
func warning_count() -> int:
	return _errors.size() - error_count()


## Every record formatted as one GDD line, errors first.
func error_lines() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for e: DataError in _errors:
		if e.is_error():
			out.append(e.format())
	for e: DataError in _errors:
		if not e.is_error():
			out.append(e.format())
	return out


## Hash of every file name and content, stored in run saves to spot data changes.
func fingerprint() -> String:
	return _fingerprint


# ---------------------------------------------------------------- generic lookups

## Every loaded entry of [param type] in file order, deprecated ones included.
func entries(type: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var by_id: Dictionary = _entries.get(type, {})
	for id: String in _order.get(type, []):
		out.append(by_id[id])
	return out


## Entries of [param type] that may appear in pools: deprecated ones excluded.
## [codeblock]
## for relic: Dictionary in db.pool(&"relics"): ...
## [/codeblock]
func pool(type: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in entries(type):
		if not e.get("deprecated", false):
			out.append(e)
	return out


## The entry of [param type] with [param id], or an empty Dictionary.
func entry(type: StringName, id: String) -> Dictionary:
	return _entries.get(type, {}).get(id, {})


## True when [param type] has an entry [param id].
func has_entry(type: StringName, id: String) -> bool:
	return _entries.get(type, {}).has(id)


## Ids of [param type] in file order.
func ids(type: StringName) -> PackedStringArray:
	return PackedStringArray(_order.get(type, []))


## A document-kind file (controls, fortune) without its schema_version, or empty.
func document(type: StringName) -> Dictionary:
	return _documents.get(type, {})


# ---------------------------------------------------------------- balance

## Names of the loaded balance sections.
func balance_sections() -> PackedStringArray:
	var keys: Array = _balance.keys()
	keys.sort()
	return PackedStringArray(keys)


## The raw balance section (data/balance/<section>.json), or empty with one
## logged error per missing section.
## [codeblock]
## var input: Dictionary = db.balance("input")
## [/codeblock]
func balance(section: String) -> Dictionary:
	if not _balance.has(section):
		if not _missing_sections_reported.has(section):
			_missing_sections_reported[section] = true
			push_error("GameDb: balance section '%s' is not loaded" % section)
		return {}
	return _balance[section]


## A balance value by dotted path ("buffer_s.jump"), or [param fallback].
## [codeblock]
## var w: Variant = db.balance_value("input", "buffer_s.jump", 0.12)
## [/codeblock]
func balance_value(section: String, path: String, fallback: Variant = null) -> Variant:
	var node: Variant = balance(section)
	for part: String in path.split("."):
		if not (node is Dictionary) or not (node as Dictionary).has(part):
			return fallback
		node = node[part]
	return node


## A balance number as [int] (rounded), or [param fallback] when absent or not a number.
func balance_int(section: String, path: String, fallback: int = 0) -> int:
	var v: Variant = balance_value(section, path)
	return roundi(float(v)) if (v is int or v is float) else fallback


## A balance number as [float], or [param fallback] when absent or not a number.
func balance_float(section: String, path: String, fallback: float = 0.0) -> float:
	var v: Variant = balance_value(section, path)
	return float(v) if (v is int or v is float) else fallback


## A balance bool, or [param fallback] when absent or not a bool.
func balance_bool(section: String, path: String, fallback: bool = false) -> bool:
	var v: Variant = balance_value(section, path)
	return v if v is bool else fallback


## A balance string, or [param fallback] when absent or not a string.
func balance_string(section: String, path: String, fallback: String = "") -> String:
	var v: Variant = balance_value(section, path)
	return v if v is String else fallback


# ---------------------------------------------------------------- typed shortcuts

## enemies.json entry by id, or empty.
func enemy(id: String) -> Dictionary:
	return entry(&"enemies", id)


## rooms.json entry by id, or empty.
func room(id: String) -> Dictionary:
	return entry(&"rooms", id)


## acts.json entry by id, or empty.
func act(id: String) -> Dictionary:
	return entry(&"acts", id)


## weapons.json entry by id, or empty.
func weapon(id: String) -> Dictionary:
	return entry(&"weapons", id)


## spells.json entry by id, or empty.
func spell(id: String) -> Dictionary:
	return entry(&"spells", id)


## relics.json entry by id, or empty.
func relic(id: String) -> Dictionary:
	return entry(&"relics", id)


## perks.json entry by id, or empty.
func perk(id: String) -> Dictionary:
	return entry(&"perks", id)


## consumables.json entry by id, or empty.
func consumable(id: String) -> Dictionary:
	return entry(&"consumables", id)


## events.json entry by id, or empty.
func event(id: String) -> Dictionary:
	return entry(&"events", id)


## tales.json entry by id, or empty.
func tale(id: String) -> Dictionary:
	return entry(&"tales", id)


## forge.json entry by id, or empty.
func forge_upgrade(id: String) -> Dictionary:
	return entry(&"forge", id)


## flags.json definition by id (exact id or family such as "deaths_by_enemy.*"), or empty.
func flag_def(id: String) -> Dictionary:
	return entry(&"flags", id)


## Dialogue speaker entry (data/dialogue/<speaker_id>.json), or empty.
func speaker(speaker_id: String) -> Dictionary:
	return entry(&"dialogue", speaker_id)


## audio.json cue by id, or empty.
func audio_cue(id: String) -> Dictionary:
	return entry(&"audio", id)


## The controls.json document.
func controls() -> Dictionary:
	return document(&"controls")


## The fortune.json document.
func fortune() -> Dictionary:
	return document(&"fortune")


# ---------------------------------------------------------------- internals

func _make_validator() -> DataValidator:
	var v := DataValidator.new(schemas, effects)
	v.check_paths = check_paths
	return v


func _apply(result: Dictionary, errs: Array[DataError], fp: String) -> void:
	_entries = result["entries"]
	_order = result["order"]
	_documents = result["documents"]
	_balance = result["balance"]
	_errors = errs.duplicate()
	_fingerprint = fp
	_missing_sections_reported.clear()
	_loaded = true
	_alias_legacy_keys()


func _alias_legacy_keys() -> void:
	for type_name: StringName in LEGACY_UNDERSCORE_KEYS:
		var keys: PackedStringArray = LEGACY_UNDERSCORE_KEYS[type_name]
		if _entries.has(type_name):
			var by_id: Dictionary = _entries[type_name]
			for id: Variant in by_id:
				_alias_in(by_id[id], keys, 0)
		if _documents.has(type_name):
			_alias_in(_documents[type_name], keys, 0)


## Fortune band ids sit two levels down (document > bands > band); entry
## fields at most three (entry > options > option). Deeper values are free
## data and are left alone.
func _alias_in(value: Variant, keys: PackedStringArray, depth: int) -> void:
	if depth > 3:
		return
	if value is Dictionary:
		var d: Dictionary = value
		for k: String in keys:
			if d.has(k) and not d.has("_" + k):
				d["_" + k] = d[k]
		for v: Variant in d.values():
			if v is Dictionary or v is Array:
				_alias_in(v, keys, depth + 1)
	elif value is Array:
		for v: Variant in value:
			_alias_in(v, keys, depth + 1)


func _read_dir(dir: String, prefix: String, out: Dictionary) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".json"):
			continue
		var text: String = FileAccess.get_file_as_string(dir.path_join(f))
		out[prefix + f] = text
