extends GdUnitTestSuite
## EffectRegistry: registration, dispatch and the applied log.


func test_apply_calls_the_registered_handler() -> void:
	var registry := EffectRegistry.new()
	var seen: Array = []
	registry.register(&"luck", func(e: Dictionary, _c: EffectContext) -> void: seen.append(e["amount"]))
	var ctx := EffectContext.new()
	assert_int(registry.apply_all([{"type": "luck", "amount": 1}, {"type": "luck", "amount": 2}], ctx)).is_equal(2)
	assert_array(seen).is_equal([1, 2])
	assert_array(ctx.applied).is_equal([&"luck", &"luck"])


func test_unknown_type_is_not_applied() -> void:
	var registry := EffectRegistry.new()
	var ctx := EffectContext.new()
	assert_bool(registry.apply({"type": "teleport"}, ctx)).is_false()
	assert_int(ctx.applied.size()).is_equal(0)


func test_types_are_sorted() -> void:
	var registry := EffectRegistry.new()
	var noop: Callable = func(_e: Dictionary, _c: EffectContext) -> void: pass
	registry.register(&"relic", noop)
	registry.register(&"heal", noop)
	assert_array(registry.types()).is_equal([&"heal", &"relic"])
