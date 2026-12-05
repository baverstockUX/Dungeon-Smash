extends GdUnitTestSuite
## ConditionEvaluator: operators, grouping and type rules (game-data.md rule 3).

var _flags: Dictionary = {}
var _ce: ConditionEvaluator


func before_test() -> void:
	_flags = {"hands_won": 2, "brenna_brother_found": true, "met": "pip", "ratio": 0.5}
	_ce = ConditionEvaluator.new(func(f: String) -> Variant: return _flags.get(f))


func _c(flag: String, op: String, value: Variant) -> Dictionary:
	return {"flag": flag, "op": op, "value": value}


func test_numeric_operators() -> void:
	assert_bool(_ce.evaluate(_c("hands_won", ">=", 2))).is_true()
	assert_bool(_ce.evaluate(_c("hands_won", ">", 2))).is_false()
	assert_bool(_ce.evaluate(_c("hands_won", "<=", 2))).is_true()
	assert_bool(_ce.evaluate(_c("hands_won", "<", 3))).is_true()
	assert_bool(_ce.evaluate(_c("hands_won", "==", 2))).is_true()
	assert_bool(_ce.evaluate(_c("hands_won", "!=", 2))).is_false()


func test_int_flag_compares_with_float_value() -> void:
	# JSON values arrive as floats; flags hold ints.
	assert_bool(_ce.evaluate(_c("hands_won", "==", 2.0))).is_true()
	assert_bool(_ce.evaluate(_c("ratio", "<", 1))).is_true()


func test_bool_and_string_equality() -> void:
	assert_bool(_ce.evaluate(_c("brenna_brother_found", "==", true))).is_true()
	assert_bool(_ce.evaluate(_c("brenna_brother_found", "!=", false))).is_true()
	assert_bool(_ce.evaluate(_c("met", "==", "pip"))).is_true()
	assert_bool(_ce.evaluate(_c("met", "!=", "pip"))).is_false()


func test_ordering_on_bool_is_false() -> void:
	assert_bool(_ce.evaluate(_c("brenna_brother_found", ">=", true))).is_false()


func test_unset_flag_only_passes_not_equal() -> void:
	assert_bool(_ce.evaluate(_c("never_set", "==", 0))).is_false()
	assert_bool(_ce.evaluate(_c("never_set", ">=", 0))).is_false()
	assert_bool(_ce.evaluate(_c("never_set", "!=", 0))).is_true()


func test_type_mismatch_is_not_equal() -> void:
	assert_bool(_ce.evaluate(_c("met", "==", 1))).is_false()
	assert_bool(_ce.evaluate(_c("met", "!=", 1))).is_true()


func test_empty_list_passes() -> void:
	assert_bool(_ce.evaluate_all([])).is_true()


func test_list_needs_every_condition() -> void:
	assert_bool(_ce.evaluate_all([_c("hands_won", ">=", 1), _c("met", "==", "pip")])).is_true()
	assert_bool(_ce.evaluate_all([_c("hands_won", ">=", 1), _c("met", "==", "brenna")])).is_false()


func test_any_group_needs_one_condition() -> void:
	assert_bool(_ce.evaluate({"any": [_c("hands_won", ">", 5), _c("met", "==", "pip")]})).is_true()
	assert_bool(_ce.evaluate({"any": [_c("hands_won", ">", 5), _c("met", "==", "x")]})).is_false()


func test_not_inverts() -> void:
	assert_bool(_ce.evaluate({"not": _c("hands_won", ">", 5)})).is_true()


func test_malformed_condition_is_false() -> void:
	assert_bool(_ce.evaluate({"flag": "hands_won", "op": "=>", "value": 1})).is_false()
	assert_bool(_ce.evaluate("hands_won")).is_false()
