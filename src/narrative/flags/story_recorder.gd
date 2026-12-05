class_name StoryRecorder
extends RefCounted
## Writes the story flags a night leaves behind (dialogue-and-story.md, Story
## flags; tales.md rule 7). Run end is idempotent per run id, so the run flow
## and the tavern's arrival check can both call it safely.
##
## Run end writes: deaths_total, deaths_by_enemy.<killer>, bosses_beaten.<id>,
## act_reached_max, hands_won (victory, max 3), final_hand_won, the Tale's
## tale_completed.<id>, tales_completed_total, its _on_complete and (first
## time only) _on_first_complete effects, and every last_run.* flag.
##
## Usage (RunFlow, before banking Embers):
## [codeblock]
## var rec := StoryRecorder.new(db, flags, Profile.data, GameData.effects)
## var summary: Dictionary = rec.record_run_end(RunState.data, "death", "cellar_grunt")
## ledger.finalise(RunState.data, summary["hand_won"], summary["tale_first"])
## [/codeblock]

## Profile.tavern key holding the last run id recorded.
const RECORDED_KEY: String = "story_recorded_run"
## Profile unlocks category listing Tales chosen at least once (pinned rule).
const DRAWN: StringName = &"tales_drawn"

var _db: GameDb
var _flags: FlagStore
var _profile: ProfileData
var _effects: EffectRegistry


func _init(db: GameDb, flags: FlagStore, profile: ProfileData, effects: EffectRegistry) -> void:
	_db = db
	_flags = flags
	_profile = profile
	_effects = effects


## The cellar door opened on a new night with [param tale_id]. Pass
## [param count_run] false when RunFlow.start_run counts runs_started itself
## (it does: the tavern only records the Tale as drawn).
func record_run_start(tale_id: String, count_run: bool = true) -> void:
	if count_run:
		_flags.add("runs_started", 1)
	if not tale_id.is_empty():
		_profile.unlock(DRAWN, tale_id)


## True when [param run_id] was already recorded.
func is_recorded(run_id: int) -> bool:
	return run_id > 0 and int(_profile.tavern.get(RECORDED_KEY, 0)) == run_id


## Records the end of [param run]. [param outcome] is "death", "victory" or
## "abandon". [param info] may carry "bosses" (Array of boss ids beaten this
## run; default run.run_stats.bosses_beaten) and "final_hand" (bool).
## With "flow_recorded" true, RunFlow already counted hands_won and
## tale_completed.<id>: those counters are left alone and "tale_completed" /
## "tale_first" in [param info] (from [member RunData.last_result]) are trusted.
## Returns {"recorded", "tale_completed", "tale_first", "hand_won"}.
func record_run_end(run: RunData, outcome: String, killer_id: String = "", info: Dictionary = {}) -> Dictionary:
	var summary: Dictionary = {"recorded": false, "tale_completed": false, "tale_first": false, "hand_won": false}
	if is_recorded(run.run_id):
		summary["tale_completed"] = _flags.get_bool("last_run.tale_completed")
		summary["tale_first"] = _flags.get_bool("last_run.tale_first")
		summary["hand_won"] = _flags.get_bool("last_run.hand_won")
		return summary
	var died: bool = outcome == "death" or outcome == "abandon"
	if outcome == "death":
		_flags.add("deaths_total", 1)
		if _safe_key(killer_id):
			_flags.add("deaths_by_enemy." + killer_id, 1)
	var bosses: Array = info.get("bosses", run.run_stats.get("bosses_beaten", []))
	var last_boss: String = ""
	for b: Variant in bosses:
		if _safe_key(str(b)):
			_flags.add("bosses_beaten." + str(b), 1)
			last_boss = str(b)
	_flags.raise_to("act_reached_max", run.act)
	var flow: bool = bool(info.get("flow_recorded", false))
	var hand_won: bool = outcome == "victory"
	if hand_won and not flow:
		_flags.set_value("hands_won", mini(_db.balance_int("meta", "story.max_hands", 3), _flags.get_int("hands_won") + 1))
	if bool(info.get("final_hand", false)) and hand_won:
		_flags.set_value("final_hand_won", true)
	var completed: bool = int(run.tale_progress.get(TaleTracker.COMPLETED_KEY, 0)) > 0 or bool(info.get("tale_completed", false))
	completed = completed and not run.tale_id.is_empty()
	var first: bool = false
	if completed:
		var tale: Dictionary = _db.tale(run.tale_id)
		if flow:
			first = bool(info.get("tale_first", false))
		else:
			first = _flags.get_int("tale_completed." + run.tale_id) == 0
			_flags.add("tale_completed." + run.tale_id, 1)
		_flags.set_value("tales_completed_total", _flags.sum_family("tale_completed"))
		_apply(tale.get("_on_complete", []), run)
		if first:
			_apply(tale.get("_on_first_complete", []), run)
	_flags.set_value("last_run.result", outcome)
	_flags.set_value("last_run.killer", killer_id if outcome == "death" else "")
	_flags.set_value("last_run.act", run.act)
	_flags.set_value("last_run.tale", run.tale_id)
	_flags.set_value("last_run.tale_completed", completed)
	_flags.set_value("last_run.tale_first", first)
	_flags.set_value("last_run.weapon", run.weapon_id)
	_flags.set_value("last_run.gold_lost", run.gold if died else 0)
	_flags.set_value("last_run.hand_won", hand_won)
	_flags.set_value("last_run.boss", last_boss)
	_flags.set_value("last_run.fortune_row", run.fortune_value)
	if run.tale_id == "debt_called_in":
		var outcome_key: String = ""
		if int(run.tale_progress.get("debt_settled", 0)) > 0:
			outcome_key = "settled"
		elif int(run.tale_progress.get("debt_fought", 0)) > 0:
			outcome_key = "fought"
		if not outcome_key.is_empty():
			_flags.set_value("last_run.debt_outcome", outcome_key)
	_profile.tavern[RECORDED_KEY] = run.run_id
	summary["recorded"] = true
	summary["tale_completed"] = completed
	summary["tale_first"] = first
	summary["hand_won"] = hand_won
	return summary


func _apply(effects: Array, run: RunData) -> void:
	if effects.is_empty() or _effects == null:
		return
	var ctx := EffectContext.new(_db)
	ctx.run = run
	ctx.profile = _profile
	ctx.extra = {"flags": _flags}
	ctx.source = StringName("tale:%s" % run.tale_id)
	_effects.apply_all(effects, ctx)


static func _safe_key(key: String) -> bool:
	return not key.is_empty() and RegEx.create_from_string("^[a-z0-9_]+$").search(key) != null
