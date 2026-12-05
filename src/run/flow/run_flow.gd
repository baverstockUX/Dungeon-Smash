class_name RunFlow
extends RefCounted
## CONTRACT STUB for run orchestration (architecture 4, "Run orchestration").
## The run module replaces the bodies; every other module may call these
## methods through [code]RunState.flow[/code] and must not depend on more.

## Emitted after XP, gold or HP change so views can refresh.
signal run_changed


## Starts a new run from the tavern. [param options]: {"tale_id", "background_id",
## "fortune_result_id", "fortune_value", "seed" (optional int)}.
func start_run(_options: Dictionary) -> void:
	pass


## The player picked [param node_id] on the map.
func choose_node(_node_id: String) -> void:
	pass


## The current node finished. [param result] is node-specific, e.g.
## {"cleared": true} for a combat room or {"outcome_id": "..."} for an event.
func complete_node(_result: Dictionary = {}) -> void:
	pass


## An enemy died: grants XP and gold through progression and economy.
func on_enemy_killed(_enemy_id: String, _xp: int, _gold: int) -> void:
	pass


## The player died in a room.
func player_died() -> void:
	pass


## Leaves the run from the pause menu.
func abandon() -> void:
	pass


## Combat modifiers from level, perks, relics, Fortune and Tale, read by the
## player and damage maths: e.g. {"damage_mult": 1.0, "crit_min": 20,
## "max_hp_bonus": 0, "stat_might": 1, "stat_finesse": 0, "stat_wits": 0, "stat_charm": 0}.
func combat_mods() -> Dictionary:
	return {}


## Relic and perk hooks (weapons-and-relics.md): [param event] is one of
## &"on_attack_roll", &"on_hit", &"on_crit", &"on_kill", &"on_damaged",
## &"on_room_cleared", &"on_node_entered"; [param ctx] carries the details.
## Returns a Dictionary of adjustments, e.g. {"heal": 3, "gold": 2}.
func notify(_event: StringName, _ctx: Dictionary = {}) -> Dictionary:
	return {}


## Effective stat value (base background + level-up training + relics + perks).
func stat(_stat: StringName) -> int:
	return 0
