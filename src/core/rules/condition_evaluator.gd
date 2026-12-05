class_name ConditionEvaluator
extends RefCounted
## Evaluates data conditions against story flags (game-data.md rule 3).
##
## A condition compares a registered flag with a value:
## [codeblock]
## {"flag": "hands_won", "op": ">=", "value": 1}
## [/codeblock]
## Operators: [code]==, !=, >=, <=, >, <[/code]. A list of conditions means all
## must pass; an empty list passes. Two grouping forms are also accepted:
## [code]{"any": [conditions]}[/code] (at least one passes) and
## [code]{"not": condition}[/code].
##
## Flags are read through an injected lookup, normally FlagStore.get_value,
## which must return the flag's registered default when unset. Comparison
## rules: numbers compare numerically (int and float mix); bools and strings
## support only == and !=; a null flag value or mismatched types make every
## operator false except !=, which is true.
##
## Usage:
## [codeblock]
## var flags: Dictionary = {"hands_won": 2}
## var ce := ConditionEvaluator.new(func(f: String) -> Variant: return flags.get(f))
## ce.evaluate_all([{"flag": "hands_won", "op": ">=", "value": 1}])  # true
## [/codeblock]

## The six comparison operators.
const OPS: PackedStringArray = ["==", "!=", ">=", "<=", ">", "<"]

var _lookup: Callable


## [param flag_lookup] has the signature [code]func(flag: String) -> Variant[/code].
func _init(flag_lookup: Callable) -> void:
	_lookup = flag_lookup


## True when every condition in [param conditions] passes. Empty passes.
func evaluate_all(conditions: Array) -> bool:
	for c: Variant in conditions:
		if not evaluate(c):
			return false
	return true


## Evaluates one condition dictionary (comparison, "any" or "not").
## Malformed input logs an error and returns false.
func evaluate(condition: Variant) -> bool:
	if not (condition is Dictionary):
		push_error("ConditionEvaluator: condition must be a dictionary, got %s" % type_string(typeof(condition)))
		return false
	var c: Dictionary = condition
	if c.has("any"):
		var options: Array = c["any"] if c["any"] is Array else []
		for option: Variant in options:
			if evaluate(option):
				return true
		return false
	if c.has("not"):
		return not evaluate(c["not"])
	if c.has("all"):
		return evaluate_all(c["all"] if c["all"] is Array else [])
	var op: String = str(c.get("op", ""))
	if not c.has("flag") or not OPS.has(op):
		push_error("ConditionEvaluator: malformed condition %s" % c)
		return false
	var actual: Variant = _lookup.call(str(c["flag"]))
	return compare(actual, op, c.get("value"))


## Compares [param actual] with [param expected] using [param op] under the
## rules in the class description. Public so other rules code can reuse it.
## [codeblock]
## ConditionEvaluator.compare(3, ">=", 1.0)  # true
## [/codeblock]
static func compare(actual: Variant, op: String, expected: Variant) -> bool:
	var a_num: bool = actual is int or actual is float
	var e_num: bool = expected is int or expected is float
	if a_num and e_num:
		var a: float = float(actual)
		var e: float = float(expected)
		match op:
			"==": return is_equal_approx(a, e)
			"!=": return not is_equal_approx(a, e)
			">=": return a >= e or is_equal_approx(a, e)
			"<=": return a <= e or is_equal_approx(a, e)
			">": return a > e and not is_equal_approx(a, e)
			"<": return a < e and not is_equal_approx(a, e)
		return false
	var same_type: bool = actual != null and typeof(actual) == typeof(expected)
	if (actual is String or actual is StringName) and (expected is String or expected is StringName):
		same_type = true
		actual = str(actual)
		expected = str(expected)
	match op:
		"==": return same_type and actual == expected
		"!=": return not same_type or actual != expected
	return false
