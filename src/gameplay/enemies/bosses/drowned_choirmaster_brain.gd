class_name DrownedChoirmasterBrain
extends BossBrain
## The Drowned Choirmaster (ai drowned_choirmaster, Act 2 boss). P1 conducts
## from his pulpit (does not walk): Baton Wave, Choir Wisps (max 3, 4 under
## The Drowned Choir) and Undertow. P2 descends: Crescendo Slam. P3: Final
## Verse on entering and every 20 s (also on entering P2 under the Tale).


func _steer(s: EnemySenses, _delta: float) -> void:
	if phase == 1:
		_face_target(s)
		_brake(tune.f("brake"))
	else:
		_approach(s, def.pf("stop_px", 120.0))
