class_name EnemyActions
extends RefCounted
## Maps an attack kind (data/enemies.json [code]kind[/code]) to its executor.

const BY_KIND: Dictionary = {
	&"melee": preload("res://src/gameplay/enemies/actions/melee_action.gd"),
	&"hook": preload("res://src/gameplay/enemies/actions/melee_action.gd"),
	&"emerge": preload("res://src/gameplay/enemies/actions/melee_action.gd"),
	&"charge": preload("res://src/gameplay/enemies/actions/charge_action.gd"),
	&"line_dash": preload("res://src/gameplay/enemies/actions/charge_action.gd"),
	&"projectile": preload("res://src/gameplay/enemies/actions/shot_action.gd"),
	&"shockwave": preload("res://src/gameplay/enemies/actions/shot_action.gd"),
	&"lob": preload("res://src/gameplay/enemies/actions/lob_action.gd"),
	&"die": preload("res://src/gameplay/enemies/actions/lob_action.gd"),
}


## A new executor for [param kind]; area kinds fall through to [AreaAction].
static func create(kind: StringName) -> EnemyAction:
	var script: GDScript = BY_KIND.get(kind, null)
	if script == null:
		return AreaAction.new()
	return script.new()
