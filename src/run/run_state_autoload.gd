extends Node
## Autoload `RunState` (6 of 8): owns the live [RunData].
##
## RunFlow is the only code that starts, moves and ends a run; composition
## roots read [member data] and pass it into systems.
##
## Usage:
## [codeblock]
## if RunState.has_run():
##     SceneRouter.go(&"run_map")
## var result: Dictionary = RunState.data.last_result   # on the results screen
## [/codeblock]

## The live run model. Replaced by [method begin].
var data: RunData = RunData.new()

## Run orchestration; the only object that moves a run between scenes.
## Scenes call it (complete_node, player_died, on_enemy_killed); see [RunFlow].
var flow: RunFlow = RunFlow.new()


## True while a run is in progress (title shows "Continue the night").
func has_run() -> bool:
	return data.is_active()


## Makes [param run] the live run (RunFlow at run start or SaveService on load).
func begin(run: RunData) -> void:
	data = run


## Marks the run ended and keeps [param result] in memory for the results screen.
## RunFlow then banks Embers, saves the profile and deletes run.json.
func end(result: Dictionary) -> void:
	data.status = RunData.STATUS_ENDED
	data.last_result = result


## Forgets the run entirely (keeps nothing, including last_result).
func clear() -> void:
	data = RunData.new()
