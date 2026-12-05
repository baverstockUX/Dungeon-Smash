class_name EnemyContext
extends RefCounted
## Everything a room shares with the enemies it spawns: the attack token pool,
## the hit-stop clock, the arena, the save roller and the run hooks. The room
## (P3) builds one per room and passes it to [method EnemyBody.configure]
## before adding bodies to the tree; [EnemyFactory] makes a private default
## when none is given so a lone enemy still works (debug arena, tests).

## Attack token pool shared by the room (F5).
var tokens: AttackTokens = AttackTokens.new()
## Hit-stop clock shared by every enemy, projectile and hazard of the room.
var clock: EnemyClock = EnemyClock.new()
## Saving throws (d20 R6). Built from the run's [RngStreams] by the factory.
var d20: D20 = null
## Returns the player's modifier for a save stat: func(stat: StringName) -> int.
var stat_lookup: Callable = Callable()
## Situational save bonus per enemy id (e.g. {"lantern_keeper": 2} for smiths_insight).
var save_situational: Dictionary = {}
## Save advantage: +1, 0 or -1 (relics, perks; d20 R7).
var save_advantage: int = 0
## Tale id of the run ("" for none); selects data variants.
var tale: String = ""
## Run flags the fights read ({"pip_ally": true, "ysolde_truth": true}).
var flags: Dictionary = {}
## Act the room belongs to.
var act: int = 1
## Arena rectangle in world space (floor at end.y). [member has_arena] false
## means the body derives one around its spawn point.
var arena: Rect2 = Rect2()
var has_arena: bool = false
## Node that owns projectiles, ground markers, hazards and summons. Defaults to
## the body's parent.
var spawn_parent: Node = null
## Takes gold for the Debt Collector's Collect: func(pct: float, minimum: int) -> int (taken).
var gold_taker: Callable = Callable()
## Returns collected gold when the Collector dies: func(amount: int) -> void.
var gold_returner: Callable = Callable()
## Shows a Last Wager roll panel and returns the final result:
## func(result: RollResult) -> RollResult. Default: the roll stands.
var wager_resolver: Callable = Callable()
## Event bus (Bus autoload) for shake and roll pop-ups; null disables.
var bus: Object = null
## Audio director (AudioDirector autoload) for tell cues; null disables.
var audio: Object = null
## Draw the small real-time save pop-up above the player (d20 R10).
var show_save_popups: bool = true
## Debug overlay (state names, boxes).
var debug_draw: bool = false
## Live bodies of the room (separation, summon caps, projectile clearing).
var bodies: Array[EnemyBody] = []
## Live enemy projectiles (cap 40, architecture section 11).
var projectiles: Array[Node] = []
## Active poison per target instance id.
var poisons: Dictionary = {}


## Tokens sized for [param p_act] (F5) from [param tune].
func size_tokens(p_act: int, tune: EnemyTuning) -> void:
	tokens = AttackTokens.new(EnemyScaling.tokens(p_act, tune.i("tokens_base")))


## The player's save modifier for [param stat].
func stat_mod(stat: StringName) -> int:
	if stat_lookup.is_valid():
		return int(stat_lookup.call(stat))
	return 0


## Emits a bus signal when a bus is wired.
func emit_bus(signal_name: StringName, args: Array = []) -> void:
	if bus != null and bus.has_signal(signal_name):
		bus.callv("emit_signal", [signal_name] + args)


## Plays an audio cue when an audio director is wired.
func play_cue(cue: StringName) -> void:
	if audio != null and audio.has_method(&"play_sfx"):
		audio.call(&"play_sfx", cue)


## Rolls a real-time saving throw for the player (d20 R6, R10) at final
## [param dc] with [param situational], emits Bus.roll_presented and shows the
## pop-up at [param popup_at]. [param on_save] words the pop-up.
func roll_save(stat: StringName, dc: int, situational: int, on_save: StringName, popup_at: Vector2, popup_s: float) -> RollResult:
	if d20 == null:
		var fallback := RngStreams.new()
		fallback.begin_run(1)
		d20 = D20.new(fallback)
	var r: RollResult = d20.roll_save(stat, stat_mod(stat), dc, situational, save_advantage)
	emit_bus(&"roll_presented", [r])
	if show_save_popups and spawn_parent != null and is_instance_valid(spawn_parent):
		spawn_parent.add_child(SavePopup.make(r, popup_at, popup_s, on_save))
	return r
