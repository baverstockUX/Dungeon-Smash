class_name Composition
extends RefCounted
## Boot-time registration hooks and helpers for composition roots
## (architecture section 5, src/app/composition.gd).
##
## Feature programmers add one line each to [method register_effects] so their
## effect types exist before data is validated. Keep each registration in the
## owning system's own static function; this file only calls them.
##
## Usage (boot does this):
## [codeblock]
## Composition.register_effects(GameData.effects)
## GameData.load_all()
## [/codeblock]


## Registers every Feature system's effect handlers into [param registry].
## Add one call per owning system, for example:
## [codeblock]
## EconomyEffects.register(registry)   # gold, heal, ...
## [/codeblock]
static func register_effects(registry: EffectRegistry) -> void:
	# Feature registrations go here, one line per owning system. Nothing is
	# registered yet, so any effect in data fails validation until its owner
	# registers it (the intended strictness).
	assert(registry != null)
