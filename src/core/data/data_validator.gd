class_name DataValidator
extends RefCounted
## Validates parsed data files in five passes (game-data.md rule 5) and returns
## clean, typed content. Pure: it never opens a file, so tests feed it
## dictionaries built in memory.
##
## Passes:
## 1. Parse ([method parse_json]): JSON syntax, reported with a 1-based line.
## 2. Envelope: root is an object, [code]schema_version[/code] is supported,
##    the list key exists (list kinds) or the section object exists (balance).
## 3. Fields: required, types, enums, ranges, whole numbers. Integer fields are
##    converted from float to [int] in place, so systems never see floats there.
## 4. Uniqueness: ids per type. Every duplicate is reported and none is loaded.
## 5. References and rules: [code]ref[/code] fields, [code]_id[/code] and
##    [code]_ids[/code] naming convention, flags against [code]flags.json[/code],
##    effect types and parameters against the [EffectRegistry], then each type's
##    optional [code]check()[/code] rules pass from its schema script.
##
## Entries with any error are dropped from the result (both debug and release),
## and every problem is collected in [member errors] as a [DataError].
##
## Field spec format (a String is shorthand for [code]{"type": <string>}[/code]):
## [codeblock]
## {"type": "id"}                          # snake_case id, ^[a-z][a-z0-9_]{1,39}$
## {"type": "string"}                      # any string
## {"type": "int", "min": 0, "max": 3}     # whole number, converted to int
## {"type": "number", "min": 0.0}          # int or float, kept as is
## {"type": "bool"}
## {"type": "enum", "values": ["a", "b"]}
## {"type": "array", "of": <spec>, "min_len": 1, "max_len": 3}
## {"type": "dict", "fields": {<name>: <spec>}}   # unknown keys warn
## {"type": "map", "value": <spec>}        # free string keys, typed values
## {"type": "ref", "to": "enemies"}        # id that must exist in that type
## {"type": "flag"}                        # flag name registered in flags.json
## {"type": "res_path"}                    # starts res:// and exists (see check_paths)
## {"type": "conditions"}                  # list of ConditionEvaluator conditions
## {"type": "effects"}                     # list of {"type": ..., params} effects
## {"type": "any"}
## Options on any spec: "optional": true, "nullable": true.
## [/codeblock]
##
## Usage:
## [codeblock]
## var v := DataValidator.new(SchemaTable.new(), effect_registry)
## var root: Variant = v.parse_json("relics.json", text)
## var result: Dictionary = v.validate({"relics.json": root})
## for e: DataError in v.errors: print(e.format())
## var relics: Dictionary = result["entries"][&"relics"]   # id -> entry
## [/codeblock]

## The only envelope version this build reads.
const SUPPORTED_SCHEMA_VERSION: int = 1
## Content id rule (game-data.md rule 4).
const ID_PATTERN: String = "^[a-z][a-z0-9_]{1,39}$"
## Flag name rule (game-data.md rule 4).
const FLAG_PATTERN: String = "^[a-z_]+(\\.[a-z0-9_]+)*$"
## Flag registry ids may also end in ".*" for keyed families.
const FLAG_DEF_PATTERN: String = "^[a-z_]+(\\.[a-z0-9_]+)*(\\.\\*)?$"
## Prefixes whose plural is not prefix + "s", for the _id naming convention.
const IRREGULAR_PLURALS: Dictionary = {"enemy": "enemies", "boss": "enemies", "speaker": "dialogue", "forge_upgrade": "forge"}
## flags.json key_type to content type.
const KEY_TYPES: Dictionary = {"enemy": "enemies", "boss": "enemies", "tale": "tales"}

## The schema table in use.
var schemas: SchemaTable
## Registered effect types. Null skips effect type and parameter checks.
var effects: EffectRegistry
## When false, res_path fields only check the res:// prefix (unit tests).
var check_paths: bool = true
## Every error and warning from the last [method parse_json] / [method validate] calls.
var errors: Array[DataError] = []

var _id_re: RegEx = RegEx.create_from_string(ID_PATTERN)
var _flag_re: RegEx = RegEx.create_from_string(FLAG_PATTERN)
var _flag_def_re: RegEx = RegEx.create_from_string(FLAG_DEF_PATTERN)
var _refs: Array[Dictionary] = []
var _flag_refs: Array[Dictionary] = []


func _init(p_schemas: SchemaTable = null, p_effects: EffectRegistry = null) -> void:
	schemas = p_schemas if p_schemas != null else SchemaTable.new()
	effects = p_effects


## Number of ERROR records (warnings excluded).
func error_count() -> int:
	var n: int = 0
	for e: DataError in errors:
		if e.is_error():
			n += 1
	return n


## Pass 1. Parses [param text] from [param file]. Returns the root value, or
## null after appending a "line N: parse failed: ..." error.
## [codeblock]
## var root: Variant = validator.parse_json("events.json", text)
## [/codeblock]
func parse_json(file: String, text: String) -> Variant:
	var json := JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		errors.append(DataError.make_error(file, "line %d" % (json.get_error_line() + 1), "", "",
			"parse failed: " + json.get_error_message()))
		return null
	return json.data


## Passes 2 to 5 over [param files] (data-relative file name to parsed root).
## Returns [code]{"entries": {type: {id: entry}}, "order": {type: [ids]},
## "documents": {type: Dictionary}, "balance": {section: Dictionary}}[/code].
## [member errors] keeps any parse errors already collected and gains the rest.
func validate(files: Dictionary) -> Dictionary:
	_refs.clear()
	_flag_refs.clear()
	var result: Dictionary = {"entries": {}, "order": {}, "documents": {}, "balance": {}}
	var collected: Dictionary = {}  # type -> Array of {id, entry, file, path, bad}
	for type_name: StringName in schemas.types():
		if schemas.schema(type_name).get("kind", "list") == "list":
			result["entries"][type_name] = {}
			result["order"][type_name] = []
			collected[type_name] = []
	var names: Array = files.keys()
	names.sort()
	for file: String in names:
		var root: Variant = files[file]
		var section: String = schemas.balance_section(file)
		if not section.is_empty():
			_load_balance(file, section, root, result)
			continue
		var type_name: StringName = schemas.type_for_file(file)
		if type_name == &"":
			errors.append(DataError.make_warning(file, "", "", "", "unknown data file; ignored"))
			continue
		var schema: Dictionary = schemas.schema(type_name)
		if not _check_envelope(file, root, schema):
			continue
		if schema.get("kind", "list") == "document":
			var doc: Dictionary = (root as Dictionary).duplicate(true)
			doc.erase("schema_version")
			var ctx: Dictionary = {"file": file, "path": "", "id": "", "type": type_name, "item": null}
			_check_fields(schema.get("fields", {}), doc, ctx, "", [])
			result["documents"][type_name] = doc
		else:
			_collect_list(file, type_name, schema, root, collected[type_name])
	_check_uniqueness(collected)
	_resolve_refs(collected)
	for type_name: StringName in collected:
		for item: Dictionary in collected[type_name]:
			if item["bad"]:
				continue
			result["entries"][type_name][item["id"]] = item["entry"]
			result["order"][type_name].append(item["id"])
	for type_name: StringName in schemas.types():
		var check: Callable = schemas.check(type_name)
		if check.is_valid():
			var found: Array[DataError] = []
			check.call(result, found)
			errors.append_array(found)
	return result


# ---------------------------------------------------------------- passes 2 to 4

func _load_balance(file: String, section: String, root: Variant, result: Dictionary) -> void:
	if not (root is Dictionary):
		errors.append(DataError.make_error(file, "", "", "", "file root must be an object"))
		return
	if not _version_ok(file, root):
		return
	if not (root.get(section) is Dictionary):
		errors.append(DataError.make_error(file, "", "", "", "missing \"%s\" object" % section))
		return
	for key: String in root:
		if key != "schema_version" and key != section and not key.begins_with("_"):
			errors.append(DataError.make_warning(file, "", "", "", "unknown envelope key \"%s\"" % key))
	result["balance"][section] = root[section]


func _version_ok(file: String, root: Dictionary) -> bool:
	var v: Variant = root.get("schema_version")
	if not (v is int or v is float) or float(v) != floorf(float(v)):
		errors.append(DataError.make_error(file, "", "", "", "schema_version must be a whole number"))
		return false
	if int(v) != SUPPORTED_SCHEMA_VERSION:
		errors.append(DataError.make_error(file, "", "", "",
			"schema_version %d is not supported (expected %d)" % [int(v), SUPPORTED_SCHEMA_VERSION]))
		return false
	return true


func _check_envelope(file: String, root: Variant, schema: Dictionary) -> bool:
	if not (root is Dictionary):
		errors.append(DataError.make_error(file, "", "", "", "file root must be an object"))
		return false
	if not _version_ok(file, root):
		return false
	if schema.get("kind", "list") == "document":
		return true
	var list_key: String = schema.get("list_key", "")
	if not (root.get(list_key) is Array):
		errors.append(DataError.make_error(file, "", "", "", "missing \"%s\" list" % list_key))
		return false
	var extra: Array = schema.get("extra_envelope_keys", [])
	for key: String in root:
		if key != "schema_version" and key != list_key and not extra.has(key) and not key.begins_with("_"):
			errors.append(DataError.make_warning(file, "", "", "", "unknown envelope key \"%s\"" % key))
	return true


func _collect_list(file: String, type_name: StringName, schema: Dictionary, root: Dictionary, out: Array) -> void:
	var list_key: String = schema.get("list_key", "")
	var id_field: String = schema.get("id_field", "id")
	var list: Array = root[list_key]
	for i: int in list.size():
		var path: String = "%s[%d]" % [list_key, i]
		if not (list[i] is Dictionary):
			errors.append(DataError.make_error(file, path, "", "", "entry must be an object"))
			continue
		var entry: Dictionary = list[i]
		var id: String = str(entry.get(id_field, ""))
		var item: Dictionary = {"id": id, "entry": entry, "file": file, "path": path, "bad": false}
		var ctx: Dictionary = {"file": file, "path": path, "id": id, "type": type_name, "item": item}
		var before: int = error_count()
		if schema.get("id_pattern", "id") == "flag":
			if _flag_def_re.search(id) == null:
				_err(ctx, "", "%s \"%s\" is not a valid flag name" % [id_field, id])
		_check_fields(schema.get("fields", {}), entry, ctx, "", [id_field, "deprecated"])
		if entry.has("deprecated") and not (entry["deprecated"] is bool):
			_err(ctx, "", "deprecated must be true or false")
		if error_count() > before:
			item["bad"] = true
		out.append(item)


func _check_uniqueness(collected: Dictionary) -> void:
	for type_name: StringName in collected:
		var count: Dictionary = {}
		for item: Dictionary in collected[type_name]:
			count[item["id"]] = int(count.get(item["id"], 0)) + 1
		for item: Dictionary in collected[type_name]:
			if int(count[item["id"]]) > 1:
				item["bad"] = true
				errors.append(DataError.make_error(item["file"], item["path"], item["id"], "",
					"duplicate id (%d entries share it; none are loaded)" % int(count[item["id"]])))


# ---------------------------------------------------------------- pass 5

func _resolve_refs(collected: Dictionary) -> void:
	var known: Dictionary = {}  # type -> {id: true}, including entries with errors
	for type_name: StringName in collected:
		var ids: Dictionary = {}
		for item: Dictionary in collected[type_name]:
			ids[item["id"]] = true
		known[type_name] = ids
	for r: Dictionary in _refs:
		var target := StringName(r["to"])
		if not known.has(target) or not known[target].has(r["value"]):
			var target_file: String = schemas.schema(target).get("file", String(target))
			_err(r["ctx"], r["sub"], "%s \"%s\" not found in %s" % [r["name"], r["value"], target_file])
	var flag_defs: Dictionary = {}
	if collected.has(&"flags"):
		for item: Dictionary in collected[&"flags"]:
			flag_defs[item["id"]] = item["entry"]
	for r: Dictionary in _flag_refs:
		var flag: String = r["value"]
		if not _flag_known(flag, flag_defs, known):
			_err(r["ctx"], r["sub"], "%s \"%s\" is not registered in flags.json" % [r["name"], flag])


func _flag_known(flag: String, defs: Dictionary, known: Dictionary) -> bool:
	if defs.has(flag):
		return true
	var dot: int = flag.rfind(".")
	if dot <= 0:
		return false
	var family: String = flag.substr(0, dot) + ".*"
	if not defs.has(family):
		return false
	var key: String = flag.substr(dot + 1)
	var key_type: String = str(defs[family].get("key_type", ""))
	if key_type.is_empty():
		return true
	var target: StringName = StringName(KEY_TYPES.get(key_type, ""))
	return known.has(target) and known[target].has(key)


# ---------------------------------------------------------------- field checks

func _err(ctx: Dictionary, sub: String, message: String) -> void:
	errors.append(DataError.make_error(ctx["file"], ctx["path"], ctx["id"], sub, message))
	if ctx.get("item") != null:
		ctx["item"]["bad"] = true


func _warn(ctx: Dictionary, sub: String, message: String) -> void:
	errors.append(DataError.make_warning(ctx["file"], ctx["path"], ctx["id"], sub, message))


static func _spec(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		return raw
	return {"type": str(raw)}


func _join(sub: String, part: String) -> String:
	return part if sub.is_empty() else sub + "." + part


func _check_fields(fields: Dictionary, obj: Dictionary, ctx: Dictionary, sub: String, allowed_extra: Array) -> void:
	for name: String in fields:
		var spec: Dictionary = _spec(fields[name])
		if not obj.has(name):
			if not spec.get("optional", false):
				_err(ctx, sub, "%s is required" % name)
			continue
		obj[name] = _check_value(spec, obj[name], ctx, sub, name)
	for key: Variant in obj:
		var k: String = str(key)
		if not fields.has(k) and not allowed_extra.has(k) and not k.begins_with("_"):
			_warn(ctx, sub, "unknown field \"%s\"" % k)


func _check_value(spec: Dictionary, value: Variant, ctx: Dictionary, sub: String, name: String) -> Variant:
	if value == null:
		if not spec.get("nullable", false) and spec.get("type", "any") != "any":
			_err(ctx, sub, "%s must not be null" % name)
		return value
	var type: String = spec.get("type", "any")
	match type:
		"any":
			return value
		"string":
			if not (value is String):
				_err(ctx, sub, "%s must be a string" % name)
				return value
			_maybe_convention_ref(name, value, ctx, sub)
			return value
		"id":
			if not (value is String) or _id_re.search(value) == null:
				_err(ctx, sub, "%s \"%s\" is not a valid id (lowercase snake_case, 2 to 40 characters)" % [name, value])
				return value
			_maybe_convention_ref(name, value, ctx, sub)
			return value
		"int":
			if not (value is int or value is float):
				_err(ctx, sub, "%s must be a whole number (got %s)" % [name, _show(value)])
				return value
			if float(value) != floorf(float(value)):
				_err(ctx, sub, "%s must be a whole number (got %s)" % [name, _show(value)])
				return value
			var iv: int = int(value)
			_check_range(spec, float(iv), ctx, sub, name, str(iv))
			return iv
		"number":
			if not (value is int or value is float):
				_err(ctx, sub, "%s must be a number (got %s)" % [name, _show(value)])
				return value
			_check_range(spec, float(value), ctx, sub, name, str(value))
			return value
		"bool":
			if not (value is bool):
				_err(ctx, sub, "%s must be true or false (got %s)" % [name, _show(value)])
			return value
		"enum":
			var values: Array = spec.get("values", [])
			if not (value is String) or not values.has(value):
				_err(ctx, sub, "%s must be one of %s (got %s)" % [name, ", ".join(PackedStringArray(values)), _show(value)])
			return value
		"ref":
			if not (value is String):
				_err(ctx, sub, "%s must be an id string" % name)
				return value
			_refs.append({"to": spec.get("to", ""), "value": value, "ctx": ctx, "sub": sub, "name": name})
			return value
		"flag":
			if not (value is String) or _flag_re.search(value) == null:
				_err(ctx, sub, "%s \"%s\" is not a valid flag name" % [name, value])
				return value
			_flag_refs.append({"value": value, "ctx": ctx, "sub": sub, "name": name})
			return value
		"res_path":
			if not (value is String) or not (value as String).begins_with("res://"):
				_err(ctx, sub, "%s must start with res:// (got %s)" % [name, _show(value)])
				return value
			if check_paths and not ResourceLoader.exists(value) and not FileAccess.file_exists(value):
				_err(ctx, sub, "%s \"%s\" does not exist" % [name, value])
			return value
		"array":
			return _check_array(spec, value, ctx, sub, name)
		"dict":
			if not (value is Dictionary):
				_err(ctx, sub, "%s must be an object" % name)
				return value
			_check_fields(spec.get("fields", {}), value, ctx, _join(sub, name), [])
			return value
		"map":
			if not (value is Dictionary):
				_err(ctx, sub, "%s must be an object" % name)
				return value
			var vspec: Dictionary = _spec(spec.get("value", "any"))
			var m: Dictionary = value
			for key: Variant in m.keys():
				m[key] = _check_value(vspec, m[key], ctx, _join(sub, name), str(key))
			return value
		"conditions":
			_check_conditions(value, ctx, sub, name)
			return value
		"effects":
			_check_effects(value, ctx, sub, name)
			return value
	push_error("DataValidator: unknown field spec type '%s' for %s" % [type, name])
	return value


func _check_array(spec: Dictionary, value: Variant, ctx: Dictionary, sub: String, name: String) -> Variant:
	if not (value is Array):
		_err(ctx, sub, "%s must be a list" % name)
		return value
	var arr: Array = value
	var min_len: int = int(spec.get("min_len", 0))
	var max_len: int = int(spec.get("max_len", -1))
	if arr.size() < min_len:
		_err(ctx, sub, "%s must have at least %d items (got %d)" % [name, min_len, arr.size()])
	if max_len >= 0 and arr.size() > max_len:
		_err(ctx, sub, "%s must have at most %d items (got %d)" % [name, max_len, arr.size()])
	var of: Dictionary = _spec(spec.get("of", "any"))
	var convention_target: String = ""
	if name.ends_with("_ids") and (of.get("type") == "string" or of.get("type") == "id"):
		convention_target = _convention_type(name.substr(0, name.length() - 4))
	for i: int in arr.size():
		var item_name: String = "%s[%d]" % [name, i]
		var item_sub: String = sub
		if of.get("type") == "dict" or of.get("type") == "array":
			# Nested containers become part of the path: waves[1].spawns[0].
			item_sub = _join(sub, item_name)
			if of.get("type") == "dict":
				if not (arr[i] is Dictionary):
					_err(ctx, sub, "%s must be an object" % item_name)
					continue
				_check_fields(of.get("fields", {}), arr[i], ctx, item_sub, [])
				continue
		arr[i] = _check_value(of, arr[i], ctx, item_sub if of.get("type") == "array" else sub, item_name)
		if not convention_target.is_empty() and arr[i] is String:
			_refs.append({"to": convention_target, "value": arr[i], "ctx": ctx, "sub": sub, "name": name})
	return arr


func _check_conditions(value: Variant, ctx: Dictionary, sub: String, name: String) -> void:
	if not (value is Array):
		_err(ctx, sub, "%s must be a list of conditions" % name)
		return
	var arr: Array = value
	for i: int in arr.size():
		_check_condition(arr[i], ctx, sub, "%s[%d]" % [name, i])


func _check_condition(c: Variant, ctx: Dictionary, sub: String, name: String) -> void:
	if not (c is Dictionary):
		_err(ctx, sub, "%s must be an object" % name)
		return
	var d: Dictionary = c
	if d.has("any") or d.has("all"):
		var key: String = "any" if d.has("any") else "all"
		_check_conditions(d[key], ctx, sub, name + "." + key)
		return
	if d.has("not"):
		_check_condition(d["not"], ctx, sub, name + ".not")
		return
	var flag: Variant = d.get("flag")
	if not (flag is String) or _flag_re.search(flag) == null:
		_err(ctx, sub, "%s.flag \"%s\" is not a valid flag name" % [name, flag])
	else:
		_flag_refs.append({"value": flag, "ctx": ctx, "sub": sub, "name": name + ".flag"})
	if not ConditionEvaluator.OPS.has(str(d.get("op", ""))):
		_err(ctx, sub, "%s.op must be one of %s (got %s)" % [name, ", ".join(ConditionEvaluator.OPS), _show(d.get("op"))])
	var v: Variant = d.get("value")
	if not (v is bool or v is int or v is float or v is String):
		_err(ctx, sub, "%s.value must be a bool, number or string" % name)
	for key: Variant in d:
		if not ["flag", "op", "value"].has(str(key)):
			_warn(ctx, sub, "%s: unknown field \"%s\"" % [name, key])


func _check_effects(value: Variant, ctx: Dictionary, sub: String, name: String) -> void:
	if not (value is Array):
		_err(ctx, sub, "%s must be a list of effects" % name)
		return
	var arr: Array = value
	for i: int in arr.size():
		var item_name: String = "%s[%d]" % [name, i]
		if not (arr[i] is Dictionary) or not (arr[i].get("type") is String):
			_err(ctx, sub, "%s must be an object with a type" % item_name)
			continue
		var e: Dictionary = arr[i]
		if effects == null:
			continue
		var t := StringName(e["type"])
		if not effects.has(t):
			_err(ctx, sub, "%s: unknown effect type \"%s\"" % [item_name, t])
			continue
		_check_fields(effects.params_schema(t), e, ctx, _join(sub, item_name), ["type"])


func _maybe_convention_ref(name: String, value: String, ctx: Dictionary, sub: String) -> void:
	if not name.ends_with("_id"):
		return
	var target: String = _convention_type(name.substr(0, name.length() - 3))
	if not target.is_empty():
		_refs.append({"to": target, "value": value, "ctx": ctx, "sub": sub, "name": name})


func _convention_type(prefix: String) -> String:
	var target: String = IRREGULAR_PLURALS.get(prefix, prefix + "s")
	if schemas.has_type(StringName(target)) and schemas.schema(StringName(target)).get("kind", "list") == "list":
		return target
	return ""


func _check_range(spec: Dictionary, v: float, ctx: Dictionary, sub: String, name: String, shown: String) -> void:
	if spec.has("min") and v < float(spec["min"]):
		_err(ctx, sub, "%s must be at least %s (got %s)" % [name, spec["min"], shown])
	if spec.has("max") and v > float(spec["max"]):
		_err(ctx, sub, "%s must be at most %s (got %s)" % [name, spec["max"], shown])


static func _show(v: Variant) -> String:
	if v is String:
		return "\"%s\"" % v
	return str(v)
