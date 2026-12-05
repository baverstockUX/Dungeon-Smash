class_name EelLurkerBrain
extends StandardBrain
## Eel Lurker (ai eel_lurker): water rooms only. Untargetable while submerged;
## ripples mark an emerge point within 128 px of the target for 0.60 s, then
## it lunges up 160 px, stays exposed 1.5 s (its recovery) and submerges.


func _steer(s: EnemySenses, _delta: float) -> void:
	_face_target(s)
	var want: float = float(facing) * _speed() if absf(s.dx()) > def.pf("stop_px", 48.0) else 0.0
	intent.move_x = want
	intent.accel = tune.f("accel")


func _on_windup(a: EnemyAttack, s: EnemySenses) -> void:
	super._on_windup(a, s)
	var off: float = rng.randf_range(-a.pf("emerge_px", 128.0), a.pf("emerge_px", 128.0))
	var x: float = clampf(s.target_pos.x + off, s.arena.position.x + 32.0, s.arena.end.x - 32.0)
	aim_point = Vector2(x, s.arena.end.y)


func _on_release(a: EnemyAttack, s: EnemySenses) -> void:
	super._on_release(a, s)
	action_requested.emit(&"teleport", {"to": aim_point})


func is_hidden() -> bool:
	return state == State.SPAWNING or state == State.MOVE or state == State.WINDUP
