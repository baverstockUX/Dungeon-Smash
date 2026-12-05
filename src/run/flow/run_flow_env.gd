class_name RunFlowEnv
extends RefCounted
## The seam between [RunFlow] and the autoloads (architecture 6.3). The
## default implementation resolves [code]GameData[/code], [code]Rng[/code],
## [code]Profile[/code], [code]RunState[/code], [code]SaveService[/code],
## [code]SceneRouter[/code] and [code]Bus[/code] on every call (so a hot data
## reload is seen at once). Unit tests subclass it with in-memory fakes, so
## RunFlow itself never touches an autoload.
##
## Usage (tests):
## [codeblock]
## class FakeEnv extends RunFlowEnv:
##     var routes: Array[StringName] = []
##     func route(id: StringName) -> bool:
##         routes.append(id)
##         return true
## var flow := RunFlow.new()
## flow.use_env(FakeEnv.new())
## [/codeblock]


## The loaded content database.
func db() -> GameDb:
	return _autoload(&"GameData").get(&"db") as GameDb


## The effect registry (Tale and Fortune run effects).
func effects() -> EffectRegistry:
	return _autoload(&"GameData").get(&"effects") as EffectRegistry


## The run's named random streams.
func streams() -> RngStreams:
	return _autoload(&"Rng").get(&"streams") as RngStreams


## The persistent profile.
func profile() -> ProfileData:
	return _autoload(&"Profile").get(&"data") as ProfileData


## The live run ([code]RunState.data[/code]).
func run() -> RunData:
	return _autoload(&"RunState").get(&"data") as RunData


## Makes [param run_data] the live run ([code]RunState.begin[/code]).
func begin(run_data: RunData) -> void:
	_autoload(&"RunState").call(&"begin", run_data)


## Marks the run ended with [param result] ([code]RunState.end[/code]).
func end(result: Dictionary) -> void:
	_autoload(&"RunState").call(&"end", result)


## Requests a coalesced save ([code]SaveService.request_save[/code]).
func save(reason: StringName) -> void:
	_autoload(&"SaveService").call(&"request_save", reason)


## Routes to scene [param id] ([code]SceneRouter.go[/code]).
func route(id: StringName) -> bool:
	return bool(_autoload(&"SceneRouter").call(&"go", id))


## True when scene [param id] has a built .tscn.
func is_built(id: StringName) -> bool:
	var cat: SceneCatalogue = _autoload(&"SceneRouter").get(&"catalogue") as SceneCatalogue
	return cat != null and cat.is_built(id)


## Emits [code]Bus.<signal_name>[/code] with [param args].
func emit(signal_name: StringName, args: Array = []) -> void:
	var bus: Node = _autoload(&"Bus")
	if bus != null and bus.has_signal(signal_name):
		bus.callv(&"emit_signal", [signal_name] + args)


## A fresh 64-bit run seed (the moment the player opens the cellar door).
func fresh_seed(salt: int) -> int:
	return StableHash.fnv1a64("%d:%d:%d" % [Time.get_ticks_usec(), int(Time.get_unix_time_from_system()), salt])


func _autoload(name: StringName) -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(NodePath(String(name))) if tree != null else null
