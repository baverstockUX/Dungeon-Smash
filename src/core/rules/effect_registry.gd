class_name EffectRegistry
extends RefCounted
## The closed vocabulary of data effects (game-data.md rule 3).
##
## Each owning Feature system registers its effect types once at boot, with a
## parameter schema in the same field-spec format the [DataValidator] uses, so
## data naming an unknown type or a wrong parameter fails validation at boot.
## Registration goes in [code]src/app/composition.gd[/code] ([code]register_effects[/code]).
##
## A handler has the signature
## [code]func(effect: Dictionary, ctx: EffectContext) -> void[/code].
##
## Usage:
## [codeblock]
## registry.register(&"heal", _apply_heal, {"pct": {"type": "int", "min": 1, "max": 100}})
## registry.apply({"type": "heal", "pct": 30}, ctx)
## [/codeblock]

var _handlers: Dictionary[StringName, Callable] = {}
var _params: Dictionary[StringName, Dictionary] = {}


## Registers [param type] with [param handler] and its parameter field specs.
## The "type" key itself is implied. Registering a type twice replaces it and
## logs a warning.
func register(type: StringName, handler: Callable, params: Dictionary = {}) -> void:
	if _handlers.has(type):
		push_warning("EffectRegistry: effect type '%s' registered twice; replacing" % type)
	_handlers[type] = handler
	_params[type] = params


## True when [param type] is registered.
func has(type: StringName) -> bool:
	return _handlers.has(type)


## Registered type names, sorted.
func types() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_handlers.keys())
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


## Number of registered types.
func size() -> int:
	return _handlers.size()


## The parameter field specs for [param type], or empty.
func params_schema(type: StringName) -> Dictionary:
	return _params.get(type, {})


## Applies one effect. Returns false (and logs an error) when its type is
## unknown. Appends the type to [member EffectContext.applied].
## [codeblock]
## var ok: bool = registry.apply({"type": "luck", "amount": 1}, ctx)
## [/codeblock]
func apply(effect: Dictionary, ctx: EffectContext) -> bool:
	var type := StringName(str(effect.get("type", "")))
	if not _handlers.has(type):
		push_error("EffectRegistry: unknown effect type '%s'" % type)
		return false
	_handlers[type].call(effect, ctx)
	ctx.applied.append(type)
	return true


## Applies every effect in order. Returns how many were applied.
## [codeblock]
## registry.apply_all(event_option["success"], ctx)
## [/codeblock]
func apply_all(effects: Array, ctx: EffectContext) -> int:
	var count: int = 0
	for effect: Variant in effects:
		if effect is Dictionary and apply(effect, ctx):
			count += 1
	return count
