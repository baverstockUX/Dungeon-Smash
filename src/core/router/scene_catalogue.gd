class_name SceneCatalogue
extends RefCounted
## The one table of routable scene ids (architecture section 6.1).
##
## Add a scene: add one line to [constant SCENES] and create the .tscn at that
## path. Ids that point at a scene not built yet route to a placeholder.
##
## Usage:
## [codeblock]
## var cat := SceneCatalogue.new()
## cat.path(&"tavern")  # "res://src/meta/tavern/tavern.tscn"
## [/codeblock]

## Scene id to res path. boss_room reuses the combat room scene; the boss mode
## comes from RunState.data.node_state.
const SCENES: Dictionary[StringName, String] = {
	&"boot": "res://src/app/boot.tscn",
	&"title": "res://src/ui/title/title_screen.tscn",
	&"tavern": "res://src/meta/tavern/tavern.tscn",
	&"run_map": "res://src/run/map/run_map.tscn",
	&"combat_room": "res://src/gameplay/rooms/combat_room.tscn",
	&"boss_room": "res://src/gameplay/rooms/combat_room.tscn",
	&"event": "res://src/run/events/event_screen.tscn",
	&"merchant": "res://src/run/economy/merchant.tscn",
	&"hearth": "res://src/run/economy/hearth.tscn",
	&"treasure": "res://src/run/economy/treasure.tscn",
	&"run_results": "res://src/run/results/run_results.tscn",
	&"ending": "res://src/narrative/ending/ending.tscn",
}


## True when [param id] is in the table.
func has(id: StringName) -> bool:
	return SCENES.has(id)


## The res path for [param id], or "" when unknown.
func path(id: StringName) -> String:
	return SCENES.get(id, "")


## True when [param id] is known and its scene file exists.
func is_built(id: StringName) -> bool:
	var p: String = path(id)
	return not p.is_empty() and ResourceLoader.exists(p)


## Every id, in table order.
func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(SCENES.keys())
	return out
