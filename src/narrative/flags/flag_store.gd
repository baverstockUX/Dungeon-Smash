class_name FlagStore
extends RefCounted
## Typed facade over [member ProfileData.flags], validated against the
## [code]data/flags.json[/code] registry (ADR-0008, dialogue-and-story.md).
##
## Every read returns the registered default when the flag is unset, so a
## [ConditionEvaluator] built with [method lookup] never sees a stray null.
## Unknown flags and wrong types are rejected with an error. Keyed families
## ([code]deaths_by_enemy.*[/code]) match any key after the last dot.
## [code]stats.<key>[/code] reads and writes [member ProfileData.stats];
## [code]tale_progress.*[/code] is run-scoped and refused here (TaleTracker
## owns it).
##
## Usage:
## [codeblock]
## var flags := FlagStore.new(Profile.data, GameData.db)
## flags.add("deaths_total", 1)
## var ce := flags.evaluator()
## ce.evaluate_all([{"flag": "hands_won", "op": ">=", "value": 1}])
## [/codeblock]

## Emitted after a successful write; composition roots forward it to Bus.flag_changed.
signal flag_changed(flag: String, value: Variant)

const STATS_PREFIX: String = "stats."
const RUN_SCOPED_PREFIX: String = "tale_progress."

var _profile: ProfileData
var _db: GameDb


## [param profile] holds the values; [param db] holds the flag registry.
func _init(profile: ProfileData, db: GameDb) -> void:
	_profile = profile
	_db = db


## The registry entry for [param flag] (exact id first, then its "x.*" family), or {}.
func definition(flag: String) -> Dictionary:
	var exact: Dictionary = _db.flag_def(flag)
	if not exact.is_empty():
		return exact
	var dot: int = flag.rfind(".")
	if dot <= 0:
		return {}
	return _db.flag_def(flag.substr(0, dot) + ".*")


## True when [param flag] is registered (exactly or through a family).
func is_registered(flag: String) -> bool:
	return not definition(flag).is_empty()


## The registered default of [param flag], typed by its registry type.
func default_of(flag: String) -> Variant:
	var def: Dictionary = definition(flag)
	return _coerce(str(def.get("type", "")), def.get("default"))


## The value of [param flag], or its default when unset. Logs an error and
## returns null for an unregistered flag.
func get_value(flag: String) -> Variant:
	var def: Dictionary = definition(flag)
	if def.is_empty():
		push_error("FlagStore: flag \"%s\" is not registered in flags.json" % flag)
		return null
	var type: String = str(def.get("type", ""))
	if flag.begins_with(STATS_PREFIX):
		return _profile.stat(flag.substr(STATS_PREFIX.length()))
	var raw: Variant = _profile.flags.get(flag, def.get("default"))
	var v: Variant = _coerce(type, raw)
	return v if v != null else _coerce(type, def.get("default"))


## [method get_value] as an int (0 for non-numbers).
func get_int(flag: String) -> int:
	var v: Variant = get_value(flag)
	return int(v) if (v is int or v is float or v is bool) else 0


## [method get_value] as a bool.
func get_bool(flag: String) -> bool:
	var v: Variant = get_value(flag)
	return bool(v) if (v is bool or v is int) else false


## [method get_value] as a String.
func get_string(flag: String) -> String:
	var v: Variant = get_value(flag)
	return str(v) if v != null else ""


## Writes [param value] after checking the registry. Returns false (and logs)
## for an unknown flag, a run-scoped flag or a value of the wrong type.
func set_value(flag: String, value: Variant) -> bool:
	var def: Dictionary = definition(flag)
	if def.is_empty():
		push_error("FlagStore: refusing to write unregistered flag \"%s\"" % flag)
		return false
	if flag.begins_with(RUN_SCOPED_PREFIX):
		push_error("FlagStore: \"%s\" is run-scoped; write it through TaleTracker" % flag)
		return false
	var typed: Variant = _coerce(str(def.get("type", "")), value)
	if typed == null:
		push_error("FlagStore: \"%s\" expects %s, got %s" % [flag, def.get("type"), value])
		return false
	if flag.begins_with(STATS_PREFIX):
		var key: String = flag.substr(STATS_PREFIX.length())
		_profile.stats[key] = int(typed)
	else:
		_profile.set_flag(flag, typed)
	flag_changed.emit(flag, typed)
	return true


## Adds [param amount] to an int flag and returns the new value.
func add(flag: String, amount: int = 1) -> int:
	var next: int = get_int(flag) + amount
	set_value(flag, next)
	return next


## Raises an int flag to at least [param value].
func raise_to(flag: String, value: int) -> void:
	if get_int(flag) < value:
		set_value(flag, value)


## A Callable suitable for [ConditionEvaluator]: [code]func(flag) -> Variant[/code].
func lookup() -> Callable:
	return get_value


## A [ConditionEvaluator] reading this store.
func evaluator() -> ConditionEvaluator:
	return ConditionEvaluator.new(lookup())


## Sum of every recorded [code]<prefix>.*[/code] int flag in the profile,
## for example [code]sum_family("tale_completed")[/code].
func sum_family(prefix: String) -> int:
	var total: int = 0
	var head: String = prefix + "."
	for k: String in _profile.flags:
		if k.begins_with(head):
			var v: Variant = _profile.flags[k]
			if v is int or v is float:
				total += int(v)
	return total


static func _coerce(type: String, value: Variant) -> Variant:
	match type:
		"int":
			if value is int:
				return value
			if value is float and is_equal_approx(value, roundf(value)):
				return int(value)
			if value is bool:
				return int(value)
			return null
		"bool":
			if value is bool:
				return value
			if value is int:
				return value != 0
			return null
		"string":
			if value is String or value is StringName:
				return str(value)
			return null
	return value
