class_name EffectContext
extends RefCounted
## Everything an effect handler may touch while applying one data effect.
##
## Built by the caller (a relic hook, an event outcome, a dialogue line) and
## passed to [method EffectRegistry.apply]. Fields the caller does not need
## stay null. [member run] is the live RunData; it is typed as RefCounted so
## this Core class does not import the Feature layer: cast it in the handler.
##
## Usage:
## [codeblock]
## var ctx := EffectContext.new(db, rng)
## ctx.run = run_data
## ctx.profile = profile_data
## ctx.source = &"relic:lucky_coin"
## registry.apply_all(relic["effects"], ctx)
## # inside a handler:
## var run := ctx.run as RunData
## [/codeblock]

## Read-only content.
var db: GameDb = null
## The run's random streams.
var rng: RngStreams = null
## The live RunData (cast with [code]ctx.run as RunData[/code]). May be null in the tavern.
var run: RefCounted = null
## The persistent profile. May be null in unit tests.
var profile: ProfileData = null
## Who caused the effect, for logs and relic triggers, for example &"event:dice_game".
var source: StringName = &""
## Free-form extra inputs (the hit being resolved, the chosen option id, ...).
var extra: Dictionary = {}
## Effect types applied through this context, in order. Filled by EffectRegistry.
var applied: Array[StringName] = []


func _init(p_db: GameDb = null, p_rng: RngStreams = null) -> void:
	db = p_db
	rng = p_rng
