class_name TaleTracker
extends RefCounted
## Live completion tracking for the run's Tale (tales.md, Core Rules 6 and 7).
##
## Progress is a set of int keys in [member RunData.tale_progress], readable
## in tales.json conditions as [code]tale_progress.<key>[/code]. The tracker
## records generic keys itself; events and the economy add specific ones with
## the [code]tale_progress[/code] effect or [method add_progress]:
## [codeblock]
## on_node_entered(&"boss", 3, 8)      -> entered_boss_a3
## on_node_completed(&"hearth", 1, 7)  -> hearth_a1_r7, hearth_a1
## on_boss_killed("rat_king")          -> boss_rat_king
## add_progress("wendel_rescued")      -> wendel_rescued (from an event outcome)
## [/codeblock]
## When the Tale's completion conditions pass, [code]completed[/code] is set
## to 1 (saved with the run) and [signal tale_completed] fires once. Flags and
## Embers wait for run end ([StoryRecorder]).
##
## Usage:
## [codeblock]
## var tracker := TaleTracker.new(db, RunState.data, flags)
## tracker.tale_completed.connect(_show_banner)
## tracker.on_boss_killed("rat_king")
## [/codeblock]

## The run's Tale was completed (once per run).
signal tale_completed(tale_id: String)

## tale_progress key set to 1 once the run's Tale is complete.
const COMPLETED_KEY: String = "completed"
const PREFIX: String = "tale_progress."

var _db: GameDb
var _run: RunData
var _flags: FlagStore


func _init(db: GameDb, run: RunData, flags: FlagStore) -> void:
	_db = db
	_run = run
	_flags = flags


## Adds [param amount] to [param key] in [param run]'s tale progress.
static func add_progress_to(run: RunData, key: String, amount: int = 1) -> void:
	if key.is_empty():
		return
	run.tale_progress[key] = int(run.tale_progress.get(key, 0)) + amount


## Adds progress and checks completion. Returns true when this call completed the Tale.
func add_progress(key: String, amount: int = 1) -> bool:
	add_progress_to(_run, key, amount)
	return check()


## A map node was entered.
func on_node_entered(node_type: StringName, act: int, _row: int = 0) -> bool:
	return add_progress("entered_%s_a%d" % [node_type, act])


## A map node was completed.
func on_node_completed(node_type: StringName, act: int, row: int) -> bool:
	add_progress_to(_run, "%s_a%d_r%d" % [node_type, act, row])
	return add_progress("%s_a%d" % [node_type, act])


## A boss died.
func on_boss_killed(enemy_id: String) -> bool:
	return add_progress("boss_" + enemy_id)


## True once the run's Tale is complete.
func is_complete() -> bool:
	return int(_run.tale_progress.get(COMPLETED_KEY, 0)) > 0


## Progress value of [param key] (0 when unset).
func progress(key: String) -> int:
	return int(_run.tale_progress.get(key, 0))


## Evaluates the completion conditions; marks and signals completion once.
func check() -> bool:
	if is_complete() or _run.tale_id.is_empty():
		return false
	var tale: Dictionary = _db.tale(_run.tale_id)
	if tale.is_empty():
		return false
	var conds: Array = tale.get("completion", [])
	if conds.is_empty():
		return false
	if not ConditionEvaluator.new(_lookup).evaluate_all(conds):
		return false
	_run.tale_progress[COMPLETED_KEY] = 1
	tale_completed.emit(_run.tale_id)
	return true


func _lookup(flag: String) -> Variant:
	if flag.begins_with(PREFIX):
		return int(_run.tale_progress.get(flag.substr(PREFIX.length()), 0))
	return _flags.get_value(flag)
